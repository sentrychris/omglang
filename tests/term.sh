#!/bin/bash
# The terminal, tools/apps/term.
#
# tests/term/term_test.omg does the testing, without a window: it
# compares what the terminal understands with what tmux showed, uses its
# window with the keys and the mouse of a user, draws pictures, and runs
# real programs in it where there are terminals to be had
# (tests/term/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

TERM_W="$TMPDIR_TEST/term"
mkdir -p "$TERM_W"

section "Terminal (tools/apps/term)"

# Only the fonts that come with OMG, and nobody's own scale or theme.
term() { env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

if build_for_test tests/term/term_test.omg "$TERM_W/term_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
term_omg="$OMG_NATIVE"
term_what="what it understands and sends, its window, real programs and a random user"
if [ "$(omg_default_target)" = windows-x64 ]; then
    term_omg=""
    term_what="what it understands and sends, its window and a random user"
    echo "  (real programs skipped: Windows has no pseudo-terminals for OMG programs)"
fi
term_out=$(term "$TERM_W/term_test" "$TERM_W" ${term_omg:+"$term_omg"} $QUICK)
term_summary=$(printf '%s\n' "$term_out" | sed -n 's/^PASS \[term\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$term_summary" ]; then
    pass "$term_what: $term_summary checks"
else
    fail "$term_what" "$(printf '%s\n' "$term_out" | grep -v '^picture ' | tail -n 25)"
fi
assert_eq "all looks, two backgrounds, two scales: the pictures are right" \
    "$(tr -d '\r' < tests/term/pictures.txt)" \
    "$(printf '%s\n' "$term_out" | sed -n 's/^picture //p')"

# The program itself, in a window: what runs in it is told that it has a
# terminal, and the window goes when the user has seen the end.
term_window() {
    [ "$(omg_default_target)" = linux-x64 ] || return
    "$OMG_NATIVE" --build tools/apps/term/term.omg "$TERM_W/omg-term" >/dev/null 2>&1
    OMG_FONTS=tools/draw/fonts SHELL="$TERM_W/shell" "$TERM_W/omg-term" > "$TERM_W/window.txt" 2>&1 &
    local pid=$! n
    for n in $(seq 100); do
        kill -0 $pid 2>/dev/null || break
        sleep 0.1
    done
    assert_eq "the program opens a window with a shell in it, and closes it when that ends" \
        "24 80 xterm-256color, ended" \
        "$(cat "$TERM_W/shell.txt" 2>/dev/null)$(kill -0 $pid 2>/dev/null || printf ', ended')$(cat "$TERM_W/window.txt")"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
# a shell that says where it is and leaves after a while
printf '#!/bin/sh\nprintf "%%s %%s" "$(stty size)" "$TERM" > "%s/shell.txt"\nsleep 1.2\n' "$TERM_W" > "$TERM_W/shell"
chmod +x "$TERM_W/shell"
with_display term_window
