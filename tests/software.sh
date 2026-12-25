#!/bin/bash
# The window for programs, tools/apps/software.
#
# tests/software/software_test.omg makes sources in directories and uses
# the window with the mouse and the keys of a user, without a screen:
# adding a source, installing, updating, removing, and what goes wrong.
# The programs are built and started for real. Nothing leaves the
# computer. The modules below it are tested in pkg.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

SW_W="$TMPDIR_TEST/software"
mkdir -p "$SW_W/home/.local/bin" "$SW_W/work"

section "Installing programs in a window (tools/apps/software)"

assert_eq "omg --check finds nothing wrong" "" \
    "$("$OMG_NATIVE" --check tools/apps/software/software.omg 2>&1)"
if [ "$(omg_default_target)" = c ]; then
    # Every program that is installed here goes through a C compiler, too.
    echo "  (the rest skipped: --build goes through C here)"
    return 0 2>/dev/null || exit 0
fi
if "$OMG_NATIVE" --build tests/software/software_test.omg "$SW_W/software_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, nobody's own scale or theme, and a
# home of its own. A directory that comes later in PATH is for a program
# that is in the way.
sw_path="$SW_W/home/.local/bin:$SW_W/work/path:$PATH"
[ -n "$OMG_WINDOWS" ] && sw_path="$PATH"
sw_out=$(env -u OMG_SCALE -u OMG_THEME -u XDG_CONFIG_HOME -u XDG_CACHE_HOME -u XDG_DATA_HOME -u XDG_DATA_DIRS \
    HOME="$SW_W/home" LOCALAPPDATA="$SW_W/home/.local" APPDATA="$SW_W/home/.config" OMG="$OMG_NATIVE" \
    PATH="$sw_path" OMG_FONTS=tools/draw/fonts "$SW_W/software_test" "$SW_W/work" 2>&1 | tr -d '\r')
sw_summary=$(printf '%s\n' "$sw_out" | sed -n 's/^PASS \[software\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$sw_summary" ]; then
    pass "sources, installing, updates, removing, and what goes wrong: $sw_summary checks"
else
    fail "sources, installing, updates, removing, and what goes wrong" \
        "$(printf '%s\n' "$sw_out" | tail -n 25)"
fi
