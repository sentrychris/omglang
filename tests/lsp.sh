#!/bin/bash
# The language server, tools/lsp.
#
# tests/lsp/lsp_test.omg does the testing. It starts the server as an editor
# does and talks to it through pipes (tests/lsp/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

LSP_W="$TMPDIR_TEST/lsp"
mkdir -p "$LSP_W/files"

section "Language server (tools/lsp)"

if build_for_test tools/lsp/lsp.omg "$LSP_W/omg-lsp" >/dev/null 2>&1; then
    pass "the server builds"
else
    fail "the server builds"
fi
if build_for_test tests/lsp/lsp_test.omg "$LSP_W/lsp_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi

lsp_out=$("$LSP_W/lsp_test" "$LSP_W/omg-lsp" "$LSP_W/files" $QUICK 2>&1 | tr -d '\r')
lsp_summary=$(printf '%s\n' "$lsp_out" | sed -n 's/^PASS \[lsp\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$lsp_summary" ]; then
    pass "what an editor asks, the protocol, problems, random typing and nonsense: $lsp_summary checks"
else
    fail "what an editor asks, the protocol, problems, random typing and nonsense" \
        "$(printf '%s\n' "$lsp_out" | tail -n 25 | cut -c1-2000)"
fi

# The command itself, as somebody uses it who has not read about it.
assert_eq "--version says which one it is" "omg-lsp 1.0" "$("$LSP_W/omg-lsp" --version 2>&1 | tr -d '\r')"
assert_eq "--help says what it is for" "usage: omg-lsp [--stdio]" "$("$LSP_W/omg-lsp" --help 2>&1 | tr -d '\r' | head -n 1)"
lsp_wrong=$("$LSP_W/omg-lsp" --port 80 2>&1 </dev/null)
assert_eq "an option that there is not" "2 omg-lsp: there is no option --port; omg-lsp --help" "$? $(printf '%s' "$lsp_wrong" | tr -d '\r')"
"$LSP_W/omg-lsp" --stdio </dev/null >"$LSP_W/silent.txt" 2>&1
assert_eq "it ends when nobody talks to it" "1 " "$? $(cat "$LSP_W/silent.txt")"
