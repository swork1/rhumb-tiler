#!/usr/bin/env bash
# Installs the pinned Blood compiler as .cache/bin/blood. Safe to run again.
# If the machine has no usable Clang, it unpacks one into .cache/clang, which needs apt but no root.
# Usage: scripts/setup-blood.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
. scripts/pins.sh

die() { echo "setup-blood: $*" >&2; exit 1; }
[ "$(uname -sm)" = "Linux x86_64" ] || die "Blood $BLOOD_VERSION needs Linux on x86-64. On Windows, use WSL2."

cache=$PWD/.cache
mkdir -p "$cache/bin"
tmp=$(mktemp -d "$cache/tmp.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

# --- Compiler ----------------------------------------------------------------
home=$cache/blood-$BLOOD_VERSION
if [ ! -x "$home/blood" ]; then
  file=blood-${BLOOD_VERSION#v}-linux-x86_64.tar.gz
  echo "Downloading $file"
  curl -fsSL --retry 3 -o "$tmp/$file" "https://github.com/anomalyco/blood/releases/download/$BLOOD_VERSION/$file"
  echo "$BLOOD_SHA256  $tmp/$file" | sha256sum -c --quiet || die "$file does not match the pinned SHA-256."
  mkdir "$tmp/blood"
  tar xzf "$tmp/$file" -C "$tmp/blood"
  rm -rf "$home"
  mv "$tmp/blood" "$home"
fi

# --- Clang -------------------------------------------------------------------
# Blood 0.0.19 needs Clang 16+ and LLVM's lld. GNU ld fails with "TLS definition mismatches non-TLS reference".
links() { echo 'int main(void) { return 0; }' | "$@" -fuse-ld=lld -x c - -o "$tmp/a.out" 2>/dev/null; }

write_cc() { # library path, clang
  printf '#!/bin/sh\n# Written by scripts/setup-blood.sh\n%sexec "%s" -fuse-ld=lld -Wno-unused-command-line-argument "$@"\n' \
    "${1:+export LD_LIBRARY_PATH=\"$1\"
}" "$2" >"$cache/bin/cc"
  chmod +x "$cache/bin/cc"
}

find_clang() {
  local v clang
  for v in 21 20 19 18 17 16; do
    clang=$(command -v "clang-$v" || true)
    if [ -n "$clang" ] && links "$clang"; then write_cc "" "$clang"; return 0; fi
  done
  return 1
}

unpack_clang() {
  local v deb llvm
  command -v apt-get >/dev/null || return 1
  for v in 21 20 19 18 17 16 none; do
    if [ "$v" = none ]; then return 1; fi
    if (cd "$tmp" && apt-get download -q "clang-$v" "lld-$v" "libclang-cpp$v" "libllvm$v" \
      "libclang-common-$v-dev" "libclang-rt-$v-dev") >/dev/null 2>&1; then break; fi
  done
  echo "Unpacking Clang $v into .cache/clang"
  rm -rf "$cache/clang"
  for deb in "$tmp"/*.deb; do dpkg -x "$deb" "$cache/clang"; done
  llvm=$cache/clang/usr/lib/llvm-$v
  write_cc "$cache/clang/usr/lib/x86_64-linux-gnu:$llvm/lib" "$llvm/bin/clang"
}

if ! { [ -x "$cache/bin/cc" ] && links "$cache/bin/cc"; }; then
  find_clang || unpack_clang || die "Clang 16+ with lld is missing. Install both, then run this again."
  links "$cache/bin/cc" || die "Clang cannot link a program. Is gcc or libc6-dev installed?"
fi

printf '#!/bin/sh\n# Written by scripts/setup-blood.sh\nexport BLOOD_CC="${BLOOD_CC:-%s}"\nexec "%s" "$@"\n' \
  "$cache/bin/cc" "$home/blood" >"$cache/bin/blood"
chmod +x "$cache/bin/blood"
"$cache/bin/blood" --version
