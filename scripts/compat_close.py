#!/usr/bin/env python3
"""Compares two outputs that may differ only because we compress tiles with Blood's gzip, not zlib.

scripts/compat.sh uses this in place of `cmp` for the tests in tests/compat/blood-compression.txt.

Compressed sizes may be a little off. Where a test limits the size of tiles (-M), every tile has to be within
the limit, and the tiles, layers, and metadata have to be the same. A tile may keep a few features more or
fewer, but then the smaller set has to be a part of the larger one. Where features are merged (--coalesce-),
which ones are can differ too, but together they have to draw the same: every point, and the same area.

With --retain-points-multiplier, a tile may take as many times the limit as it has features for each group.
Which feature leads a group, and the numbers of the features, can then differ too, but each tile has to have
groups that are small enough and numbers without gaps.

Usage: scripts/compat_close.py ACTUAL EXPECTED
"""
import collections
import json
import os
import re
import sqlite3
import sys

# How far a size may be from Tippecanoe's: a tenth, or a few bytes for a small one.
SHARE = 0.10
# The same for how many features there are. Features go in steps, and a slightly smaller tile can stop a
# whole step earlier. Where that took 14%, our tiles were the same as Tippecanoe's with a limit 1% lower.
FEATURE_SHARE = 0.15
FEW_BYTES = 32
FEW_FEATURES = 5
# How many times more or fewer a zoom may have drawn a tile again on a coarser grid.
FEW_TIMES = 2
# How far off the area of merged polygons may be, because of points that simplifying left out.
AREA_SHARE = 0.001

GROUP_FIRST = "tippecanoe:retain_points_multiplier_first"
GROUP_SEQUENCE = "tippecanoe:retain_points_multiplier_sequence"

SIZE = re.compile(r'("bytes": )(\d+)')
MAY_DIFFER = {
    "tile_size_desired": (FEW_BYTES, SHARE),
    "dropped_as_needed": (FEW_FEATURES, FEATURE_SHARE),
    "coalesced_as_needed": (FEW_FEATURES, FEATURE_SHARE),
    "detail_reduced": (FEW_TIMES, SHARE),
}


def is_close(ours, theirs, few, share):
    return abs(ours - theirs) <= max(few, share * theirs)


def text_differences(actual, expected):
    """What differs besides the compressed sizes of tiles."""
    ours, theirs = (SIZE.sub(r"\1_", text).splitlines() for text in (actual, expected))
    if len(ours) != len(theirs):
        return ["one output has more lines than the other"]
    for number, (a, b) in enumerate(zip(ours, theirs), 1):
        if a != b:
            return [f"line {number} differs in more than compressed sizes:\n  {a[:300]}\n  {b[:300]}"]
    sizes = [(int(a), int(b)) for (_, a), (_, b) in zip(SIZE.findall(actual), SIZE.findall(expected))]
    return [f"a tile takes {a} bytes, too far from {b}" for a, b in sizes if not is_close(a, b, FEW_BYTES, SHARE)]


def metadata_differences(ours, theirs, times):
    # A feature that is dropped takes those in its group along, and those count as thinned out.
    may_differ = {**MAY_DIFFER, "dropped_by_rate": MAY_DIFFER["dropped_as_needed"]} if times > 1 else MAY_DIFFER
    ours, theirs = dict(ours), dict(theirs)
    zooms, their_zooms = (json.loads(rows.pop("strategies", "[]")) for rows in (ours, theirs))
    problems = [f"metadata row {name} differs" for name in sorted(ours.keys() | theirs.keys()) if ours.get(name) != theirs.get(name)]
    if len(zooms) != len(their_zooms):
        problems.append("strategies list another number of zooms")
    for zoom, (a, b) in enumerate(zip(zooms, their_zooms)):
        for name in sorted(a.keys() | b.keys()):
            x, y = a.get(name, 0), b.get(name, 0)
            if x != y and not (name in may_differ and is_close(x, y, *may_differ[name])):
                problems.append(f"zoom {zoom}: {name} is {x}, not {y}")
    return problems


def tiles_of(output):
    """The layers of every tile, by zoom, column, and row."""
    key = lambda tile: tuple(tile["properties"][name] for name in ("zoom", "x", "y"))
    return {key(tile): {layer["properties"]["layer"]: layer for layer in tile["features"]} for tile in output["features"]}


def group_problems(tiles, times):
    """What is wrong with the groups in our tiles, which have at most `times` features each."""
    problems = []
    for key, layers in tiles.items():
        for name, layer in layers.items():
            properties = [f["properties"] for f in layer["features"]]
            if sorted(p.get(GROUP_SEQUENCE, -1) for p in properties) != list(range(len(properties))):
                problems.append(f"tile {key}, layer {name}: the sequence has gaps")
            starts = [i for i, p in enumerate(properties) if p.get(GROUP_FIRST) is True] + [len(properties)]
            if starts[0] != 0 or max(b - a for a, b in zip([0] + starts, starts)) > times:
                problems.append(f"tile {key}, layer {name}: a group has no first feature or more than {times}")
    return problems


def without_groups(tiles):
    """Takes the attributes about groups out of every feature."""
    for layers in tiles.values():
        for feature in (f for layer in layers.values() for f in layer["features"]):
            feature["properties"] = {k: v for k, v in feature["properties"].items() if k not in (GROUP_FIRST, GROUP_SEQUENCE)}
    return tiles


def features_and_groups(layers):
    properties = [f["properties"] for layer in layers.values() for f in layer["features"]]
    return len(properties), sum(p.get(GROUP_FIRST) is True for p in properties)


def ring_area(ring):
    return abs(sum(a[0] * b[1] - a[1] * b[0] for a, b in zip(ring, ring[1:]))) / 2


def drawn_by(features):
    """All points of a layer in order, and the area of all its polygons."""
    points, area = [], 0
    for geometry in (f["geometry"] for f in features):
        kind, parts = geometry["type"], geometry["coordinates"]
        if not kind.startswith("Multi"):
            parts = [parts]
        if kind.endswith("Point"):
            points += parts
        elif kind.endswith("Polygon"):
            area += sum(ring_area(rings[0]) - sum(map(ring_area, rings[1:])) for rings in parts)
        else:
            raise ValueError(f"cannot compare a merged {kind}")
    return sorted(points), area


def merged_differences(a, b):
    (points, area), (their_points, their_area) = drawn_by(a), drawn_by(b)
    problems = ["other points are drawn"] if points != their_points else []
    if abs(area - their_area) > AREA_SHARE * their_area:
        problems.append(f"polygons cover {area}, not {their_area}")
    return problems


def layer_differences(ours, theirs, merges):
    extents = [layer["properties"]["extent"] for layer in (ours, theirs)]
    a, b = ours["features"], theirs["features"]
    if not is_close(len(a), len(b), FEW_FEATURES, FEATURE_SHARE):
        return [f"{len(a)} features, too far from {len(b)}"]
    if max(extents) > 2 * min(extents):
        return [f"extent {extents[0]} is too far from {extents[1]}"]
    if merges:
        return merged_differences(a, b)
    # On another grid, only the coordinates may be different.
    whole = extents[0] == extents[1]
    count = lambda features: collections.Counter(
        json.dumps(f if whole else {**f, "geometry": f["geometry"]["type"]}, sort_keys=True) for f in features
    )
    fewer, more = sorted((count(a), count(b)), key=lambda c: c.total())
    return [f"{(fewer - more).total()} features are not in the larger set"] if fewer - more else []


def tile_differences(ours, theirs, merges):
    problems = [f"tile {key} is on one side only" for key in sorted(ours.keys() ^ theirs.keys())]
    for key in sorted(ours.keys() & theirs.keys()):
        a, b = ours[key], theirs[key]
        if a.keys() != b.keys():
            problems.append(f"tile {key} has other layers")
            continue
        problems += [f"tile {key}, layer {name}: {p}" for name in a for p in layer_differences(a[name], b[name], merges)]
    return problems


def limit_problems(tileset, limit, tiles):
    """The tiles in the file `tileset` that take more than `limit` bytes for each group of features."""
    if not os.path.exists(tileset):
        return [f"{tileset} is not there to check its tiles"]
    with sqlite3.connect(tileset) as db:
        rows = db.execute("SELECT zoom_level, tile_column, (1 << zoom_level) - 1 - tile_row, length(tile_data) FROM tiles").fetchall()
    problems = []
    for z, x, y, size in rows:
        features, groups = features_and_groups(tiles[z, x, y])
        most = limit * features // groups if groups else limit
        if size > most:
            problems.append(f"tile {(z, x, y)} takes {size} bytes, over the limit of {most}")
    return problems


def main():
    path, expected_path = sys.argv[1:3]
    actual, expected = (open(p, encoding="utf-8").read() for p in (path, expected_path))
    limit = re.search(r"_-M(\d+)", os.path.basename(path))
    if limit:
        ours, theirs = json.loads(actual), json.loads(expected)
        multiplier = re.search(r"--retain-points-multiplier_(\d+)", path)
        times = int(multiplier[1]) if multiplier else 1
        tiles, their_tiles = tiles_of(ours), tiles_of(theirs)
        problems = limit_problems(re.sub(r"\.out$", ".mbtiles", path), int(limit[1]), tiles)
        problems += metadata_differences(ours["properties"], theirs["properties"], times)
        if times > 1:
            problems += group_problems(tiles, times)
            tiles, their_tiles = without_groups(tiles), without_groups(their_tiles)
        problems += tile_differences(tiles, their_tiles, "--coalesce-" in path)
    else:
        problems = text_differences(actual, expected)
    for problem in problems[:20]:
        print(f"{path}: {problem}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
