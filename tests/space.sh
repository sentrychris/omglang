#!/bin/bash
# The program that shows what takes room on a disk, tools/apps/space.
#
# tests/space/space_test.omg does the testing, without a window: it makes
# folders of its own, compares what is counted with the simplest count
# there is, and uses the program with the keys and the mouse of a user, who
# throws things away and empties the bin. At the end somebody presses
# anything while files come and go. For a longer hunt:
#
#   OMG_FONTS=tools/draw/fonts ./space_test FOLDER --random SEED STEPS

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

SP_W="$TMPDIR_TEST/space"
mkdir -p "$SP_W/files" "$SP_W/home"

section "What takes room on the disk (tools/apps/space)"

# Only the fonts that come with OMG, and nobody's own scale, theme or bin.
sp() { env -u OMG_SCALE -u OMG_THEME -u OMG_TRASH -u XDG_DATA_HOME HOME="$SP_W/home" OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

if build_for_test tests/space/space_test.omg "$SP_W/space_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
out=$(sp "$SP_W/space_test" "$SP_W/files")
summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[space\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$summary" ]; then
    pass "counting, throwing away, and a random user: $summary checks"
else
    fail "counting, throwing away, and a random user" "$(printf '%s\n' "$out" | tail -n 25)"
fi

# Does it say the same as du? That of Linux; others count in another way.
if [ "$(uname -s)" = Linux ]; then
    for folder in src tools; do
        assert_eq "$folder is as large as du says" "$(du -sxB1 "$folder" | cut -f1)" "$(sp "$SP_W/space_test" --count "$folder")"
    done
fi

# The program itself: does it open its window, and stay?
sp_window() {
    local pid out
    "$OMG_NATIVE" --build tools/apps/space/space.omg "$SP_W/omg-space" >/dev/null 2>&1
    HOME="$SP_W/home" OMG_FONTS=tools/draw/fonts "$SP_W/omg-space" "$SP_W/files" > "$SP_W/out.txt" 2>&1 &
    pid=$!
    sleep 2.5
    out=$(kill -0 $pid 2>/dev/null && echo running; cat "$SP_W/out.txt")
    assert_eq "omg-space opens a window and goes on" "running" "$out"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
with_display sp_window
