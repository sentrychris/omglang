#!/bin/bash
# Names and values on the disk that several programs share,
# tools/lib/keep.omg.
#
# tests/keep/keep_test.omg does the testing: what a store says after each
# way in which it can be cut off or damaged, who may read it, and several
# programs that change one at the same time and are stopped in the middle.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Names and values on the disk (tools/lib/keep.omg)"

if build_for_test tests/keep/keep_test.omg "$TMPDIR_TEST/keep_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
ke_out=$("$TMPDIR_TEST/keep_test" "$TMPDIR_TEST/keep" $QUICK 2>&1 | tr -d '\r')
ke_summary=$(printf '%s\n' "$ke_out" | sed -n 's/^PASS \[keep\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$ke_summary" ]; then
    pass "damage, owners, and several programs at once: $ke_summary checks"
else
    fail "damage, owners, and several programs at once" "$(printf '%s\n' "$ke_out" | tail -n 25)"
fi
