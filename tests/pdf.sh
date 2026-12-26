#!/bin/bash
# The library for PDF documents, tools/pdf.
#
# tests/pdf/pdf_test.omg does the testing, with the documents and pictures in
# tests/pdf (tests/pdf/README.md says where they come from). The commands
# pdftotext, pdfinfo and pdftoppm are tested with the others: tests/unix/pdf.sh.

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
