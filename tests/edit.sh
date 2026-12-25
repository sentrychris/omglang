#!/bin/bash
# The text editor, tools/apps/edit.
#
# tests/edit/edit_test.omg does the testing, without a window: it uses
# the editor with the keys and the mouse of a user, and lets it run, check
# and format programs with the omg that is tested here
# (tests/edit/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

ED_W="$TMPDIR_TEST/edit"
mkdir -p "$ED_W/files" "$ED_W/state"

section "Text editor (tools/apps/edit)"

# Only the fonts that come with OMG, and nobody's own scale or theme.
ed() { env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

if build_for_test tests/edit/edit_test.omg "$ED_W/edit_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
ed_out=$(ed "$ED_W/edit_test" "$ED_W/files" "$OMG_NATIVE" $QUICK)
ed_summary=$(printf '%s\n' "$ed_out" | sed -n 's/^PASS \[edit\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$ed_summary" ]; then
    pass "files, colours, finding, drafts, programs and a random user: $ed_summary checks"
else
    fail "files, colours, finding, drafts, programs and a random user" \
        "$(printf '%s\n' "$ed_out" | tail -n 25)"
fi

# The program itself. It writes down what is open once its window is.
ed_window() {
    "$OMG_NATIVE" --build tools/apps/edit/edit.omg "$ED_W/omg-edit" >/dev/null 2>&1
    printf 'one\ntwo\n' > "$ED_W/named.txt"
    OMG_FONTS=tools/draw/fonts OMG_EDIT_STATE="$ED_W/state" "$ED_W/omg-edit" "$ED_W/named.txt:2" > "$ED_W/window.txt" 2>&1 &
    local pid=$! n
    for n in $(seq 100); do
        grep -q 'named\.txt' "$ED_W"/state/*x*.json 2>/dev/null && break
        sleep 0.1
    done
    sleep 0.5
    assert_eq "the program opens a window with its file" "running, named.txt" \
        "$(kill -0 $pid 2>/dev/null && printf 'running, '; grep -o 'named\.txt' "$ED_W"/state/*x*.json | head -n 1)$(cat "$ED_W/window.txt")"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
with_display ed_window
