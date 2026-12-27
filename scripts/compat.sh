#!/usr/bin/env bash
# Runs Tippecanoe's own tests against our programs and compares the output.
#
# Usage: scripts/compat.sh [--update | --report | --upstream] [TEXT...]
#   (nothing)   every test listed in tests/compat/ must still pass
#   --update    run all tests and add the new passes to that list
#   --report    run all tests, but fail only if a listed one does. On GitHub, the run page shows the counts
#   --upstream  run all tests with Tippecanoe's own programs, to check this script itself
#   TEXT        run only the tests whose name contains TEXT, listed or not
#
# A test counts as passed only if our programs did the work. Tippecanoe's decoder stays in charge of
# reading tiles back, except in the tests about decoding, so a bug in our decoder cannot hide one in our tiler.
#
# The tests in tests/compat/blood-compression.txt differ from Tippecanoe on purpose. They run like the others,
# but tests/compat/close compares their output, and allows only the differences we chose.
#
# This needs Linux, because Tippecanoe does. On Windows, use WSL2.
# Logs of failed tests stay in .cache/compat/logs. Tippecanoe's unit tests are left out: they
# test its internal functions, which our programs do not have.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

list=tests/compat/passing.txt
chosen=tests/compat/blood-compression.txt
root=$PWD/.cache/compat

# Our app folder, then the Tippecanoe program it stands in for. Apps that do not exist yet are skipped.
PROGRAMS="rhumb-tiler:tippecanoe rhumb-join:tile-join rhumb-decode:tippecanoe-decode
rhumb-enumerate:tippecanoe-enumerate rhumb-json:tippecanoe-json-tool rhumb-overzoom:tippecanoe-overzoom"

mode=listed
case "${1:-}" in
  --update) mode=update; shift ;;
  --report) mode=report; shift ;;
  --upstream) mode=upstream; shift ;;
  -*) sed -n '4,9s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
if [ "$mode" = listed ] && [ $# -gt 0 ]; then mode=named; fi

listed() { grep -v '^#' "$1" | sort -u || true; }

# The list only grows, so a passing test cannot quietly break.
if git cat-file -e "origin/main:$list" 2>/dev/null; then
  gone=$(comm -23 <(git show "origin/main:$list" | listed /dev/stdin) <(listed "$list"))
  if [ -n "$gone" ]; then printf 'compat: these tests may not leave %s:\n%s\n' "$list" "$gone"; exit 1; fi
fi
both=$(comm -12 <(listed "$list") <(listed "$chosen"))
if [ -n "$both" ]; then printf 'compat: these tests match exactly, so take them out of %s:\n%s\n' "$chosen" "$both"; exit 1; fi
if [ "$mode" = listed ] && [ -z "$(listed "$list")" ]; then echo "compat: no tests are listed yet"; exit 0; fi

# --- Set up a scratch copy with our programs swapped in ----------------------
scripts/setup-tippecanoe.sh
rm -rf "$root"
mkdir -p "$root/logs" "$root/results"
copy() { mkdir -p "$1" && tar -C .cache/tippecanoe --exclude=.git --exclude='*.o' -cf - . | tar -C "$1" -xf -; }
copy "$root/base"

if [ "$mode" != upstream ]; then scripts/setup-blood.sh; .cache/bin/blood pkg fetch; fi
keep="" ours_found=""
for pair in $PROGRAMS; do
  ours=${pair%:*} theirs=${pair#*:}
  keep+=" -o $theirs"
  if [ "$mode" = upstream ]; then continue; fi
  label=theirs program=$PWD/.cache/tippecanoe/$theirs
  if [ -f "apps/$ours/package.blood" ]; then
    .cache/bin/blood build "${ours//-/_}.main" -o ".cache/bin/$ours"
    label=ours program=$PWD/.cache/bin/$ours ours_found=yes
  fi
  # exec -a keeps the program name, because Tippecanoe records its command line in the tiles.
  cat >"$root/base/$theirs" <<WRAPPER
#!/bin/bash
if [ "$theirs" = tippecanoe-decode ] && [ -n "\${COMPAT_REFEREE:-}" ]; then
  exec -a "\$0" "$PWD/.cache/tippecanoe/$theirs" "\$@"
fi
echo $label >>"\$COMPAT_USED"
exec -a "\$0" "$program" "\$@"
WRAPPER
done

# Stands in for `cmp` in the tests that differ on purpose, and notes when the outputs are not the same.
mkdir -p "$root/close"
cat >"$root/close/cmp" <<WRAPPER
#!/bin/bash
if /usr/bin/env PATH="$PATH" cmp -s "\$@"; then exit 0; fi
echo close >>"\$COMPAT_USED"
exec "$PWD/.cache/bin/compat-close" "\$@"
WRAPPER
chmod +x "$root/close/cmp"

if [ "$mode" != upstream ] && [ -z "$ours_found" ]; then echo "compat: there are no programs to test yet"; exit 1; fi
if [ "$mode" != upstream ]; then .cache/bin/blood build compat_close.main -o .cache/bin/compat-close; fi

# --- Run ---------------------------------------------------------------------
all=$(cd "$root/base" && { sed -n 's/^test://p' Makefile | tr ' ' '\n' | grep -- '-test$'; ls tests/*/out/*.json; } | sort)
case $mode in
  listed) names=$(cat "$list" "$chosen" | listed /dev/stdin) ;;
  *) names=$all ;;
esac
if [ $# -gt 0 ]; then names=$(grep -F "$(printf '%s\n' "$@")" <<<"$names") || { echo "compat: no test matches"; exit 2; }; fi

run_one() {
  local name=$1 id dir target used referee=yes path=$PATH result=fail
  id=$(tr -c 'A-Za-z0-9\n' '_' <<<"$name" | cut -c1-120)_$(cksum <<<"$name" | cut -d' ' -f1)
  used=$root/results/$id.used dir=$root/base target=$name.check
  # The -test targets write to shared paths, so each one gets its own copy.
  if [[ $name == *-test ]]; then dir=$root/$name target=$name; cp -r "$root/base" "$dir"; fi
  if [[ $name == *decode*-test || $name == pbf-test ]]; then referee=""; fi
  if [ "$mode" != upstream ] && grep -qxF -- "$name" "$chosen"; then path=$root/close:$PATH; fi
  : >"$used"
  if PATH=$path COMPAT_USED=$used COMPAT_REFEREE=$referee make -C "$dir" $keep "$target" >"$root/logs/$id.log" 2>&1; then
    result=pass
  fi
  if [ "$mode" != upstream ]; then
    if ! grep -q ours "$used" || { [ $result = pass ] && grep -q theirs "$used"; }; then result=mixed; fi
    if [ $result = pass ] && grep -q close "$used"; then result=close; fi
  fi
  echo "$result $name" >"$root/results/$id.txt"
  if [ $result != fail ]; then rm -f "$root/logs/$id.log"; fi
  if [[ $name == *-test ]]; then rm -rf "$dir"; fi
}
export -f run_one
export root keep mode chosen
# With 32 threads, Tippecanoe 2.79.0 starts some polygon rings at a different corner than its own expected files.
export TIPPECANOE_MAX_THREADS=4
tr '\n' '\0' <<<"$names" | xargs -0 -P "$(nproc)" -I{} bash -c 'if [ -n "$1" ]; then run_one "$1"; fi' _ {}

# --- Report ------------------------------------------------------------------
results=$(cat "$root"/results/*.txt)
only() { sed -n "s/^$1 //p" <<<"$results" | sort; }
count() { grep -c . <<<"$1" || true; }
passed=$(only pass)
failed=$(only fail)
mixed=$(only mixed)
close=$(only close)
echo "compat: $(count "$passed") passed, $(count "$close") differ only as chosen, $(count "$failed") failed, $(count "$mixed") still need Tippecanoe's programs"

# The counts as Markdown, with the names of tests that need attention.
summarize() {
  printf '## Compatibility with Tippecanoe\n\n| Tests | Count |\n| --- | ---: |\n'
  printf '| Passed | %s |\n| Differ only as chosen | %s |\n' "$(count "$passed")" "$(count "$close")"
  printf '| Failed | %s |\n' "$(count "$failed")"
  printf "| Still need Tippecanoe's own programs | %s |\n" "$(count "$mixed")"
  printf '| **Total** | **%s** |\n\n' "$(count "$results")"
  printf 'Listed tests that no longer pass: %s\n\n' "$(count "$broken")"
  name_some "$broken"
  printf 'Passing tests that are not listed yet: %s\n\n' "$(count "$new")"
  name_some "$new"
}

# A Markdown list of up to 10 names.
name_some() {
  if [ -z "$1" ]; then return; fi
  head -10 <<<"$1" | sed 's/.*/- `&`/'
  if [ "$(count "$1")" -gt 10 ]; then echo "- and $(($(count "$1") - 10)) more"; fi
  echo
}

# Anything on the list has to pass, whatever else was asked for.
broken=$(comm -23 <(comm -12 <(cat "$list" "$chosen" | listed /dev/stdin) <(sort <<<"$names")) <(printf '%s\n%s\n' "$passed" "$close" | sort))
if [ "$mode" = update ]; then
  before=$(listed "$list")
  { grep '^#' "$list"; printf '%s\n%s\n' "$before" "$passed" | grep . | sort -u; } >"$root/list" || true
  cp "$root/list" "$list"
  echo "compat: $(($(count "$(listed "$list")") - $(count "$before"))) new passes listed"
elif [ "$mode" = report ]; then
  new=$(comm -13 <(listed "$list") <(echo "$passed") | grep . || true)
  echo "compat: $(count "$new") passing tests are not listed yet"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then summarize >>"$GITHUB_STEP_SUMMARY"; fi
elif [ "$mode" != upstream ]; then
  broken=$(printf '%s\n%s\n' "$broken" "$failed" | sort -u)
else
  broken=$failed
fi
broken=$(grep . <<<"$broken" || true)
if [ -n "$broken" ]; then sed 's/^/FAIL /' <<<"$broken"; exit 1; fi
