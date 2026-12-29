#!/bin/bash
# Documents that are a zip file full of XML, those of Word, Excel and LibreOffice:
# tools/lib/xml.omg and tools/lib/parts.omg.
#
# tests/parts/parts_test.omg does the testing: names, choices, character sets, packages
# written and read again, macros, passwords, and files with bytes that are wrong. Where there
# is Python, made-up XML goes through Expat too, which has to say the same.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Documents full of XML (tools/lib/xml.omg, tools/lib/parts.omg)"

if build_for_test tests/parts/parts_test.omg "$TMPDIR_TEST/parts_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
pa_out=$("$TMPDIR_TEST/parts_test" "$TMPDIR_TEST/parts" $QUICK 2>&1 | tr -d '\r')
pa_summary=$(printf '%s\n' "$pa_out" | sed -n 's/^PASS \[parts\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$pa_summary" ]; then
    pass "reading, writing, and damaged files: $pa_summary checks"
else
    fail "reading, writing, and damaged files" "$(printf '%s\n' "$pa_out" | tail -n 25)"
fi

if [ -z "$OMG_WINDOWS" ] && python3 -c 'import xml.parsers.expat' >/dev/null 2>&1; then
    pa_out=$(python3 tests/parts/compare.py "$TMPDIR_TEST/parts_test" 1 200 2>&1)
    if [ $? -eq 0 ]; then pass "made-up XML is read as Expat reads it: $pa_out"; else fail "made-up XML is read as Expat reads it" "$pa_out"; fi
fi
