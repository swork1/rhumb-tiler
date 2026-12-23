#!/usr/bin/env python3
"""Times our programs against Tippecanoe on large made-up data.

Each test runs both programs in turn, on the same input with the same options. A time counts only
if both made the same tiles. Until a program of ours exists, only Tippecanoe's numbers are shown.

Usage: bench/compare.py [--size small|medium|large] [--runs N] [--save] [--summary FILE] [TEST...]
  --size   small takes seconds per test, medium is for speed work, large is for releases
  --runs   timed runs per program; the fastest one counts (default 3)
  --save   keep these results as the baseline that later runs on this machine are checked against
  --summary  add the results to FILE as a Markdown table
  TEST     names from the TESTS table below (default: all)
"""
import argparse
import filecmp
import hashlib
import json
import os
import shutil
import sqlite3
import subprocess
import sys
import time
import zlib
from datetime import datetime, timezone
from itertools import zip_longest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache"
WORK = CACHE / "bench"
SIZES = ("small", "medium", "large")
# Fail when our time or memory grows past this multiple of the baseline.
# Identical programs were seen to differ by 11% at small and medium, and small tests are the least steady.
WORSE = {"small": 1.25, "medium": 1.15, "large": 1.15}

# Our app for each Tippecanoe program, as in scripts/compat.sh.
OURS = {"tippecanoe": "rhumb-tiler", "tile-join": "rhumb-join", "tippecanoe-decode": "rhumb-decode"}


class Test:
    """One timed command. `data` is (kind, file name or folder); `counts` has one entry per size."""

    def __init__(self, program, options, data, counts, files=None, out="out.mbtiles"):
        self.program, self.options, self.data = program, options.split(), data
        self.counts, self.files, self.out = counts, files, out


# Tests about tile limits say how to meet them. The others turn the limits off with -pk -pf.
TESTS = {
    # Reading input
    "many-files": Test("tippecanoe", "--base-zoom=8 --generate-ids -l roads -pk -pf", ("roads", "many"), (5_000, 40_000, 200_000), files=500),
    "one-file": Test("tippecanoe", "-z8 -pk -pf", ("roads", "roads.geojson"), (20_000, 150_000, 750_000)),
    "parallel-lines": Test("tippecanoe", "-z8 -P -pk -pf", ("roads", "roads.ndjson"), (30_000, 250_000, 1_250_000)),
    "csv": Test("tippecanoe", "-z8 -pk -pf", ("points", "points.csv"), (150_000, 1_500_000, 7_500_000)),
    # Geometry
    "dense-points": Test("tippecanoe", "-z12 -P -pk -pf", ("points", "points.ndjson"), (120_000, 800_000, 4_000_000)),
    "one-zoom-points": Test("tippecanoe", "-z12 -Z12 -P -pk -pf", ("points", "points.ndjson"), (120_000, 800_000, 4_000_000)),
    "clusters": Test("tippecanoe", "-z12 -P -r1 --cluster-distance=10 --accumulate-attribute=population:sum -pk -pf", ("points", "points.ndjson"), (80_000, 600_000, 3_000_000)),
    "long-lines": Test("tippecanoe", "-z14 -P -pk -pf", ("tracks", "tracks.ndjson"), (200, 1_800, 9_000)),
    "huge-polygons": Test("tippecanoe", "-z9 -P -pk -pf", ("coasts", "coasts.ndjson"), (25, 180, 900)),
    "shared-borders": Test("tippecanoe", "-z12 -P --no-simplification-of-shared-nodes --coalesce-densest-as-needed", ("parcels", "parcels.ndjson"), (8_000, 60_000, 300_000)),
    "tiny-polygons": Test("tippecanoe", "-z14 -P --drop-densest-as-needed", ("buildings", "buildings.ndjson"), (20_000, 120_000, 600_000)),
    # Choosing what fits
    "oversized-tiles": Test("tippecanoe", "-z10 -P -M100000 --drop-smallest-as-needed", ("buildings", "buildings.ndjson"), (100_000, 800_000, 4_000_000)),
    "many-attributes": Test("tippecanoe", '-z8 -P -x field_1 --drop-densest-as-needed -j {"*":[">","rank",3]}', ("wide", "wide.ndjson"), (30_000, 250_000, 1_250_000)),
    "deep-zoom": Test("tippecanoe", "-z17 -P -pk -pf", ("roads", "roads.ndjson"), (1_000, 8_000, 40_000)),
    # Finished tiles
    "join": Test("tile-join", "-pk", ("roads", "roads.mbtiles"), (80_000, 600_000, 3_000_000), out="out.pmtiles"),
    "decode": Test("tippecanoe-decode", "", ("roads", "roads.mbtiles"), (15_000, 120_000, 600_000), out="out.json"),
}


def upstream(program):
    return CACHE / "tippecanoe" / program


def quiet(command, **kwargs):
    done = subprocess.run([str(c) for c in command], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **kwargs)
    if done.returncode:
        sys.exit(f"compare: {command[0]} failed:\n{done.stdout.decode(errors='replace')[-2000:]}")


def prepare(names):
    """Builds the generator, Tippecanoe, and whichever of our programs exist. Returns {program: path}."""
    quiet([ROOT / "scripts/setup-tippecanoe.sh"])
    blood = CACHE / "bin/blood"
    if not blood.exists():
        quiet([ROOT / "scripts/setup-blood.sh"])
    quiet([blood, "pkg", "fetch"], cwd=ROOT)
    quiet([blood, "build", "bench_data.main", "-o", CACHE / "bin/bench-data"], cwd=ROOT)
    found = {}
    for program in {TESTS[n].program for n in names}:
        app = OURS[program]
        if (ROOT / "apps" / app / "package.blood").exists():
            quiet([blood, "build", app.replace("-", "_") + ".main", "-o", CACHE / "bin" / app], cwd=ROOT)
            found[program] = CACHE / "bin" / app
    return found


def make_input(test, size):
    """Writes the test's input once and reuses it until the generator changes. Returns its path."""
    kind, name = test.data
    count = test.counts[SIZES.index(size)]
    generator = CACHE / "bin/bench-data"
    version = hashlib.sha256(generator.read_bytes()).hexdigest()[:12]
    path = WORK / "data" / version / f"{count}-{name}"
    if path.exists():
        return path
    for old in (WORK / "data").glob("*"):
        if old.name != version:
            shutil.rmtree(old)
    path.parent.mkdir(parents=True, exist_ok=True)
    part = path.with_name("part-" + path.name)
    if name.endswith(".mbtiles"):
        source = path.with_suffix(".ndjson")
        quiet([generator, kind, count, source])
        quiet([upstream("tippecanoe"), "-q", "-f", "-z10", "-P", "--drop-densest-as-needed", "-l", kind, "-o", part, source])
        source.unlink()
    elif test.files:
        shutil.rmtree(part, ignore_errors=True)
        quiet([generator, kind, count, part, test.files])
    else:
        quiet([generator, kind, count, part])
    part.rename(path)
    return path


def run(program, theirs, test, source, folder):
    """Runs one command and returns its seconds, CPU seconds, peak memory, and output size."""
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    out = folder / test.out
    inputs = sorted(source.iterdir()) if source.is_dir() else [source]
    # Both sides get Tippecanoe's name, because it is recorded in the tiles.
    command = [theirs, *test.options, *(["-q"] if theirs == "tippecanoe" else [])]
    if theirs == "tippecanoe-decode":
        stdout = open(out, "wb")
    else:
        command += ["-o", test.out]
        stdout = subprocess.DEVNULL
    with open(folder / "log", "wb") as log:
        start = time.perf_counter()
        child = subprocess.Popen([*command, *map(str, inputs)], executable=program, stdout=stdout, stderr=log, cwd=folder)
        _, status, usage = os.wait4(child.pid, 0)
        seconds = time.perf_counter() - start
    child.returncode = os.waitstatus_to_exitcode(status)
    if child.returncode:
        sys.exit(f"compare: {program} failed:\n{(folder / 'log').read_text(errors='replace')[-2000:]}")
    return {"seconds": seconds, "cpu": usage.ru_utime + usage.ru_stime, "memory": usage.ru_maxrss / 1024, "size": out.stat().st_size / 1e6}


def tiles(path):
    with sqlite3.connect(path) as db:
        for *place, data in db.execute("select zoom_level, tile_column, tile_row, tile_data from tiles order by 1, 2, 3"):
            yield place, zlib.decompress(data, 47) if data[:2] == b"\x1f\x8b" else data


def same_output(a, b):
    """True if both files hold the same tiles. Compressed bytes may differ, so it compares what is inside.

    Never loads a whole output: Linux adds this script's own peak memory to that of the programs it starts.
    """
    if a.suffix == ".json":
        return filecmp.cmp(a, b, shallow=False)
    if a.suffix == ".mbtiles" and all(x == y for x, y in zip_longest(tiles(a), tiles(b))):
        return True
    digests = []
    for path in (a, b):
        digest = hashlib.sha256()
        with subprocess.Popen([upstream("tippecanoe-decode"), "-x", "generator", "-x", "generator_options", path], stdout=subprocess.PIPE) as decode:
            while chunk := decode.stdout.read(1 << 20):
                digest.update(chunk)
        if decode.returncode:
            sys.exit(f"compare: could not decode {path}")
        digests.append(digest.digest())
    return digests[0] == digests[1]


def fastest(results):
    return min(results, key=lambda r: r["seconds"])


def row(name, who, r, note=""):
    print(f"{name:<16} {who:<11} {r['seconds']:>8.2f} s {r['cpu']:>8.1f} s {r['memory']:>7.0f} MB {r['size']:>8.1f} MB  {note}", flush=True)


def text_of(command):
    return subprocess.run([str(c) for c in command], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, cwd=ROOT, text=True, check=True).stdout.strip()


def write_summary(path, args, results):
    """Adds the results to a Markdown file. `results` is (test name, Tippecanoe's numbers, ours)."""
    cpu = next((line.split(":")[1].strip() for line in open("/proc/cpuinfo") if line.startswith("model name")), "unknown CPU")
    theirs_version = text_of([upstream("tippecanoe"), "--version"]).splitlines()[0].removeprefix("tippecanoe ")
    lines = [
        "| Test | Time, Tippecanoe | Time, Rhumb Tiler | Ratio | Memory, Tippecanoe | Memory, Rhumb Tiler | Ratio |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for name, theirs, mine in results:
        lines.append(
            f"| {name} | {theirs['seconds']:.1f} s | {mine['seconds']:.1f} s | {theirs['seconds'] / mine['seconds']:.2f} "
            f"| {theirs['memory']:,.0f} MB | {mine['memory']:,.0f} MB | {theirs['memory'] / mine['memory']:.2f} |"
        )
    lines += [
        "",
        "Each ratio is Tippecanoe's number divided by Rhumb Tiler's.",
        "",
        f"- **Date:** {datetime.now(timezone.utc):%Y-%m-%d}",
        f"- **Versions:** Rhumb Tiler {text_of(['git', 'rev-parse', '--short', 'HEAD'])}, Tippecanoe {theirs_version}",
        f"- **Machine:** {cpu}, {os.cpu_count()} threads",
        f"- **Method:** both programs ran in turn on the same made-up data with the same options, {args.runs} times each. "
        "The fastest run counts, and only if both made the same tiles.",
    ]
    for name, *_ in results:
        test = TESTS[name]
        lines.append(f"- **{name}:** {test.counts[SIZES.index(args.size)]:,} {test.data[0]}, `{' '.join(test.options)}`")
    with open(path, "a") as out:
        out.write("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("tests", nargs="*", metavar="TEST")
    parser.add_argument("--size", choices=SIZES, default="small")
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--save", action="store_true")
    parser.add_argument("--summary", metavar="FILE")
    args = parser.parse_args()
    unknown = [t for t in args.tests if t not in TESTS]
    if unknown or args.runs < 1:
        parser.error(f"unknown test: {', '.join(unknown)}" if unknown else "--runs must be at least 1")
    names = args.tests or list(TESTS)

    ours = prepare(names)
    baseline_path = WORK / "baseline.json"
    baseline = json.loads(baseline_path.read_text()) if baseline_path.exists() else {}
    problems = []
    compared = []
    print(f"{'test':<16} {'program':<11} {'time':>10} {'cpu':>10} {'memory':>10} {'output':>11}", flush=True)
    for name in names:
        test = TESTS[name]
        source = make_input(test, args.size)
        programs = {"tippecanoe": upstream(test.program)} | ({"ours": ours[test.program]} if test.program in ours else {})
        results = {who: [] for who in programs}
        for _ in range(args.runs):
            for who, program in programs.items():
                results[who].append(run(program, test.program, test, source, WORK / "out" / who))
        theirs = fastest(results["tippecanoe"])
        row(name, "tippecanoe", theirs)
        if "ours" not in programs:
            continue
        mine = fastest(results["ours"])
        same = same_output(WORK / "out/tippecanoe" / test.out, WORK / "out/ours" / test.out)
        row(name, "ours", mine, f"{theirs['seconds'] / mine['seconds']:.2f}x as fast" if same else "WRONG OUTPUT")
        if not same:
            problems.append(f"{name}: the output differs from Tippecanoe's")
            continue
        compared.append((name, theirs, mine))
        # Time is judged against Tippecanoe's in the same run, so a busy computer does not look like a slowdown.
        key = f"{name} {args.size}"
        now = {"time, in multiples of Tippecanoe's,": mine["seconds"] / theirs["seconds"], "memory in MB": mine["memory"]}
        if args.save:
            baseline[key] = now
        for what, before in baseline.get(key, {}).items():
            if now[what] > before * WORSE[args.size]:
                problems.append(f"{name}: {what} went from {before:.2f} to {now[what]:.2f}")
    shutil.rmtree(WORK / "out", ignore_errors=True)
    if args.save:
        baseline_path.write_text(json.dumps(baseline, indent=1))
    if args.summary and compared:
        write_summary(args.summary, args, compared)
    for problem in problems:
        print("FAIL " + problem)
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
