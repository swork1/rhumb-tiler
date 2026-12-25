#!/usr/bin/env bash
# Fast repository checks: file size, folder shape, agent docs, Python, and private data.
# Covers tracked and new files, plus commits that are not on origin/main yet.
# Needs only bash, git, and awk. Usage: scripts/guardrails.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC_WARN=500 SRC_MAX=800     # lines in a source file
TEST_WARN=1000 TEST_MAX=1500 # lines in a test file
DIR_WARN=15 DIR_MAX=25       # non-test .blood files in one folder
DOC_MAX=8192                 # bytes in an AGENTS.md
FILE_MAX=262144              # bytes in any file

out=$(mktemp)
trap 'rm -f "$out"' EXIT
report() { printf '%s\n' "$1" >>"$out"; }

files() { git -c core.quotePath=false ls-files -co --exclude-standard -- "$@" | while IFS= read -r f; do
  if [ -f "$f" ]; then printf '%s\n' "$f"; fi; done; }
all=$(files)

# --- File size ---------------------------------------------------------------
printf '%s\n' "$all" | { grep -E '\.(blood|c|h|sh|js|mjs|ts|css|html)$' || true; } | tr '\n' '\0' |
  xargs -0 -r wc -l | awk -v sw=$SRC_WARN -v sm=$SRC_MAX -v tw=$TEST_WARN -v tm=$TEST_MAX '
    { n = $1; f = $0; sub(/^ *[0-9]+ /, "", f) }
    f == "total" { next }
    {
      test = f ~ /(_tests?\.blood|[-_.]test\.[a-z]+)$/
      warn = test ? tw : sw; max = test ? tm : sm
      if (n > max) print "FAIL " f ": " n " lines, limit " max ". Split it by concept."
      else if (n > warn) print "warn " f ": " n " lines. Split it before it reaches " max "."
    }' >>"$out"

printf '%s\n' "$all" | tr '\n' '\0' | xargs -0 -r wc -c | awk -v max=$FILE_MAX -v doc=$DOC_MAX '
    { n = $1; f = $0; sub(/^ *[0-9]+ /, "", f) }
    f == "total" { next }
    f ~ /(^|\/)AGENTS\.md$/ && n > doc { print "FAIL " f ": " n " bytes, limit " doc ". Move detail into a linked doc."; next }
    n > max { print "FAIL " f ": " n " bytes, limit " max ". Keep large data out of git." }' >>"$out"

# --- Folder shape ------------------------------------------------------------
printf '%s\n' "$all" | awk -v warn=$DIR_WARN -v max=$DIR_MAX '
    !/\.blood$/ { next }
    {
      n = split($0, p, "/"); stem = p[n]; sub(/\.blood$/, "", stem)
      dir = n > 1 ? substr($0, 1, length($0) - length(p[n]) - 1) : "."
      for (i = 1; i <= n; i++) {
        part = i == n ? stem : p[i]
        if (part ~ /^(utils?|helpers?|common|misc|shared)$/) { print "FAIL " $0 ": \"" part "\" says nothing. Name the concept."; break }
      }
      if (stem ~ /_tests?$/ || stem == "package" || stem == "workspace") next
      count[dir]++
      if ((u = index(stem, "_")) > 1) family[dir "/" substr(stem, 1, u - 1)]++
    }
    END {
      for (d in count) {
        if (count[d] > max) print "FAIL " d "/: " count[d] " source files, limit " max ". Group them into subfolders."
        else if (count[d] > warn) print "warn " d "/: " count[d] " source files. Group them before it reaches " max "."
      }
      for (f in family) if (family[f] >= 3) print "FAIL " f "_*.blood: " family[f] " files share a prefix. Move them into " f "/."
    }' >>"$out"

# --- Agent docs --------------------------------------------------------------
while IFS= read -r f; do
  [ "$(tr -d '\r\n' <"$f")" = "@AGENTS.md" ] || report "FAIL $f: must contain only @AGENTS.md."
done < <(files CLAUDE.md '*/CLAUDE.md')

# Relative links must resolve. Line-number references go stale, so agent docs may not use them.
while IFS= read -r f; do
  dir=$(dirname "$f")
  while IFS= read -r link; do
    [ -z "$link" ] || [ -e "$dir/$link" ] || report "FAIL $f: broken link to $link."
  done < <({ grep -oE '\]\([^) ]+' "$f" || true; } | sed -E 's/^\]\(//; /^[a-z]+:/d; s/#.*//')
  case "$f" in
    AGENTS.md | */AGENTS.md | ARCHITECTURE.md)
      while IFS= read -r ref; do report "FAIL $f: \"$ref\" will go stale. Name the file or symbol only."; done \
        < <(grep -oE '[A-Za-z0-9_./-]+\.(blood|md|sh|toml|yml):[0-9]+' "$f" || true) ;;
  esac
done < <(files '*.md')

# --- Python ------------------------------------------------------------------
# Tools are written in Blood, or in Bash when small. Docs and comments may still mention Python.
# The letter in brackets keeps this file from matching its own patterns.
printf '%s\n' "$all" | sed 's|^|./|' | tr '\n' '\0' | LC_ALL=C xargs -0 -r awk '
    FNR == 1 {
      f = substr(FILENAME, 3); script = f ~ /(\.sh$|^\.githooks\/|^\.github\/(workflows|actions)\/)/ || /^#!/
      if (f ~ /\.(py|pyw|pyi|ipynb)$/) nextfile
      if (/^#!.*pytho[n]/) print "FAIL " f ":1: runs Python. Use Blood or Bash."
    }
    !script { nextfile }
    /^[ \t]*#/ { next }
    /(^|[^A-Za-z0-9_])pytho[n][0-9.]*([^A-Za-z0-9_.]|$)/ { print "FAIL " f ":" FNR ": runs Python. Use Blood or Bash." }' >>"$out"
while IFS= read -r f; do
  [ -z "$f" ] || report "FAIL $f: Python file. Write it in Blood, or Bash for a small script."
done < <(grep -E '\.(py|pyw|pyi|ipynb)$' <<<"$all" || true)

# --- Private data ------------------------------------------------------------
# Matches are reported by place only, so logs never repeat them.
SECRET='gh[pousr]_[A-Za-z0-9]{20}|github_pat_[A-Za-z0-9_]{20}|FlyV1 [A-Za-z0-9]|AKIA[0-9A-Z]{16}|(^|[^A-Za-z0-9])sk-[A-Za-z0-9_-]{20}|BEGIN [A-Z ]*PRIVATE KEY'
HOME_PATH='(/Users|/home)/[A-Za-z0-9]|[A-Za-z]:[\\/]+Users[\\/]+[A-Za-z0-9]'
SESSION='claude\.ai/(code|chat|share)/|(session|thread)_[A-Za-z0-9-]{16}|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|\.ts\.net'
EMAIL='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
EMAIL_OK='(^|:)([^:@]*noreply[^:@]*@[^:]*|[^:@]*@users\.noreply\.github\.com|[^:@]*@example\.(com|org)|git@github\.com)$'
# Tools with names that people also have, or that are common words, need more than the name.
AI_TOOL='claude|anthropic|copilot|chatgpt|openai|codex|gpt-?[0-9]|gemini|cursor ?(agent|ai)|devin[- ]ai|aider|windsurf|codeium|tabnine|amazon q'
AI_CREDIT="^by ($AI_TOOL)|^co-authored-by:.*($AI_TOOL|\\[bot\\])|(generated|written|made) (with|by) (.*[^a-z])?($AI_TOOL)|generated with \\["

# One private word per line, plus this machine's name. The list lives inside .git, so it cannot be committed.
words=$({ cat "$(git rev-parse --git-common-dir)/info/private-words" 2>/dev/null || true; echo; hostname; } |
  tr -d '\r' | tr '[:upper:]' '[:lower:]' | awk 'length > 3')
words=${words:-no-private-words-set}
# grep -q stops reading at the first match, which fails the pipe that feeds it. So give it text, not a pipe.
has_word() { grep -qF -e "$words" <<<"$(tr '[:upper:]' '[:lower:]')"; }

scan() { # label, git grep arguments
  local label=$1; shift
  { git grep --untracked -nI "$@" || true; } | cut -d: -f1,2 | sort -u |
    while IFS= read -r hit; do report "FAIL $hit: $label."; done
}
scan "looks like a secret" -E -e "$SECRET"
scan "contains a home folder path" -E -e "$HOME_PATH"
scan "contains a session or private host" -E -e "$SESSION"
scan "contains a private word" -iF -e "$words"
{ git grep --untracked -noIE -e "$EMAIL" || true; } | { grep -vE "$EMAIL_OK" || true; } | cut -d: -f1,2 | sort -u |
  while IFS= read -r hit; do report "FAIL $hit: contains an email address."; done
if has_word <<<"$all"; then report "FAIL a file name contains a private word."; fi

if base=$(git merge-base origin/main HEAD 2>/dev/null); then
  while IFS= read -r c; do
    [ -n "$c" ] || continue
    short=${c:0:7}
    bad=$(git show -s --format='%ae%n%ce' "$c" | grep -vE "$EMAIL_OK" || true)
    [ -z "$bad" ] || report "FAIL commit $short: author or committer is not a noreply address."
    msg=$(git show -s --format=%B "$c")
    if grep -qiE "$AI_CREDIT" <<<"$(git show -s --format='by %an%nby %cn%n%B' "$c")"; then
      report "FAIL commit $short: credits an AI tool. Remove that line or author."
    fi
    if grep -qE -e "$SECRET|$HOME_PATH|$SESSION" <<<"$msg" || has_word <<<"$msg" ||
      { grep -oE -e "$EMAIL" <<<"$msg" || true; } | grep -qvE "$EMAIL_OK"; then
      report "FAIL commit $short: the message contains private data."
    fi
  done < <(git rev-list "$base..HEAD")
fi

# --- Result ------------------------------------------------------------------
sort -u "$out"
fails=$(sort -u "$out" | grep -c '^FAIL' || true)
if [ "$fails" -gt 0 ]; then echo "guardrails: $fails failed"; exit 1; fi
echo "guardrails: ok"
