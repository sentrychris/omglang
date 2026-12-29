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
mkdir -p "$LSP_W"

section "Language server (tools/lsp)"

lsp_build() {
    if build_for_test "$1" "$LSP_W/$(basename "$1" .omg)" >/dev/null 2>&1; then pass "$1 builds"; else fail "$1 builds"; fi
}
# lsp_part <part>: `asked`, `keys` and `random` are editors that talk to it, `words` is what
# it says about the language, with every example run, and a number is one part of all files
# of the repository.
lsp_part() {
    local what dir="$LSP_W/files-$1" out summary words=(files "$1" "$LSP_PARTS")
    mkdir -p "$dir"
    case "$1" in
        asked) what="what an editor asks, the protocol, problems" words=("$LSP_W/lsp" "$dir" --only asked $QUICK) ;;
        keys) what="the memory after thousands of keys" words=("$LSP_W/lsp" "$dir" --only keys $QUICK) ;;
        random) what="broken programs, random typing and nonsense" words=("$LSP_W/lsp" "$dir" --only random $QUICK) ;;
        words) what="every builtin, keyword and operator is explained, and the examples run" words=(words "$OMG_NATIVE" "$dir") ;;
        *) what="no false alarms in the programs of the repository, part $(($1 + 1)) of $LSP_PARTS" ;;
    esac
    out=$("$LSP_W/lsp_test" "${words[@]}" 2>&1 | tr -d '\r')
    summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[lsp\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ -n "$summary" ]; then pass "$what: $summary checks"; else fail "$what" "$(printf '%s\n' "$out" | tail -n 25 | cut -c1-2000)"; fi
}
side_by_side lsp_build tools/lsp/lsp.omg tests/lsp/lsp_test.omg
LSP_PARTS=12
LSP_ALL=(random keys asked words 0 1 2 3 4 5 6 7 8 9 10 11)
[ -n "$QUICK" ] && LSP_ALL=(random keys asked words 0)
side_by_side lsp_part "${LSP_ALL[@]}"

# The command itself, as somebody uses it who has not read about it.
assert_eq "--version says which one it is" "omg-lsp 1.0" "$("$LSP_W/lsp" --version 2>&1 | tr -d '\r')"
assert_eq "--help says what it is for" "usage: omg-lsp [--stdio]" "$("$LSP_W/lsp" --help 2>&1 | tr -d '\r' | head -n 1)"
lsp_wrong=$("$LSP_W/lsp" --port 80 2>&1 </dev/null)
assert_eq "an option that there is not" "2 omg-lsp: there is no option --port; omg-lsp --help" "$? $(printf '%s' "$lsp_wrong" | tr -d '\r')"
"$LSP_W/lsp" --stdio </dev/null >"$LSP_W/silent.txt" 2>&1
assert_eq "it ends when nobody talks to it" "1 " "$? $(cat "$LSP_W/silent.txt")"
