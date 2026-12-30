#!/bin/bash
# The toolkit for programs with a window, tools/ui.
#
# tests/ui/ui_test.omg does the testing, without a window: it hands the
# toolkit the keys and the mouse, looks at what the widgets say they
# are, and draws the pages of the gallery at two scales and in both
# themes. tests/ui/pictures.txt holds what those pictures must be, on
# every system and every back end (tests/ui/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

UI_W="$TMPDIR_TEST/ui"
mkdir -p "$UI_W"

section "Toolkit for windows (tools/ui)"

# Only the fonts that come with OMG, and nobody's own scale or theme.
ui() { env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

UI_SMALL="picture $(grep '^small ' tests/ui/pictures.txt)"

# The small picture on the VM takes some seconds: beside the rest.
ui "$OMG_NATIVE" tests/ui/ui_test.omg "$UI_W" --pictures small > "$UI_W/vm.txt" &
ui_vm=$!

if build_for_test tests/ui/ui_test.omg "$UI_W/ui_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi

ui_out=$(ui "$UI_W/ui_test" "$UI_W" $QUICK)
ui_summary=$(printf '%s\n' "$ui_out" | sed -n 's/^PASS \[ui\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$ui_summary" ]; then
    pass "widgets, layout, text, menus, dialogs and a random user: $ui_summary checks"
else
    fail "widgets, layout, text, menus, dialogs and a random user" \
        "$(printf '%s\n' "$ui_out" | grep -v '^picture ' | tail -n 15)"
fi
assert_eq "the pages of the gallery look as they should" \
    "$(tr -d '\r' < tests/ui/pictures.txt)" \
    "$(printf '%s\n' "$ui_out" | sed -n 's/^picture //p')"

assert_eq "std/ui: a picture of a window, what is no picture, and a theme that is not there" "[200, 100]
ValueError
FileError.NotFound
ValueError" "$(ui "$OMG_NATIVE" tests/ui/std_ui.omg "$UI_W")"

assert_eq "the scale of the screen, one that comes later, and one that the program wants" "150 for 100, a window of [[300, 150]]
200 for 100, a window of [[300, 150], [400, 200]]
300 for 100" "$(OMG_SCREEN_SCALE=1.5 ui "$OMG_NATIVE" tests/ui/screen_test.omg)"
assert_eq "one that the user wants goes before both" "250 for 100, a window of [[500, 250]]
250 for 100, a window of [[500, 250]]
300 for 100" "$(ui env OMG_SCREEN_SCALE=1.5 OMG_SCALE=2.5 "$OMG_NATIVE" tests/ui/screen_test.omg)"

if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js tests/ui/ui_test.omg "$UI_W/ui_test.js" >/dev/null 2>&1
    assert_eq "a small window has the same pixels as JavaScript" "$UI_SMALL" \
        "$(ui node "$UI_W/ui_test.js" "$UI_W" --pictures small)"
fi
wait $ui_vm
assert_eq "a small window has the same pixels on the VM" "$UI_SMALL" "$(cat "$UI_W/vm.txt")"

# Real windows, where there is a display.
ui_windows() {
    "$OMG_NATIVE" --build tests/ui/windows.omg "$UI_W/windows" >/dev/null 2>&1
    assert_eq "several windows: one joins, all follow the theme, the last one ends it" \
        "One: open, 300 x 100, drawn, right
Two: open, 200 x 100, drawn, right
Three: open, 160 x 100, drawn, right
One: closed, 300 x 100, drawn, right
Two: open, 200 x 100, drawn, right
Three: open, 160 x 100, drawn, right
all closed" "$(ui "$UI_W/windows")"
}
with_display ui_windows

# The programs in the guide, put together: the window, the widget of
# one's own, and the test, with nothing to open a screen for.
ui_block() { tr -d '\r' < tools/ui/README.md | awk -v n="$1" '/^```omg$/ { on = ++k == n; next } /^```/ { on = 0 } on'; }
{
    ui_block 1 | grep -v '^win.run()'
    echo 'import "tools/draw/canvas.omg" as canvas'
    ui_block 2
    echo 'alloc level := Level("Battery", 0.25)'
    echo 'win.root().add(level)'
    echo 'level.set_at(0.5)'
    ui_block 3 | sed "s|window.png|$UI_W/window.png|"
} | sed "s|\"tools/|\"$REPO_ROOT/tools/|" > "$UI_W/guide.omg"
build_for_test "$UI_W/guide.omg" "$UI_W/guide" > "$UI_W/guide.txt" 2>&1
assert_eq "the programs in the guide do what it says" 'window "Greeter"
  text "Name"
  textbox "Name" = Ada
  button "Greet"
  meter "Battery" = 50%
  dialog "Hello" [modal]
    text "Hello"
    text "Hello, Ada!"
    button "OK" [focused]' "$(ui "$UI_W/guide")"

if build_for_test tools/ui/gallery/gallery.omg "$UI_W/gallery" >/dev/null 2>&1; then
    pass "the gallery builds"
else
    fail "the gallery builds"
fi
