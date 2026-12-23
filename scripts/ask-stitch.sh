#!/usr/bin/env bash
# Asks Stitch to fix its open pull requests that conflict with main or have failing checks.
# Stitch acts on comments from people, so COMMENT_TOKEN must belong to the maintainer.
# It asks once per commit and problem, and stops after MAX_ASKS on one pull request.
#
# Usage: scripts/ask-stitch.sh [--dry-run]
# Needs gh, GH_REPO, and COMMENT_TOKEN (not for --dry-run).
set -euo pipefail

MAX_ASKS=6
WAIT=1200 # Stitch often starts on failing checks by itself, so give it 20 minutes first.

dry_run=
if [ "${1:-}" = --dry-run ]; then dry_run=1; fi

# One line per problem: number, commit, problem, names of the failed checks.
problems='.[]
  | select(.author.login | test("^(app/)?google-labs-stitch(\\[bot\\])?$"))
  | select(.isDraft | not)
  | "\(.number)\t\(.headRefOid)" as $pr
  | if .mergeable == "CONFLICTING" then $pr + "\tconflict\t-"
    else
      [.statusCheckRollup[] | select(.__typename == "CheckRun")] as $checks
      | [$checks[] | select(.conclusion | IN("FAILURE", "TIMED_OUT", "STARTUP_FAILURE"))] as $failed
      | select(($failed | length) > 0 and all($checks[]; .status == "COMPLETED"))
      | select(now - ([$checks[].completedAt | fromdateiso8601] | max) > '"$WAIT"')
      | $pr + "\tchecks\t" + ([$failed[].name] | unique | map("`" + . + "`") | join(", "))
    end'

list() { gh pr list --state open --base main --limit 100 --json number,author,headRefOid,isDraft,mergeable,statusCheckRollup "$@"; }

# GitHub works out conflicts only when asked, so ask, wait, then read the answer.
if [ "$(list --jq 'any(.[]; .mergeable == "UNKNOWN")')" = true ]; then sleep 15; fi

list --jq "$problems" | while IFS=$'\t' read -r pr sha problem failed; do
  marker="<!-- ask-stitch:$problem:$sha -->"
  asked=$(gh pr view "$pr" --json comments --jq '.comments[].body | select(contains("<!-- ask-stitch:"))')
  if grep -qF "$marker" <<<"$asked"; then continue; fi
  if [ "$(grep -cF '<!-- ask-stitch:' <<<"$asked")" -ge "$MAX_ASKS" ]; then
    echo "#$pr: already asked $MAX_ASKS times, leaving it for a person"
    continue
  fi
  case $problem in
    conflict) text="Stitch, please merge \`main\` into this branch and resolve the conflicts." ;;
    checks) text="Stitch, please fix the failing checks on ${sha:0:7}: $failed. \`AGENTS.md\` says how to run them." ;;
  esac
  echo "#$pr: $text"
  if [ -z "$dry_run" ]; then GH_TOKEN=${COMMENT_TOKEN:?is not set} gh pr comment "$pr" --body "$text"$'\n\n'"$marker"; fi
done
