#!/usr/bin/env python3
"""Compares two outputs that may differ only in the compressed sizes of tiles.

scripts/compat.sh uses this in place of `cmp` for the tests in tests/compat/blood-compression.txt.

Usage: scripts/compat_close.py ACTUAL EXPECTED
"""
import re
import sys

# How far a compressed size may be from Tippecanoe's: a tenth, or a few bytes for a tiny tile.
SHARE = 0.10
BYTES = 32

SIZE = re.compile(r'("bytes": )(\d+)')


def differences(actual, expected):
    """What is wrong with `actual`, as a list of messages."""
    if SIZE.sub(r"\1_", actual) != SIZE.sub(r"\1_", expected):
        for number, (ours, theirs) in enumerate(zip(actual.splitlines(), expected.splitlines()), 1):
            if SIZE.sub(r"\1_", ours) != SIZE.sub(r"\1_", theirs):
                return [f"line {number} differs in more than compressed sizes:\n  {ours[:300]}\n  {theirs[:300]}"]
        return ["one output has more lines than the other"]
    pairs = zip(SIZE.findall(actual), SIZE.findall(expected))
    sizes = [(int(ours), int(theirs)) for (_, ours), (_, theirs) in pairs]
    return [
        f"a tile takes {ours} bytes, too far from {theirs}"
        for ours, theirs in sizes
        if abs(ours - theirs) > max(BYTES, SHARE * theirs)
    ]


def main():
    actual, expected = (open(path, encoding="utf-8").read() for path in sys.argv[1:3])
    problems = differences(actual, expected)
    for problem in problems:
        print(f"{sys.argv[1]}: {problem}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
