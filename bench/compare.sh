#!/usr/bin/env bash
# Times our programs against Tippecanoe on large made-up data, with bench/compare/. See its options with --help.
# Usage: bench/compare.sh [--size small|medium|large] [--runs N] [--save] [--summary FILE] [TEST...]
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
quietly() { local said; said=$("$@" 2>&1) || { printf '%s\n' "$said" | tail -20 >&2; exit 1; }; }

quietly scripts/setup-tippecanoe.sh
[ -x .cache/bin/blood ] || quietly scripts/setup-blood.sh
quietly .cache/bin/blood pkg fetch
quietly .cache/bin/blood build bench_data.main -o .cache/bin/bench-data
quietly .cache/bin/blood build bench_compare.main -o .cache/bin/bench-compare
for app in rhumb-tiler rhumb-join rhumb-decode; do
  if [ -f "apps/$app/package.blood" ]; then
    quietly .cache/bin/blood build "${app//-/_}.main" -o ".cache/bin/$app"
  fi
done
exec .cache/bin/bench-compare "$@"
