#!/bin/bash
# The installer with a window, tools/apps/installer.
#
# tests/installer/installer_test.omg uses it with the mouse and the keys of a user,
# without a window and with disks that are only in memory. What the program behind
# it does to a disk is checked in os.sh and os-boot.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

IN_W="$TMPDIR_TEST/installer"
mkdir -p "$IN_W"

section "Installer (tools/apps/installer)"

assert_eq "omg --check finds nothing wrong" "" \
    "$("$OMG_NATIVE" --check tools/apps/installer/installer.omg 2>&1)"
if build_for_test tests/installer/installer_test.omg "$IN_W/installer_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own scale or theme.
in_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$IN_W/installer_test" $QUICK 2>&1 | tr -d '\r')
in_summary=$(printf '%s\n' "$in_out" | sed -n 's/^PASS \[installer\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$in_summary" ]; then
    pass "every page, what goes wrong, a random user, and nothing is written too early: $in_summary checks"
else
    fail "every page, what goes wrong, a random user, and nothing is written too early" "$(printf '%s\n' "$in_out" | tail -n 25)"
fi
