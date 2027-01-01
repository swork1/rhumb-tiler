#!/usr/bin/env bash
# Merges open pull requests into main, oldest first, and deletes their branches.
# Stitch pull requests wait for an approval from swork1 on their latest commit before merging.
# One that conflicts or fails a check gets a comment, once per problem and commit, and does not hold up the rest.
# Comments use COMMENT_TOKEN, the maintainer's, because Stitch acts on comments from people.
#
# Usage: scripts/merge-queue.sh [--dry-run]
# Needs gh, GH_REPO, and COMMENT_TOKEN (not for --dry-run).
set -euo pipefail

CHECKS=Checks # the workflow in checks.yml
MAX_ASKS=10   # comments on one pull request before leaving it to a person
WAIT=${WAIT:-3}

dry_run=
if [ "${1:-}" = --dry-run ]; then dry_run=1; fi

say() { echo "#$pr: $*"; }

ask() { # problem, text, more text
  local marker="<!-- merge-queue:$1:$sha -->" asked please=Please
  asked=$(gh pr view "$pr" --json comments --jq '.comments[].body | select(contains("<!-- merge-queue:"))')
  if grep -qF "$marker" <<<"$asked"; then say "already asked about this commit"; return; fi
  if [ "$(grep -cF '<!-- merge-queue:' <<<"$asked")" -ge "$MAX_ASKS" ]; then say "asked $MAX_ASKS times, needs a person"; return; fi
  if [[ $author == *google-labs-stitch* ]]; then please="Stitch, please"; fi
  say "$please $2"
  if [ -n "$dry_run" ]; then return; fi
  if [ -z "${COMMENT_TOKEN:-}" ] || ! GH_TOKEN=$COMMENT_TOKEN gh pr comment "$pr" --body "$please $2${3:-}"$'\n\n'"$marker"; then
    say "could not comment. Is COMMENT_TOKEN missing or expired?"
    broken=1
  fi
}

output() { # links to failed jobs, one per line
  local link log last=
  while read -r link; do
    log=$(gh run view --job "${link##*/}" --log-failed 2>/dev/null | cut -f3- |
      sed -E 's/^[^ ]+Z ?//; s/(\x1b|\^\[)\[[0-9;]*m//g; s/~~~~/~~~/g' |
      sed -E '/^##\[group\]/,/^##\[endgroup\]/d; /^##\[error\]Process completed/d' | tail -n 40 | tail -c 4000) || true
    if [ -n "$log" ] && [ "$log" != "$last" ]; then printf '%s\n' "$log"; fi
    last=$log
  done <<<"$1"
}

look() { # reads the pull request into: sha branch fork mergeable state running approved failed links
  local fields
  fields=$(gh pr view "$pr" --json headRefOid,headRefName,isCrossRepository,mergeable,mergeStateStatus,statusCheckRollup,reviews --jq '
    .headRefOid as $sha
    | [.statusCheckRollup[] | select(.workflowName == "'"$CHECKS"'")] as $checks
    | [$checks[] | select(.conclusion | IN("FAILURE", "TIMED_OUT", "STARTUP_FAILURE"))] as $failed
    | [.reviews[] | select(.author.login == "swork1" and (.state | IN("APPROVED", "CHANGES_REQUESTED", "DISMISSED")))] as $decisions
    | .headRefOid, .headRefName, .isCrossRepository, .mergeable, .mergeStateStatus,
      (if ($checks | length) == 0 or any($checks[]; .status != "COMPLETED") then "yes" else "no" end),
      (if ($decisions | length) > 0 and $decisions[-1].state == "APPROVED" and $decisions[-1].commit.oid == $sha then "yes" else "no" end),
      ([$failed[].name | "`" + . + "`"] | join(", ")),
      ($failed[].detailsUrl)')
  { read -r sha; read -r branch; read -r fork; read -r mergeable; read -r state; read -r running; read -r approved; read -r failed; links=$(cat); } <<<"$fields"
}

handle() { # returns 0 once the pull request is merged or closed
  local try log
  for try in 1 2 3 4 5 6 7 8; do
    if [ "$try" -gt 1 ]; then sleep "$WAIT"; fi
    look
    if [ "$mergeable" = UNKNOWN ]; then continue; fi # GitHub is still working out conflicts.
    if [ "$mergeable" = CONFLICTING ]; then
      # An earlier pull request may change main again, so wait for it before asking for a fix.
      if [ -n "$earlier" ]; then say "conflicts, but #$earlier goes first"; return 1; fi
      ask conflict "merge \`main\` into this branch and resolve the conflicts, so commit \`${sha:0:7}\` can merge."
      return 1
    fi
    if [ "$running" = yes ]; then say "waiting for checks"; return 1; fi
    if [ -n "$failed" ]; then
      log=$(output "$links")
      if [ -n "$log" ]; then log=$'\n\n<details><summary>Output</summary>\n\n~~~~\n'"$log"$'\n~~~~\n\n</details>'; fi
      ask checks "fix the failing checks at commit \`${sha:0:7}\`: $failed." "$log"
      return 1
    fi
    case $state in CLEAN | UNSTABLE | HAS_HOOKS) ;; *) continue ;; esac # Checks just passed and GitHub is catching up.
    if [[ $author == *google-labs-stitch* ]] && [ "$approved" != yes ]; then
      say "waiting for approval from swork1"
      return 1
    fi
    if [ -n "$dry_run" ]; then say "would merge"; return 0; fi
    if ! gh pr merge "$pr" --squash --match-head-commit "$sha"; then continue; fi
    say "merged"
    if [ "$fork" = false ]; then gh api -X DELETE "repos/$GH_REPO/git/refs/heads/$branch" >/dev/null 2>&1 || true; fi
    return 0
  done
  say "not ready: $mergeable, $state"
  return 1
}

earlier= broken=0
queue=$(gh pr list --state open --base main --limit 100 --json number,author,isDraft --jq 'sort_by(.number)[] | "\(.number) \(.author.login) \(.isDraft)"')
while read -r pr author draft; do
  if [ -z "$pr" ]; then continue; fi
  case $author in
    swork1 | app/google-labs-stitch | google-labs-stitch\[bot\]) ;;
    *)
      say "closing, not from an allowed author"
      if [ -z "$dry_run" ]; then
        gh pr close "$pr" --comment "Thanks for your interest! Pull requests here are limited to the maintainer. Please open an issue instead."
      fi
      continue
      ;;
  esac
  if [ "$draft" = true ]; then say "draft"; continue; fi
  if ! handle; then earlier=${earlier:-$pr}; fi
done <<<"$queue"
exit "$broken" # Fail loudly if a comment could not be posted.
