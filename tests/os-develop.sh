#!/bin/bash
# Writing programs on OMG OS itself, in QEMU: the language server and the
# debugger run there with the tests that they have on Linux
# (tests/lsp.sh, tests/debugger.sh), built here and handed in on the disk.
#
#   command    omg-debug with what to do as arguments
#   cases      written-down conversations with the debugger
#   session    a program that runs is stopped, changed, taken hold of
#   random     programs made at random, gone through line by line
#   dap        what an editor says to the debugger
#   vm-...     the same with the bytecode interpreter, and what only that has to do
#   lsp        what an editor says to the language server
#
# So it is a test of the kernel as well: ptrace, sockets that programs
# inherit, pipes that both sides wait at. OMG OS has no file with a C
# library, so nothing here may need one.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSD_W="$TMPDIR_TEST/os-develop"
OSD_QEMU="${QEMU:-qemu-system-x86_64}"
OSD_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-240}"
mkdir -p "$OSD_W"

section "Writing and debugging programs on OMG OS"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ] || ! command -v "$OSD_QEMU" > /dev/null 2>&1; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and $OSD_QEMU was not found"
    else
        echo "  (skipped: that needs qemu-system-x86_64 on Linux)"
    fi
    end_suite
fi

# osd_while_it_talks LOG COMMAND...: run COMMAND, and stop it when nothing new
# has come to LOG for OSD_TIMEOUT seconds.
osd_while_it_talks() {
    local log="$1" pid size=-1 now quiet=0
    shift
    "$@" &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        sleep 1
        now=$(wc -c < "$log" 2>/dev/null || echo 0)
        if [ "$now" = "$size" ]; then quiet=$((quiet + 1)); else size="$now" quiet=0; fi
        if [ "$quiet" -ge "$OSD_TIMEOUT" ]; then kill "$pid"; break; fi
    done
    wait "$pid"
}

# osd_repository TO: what the tests of the language server read, where it is in the repository, and
# all that is imported there, as std/ui does with tools/ui and that with others.
osd_repository() {
    local here=(std examples benchmarks src tools/lsp tools/dev tests/conformance tests/lsp tests/types tests/places) files
    mkdir -p "$1" && cp -r --parents "${here[@]}" "$1" || return 1
    files=$(find "${here[@]}" -name '*.omg')
    while [ -n "$files" ]; do
        # FOLDER/NAME.omg:import "../OTHER.omg" as FOLDER/../OTHER.omg, those that are there and not in TO yet.
        files=$(grep -H '^ *import "[^"]*\.omg"' $files | sed 's,/[^/:]*: *import "\([^"]*\)".*,/\1,' \
            | xargs -r realpath -m --relative-to=. | sort -u | while read -r file; do
                if [ -f "$file" ] && [ ! -e "$1/$file" ]; then echo "$file"; fi
            done)
        if [ -n "$files" ]; then cp --parents $files "$1" || return 1; fi
    done
}

osd_disk() {
    local name add=()
    for name in cases session random dap inside; do
        "$OMG_NATIVE" --build "tests/debugger/${name}_test.omg" "$OSD_W/${name}_test" || return 1
        add+=(--add "$OSD_W/${name}_test=check/${name}_test")
    done
    "$OMG_NATIVE" --build tests/lsp/lsp_test.omg "$OSD_W/lsp_test" || return 1
    osd_repository "$OSD_W/repo" || return 1
    add+=(--add "$OSD_W/repo=check/repo")
    "$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list tests/os-develop/system.toml --size 256 \
        --add tests/os-develop/inside.sh=check/inside.sh --add tests/os-unix/check.toml=etc/services/check.toml \
        --add "$OSD_W/lsp_test=check/lsp_test" --add tests/debugger/cases=check/cases --add tests/debugger/cases=check/tests/debugger/cases \
        "${add[@]}" "$OSD_W/os"
}

if osd_disk > "$OSD_W/build" 2>&1; then
    pass "the tests and a disk for them"
    osd_while_it_talks "$OSD_W/os.log" "$OSD_QEMU" -m 512M -display none -monitor none -no-reboot -serial "file:$OSD_W/os.log" \
        -drive "if=none,id=os,format=raw,file=$OSD_W/os.img" -device nvme,serial=os,drive=os < /dev/null > "$OSD_W/qemu" 2>&1
    assert_contains "the machine runs them and switches itself off" "all services have stopped" "$(tail -n 5 "$OSD_W/os.log" 2>&1)"
    assert_eq "no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|BUG:' "$OSD_W/os.log")"
    for osd_name in command cases session random dap vm-cases vm-inside vm-random lsp; do
        osd_said="$OSD_W/$osd_name.said"
        "$OMG_NATIVE" tools/os/image.omg get "$OSD_W/os.img" "check/said/$osd_name" "$osd_said" > /dev/null 2>&1 || : > "$osd_said"
        if [ "$osd_name" = command ]; then
            assert_eq "omg-debug, with what to do as arguments" "<top-level>, first.omg:2
=>     2  alloc x := 41
x is not set yet
=>     3  emit x + 1
41
42
The program has ended.
it ended with 0" "$(cat "$osd_said")"
        elif [ "$(tail -n 1 "$osd_said")" = "it ended with 0" ] && grep -q '^PASS' "$osd_said"; then
            pass "$osd_name: $(grep '^PASS' "$osd_said" | tail -n 1 | cut -c6-)"
        else
            fail "$osd_name" "$(grep -v '^PASS' "$osd_said" | tail -n 20 | cut -c1-500)"
        fi
    done
else
    fail "the tests and a disk for them" "$(tail -n 20 "$OSD_W/build")"
fi
