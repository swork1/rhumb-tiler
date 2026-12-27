#!/usr/bin/env bash
# Everything to run before finishing a change: guardrails, then Blood's checks, lints, and tests.
# Usage: scripts/check.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
scripts/guardrails.sh
scripts/setup-blood.sh # Quick when the pinned compiler is there already.
# Packages pinned in package.lock are fetched on first use, as in a fresh clone.
if [ -f package.lock ]; then .cache/bin/blood pkg fetch; fi
for step in check lint test; do
  echo "blood $step"
  .cache/bin/blood "$step"
done
