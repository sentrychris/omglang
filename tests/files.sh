#!/bin/bash
# The file manager, tools/apps/files.
#
# tests/files/files_test.omg does the testing, without a window: jobs
# and a user that do things at random, and must never lose a file, beside
# the tests of each part and of the whole window (tests/files/README.md).
# It writes only into the folders it is given.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

FM_W="$TMPDIR_TEST/files"
mkdir -p "$FM_W/here" "$FM_W/home"

section "File manager (tools/apps/files)"

# Only the fonts that come with OMG, and nobody's own scale or theme.
fm() { env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

if build_for_test tests/files/files_test.omg "$FM_W/files_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi

# Moving between disks is copying and deleting. /dev/shm is another disk
# on most Linux machines; the test finds out whether it is.
fm_other=""
if [ -d /dev/shm ] && [ -w /dev/shm ]; then
    fm_other=$(mktemp -d /dev/shm/omg-files.XXXXXX)
else
    echo "  (moving between two disks skipped: there is only one here)"
fi
# The program that tells of changes in a folder asks Linux for them.
fm_watch=""
if [ "$(uname -s)-$(uname -m)" = Linux-x86_64 ]; then
    fm_watch="$FM_W/omg-watch"
    assert_contains "omg-watch builds" "built" "$("$OMG_NATIVE" --build --raw tools/apps/files/raw/watch.omg "$fm_watch" 2>&1)"
fi
fm_out=$(OMG_TEST_WATCH="$fm_watch" fm "$FM_W/files_test" "$FM_W/here" ${fm_other:+"$fm_other"} $QUICK)
if [ -n "$fm_other" ]; then rm -rf "$fm_other"; fi
fm_summary=$(printf '%s\n' "$fm_out" | sed -n 's/^PASS \[files\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$fm_summary" ]; then
    pass "paths, the bin, jobs, search, programs, the window, and all at random: $fm_summary checks"
else
    fail "paths, the bin, jobs, search, programs, the window, and all at random" \
        "$(printf '%s\n' "$fm_out" | grep -v '^picture ' | tail -n 25)"
fi
assert_eq "two backgrounds, two scales: the pictures are right" \
    "$(tr -d '\r' < tests/files/pictures.txt)" \
    "$(printf '%s\n' "$fm_out" | sed -n 's/^picture //p')"

# The program itself: its window comes, and stays without a complaint.
fm_window() {
    "$OMG_NATIVE" --build tools/apps/files/files.omg "$FM_W/omg-files" >/dev/null 2>&1
    OMG_FONTS=tools/draw/fonts HOME="$FM_W/home" OMG_TRASH="$FM_W/trash" "$FM_W/omg-files" "$FM_W/home" > "$FM_W/window.txt" 2>&1 &
    local pid=$!
    sleep 2
    assert_eq "the program opens a window" "running" "$(kill -0 $pid 2>/dev/null && printf 'running')$(cat "$FM_W/window.txt")"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
with_display fm_window
