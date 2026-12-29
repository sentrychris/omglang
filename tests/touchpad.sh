#!/bin/bash
# Touchpads on a bus of the board: tools/touchpad, and tools/power/pointing.omg, which finds
# them in the computer's tables.
#
# Nobody has tried a real one here. The controller and the touchpads are imitated by
# tests/touchpad/pretend.omg, which also counts what a driver must not do. The expected files
# were written by the tests and read by a person. That the kernel takes what this program
# says for the mouse is in tests/os-boot.sh (screen).
#
# notebook.aml is compiled from the .asl beside it (iasl -oa notebook.asl), so that nobody
# needs Intel's compiler for the test.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

TP_W="$TMPDIR_TEST/touchpad"
mkdir -p "$TP_W"

section "Touchpads (tools/touchpad)"

# tp_same NAME PROGRAM [ARGUMENTS...]: it prints what is in PROGRAM.expected.
tp_same() {
    local name="$1" program="$2" difference
    shift 2
    if ! build_for_test "tests/touchpad/$program.omg" "$TP_W/$program" > "$TP_W/$program.log" 2>&1; then
        fail "$program.omg builds" "$(tail -n 5 "$TP_W/$program.log")"
        return
    fi
    difference=$("$TP_W/$program" "$@" 2>&1 | tr -d '\r' | diff "tests/touchpad/$program.expected" - 2>&1)
    if [ -z "$difference" ]; then
        pass "$name"
    else
        fail "$name" "$(printf '%s\n' "$difference" | head -n 20)"
    fi
}

tp_same "which ones are in the tables, where they are, and what is switched on for them" \
    tables tests/touchpad/notebook.aml
tp_same "19 kinds of touchpads on a controller that is watched, odd and broken ones too" driver
tp_same "moving, clicking, dragging, scrolling, palms, and typing" hand
# Sockets with a name, and who is at the other end, are for Linux.
if omg_linux; then
    export OMG_TOUCHPAD="$TP_W/touchpad.sock"
    tp_same "who has logged in can want it otherwise, until they leave" wishes
fi
tp_same "3,000 damaged descriptions do no harm" hurt 0 3000

assert_eq "the program is without mistakes that the compiler sees" "" \
    "$("$OMG_NATIVE" --check tools/touchpad/touchpad.omg 2>&1)"
assert_contains "and says so when its service does not run" "the service for this does not run" \
    "$("$OMG_NATIVE" tools/touchpad/touchpad.omg 2>&1)"
