#!/usr/bin/env bash
# Times our programs against Tippecanoe on large made-up data, with bench/compare/. See its options with --help.
# This needs Linux, because Tippecanoe does. On Windows, use WSL2.
# Usage: bench/compare.sh [--size small|medium|large] [--runs N] [--save] [--summary FILE] [--rhumb] [TEST...]
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
quietly() { local said; said=$("$@" 2>&1) || { printf '%s\n' "$said" | tail -20 >&2; exit 1; }; }

quietly scripts/setup-tippecanoe.sh
# Checks outputs that differ, but is never timed. See bench/compare/judge.blood.
once=.cache/tippecanoe-simplifying-once
if [ "$(cat "$once/.ready" 2>/dev/null)" != "$(cat .cache/tippecanoe/.built)" ]; then
  rm -rf "$once"
  mkdir "$once"
  cp -a .cache/tippecanoe/. "$once"
  sed -i 's/if (unsimplified_geometry_size > [^&]*&&/if (false \&\&/' "$once/tile.cpp"
  grep -q 'if (false && !additional\[A_DETECT_SHARED_BORDERS\])' "$once/tile.cpp"
  rm -f "$once/tile.o"
  quietly make -C "$once" -j"$(nproc)" tippecanoe
  cp .cache/tippecanoe/.built "$once/.ready"
fi
quietly scripts/setup-blood.sh
quietly .cache/bin/blood pkg fetch
quietly .cache/bin/blood build bench_data.main -o .cache/bin/bench-data
quietly .cache/bin/blood build bench_compare.main -o .cache/bin/bench-compare
for app in rhumb-tiler rhumb-join rhumb-decode; do
  if [ -f "apps/$app/package.blood" ]; then
    quietly .cache/bin/blood build "${app//-/_}.main" -o ".cache/bin/$app"
  fi
done
exec .cache/bin/bench-compare "$@"
