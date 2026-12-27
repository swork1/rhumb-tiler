#!/usr/bin/env bash
# Builds the pinned Tippecanoe in .cache/tippecanoe. Compatibility and speed tests compare against it.
# Needs Linux, git, make, g++, and the SQLite and zlib headers. Safe to run again. Usage: scripts/setup-tippecanoe.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
. scripts/pins.sh
[ "$(uname -s)" = Linux ] || { echo "setup-tippecanoe: Tippecanoe needs Linux. On Windows, use WSL2." >&2; exit 1; }

dir=.cache/tippecanoe
if [ "$(cat "$dir/.built" 2>/dev/null)" != "$TIPPECANOE_COMMIT" ]; then
  echo "Building Tippecanoe $TIPPECANOE_VERSION"
  rm -rf "$dir"
  git init -q "$dir"
  git -C "$dir" fetch -q --depth 1 https://github.com/felt/tippecanoe.git "$TIPPECANOE_COMMIT"
  git -C "$dir" checkout -q --detach FETCH_HEAD
  make -C "$dir" -j"$(nproc)" >"$dir/build.log" 2>&1 || { tail -20 "$dir/build.log"; exit 1; }
  echo "$TIPPECANOE_COMMIT" >"$dir/.built"
fi
"$dir/tippecanoe" --version 2>&1 | head -1
