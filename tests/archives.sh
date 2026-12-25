#!/bin/bash
# Archives: tar, zip and gzip in tools/lib, which the commands in
# tools/unix and the file manager use.
#
# tests/archives/archives_test.omg does the testing (tests/archives/
# README.md): archives of other programs, trees at random there and back,
# archives that were made to do harm, and damaged ones. That the commands
# say the same as GNU's is in tests/unix.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

AR_W="$TMPDIR_TEST/archives"
mkdir -p "$AR_W/here" "$AR_W/vm" "$AR_W/c"

section "Archives (tools/lib)"

# ar_look <what> <file with what it printed>
ar_look() {
    local summary
    summary=$(tr -d '\r' < "$2" | sed -n 's/^PASS \[archives\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ -n "$summary" ]; then
        pass "$1: $summary checks"
    else
        fail "$1" "$(tr -d '\r' < "$2" | tail -n 15 | cut -c1-600)"
    fi
}

# On the VM a part of it, beside the rest.
"$OMG_NATIVE" --vm tests/archives/archives_test.omg "$AR_W/vm" --few > "$AR_W/vm.txt" 2>&1 &
ar_vm=$!
ar_c=""
if [ "$(omg_default_target)" != c ] && [ -z "$OMG_WINDOWS" ] && [ -n "$(omg_c_compiler)" ]; then
    { "$OMG_NATIVE" --emit-c tests/archives/archives_test.omg "$AR_W/c.c" &&
        "$(omg_c_compiler)" -O0 -w "$AR_W/c.c" -o "$AR_W/through-c" -lm -ldl &&
        "$AR_W/through-c" "$AR_W/c" --quick; } > "$AR_W/c.txt" 2>&1 &
    ar_c=$!
fi
if build_for_test tests/archives/archives_test.omg "$AR_W/archives_test" > "$AR_W/build.log" 2>&1; then
    pass "the tests build"
else
    fail "the tests build" "$(tail -n 5 "$AR_W/build.log")"
fi
"$AR_W/archives_test" "$AR_W/here" $QUICK > "$AR_W/native.txt" 2>&1
ar_look "archives of others, at random, harmful and damaged" "$AR_W/native.txt"
wait $ar_vm
ar_look "... on the VM" "$AR_W/vm.txt"
if [ -n "$ar_c" ]; then
    wait $ar_c
    ar_look "... and through C" "$AR_W/c.txt"
fi
