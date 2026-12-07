#!/usr/bin/env bash
# scripts/ci/no-undefined-fns.sh — every test, bench, fuzz harness, program and
# example builds without an `undefined function` warning.
#
# WHY: cyrius refuses an undefined function that a path REACHES, but one that no
# path reaches is only a warning, so a file whose include list misses a module
# still builds rc 0 and its tests still pass. Through 1.0.9, nine tests and
# programs/benchmarks.cyr included src/web.cyr / src/mobile.cyr without
# src/security.cyr, and every build of them printed
#   warning: undefined function 'yantra_tls_pin_verify_ed25519'
#   warning: undefined function 'yantra_tls_pin_verify_hybrid'
# A standing warning of the same shape as a real one trains readers to skip it.
#
# Each file is built the way `cyrius test` / `cyrius build` build it (the
# `[deps] stdlib` prepend). Run from the repo root after `cyrius lib sync --full`
# and `cyrius distlib` (tests/yantra_raw_include.tcyr includes dist/yantra.cyr).
#
# The examples (1.2.1; never compiled before) include "lib/yantra.cyr", the
# consumer layout. `cyrius lib sync --full` vendors the cyrius stdlib's own,
# older copy of yantra under that name, so without care they would build
# against that copy and not this tree. They are built with dist/yantra.cyr
# copied over it, and the vendored copy is put back on exit, pass or fail.
set -euo pipefail

# The files present at 1.2.0 (19 under tests/, 3 programs; 1.0.10 had 16 + 3,
# and 1.2.0 added tests/actionability.tcyr, tests/e2e/web-cases.cyr and
# tests/e2e/safari-smoke.tcyr), and the three examples. The floors fail a find
# that matches nothing instead of passing it silently.
FLOOR=23
EXAMPLES_FLOOR=3

mkdir -p build
out=build/no-undefined-fns
bad=0

# Build $1; FAIL when it does not build or warns of an undefined function.
check() {
  if ! cyrius build "$1" "$out" > /dev/null 2> "$out.err"; then
    echo "FAIL $1: does not build"
    cat "$out.err"
    bad=1
    return 0
  fi
  if grep -q "undefined function" "$out.err"; then
    echo "FAIL $1:"
    grep "undefined function" "$out.err"
    bad=1
  fi
}

n=0
for f in $(find tests programs -type f \( -name '*.tcyr' -o -name '*.bcyr' -o -name '*.fcyr' -o -name '*.cyr' \) | sort); do
  n=$((n + 1))
  check "$f"
done

# The examples, against this tree's bundle. restore runs once, from the EXIT
# trap or the explicit call below, whichever comes first.
saved=build/no-undefined-fns.lib-yantra.cyr
had=0
overlaid=0
restore() {
  [ "$overlaid" -eq 1 ] || return 0
  if [ "$had" -eq 1 ]; then mv -f "$saved" lib/yantra.cyr; else rm -f lib/yantra.cyr; fi
  overlaid=0
}
if [ -f lib/yantra.cyr ]; then cp lib/yantra.cyr "$saved"; had=1; fi
trap restore EXIT
trap 'exit 130' INT TERM
overlaid=1
cp dist/yantra.cyr lib/yantra.cyr
# The copy differs from the pinned stdlib's on purpose; cyrius's warning that
# lib/ shadows the pin would only bury a real error in the output.
export CYRIUS_NO_WARN_SHADOW_LIB=1
ne=0
for f in $(find examples -type f -name '*.tcyr' | sort); do
  ne=$((ne + 1))
  check "$f"
done
restore
trap - EXIT
rm -f "$out" "$out.err"

if [ "$n" -lt "$FLOOR" ]; then
  echo "FAIL: $n files found under tests/ and programs/ (floor $FLOOR)"
  exit 1
fi
if [ "$ne" -lt "$EXAMPLES_FLOOR" ]; then
  echo "FAIL: $ne examples found under examples/ (floor $EXAMPLES_FLOOR)"
  exit 1
fi
if [ "$bad" -ne 0 ]; then
  exit 1
fi
echo "ok: $n files under tests/ and programs/ and $ne examples build without an undefined function"
