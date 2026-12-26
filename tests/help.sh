#!/bin/bash
# The help: its pages, `man`, and the window that shows them (tools/help,
# tools/unix/man.omg, tools/apps/help).
#
# tests/help/help_test.omg does the testing, without a window, on pages of its
# own and then on the real ones. tests/help/check.omg compares what the pages
# say with the programs they are about (tests/help/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

HP_W="$TMPDIR_TEST/help"
mkdir -p "$HP_W/files"

section "Help (tools/help, tools/apps/help)"

# Only the fonts that come with OMG, and nobody's own scale, theme or language.
hp() { env -u OMG_SCALE -u OMG_THEME -u LC_ALL -u LC_MESSAGES -u LANG OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

if build_for_test tests/help/help_test.omg "$HP_W/help_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi

# `hp_checks <name> <pages> <arguments...>`
hp_checks() {
    local name="$1" pages="$2" out summary
    shift 2
    out=$(OMG_HELP="$pages" hp "$HP_W/help_test" "$HP_W/files" "$@")
    summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[help\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ -n "$summary" ]; then
        pass "$name: $summary checks"
    else
        fail "$name" "$(printf '%s\n' "$out" | tail -n 25)"
    fi
}
hp_checks "texts, finding pages, the window, F1 and a random user" "$HP_W/files/pages" $QUICK
hp_checks "every page, at three widths" tools/help/pages --all

assert_eq "the pages say what the programs do" "everything as wanted" "$(OMG_HELP=tools/help/pages hp "$OMG_NATIVE" tests/help/check.omg "$REPO_ROOT")"

section "Help: man"

if build_for_test tools/unix/man.omg "$HP_W/man" >/dev/null 2>&1; then pass "it builds"; else fail "it builds"; fi
hp_man() { OMG_HELP="$HP_W/files/pages" hp "$HP_W/man" "$@"; }
assert_eq "one page" "ls, dir

    Lists files. It has no colours.

      ls [NAME...]

    -a, --all     also those that begin with a dot
    -l            more about each" "$(hp_man ls)"
assert_eq "with the number of a section, as people are used to" "$(hp_man ls)" "$(hp_man 1 ls)"
assert_eq "a title of several words" "$(hp_man guides/start)" "$(hp_man first steps)"
assert_eq "all pages" "7" "$(hp_man | grep -c .)"
assert_eq "words in a page" "Zebras  Striped things." "$(hp_man -k xylophone)"
assert_eq "one line about a page" "ls, dir  Lists files." "$(hp_man -f dir)"
assert_eq "in another language, with the names of its keys" "Mit Strg+Bild auf und ls." "$(OMG_LANGUAGE=de hp_man guides/start | sed -n 's/^ *\(Mit .*\)/\1/p')"
assert_eq "an old translation says so" "    Die englische Seite ist neuer als diese. LC_ALL=C man apple" "$(OMG_LANGUAGE=de hp_man apple | sed -n 3p)"
assert_eq "the file it is in" "$HP_W/files/pages/en/commands/ls.md" "$(hp_man -w ls)"
assert_eq "no such page, and where to look" "man: there is no page about zebr; it is mentioned in zebra, start
16" "$(OMG_HELP="$HP_W/files/pages" "$HP_W/man" zebr 2>&1 | tr -d '\r'; echo "${PIPESTATUS[0]}")"

# The program itself: does it open its window, and stay?
hp_window() {
    local pid out
    build_for_test tools/apps/help/help.omg "$HP_W/omg-help" >/dev/null 2>&1
    OMG_HELP="$HP_W/files/pages" OMG_FONTS=tools/draw/fonts "$HP_W/omg-help" ls > "$HP_W/out.txt" 2>&1 &
    pid=$!
    sleep 1.5
    out=$(kill -0 $pid 2>/dev/null && echo running; cat "$HP_W/out.txt")
    assert_eq "omg-help opens a window and goes on" "running" "$out"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
section "Help: its window"
with_display hp_window
