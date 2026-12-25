#!/bin/bash
# The picture viewer, tools/apps/pictures.
#
# tests/pictures/pictures_test.omg does the testing, without a window: it
# makes pictures, and uses the program with the keys and the mouse of a
# user (tests/pictures/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

PI_W="$TMPDIR_TEST/pictures"
mkdir -p "$PI_W/files" "$PI_W/album"

section "Picture viewer (tools/apps/pictures)"

# Only the fonts that come with OMG, and nobody's own scale or theme.
pi() { env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

if build_for_test tests/pictures/pictures_test.omg "$PI_W/pictures_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
pi_out=$(pi "$PI_W/pictures_test" "$PI_W/files" $QUICK)
pi_summary=$(printf '%s\n' "$pi_out" | sed -n 's/^PASS \[pictures\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$pi_summary" ]; then
    pass "scaling, reading, the window and a random user: $pi_summary checks"
else
    fail "scaling, reading, the window and a random user" "$(printf '%s\n' "$pi_out" | tail -n 25)"
fi

# The program itself: does it open its window, start itself to save a
# copy, and stay?
pi_window() {
    local pid out
    "$OMG_NATIVE" --build tools/apps/pictures/pictures.omg "$PI_W/omg-pictures" >/dev/null 2>&1
    cp tests/browser/pages/*.png tests/browser/pages/*.jpg tests/draw/film.gif "$PI_W/album"
    out=$("$PI_W/omg-pictures" --save "$PI_W/album/rgb.png" "$PI_W/album/turned.png" 1 0 2>&1 | tr -d '\r')
    assert_eq "omg-pictures starts as its own helper" "saved" "$out"
    OMG_FONTS=tools/draw/fonts "$PI_W/omg-pictures" "$PI_W/album" > "$PI_W/out.txt" 2>&1 &
    pid=$!
    sleep 2.5
    out=$(kill -0 $pid 2>/dev/null && echo running; cat "$PI_W/out.txt")
    assert_eq "omg-pictures opens a window and goes on" "running" "$out"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
with_display pi_window
