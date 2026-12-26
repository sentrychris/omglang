#!/bin/bash
# Texts in Braille, tools/braille.
#
# Programs in tests/braille do the testing, whose README.md says where the
# cells come from that are expected:
#
#   braille_test   texts of 19 languages and their cells, and what must hold
#                  for every text
#   typing_test    from cells back to texts, also while they are written
#   parts_test     a row of a display and the pieces of it, what its keys mean,
#                  and devices that say nonsense
#   display_test   displays that do not exist, on Linux: each kind is found,
#                  shows its cells, has its keys pressed and is pulled out
#
# What the desktop does with a display is in the suite `reader`.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

BR_W="$TMPDIR_TEST/braille"
mkdir -p "$BR_W"

section "Braille (tools/braille)"

for name in braille typing parts; do
    build_for_test "tests/braille/${name}_test.omg" "$BR_W/${name}_test" > "$BR_W/$name.build" 2>&1 &
done
wait
# br_check <name> <what it is about>
br_check() {
    local summary
    if [ ! -e "$BR_W/$1_test" ] && [ ! -e "$BR_W/$1_test.exe" ]; then
        fail "$2" "$(tail -n 25 "$BR_W/$1.build")"
        return
    fi
    summary=$(sed -n "s/^PASS \\[$1\\]: \\([0-9]*\\/[0-9]*\\) checks passed\$/\\1/p" "$BR_W/$1.out")
    if [ -n "$summary" ]; then
        pass "$2: $summary checks"
    else
        fail "$2" "$(tail -n 25 "$BR_W/$1.out" | cut -c1-600)"
    fi
}
for name in braille typing parts; do
    "$BR_W/${name}_test" $QUICK 2>&1 | tr -d '\r' > "$BR_W/$name.out" &
done
wait
br_check braille "texts of 19 languages, letters, and texts made of anything"
br_check typing "from cells back to texts, and cells of anything"
br_check parts "rows and pieces of them, keys, devices that say nonsense"

if [ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ]; then
    for name in display_test stand_in; do
        build_for_test "tests/braille/$name.omg" "$BR_W/$name" > "$BR_W/$name.build" 2>&1 || cat "$BR_W/$name.build"
    done
    # br_displays <number> <kind>...: things.omg says what the kinds are
    br_displays() {
        mkdir -p "$BR_W/usb$1"
        timeout 60 "$BR_W/display_test" "$BR_W/usb$1" "$BR_W/stand_in" "${@:2}" > "$BR_W/displays$1" 2>&1
    }
    br_displays 1 hid baum hid:cells=20:numbered hid:split hid:driver hid:described &
    br_displays 2 hid:control:rows=2:cells=32 hid:rows=3:cells=14:numbered hid:mouse hid:garbled &
    br_displays 3 hid:six hid:chatty hid:slow hid:mute hid:mouse:described &
    br_displays 4 baum:mute baum:cells=80 baum:cells=24 &
    wait
    [ -z "${BRAILLE_KEEP:-}" ] || cat "$BR_W"/displays[1-4] > tests/braille/displays.expected
    assert_eq "displays that do not exist: found, written to, their keys, pulled out" "$(cat tests/braille/displays.expected)" "$(cat "$BR_W"/displays[1-4])"
fi
