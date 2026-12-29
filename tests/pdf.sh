#!/bin/bash
# The library for PDF documents, tools/pdf.
#
# tests/pdf/pdf_test.omg does the testing, with the documents and pictures in
# tests/pdf (tests/pdf/README.md says where they come from). The commands
# pdftotext, pdfinfo and pdftoppm are tested with the others: tests/unix/pdf.sh.
# tests/pdf/bind_test.omg tests changing the pages, and
# tests/pdf/sign_test.omg tests signatures, and the files with keys they are made with.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

PD_W="$TMPDIR_TEST/pdf"
mkdir -p "$PD_W"

section "PDF documents (tools/pdf)"

if build_for_test tests/pdf/pdf_test.omg "$PD_W/pdf_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG.
pd_out=$(OMG_FONTS=tools/draw/fonts "$PD_W/pdf_test" $QUICK 2>&1 | tr -d '\r')
pd_summary=$(printf '%s\n' "$pd_out" | sed -n 's/^PASS \[pdf\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$pd_summary" ]; then
    pass "pages beside Poppler's, pictures, text, links, locks, broken and damaged documents: $pd_summary checks"
else
    fail "pages, text, links, locks, broken and damaged documents" "$(printf '%s\n' "$pd_out" | tail -n 25)"
fi

if build_for_test tests/pdf/bind_test.omg "$PD_W/bind_test" >/dev/null 2>&1; then
    pass "the tests of changing pages build"
else
    fail "the tests of changing pages build"
fi
pb_out=$(OMG_FONTS=tools/draw/fonts "$PD_W/bind_test" $QUICK 2>&1 | tr -d '\r')
pb_summary=$(printf '%s\n' "$pb_out" | sed -n 's/^PASS \[pdf\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$pb_summary" ]; then
    pass "pages turned, moved, left out and joined, with all that belongs to them: $pb_summary checks"
else
    fail "pages turned, moved, left out and joined" "$(printf '%s\n' "$pb_out" | tail -n 25)"
fi

if build_for_test tests/pdf/sign_test.omg "$PD_W/sign_test" >/dev/null 2>&1; then
    pass "the tests of signatures build"
else
    fail "the tests of signatures build"
fi
ps_out=$(TMPDIR_TEST="$PD_W" OMG_FONTS=tools/draw/fonts "$PD_W/sign_test" $QUICK 2>&1 | tr -d '\r')
ps_summary=$(printf '%s\n' "$ps_out" | sed -n 's/^PASS \[pdf\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$ps_summary" ]; then
    pass "files with keys, signatures of others and of our own, what was changed after them: $ps_summary checks"
else
    fail "files with keys, signatures, what was changed after them" "$(printf '%s\n' "$ps_out" | tail -n 25)"
fi
