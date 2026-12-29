#!/bin/bash
# The word processor, tools/apps/writer.
#
# Five programs in tests/writer do the testing, and none of them needs a window or another program:
# model_test (changing a document), desk_test (a user at the text), review_test (suggestions and comments),
# files_test (.docx and .odt, pages beside those of LibreOffice, damaged files) and window_test (keys, mouse,
# menus, dialogs). tests/writer/README.md says more, also how to compare any documents with LibreOffice.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

WR_W="$TMPDIR_TEST/writer"
mkdir -p "$WR_W/files"

section "Word processor (tools/apps/writer)"

# wr_test <program> <what it is about>
wr_test() {
    local out summary
    if ! build_for_test "tests/writer/$1.omg" "$WR_W/$1" >/dev/null 2>&1; then
        fail "$1 builds"
        return
    fi
    mkdir -p "$WR_W/$1.files"
    # Only the fonts that come with OMG, and nobody's own scale or theme.
    out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts OMG_LANGUAGES=tools/lang/data OMG_LANGUAGE=en "$WR_W/$1" "$WR_W/$1.files" $QUICK 2>&1 | tr -d '\r')
    summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[[a-z: ]*\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ -n "$summary" ]; then
        pass "$2: $summary checks"
    else
        fail "$2" "$(printf '%s\n' "$out" | tail -n 25)"
    fi
}
wr_test model_test "changing a document, tables, numbers of lists, undo, and random changes"
wr_test desk_test "keys and mouse in the text, the clipboard, a random user"
wr_test review_test "suggestions and comments, in files and back, and users who suggest anything"
wr_test files_test "files, pages beside LibreOffice's, what is lost, damaged files"
wr_test window_test "menus, dialogs, saving, what a crash leaves, a random user, and from right to left"

# Without a window: from one format to another, and to PDF.
if build_for_test tools/apps/writer/convert.omg "$WR_W/convert" >/dev/null 2>&1; then
    wr_convert() { OMG_FONTS=tools/draw/fonts "$WR_W/convert" "$@" 2>&1 | tr -d '\r'; }
    assert_eq "convert tells what a document loses" "lost {charts: 1}" "$(wr_convert tests/writer/files/lost.docx "$WR_W/lost.odt" | sed 's/{.*\(charts: 1\).*}/{\1}/')"
    wr_convert tests/writer/files/letter.odt "$WR_W/letter.pdf" >/dev/null
    assert_eq "convert makes a PDF" "%PDF-" "$(head -c 5 "$WR_W/letter.pdf")"
else
    fail "convert builds"
fi

# The program itself: does it open its window with a document, and stay?
wr_window() {
    local pid out
    "$OMG_NATIVE" --build tools/apps/writer/writer.omg "$WR_W/omg-writer" >/dev/null 2>&1
    XDG_STATE_HOME="$WR_W/state" OMG_FONTS=tools/draw/fonts "$WR_W/omg-writer" tests/writer/files/letter.docx > "$WR_W/out.txt" 2>&1 &
    pid=$!
    sleep 2.5
    out=$(kill -0 $pid 2>/dev/null && echo running; cat "$WR_W/out.txt")
    assert_eq "omg-writer opens a window and goes on" "running" "$out"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
with_display wr_window
assert_eq "it says what is wrong with its options" "omg-writer: unknown option '--nothing'" \
    "$("$OMG_NATIVE" tools/apps/writer/writer.omg --nothing 2>&1 | tr -d '\r')"
