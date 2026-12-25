#!/bin/bash
# The system monitor and the log viewer, tools/apps/monitor and
# tools/apps/logs.
#
# tests/monitor/monitor_test.omg does the testing, without a window: it
# makes a /proc and a /var/log of its own, and uses both programs with
# the keys and the mouse of a user (tests/monitor/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

MO_W="$TMPDIR_TEST/monitor"
mkdir -p "$MO_W/files" "$MO_W/log"

section "System monitor and log viewer (tools/apps/monitor, tools/apps/logs)"

# Only the fonts that come with OMG, and nobody's own scale or theme.
mo() { env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

if build_for_test tests/monitor/monitor_test.omg "$MO_W/monitor_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi

# `mo_checks <name> <arguments...>`
mo_checks() {
    local name="$1" out summary
    shift
    out=$(mo "$MO_W/monitor_test" "$MO_W/files" "$@")
    summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[monitor\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ -n "$summary" ]; then
        pass "$name: $summary checks"
    else
        fail "$name" "$(printf '%s\n' "$out" | tail -n 25)"
    fi
}
mo_checks "processes, graphs, logs and a random user" $QUICK
# Not with the /proc of Git's shell on Windows, which numbers programs in its own way.
if [ -r /proc/stat ] && [ -z "$OMG_WINDOWS" ]; then
    mo_checks "a program on this machine is seen, and ended" --real
fi

# The programs themselves: do they open their windows, and stay?
mo_windows() {
    local program pid out
    echo "a line" > "$MO_W/log/own.log"
    for program in monitor logs; do
        "$OMG_NATIVE" --build "tools/apps/$program/$program.omg" "$MO_W/omg-$program" >/dev/null 2>&1
    done
    for program in "omg-monitor" "omg-logs --folder $MO_W/log"; do
        # shellcheck disable=SC2086  # the words are its arguments
        OMG_FONTS=tools/draw/fonts "$MO_W"/$program > "$MO_W/out.txt" 2>&1 &
        pid=$!
        sleep 2.5
        out=$(kill -0 $pid 2>/dev/null && echo running; cat "$MO_W/out.txt")
        assert_eq "${program%% *} opens a window and goes on" "running" "$out"
        kill $pid 2>/dev/null
        wait $pid 2>/dev/null
    done
}
with_display mo_windows
