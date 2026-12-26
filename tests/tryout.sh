#!/bin/bash
# The window that goes through a computer with whoever tries OMG OS on it from a stick,
# tools/apps/tryout. tests/tryout/tryout_test.omg does the testing, without a window. The
# same window on OMG OS, started from a stick, is part of tests/os-stick.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

TO_W="$TMPDIR_TEST/tryout"
mkdir -p "$TO_W/files"

section "The window for a first try (tools/apps/tryout)"

assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tools/apps/tryout/tryout.omg 2>&1)"
if build_for_test tests/tryout/tryout_test.omg "$TO_W/tryout_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own scale or theme.
out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$TO_W/tryout_test" "$TO_W/files" 2>&1 | tr -d '\r')
summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[tryout\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$summary" ]; then
    pass "pages, answers, keys, sound, and a random user: $summary checks"
else
    fail "pages, answers, keys, sound, and a random user" "$(printf '%s\n' "$out" | tail -n 25)"
fi
