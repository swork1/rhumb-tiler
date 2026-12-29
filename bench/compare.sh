#!/usr/bin/env bash
# Times our programs against Tippecanoe on made-up data, with bench/compare/. Its request.blood explains the options.
# With --before COMMIT, it times them against the ones of an older commit instead, such as origin/main.
# This needs Linux, because Tippecanoe does. On Windows, use WSL2.
# Usage: bench/compare.sh [--size small|medium|large] [--runs N] [--save] [--summary FILE] [--rhumb] [--before COMMIT] [TEST...]
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
quietly() { local said; said=$("$@" 2>&1) || { printf '%s\n' "$said" | tail -20 >&2; exit 1; }; }

# Builds our programs in the current folder.
build_ours() {
  local app
  quietly scripts/setup-blood.sh
  quietly .cache/bin/blood pkg fetch
  for app in rhumb-tiler rhumb-join rhumb-decode; do
    if [ -f "apps/$app/package.blood" ]; then
      quietly .cache/bin/blood build "${app//-/_}.main" -o ".cache/bin/$app"
    fi
  done
}

before= last=
for arg in "$@"; do
  if [ "$last" = --before ]; then before=$arg; fi
  last=$arg
done

if [ -n "$before" ]; then
  older=.cache/before
  commit=$(git rev-parse --verify --quiet "$before^{commit}") || { echo "compare: no commit $before" >&2; exit 2; }
  if [ -e "$older/.git" ]; then
    quietly git -C "$older" checkout --detach "$commit"
  else
    quietly git worktree add --force --detach "$older" "$commit"
  fi
  (cd "$older" && build_ours)
else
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
fi
build_ours
quietly .cache/bin/blood build bench_data.main -o .cache/bin/bench-data
quietly .cache/bin/blood build bench_compare.main -o .cache/bin/bench-compare
exec .cache/bin/bench-compare "$@"
