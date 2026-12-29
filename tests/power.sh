#!/bin/bash
# What a computer's tables say about its battery, its lid and its buttons: tools/power.
#
# The tables of tests/power are compiled from the .asl beside them (iasl -oa NAME.asl), so
# that nobody needs Intel's compiler for the tests. Where the expected files come from:
#
#   language.expected     acpiexec of ACPICA 20230628, the interpreter of Linux:
#                         acpiexec -b 'execute \MAIN' language.aml
#   batteries.expected    Linux 6.8 in QEMU, from the uevent files in /sys/class/power_supply
#   notebook.expected     written by the test and read by a person: nobody has this notebook
#   sleeping.expected     the same
#   processors.expected   the same: three tables that were made up, and what Linux 7.3 would take
#                         from them by its drivers/acpi/processor_idle.c and intel_idle.c
#   lights.expected       the same: registers that were made up after Linux's
#                         drivers/gpu/drm/i915/display/intel_backlight.c

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

PW_W="$TMPDIR_TEST/power"
mkdir -p "$PW_W"

section "Batteries, lids and buttons (tools/power)"

pw_build() {
    if build_for_test "tests/power/$1.omg" "$PW_W/$1" >"$PW_W/$1.log" 2>&1; then
        pass "$1.omg builds"
    else
        fail "$1.omg builds" "$(tail -n 5 "$PW_W/$1.log")"
    fi
}

# pw_same NAME EXPECTED COMMAND...: what it prints is in this file.
pw_same() {
    local name="$1" expected="$2" difference
    shift 2
    difference=$("$@" 2>&1 | tr -d '\r' | diff "$expected" - 2>&1)
    if [ -z "$difference" ]; then
        pass "$name"
    else
        fail "$name" "$(printf '%s\n' "$difference" | head -n 20)"
    fi
}

for pw_t in run batteries notebook hurt sleeping processors lights; do pw_build $pw_t; done

pw_same "the machine language of the tables, as Intel's interpreter has it" \
    tests/power/language.expected "$PW_W/run" --strict tests/power/language.aml
pw_same "... and as Linux uses that one" \
    tests/power/language.expected "$PW_W/run" tests/power/language.aml
pw_same "42 batteries look as they do in Linux, also those that say nonsense" \
    tests/power/batteries.expected "$PW_W/batteries" tests/power/batteries.aml
pw_same "a notebook: cable, batteries, lid, buttons, a controller that forgets or is gone" \
    tests/power/notebook.expected "$PW_W/notebook" tests/power/notebook.aml
assert_eq "1,000 damaged tables do no harm" "1000 rounds" \
    "$("$PW_W/hurt" tests/power/notebook.aml 0 1000 2>&1 | tr -d '\r' | head -n 20)"
pw_same "when the computer rests, who is waited for before, and when it goes on" \
    tests/power/sleeping.expected "$PW_W/sleeping"
pw_same "how deeply processors can sleep, and what becomes of one that does not come back" \
    tests/power/processors.expected "$PW_W/processors" tests/power/processors.aml tests/power/depths.aml tests/power/older.aml
pw_same "how bright the screen is, on three kinds of Intel's boards and with older tables" \
    tests/power/lights.expected "$PW_W/lights" tests/power/screens.aml tests/power/levels.aml
