#!/bin/bash
# The settings window, tools/apps/settings.
#
# tests/settings/settings_test.omg uses it with the mouse and the keys of
# a user, without a window, and reads the file that comes out.
# tests/settings/computer_test.omg does the same with the pages about the
# clock, the name of the computer, the firewall and SSH. That the
# desktop does what the file says is checked in desktop-shell.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

ST_W="$TMPDIR_TEST/settings"
mkdir -p "$ST_W/files"

section "Settings (tools/apps/settings)"

assert_eq "omg --check finds nothing wrong" "" \
    "$("$OMG_NATIVE" --check tools/apps/settings/settings.omg 2>&1)"
if build_for_test tests/settings/settings_test.omg "$ST_W/settings_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own scale or theme.
st_out=$(env -u OMG_SCALE -u OMG_THEME -u TZ XDG_DATA_HOME="$ST_W/files/data" OMG_FONTS=tools/draw/fonts "$ST_W/settings_test" "$ST_W/files" 2>&1 | tr -d '\r')
st_summary=$(printf '%s\n' "$st_out" | sed -n 's/^PASS \[settings\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$st_summary" ]; then
    pass "every page, the file, time zones, facts about the computer: $st_summary checks"
else
    fail "every page, the file, time zones, facts about the computer" \
        "$(printf '%s\n' "$st_out" | tail -n 25)"
fi

# What the pages about the computer have done as root, in a directory that stands for it.
if build_for_test tests/settings/computer_test.omg "$ST_W/computer_test" >/dev/null 2>&1; then
    pass "the tests of the pages about the computer build"
else
    fail "the tests of the pages about the computer build"
fi
mkdir -p "$ST_W/computer"
st_out=$(env -u OMG_SCALE -u OMG_THEME -u TZ OMG_FONTS=tools/draw/fonts "$ST_W/computer_test" "$ST_W/computer" 2>&1 | tr -d '\r')
st_summary=$(printf '%s\n' "$st_out" | sed -n 's/^PASS \[settings of the computer\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$st_summary" ]; then
    pass "the clock, the name, the firewall, logging in from others: $st_summary checks"
else
    fail "the clock, the name, the firewall, logging in from others" \
        "$(printf '%s\n' "$st_out" | tail -n 25)"
fi

# The part that is root, as a program. Nothing that it could do is asked of it here: it would
# do it to this computer.
if build_for_test tools/apps/settings/root.omg "$ST_W/omg-settings" >/dev/null 2>&1; then
    assert_eq "omg-settings says what is no request" '{"fault":"what does '"'nothing'"' mean?","nr":3}' \
        "$(printf '%s\n' '{"do": "nothing", "nr": 3}' | "$ST_W/omg-settings" --talk 2>&1 | tr -d '\r')"
    assert_contains "and that it is for a window" "usage: omg-settings --talk" "$("$ST_W/omg-settings" 2>&1)"
else
    fail "omg-settings builds"
fi
