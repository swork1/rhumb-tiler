#!/usr/bin/env bash
# Checks scripts/guardrails.sh against a throwaway repository: one clean pass, then one case per rule.
# Usage: scripts/guardrails_test.sh
set -euo pipefail
script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/guardrails.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/base" "$tmp/out"
cd "$tmp/base"

git init -q -b main
git config user.name test
git config user.email test@users.noreply.github.com
git config core.autocrlf false
mkdir pkg
echo '@AGENTS.md' >CLAUDE.md
echo 'See [the package](pkg/a.blood) and [the web](https://example.com/x).' >AGENTS.md
echo 'namespace a' >pkg/a.blood
git add -A && git commit -qm start
git update-ref refs/remotes/origin/main HEAD
mkdir -p .git/info && echo 'Secret Project' >.git/info/private-words

lines() { awk -v n="$1" 'BEGIN { for (i = 0; i < n; i++) print "x" }'; }
many() { for i in $(seq "$1"); do echo x >"pkg/f$i.blood"; done; }
commit() { echo x >x.md && git add -A && git "${@:2}" commit -qm "$1"; }

# name, expected exit code, expected text, setup command. Each case runs in its own copy, six at a time.
cases=0
expect() {
  cases=$((cases + 1))
  local id=$cases
  (
    cp -r "$tmp/base" "$tmp/$id" && cd "$tmp/$id"
    eval "$4"
    got=0
    text=$(bash "$script" 2>&1) || got=$?
    if [ "$got" = "$2" ] && grep -qF -- "$3" <<<"$text"; then echo "ok   $1"; else
      printf 'FAIL %s (exit %s)\n%s\n' "$1" "$got" "$text"; fi >"$tmp/out/$id"
  ) &
  if [ $((cases % 6)) = 0 ]; then wait; fi
}

expect "clean repository" 0 "guardrails: ok" ':'
expect "long source warns" 0 "warn pkg/b.blood: 501 lines" 'lines 501 >pkg/b.blood'
expect "source at the limit" 0 "warn pkg/b.blood: 800 lines" 'lines 800 >pkg/b.blood'
expect "source over the limit" 1 "FAIL pkg/b.blood: 801 lines" 'lines 801 >pkg/b.blood'
expect "path with a space" 1 "FAIL pkg/b c.blood: 801 lines" 'lines 801 >"pkg/b c.blood"'
expect "tests get more room" 0 "guardrails: ok" 'lines 900 >pkg/b_tests.blood'
expect "tests over the limit" 1 "FAIL pkg/b_tests.blood: 1501 lines" 'lines 1501 >pkg/b_tests.blood'
expect "large file" 1 "FAIL data.txt: 280000 bytes" 'lines 140000 >data.txt'
expect "long agent doc" 1 "FAIL AGENTS.md: 10000 bytes" 'lines 5000 >AGENTS.md'
expect "busy folder warns" 0 "warn pkg/: 17 source files" 'many 16'
expect "full folder" 1 "FAIL pkg/: 27 source files" 'many 26'
expect "prefix family" 1 "FAIL pkg/clip_*.blood: 3 files" 'touch pkg/clip_{a,b,c}.blood'
expect "vague file name" 1 '"utils" says nothing' 'touch pkg/utils.blood'
expect "vague folder name" 1 '"common" says nothing' 'mkdir common; touch common/a.blood'
expect "CLAUDE.md with content" 1 "FAIL CLAUDE.md" 'echo "more rules" >>CLAUDE.md'
expect "broken link" 1 "broken link to pkg/gone.blood" 'echo "[x](pkg/gone.blood)" >>AGENTS.md'
expect "line reference" 1 "will go stale" 'echo "pkg/a.blood"":12" >>AGENTS.md'
# Private samples are joined at run time so this file does not trip the scan itself.
expect "token" 1 "FAIL x.md:1: looks like a secret" 'echo "ghp""_abcdefghijklmnopqrstuvwx" >x.md'
expect "Linux home path" 1 "FAIL x.md:1: contains a home" 'echo "/ho""me/someone/x" >x.md'
expect "Windows home path" 1 "FAIL x.md:1: contains a home" 'printf "%s\n" "C:\\Us""ers\\someone" >x.md'
expect "email" 1 "FAIL x.md:1: contains an email" 'echo "someone""@mail.test" >x.md'
expect "noreply email" 0 "guardrails: ok" 'echo "bot@users.noreply.github.com" >x.md'
expect "private word" 1 "FAIL x.md:1: contains a private word" 'echo "the SECRET project" >x.md'
expect "private word in a name" 1 "a file name contains" 'touch "secret project.md"'
expect "private word before a long message" 1 "the message contains" 'echo x >x.md; git add -A; { echo "secret project"; lines 60000; } | git commit -qF -'
expect "private word in a commit" 1 "the message contains" 'commit "for secret project"'
expect "personal commit email" 1 "is not a noreply address" 'commit x -c user.email="me""@mail.test"'
expect "AI co-author" 1 "credits an AI tool" 'commit "$(printf "x\n\nCo-Authored-By: Claude <noreply@anthropic.com>")"'
expect "AI tool line" 1 "credits an AI tool" 'commit "x. Generated with [Claude Code]"'
expect "AI author" 1 "credits an AI tool" 'commit x -c user.name=Claude'
expect "human co-author" 0 "guardrails: ok" 'commit "$(printf "x\n\nCo-Authored-By: Someone <someone@users.noreply.github.com>")"'
expect "commit about CLAUDE.md" 0 "guardrails: ok" 'commit "Shorten CLAUDE.md"'
wait

cat "$tmp"/out/*
passed=$(cat "$tmp"/out/* | grep -c '^ok' || true)
echo "guardrails_test: $passed of $cases passed"
[ "$passed" = "$cases" ]
