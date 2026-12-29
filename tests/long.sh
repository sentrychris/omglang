#!/bin/bash
# Programs that run for long, and what happens when something runs out: a server with clients
# that behave badly takes no more memory and files in its second half than in its first, and a
# program that has no files, no disk and no memory left gets an error for it and goes on.
#
#     OMG_LONG_SECONDS=86400 tests/run.sh long      a day, before a release

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Programs that run for long"

LONG_SECONDS="${OMG_LONG_SECONDS:-20}"
export OMG_TEST_LIMIT="${OMG_TEST_LIMIT:-$((LONG_SECONDS + 1500))}"

long_ways="native vm"
if [ -n "$(omg_c_compiler)" ]; then long_ways="$long_ways c"; fi

# started WAY FILE: the command for a program in LONG_COMMAND.
started() {
    local built="$TMPDIR_TEST/program"
    case "$1" in
        vm) LONG_COMMAND=("$OMG_NATIVE" --vm "$REPO_ROOT/$2") ;;
        native) "$OMG_NATIVE" --build "$2" "$built" > "$built.log" 2>&1 || return 1; LONG_COMMAND=("$built") ;;
        c) "$OMG_NATIVE" --build "$2" "$built" --target c > "$built.log" 2>&1 || return 1; LONG_COMMAND=("$built") ;;
    esac
}

long_check() {
    local way="${1#*:}" out="$TMPDIR_TEST/out" name
    case "$1" in
        limits:*)
            name="a program goes on when files, disk or memory ran out ($way)"
            if ! started "$way" tests/long/limits.omg; then fail "$name" "$(cat "$TMPDIR_TEST/program.log")"; return; fi
            mkdir -p "$TMPDIR_TEST/work"
            if "${LONG_COMMAND[@]}" "$TMPDIR_TEST/work" "${LONG_COMMAND[@]}" > "$out" 2>&1; then
                pass "$name"
            else
                fail "$name" "$(tail -n 20 "$out")"
            fi ;;
        server:*)
            name="a server is as large at the end as before, after $LONG_SECONDS s ($way)"
            if ! started "$way" tests/long/server.omg; then fail "$name" "$(cat "$TMPDIR_TEST/program.log")"; return; fi
            "${LONG_COMMAND[@]}" "$LONG_SECONDS" 1 > "$out" 2>&1
            if [ "$(tail -n 1 "$out")" = steady ]; then pass "$name"; else fail "$name" "$(tail -n 20 "$out")"; fi ;;
    esac
}

if [ -n "$OMG_WINDOWS" ]; then
    echo "  skip  Windows sets no limits for a program"
else
    long_checks=""
    for way in $long_ways; do long_checks="$long_checks limits:$way"; done
    # It reads its size from /proc.
    if [ -r /proc/self/status ]; then for way in $long_ways; do long_checks="$long_checks server:$way"; done; fi
    side_by_side long_check $long_checks
fi

end_suite
