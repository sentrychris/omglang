#!/bin/bash
# The document viewer, tools/apps/documents.
#
# tests/documents/documents_test.omg does the testing, without a window, with
# the keys and the mouse of a user (tests/documents/README.md). How pages are
# drawn and their text is read is tested by tests/pdf.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DO_W="$TMPDIR_TEST/documents"
mkdir -p "$DO_W/files"

section "Document viewer (tools/apps/documents)"

if build_for_test tests/documents/documents_test.omg "$DO_W/documents_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own scale or theme.
do_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts OMG_LANGUAGES=tools/lang/data OMG_LANGUAGE=en "$DO_W/documents_test" "$DO_W/files" $QUICK 2>&1 | tr -d '\r')
do_summary=$(printf '%s\n' "$do_out" | sed -n 's/^PASS \[documents\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$do_summary" ]; then
    pass "places, ways, text, locks, files that change, a random user, and from right to left: $do_summary checks"
else
    fail "places, ways, text, locks, files that change, a random user, and from right to left" "$(printf '%s\n' "$do_out" | grep -A 3 '^FAIL' | cut -c1-600 | head -n 40; printf '%s\n' "$do_out" | tail -n 25)"
fi

# The program itself: does it open its window with a document, and stay?
do_window() {
    local pid out
    "$OMG_NATIVE" --build tools/apps/documents/documents.omg "$DO_W/omg-documents" >/dev/null 2>&1
    OMG_DOCUMENTS_STATE="$DO_W/state.json" OMG_FONTS=tools/draw/fonts "$DO_W/omg-documents" --page 2 tests/pdf/files/paper.pdf > "$DO_W/out.txt" 2>&1 &
    pid=$!
    sleep 2.5
    out=$(kill -0 $pid 2>/dev/null && echo running; cat "$DO_W/out.txt")
    assert_eq "omg-documents opens a window and goes on" "running" "$out"
    stop_program $pid
}
with_display do_window
assert_eq "it says what is wrong with its options" "omg-documents: pages are counted from 1" \
    "$("$OMG_NATIVE" tools/apps/documents/documents.omg --page=-3 2>&1 | tr -d '\r')"
