#!/bin/bash
# Archives: tar, zip and gzip in tools/lib, which the commands in
# tools/unix and the file manager use.
#
# tests/archives/archives_test.omg does the testing (tests/archives/
# README.md): archives of other programs, trees at random there and back,
# archives that were made to do harm, and damaged ones.
# tests/archives/packed_test.omg does it for what unpacks xz, bzip2,
# Zstandard and Brotli. That the commands say the same as GNU's is in tests/unix.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

AR_W="$TMPDIR_TEST/archives"
mkdir -p "$AR_W/here" "$AR_W/vm" "$AR_W/c" "$AR_W/here2" "$AR_W/vm2" "$AR_W/c2"

section "Archives (tools/lib)"

# ar_look <suite> <what> <file with what it printed>
ar_look() {
    local summary
    summary=$(tr -d '\r' < "$3" | sed -n "s/^PASS \[$1\]: \([0-9]*\/[0-9]*\) checks passed\$/\1/p")
    if [ -n "$summary" ]; then
        pass "$2: $summary checks"
    else
        fail "$2" "$(tr -d '\r' < "$3" | tail -n 15 | cut -c1-600)"
    fi
}

# ar_test <name of the test> <folders end in> <what it is about>: natively,
# and beside that a part of it on the VM, and through C.
ar_test() {
    local source="tests/archives/$1_test.omg" out="$AR_W/$1" c=""
    "$OMG_NATIVE" --vm "$source" "$AR_W/vm$2" --few > "$out.vm.txt" 2>&1 &
    local vm=$!
    if [ "$(omg_default_target)" != c ] && [ -z "$OMG_WINDOWS" ] && [ -n "$(omg_c_compiler)" ]; then
        { "$OMG_NATIVE" --emit-c "$source" "$out.c" &&
            "$(omg_c_compiler)" -O0 -w "$out.c" -o "$out-through-c" -lm -ldl &&
            "$out-through-c" "$AR_W/c$2" --quick; } > "$out.c.txt" 2>&1 &
        c=$!
    fi
    if build_for_test "$source" "$out-test" > "$out.log" 2>&1; then
        pass "$1: the tests build"
    else
        fail "$1: the tests build" "$(tail -n 5 "$out.log")"
    fi
    "$out-test" "$AR_W/here$2" $QUICK > "$out.txt" 2>&1
    ar_look "$1" "$3" "$out.txt"
    wait "$vm"
    ar_look "$1" "... on the VM" "$out.vm.txt"
    if [ -n "$c" ]; then
        wait "$c"
        ar_look "$1" "... and through C" "$out.c.txt"
    fi
}

ar_test archives "" "archives of others, at random, harmful and damaged"
ar_test packed 2 "xz, bzip2, Zstandard and Brotli: files of others, damaged ones"
