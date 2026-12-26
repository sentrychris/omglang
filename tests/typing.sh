#!/bin/bash
# Writing with input methods: tools/typing, and tools/ui/typing.omg which
# brings them to every field of the toolkit.
#
# tests/typing/typing_test.omg does the testing, without a window
# (tests/typing/README.md). The desktop as a whole is in the script
# `typing` of the suite desktop-shell.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

TY_W="$TMPDIR_TEST/typing"
mkdir -p "$TY_W/home"

section "Writing with input methods (tools/typing)"

if build_for_test tests/typing/typing_test.omg "$TY_W/typing_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own words.
ty_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts HOME="$TY_W/home" XDG_DATA_HOME="$TY_W/home/data" "$TY_W/typing_test" 2>&1 | tr -d '\r')
ty_summary=$(printf '%s\n' "$ty_out" | sed -n 's/^PASS \[typing\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$ty_summary" ]; then
    pass "the methods, and fields and a terminal that use them: $ty_summary checks"
else
    fail "the methods, and fields and a terminal that use them" "$(printf '%s\n' "$ty_out" | tail -n 25)"
fi
