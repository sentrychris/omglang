#!/bin/bash
# `omg --build --debug`: what gdb, perf and the binutils find in a
# program that was built with it. The programs and what gdb is told to do
# are in tests/gdb/.
#
# Only for Linux; elsewhere omg says so. The parts that need gdb or readelf
# are skipped where they are not installed. Programs for 64-bit ARM are looked
# at on x86-64 as well, if there are qemu-aarch64 and gdb-multiarch.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DEBUG_W="$TMPDIR_TEST/debug"
mkdir -p "$DEBUG_W"

section "Debug information (omg --build --debug)"

if ! omg_linux; then
    assert_contains "--debug says which system it is for" "only linux-x64 and linux-arm64 are supported" \
        "$("$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/program" 2>&1)"
    return 0
fi

assert_contains "--debug says which system it is for" "only linux-x64 and linux-arm64 are supported" \
    "$("$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/program" --target windows-x64 2>&1)"

"$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/program" >/dev/null 2>"$DEBUG_W/log" ||
    fail "a program builds with --debug" "$(cat "$DEBUG_W/log")"
"$OMG_NATIVE" --build tests/gdb/program.omg "$DEBUG_W/plain" >/dev/null 2>&1
"$OMG_NATIVE" --build --raw -g tests/gdb/raw.omg "$DEBUG_W/raw" >/dev/null 2>"$DEBUG_W/log" ||
    fail "a raw-mode program builds with -g" "$(cat "$DEBUG_W/log")"
assert_eq "the program does what it does without" "$("$DEBUG_W/plain")" "$("$DEBUG_W/program")"
"$DEBUG_W/raw"
assert_eq "and so does one in raw mode" 42 $?

assert_stdout "a kernel image gets a file for the debugger beside it" "the image is the same: true
without --debug there is no file: true
the file has the image in it: true" "$OMG_NATIVE" tests/gdb/bare.omg "$DEBUG_W/kernel.elf"

if command -v readelf >/dev/null 2>&1; then
    for name in program raw; do
        readelf -SWs --debug-dump=info,abbrev,decodedline,frames "$DEBUG_W/$name" >"$DEBUG_W/$name.txt" 2>"$DEBUG_W/$name.err"
        assert_eq "readelf understands every section of $name" "0 0" \
            "$? $(grep -ciE '^readelf: |<corrupt|unknown (tag|at|form)' "$DEBUG_W/$name.err" "$DEBUG_W/$name.txt" | awk -F: '{ n += $NF } END { print n }')"
    done
    assert_contains "procs are symbols, for perf" "FUNC    LOCAL  DEFAULT    1 omg:Dog.speak" "$(cat "$DEBUG_W/program.txt")"
    assert_contains "and so are those of the runtime" "FUNC    LOCAL  DEFAULT    1 rt_add" "$(cat "$DEBUG_W/program.txt")"
    assert_contains "an interrupt in a kernel has a way back as well" "DW_CFA_def_cfa_expression (DW_OP_breg7 (rsp): 0; DW_OP_deref; DW_OP_plus_uconst: 136)" \
        "$(readelf --debug-dump=frames "$DEBUG_W/kernel.elf" 2>&1)"
else
    echo "  (readelf is not installed: its part is skipped)"
fi

# debug_gdb SCRIPT PROGRAM: what gdb says, without addresses, which depend on
# the size of the runtime.
debug_gdb() {
    LC_ALL=C.UTF-8 timeout 100 gdb -nx -q -batch -x "$1" "$2" 2>&1 | sed -E 's/0x[0-9a-f]+/@/g'
}

# The same for a program for ARM, which the emulator runs and stops.
debug_gdb_arm() {
    local script="$DEBUG_W/arm.${1##*.}" socket="$DEBUG_W/arm.socket"
    case "$1" in
        *.py) sed "s|^gdb.execute(\"run\".*|gdb.execute('target remote $socket')\ngdb.execute('continue', to_string=True)|" "$1" ;;
        *) sed "s|^run\$|target remote $socket\ncontinue|" "$1" ;;
    esac > "$script"
    {
        timeout 100 qemu-aarch64 -s 70000000 -g "$socket" "$2" &
        local tries=0
        until [ -S "$socket" ] || [ $tries = 100 ]; do sleep 0.05; tries=$((tries + 1)); done
        LC_ALL=C.UTF-8 timeout 100 gdb-multiarch -nx -q -batch -x "$script" "$2"
        wait
    } 2>&1 | sed -E 's/0x[0-9a-f]+/@/g'
    rm -f "$socket"
}

# debug_looks GDB PROGRAM RAW: what gdb finds in both.
debug_looks() {
    local out
    out=$("$1" tests/gdb/program.gdb "$2")
    assert_contains "gdb stops in a proc, after its frame is made" "add (a=..., b=...) at tests/gdb/program.omg:18
18	    alloc sum := a + b" "$out"
    assert_contains "and knows the calls that led there" "#1  @ in walk (n=...) at tests/gdb/program.omg:34
#2  @ in <top-level> () at tests/gdb/program.omg:40
#3  @ in _start ()" "$out"
    assert_contains "it shows the parts of a value" "= {kind = Int, int = 1}" "$out"
    assert_contains "and of a list" "= {length = 6, items = {{kind = Text, " "$out"
    assert_contains "with scripts/gdb-omg.py, parameters and variables as in the source" "a = 1
b = 10
sum = (not set)" "$out"
    assert_contains "globals, lists, and dicts without what was deleted" ' = 0
$5 = ["Ada", 3, 2.5, true, none, [1, [2]]]
$6 = {ada: 36, linus: "a \"quoted\" ß"}' "$out"
    assert_contains "byte lists, procs, and what a nested proc shares" "raw = <bytes [1, 2, 255]>
half = 2.5
count = 1
step = <proc step>
last = false
x = 11" "$out"
    assert_contains "methods and their objects" 'Dog.speak (self=Dog {legs: 4, name: "Rex"}, times=3) at tests/gdb/program.omg:7' "$out"
    assert_contains "and the program goes on to its end" "65
[Inferior 1 (process " "$out"

    out=$("$1" tests/gdb/raw.gdb "$3")
    assert_contains "raw mode: numbers, and addresses of layouts" "touch (p=@, k=5) at $PWD/tests/gdb/raw.omg:15" "$out"
    assert_contains "a layout is shown with its fields" 'x = 15, y = 5, kind = 0 '"'\\000'"', name = "Hi' "$out"
    assert_contains "and the caller's variables too" "l = @
sum = 0
\$2 = {0, 77, 0}
\$3 = 1
\$4 = 1" "$out"

    assert_contains "the way back is found from 3000 instructions in a row, also in the runtime" \
        "3000 instructions in many procs, 0 wrong" "$("$1" tests/gdb/stacks.py "$2" | tail -n 6)"
}

if ! command -v gdb >/dev/null 2>&1; then
    echo "  (gdb is not installed: its part is skipped)"
elif ! gdb -nx -q -batch -ex run "$DEBUG_W/plain" 2>&1 | grep -q "Rex says"; then
    echo "  (gdb may not run programs here: its part is skipped)"
else
    debug_looks debug_gdb "$DEBUG_W/program" "$DEBUG_W/raw"

    # Through C the variables have a letter before their name.
    if command -v cc >/dev/null; then
        out=$("$OMG_NATIVE" --emit-c --raw tests/gdb/raw.omg "$DEBUG_W/raw.c" 2>&1 &&
            cc -g -w -ffreestanding -fno-strict-aliasing -fno-stack-protector -nostdlib -static -o "$DEBUG_W/raw_c" "$DEBUG_W/raw.c" 2>&1)
        printf 'set pagination off\ndirectory tests/gdb\nbreak raw.omg:15\nrun\nbt\np l_p\n' > "$DEBUG_W/raw_c.gdb"
        out+=$(debug_gdb "$DEBUG_W/raw_c.gdb" "$DEBUG_W/raw_c")
        assert_contains "raw mode through C: its lines" "raw.omg:15
15	    return p.x" "$out"
        assert_contains "and the line of the call" "raw.omg:23
" "$(grep "p_main ()" <<< "$out")
"
    fi
fi

if [ "$(omg_default_target)" = linux-x64 ]; then
    if command -v qemu-aarch64 >/dev/null && command -v gdb-multiarch >/dev/null; then
        section "Debug information in programs for 64-bit ARM"
        "$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/program.arm" --target linux-arm64 >/dev/null 2>"$DEBUG_W/log" ||
            fail "a program for ARM builds with --debug" "$(cat "$DEBUG_W/log")"
        "$OMG_NATIVE" --build --raw -g tests/gdb/raw.omg "$DEBUG_W/raw.arm" --target linux-arm64 >/dev/null 2>"$DEBUG_W/log" ||
            fail "a raw-mode program for ARM builds with -g" "$(cat "$DEBUG_W/log")"
        debug_looks debug_gdb_arm "$DEBUG_W/program.arm" "$DEBUG_W/raw.arm"
    else
        echo "  (programs for ARM skipped: needs qemu-aarch64 and gdb-multiarch)"
    fi
fi
