#!/bin/bash
# Texts in Braille, tools/braille.
#
# tests/braille/braille_test.omg does the testing: texts of 19 languages and
# their cells, and what must hold for every text. Where the cells come from:
# tests/braille/README.md.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

BR_W="$TMPDIR_TEST/braille"
mkdir -p "$BR_W"

section "Braille (tools/braille)"

if build_for_test tests/braille/braille_test.omg "$BR_W/braille_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
br_out=$("$BR_W/braille_test" $QUICK 2>&1 | tr -d '\r')
br_summary=$(printf '%s\n' "$br_out" | sed -n 's/^PASS \[braille\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$br_summary" ]; then
    pass "texts of 19 languages, letters, and texts made of anything: $br_summary checks"
else
    fail "texts of 19 languages, letters, and texts made of anything" "$(printf '%s\n' "$br_out" | tail -n 25)"
fi
