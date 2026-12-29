#!/bin/bash
# The drawing library in tools/draw: fonts, shapes, pictures.
#
# tests/draw/draw_test.omg does the testing. It compares kerning and
# letters with what HarfBuzz and FreeType make of the same fonts
# (tests/draw/README.md), and draws one picture whose pixels must be the
# same on every system and every back end.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DR_W="$TMPDIR_TEST/draw"
mkdir -p "$DR_W"

section "Drawing library (tools/draw)"

# Only the fonts that come with OMG, whatever this machine has.
dr() { OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

# The picture on the VM takes some seconds: beside the build.
dr "$OMG_NATIVE" --vm tests/draw/draw_test.omg "$DR_W" --picture > "$DR_W/vm.txt" &
dr_vm=$!
for each in webp jpeg png gif; do
    dr "$OMG_NATIVE" --vm tests/draw/draw_test.omg "$DR_W" --pictures tests/draw/$each/list.txt
done > "$DR_W/pictures-vm.txt" &
dr_pictures_vm=$!
dr "$OMG_NATIVE" --vm tests/draw/draw_test.omg "$DR_W" --written tests/draw/jpeg/writing.txt > "$DR_W/written-vm.txt" &
dr_written_vm=$!
dr "$OMG_NATIVE" --vm tests/draw/draw_test.omg "$DR_W" --woff > "$DR_W/woff-vm.txt" &
dr_woff_vm=$!
dr "$OMG_NATIVE" --vm tests/draw/draw_test.omg "$DR_W" --cff tests/draw/cff/ > "$DR_W/cff-vm.txt" &
dr_cff_vm=$!
dr "$OMG_NATIVE" --vm tests/draw/draw_test.omg "$DR_W" --slide tests/draw/slide/ > "$DR_W/slide-vm.txt" &
dr_slide_vm=$!
dr "$OMG_NATIVE" --vm tests/draw/board_test.omg --picture > "$DR_W/board-vm.txt" &
dr_board_vm=$!
"$OMG_NATIVE" --build tests/draw/draw_test.omg "$DR_W/draw_test" >/dev/null 2>&1
if is_executable "$DR_W/draw_test"; then
    pass "the tests build"
else
    fail "the tests build"
fi

DR_PICTURE="picture 13d2371c"
dr_out=$(dr "$DR_W/draw_test" "$DR_W")
dr_summary=$(printf '%s\n' "$dr_out" | sed -n 's/^PASS \[draw\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$dr_summary" ]; then
    pass "fonts, shapes, symbols and pictures: $dr_summary checks"
else
    fail "fonts, shapes, symbols and pictures" "$(printf '%s\n' "$dr_out" | tail -n 11)"
fi
# SVG: sixty drawings beside Chromium's, damaged ones, and ones that ask
# for too much.
"$OMG_NATIVE" --build tests/draw/svg_test.omg "$DR_W/svg_test" >/dev/null 2>&1
dr_out2=$(dr "$DR_W/svg_test")
dr_summary=$(printf '%s\n' "$dr_out2" | sed -n 's/^PASS \[svg\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$dr_summary" ]; then
    pass "SVG drawings: $dr_summary checks"
else
    fail "SVG drawings" "$(printf '%s\n' "$dr_out2" | tail -n 11)"
fi
# Boards: what the <canvas> of a web page is drawn with.
"$OMG_NATIVE" --build tests/draw/board_test.omg "$DR_W/board_test" >/dev/null 2>&1
dr_out3=$(dr "$DR_W/board_test")
dr_summary=$(printf '%s\n' "$dr_out3" | sed -n 's/^PASS \[board\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$dr_summary" ]; then
    pass "boards, sheets, clips, dashes: $dr_summary checks"
else
    fail "boards, sheets, clips, dashes" "$(printf '%s\n' "$dr_out3" | tail -n 11)"
fi
DR_BOARD="300361018"
wait $dr_board_vm
assert_eq "a board has the same pixels as machine code and on the VM" "$DR_BOARD $DR_BOARD" \
    "$(dr "$DR_W/board_test" --picture) $(cat "$DR_W/board-vm.txt")"
if command -v gunzip >/dev/null 2>&1; then
    assert_eq "gunzip reads what tools/lib/deflate.omg packs" "same" \
        "$(gunzip -c "$DR_W/packed.gz" 2>&1 | cmp - tools/draw/image.omg && echo same)"
fi
assert_eq "a picture has the same pixels everywhere" "$DR_PICTURE" "$(printf '%s\n' "$dr_out" | head -n 1)"
wait $dr_vm
assert_eq "... and on the VM" "$DR_PICTURE" "$(cat "$DR_W/vm.txt")"
DR_PICTURES="[21, []] [22, []] [17, []] [15, []]"
wait $dr_pictures_vm
assert_eq "WebP, JPEG, PNG and GIF pictures are the same on the VM" "$DR_PICTURES" \
    "$(tr '\n' ' ' < "$DR_W/pictures-vm.txt" | sed 's/ $//')"
wait $dr_written_vm
assert_eq "JPEG files are written the same on the VM" "[40, []]" "$(cat "$DR_W/written-vm.txt")"
wait $dr_woff_vm
assert_eq "web fonts are the same on the VM" "[8, []]" "$(cat "$DR_W/woff-vm.txt")"
wait $dr_cff_vm
assert_eq "outlines in the CFF format are the same on the VM" "[60, []]" "$(cat "$DR_W/cff-vm.txt")"
wait $dr_slide_vm
assert_eq "fonts with a sliding weight are the same on the VM" "[445, []]" "$(cat "$DR_W/slide-vm.txt")"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js tests/draw/draw_test.omg "$DR_W/draw_test.js" >/dev/null 2>&1
    assert_eq "... and as JavaScript" "$DR_PICTURE" "$(dr node "$DR_W/draw_test.js" "$DR_W" --picture)"
    assert_eq "WebP, JPEG, PNG and GIF pictures are the same as JavaScript" "$DR_PICTURES" \
        "$(for each in webp jpeg png gif; do
            dr node "$DR_W/draw_test.js" "$DR_W" --pictures tests/draw/$each/list.txt
        done | tr '\n' ' ' | sed 's/ $//')"
    assert_eq "JPEG files are written the same as JavaScript" "[40, []]" \
        "$(dr node "$DR_W/draw_test.js" "$DR_W" --written tests/draw/jpeg/writing.txt)"
    assert_eq "web fonts are the same as JavaScript" "[8, []]" \
        "$(dr node "$DR_W/draw_test.js" "$DR_W" --woff)"
    assert_eq "outlines in the CFF format are the same as JavaScript" "[60, []]" \
        "$(dr node "$DR_W/draw_test.js" "$DR_W" --cff tests/draw/cff/)"
    assert_eq "fonts with a sliding weight are the same as JavaScript" "[445, []]" \
        "$(dr node "$DR_W/draw_test.js" "$DR_W" --slide tests/draw/slide/)"
    "$OMG_NATIVE" --emit-js tests/draw/board_test.omg "$DR_W/board_test.js" >/dev/null 2>&1
    assert_eq "a board has the same pixels as JavaScript" "$DR_BOARD" "$(dr node "$DR_W/board_test.js" --picture)"
fi
# The same without being told where the fonts are.
assert_eq "a program started in the repository finds the fonts" "$DR_PICTURE" \
    "$(env -u OMG_FONTS "$DR_W/draw_test" "$DR_W" --picture 2>&1 | tr -d '\r')"
