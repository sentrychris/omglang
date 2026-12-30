#!/bin/bash
# `omg --build --debug`: what gdb, lldb, perf and the binutils find in a
# program that was built with it. The programs and what the debuggers are told to do
# are in tests/gdb/.
#
# The parts that need gdb, lldb or readelf are skipped where they are not installed. On a Mac
# there is only lldb. What it reads in a program for macOS is looked at everywhere. On Linux on x86-64 programs
# for 64-bit ARM are looked at as well, if there are qemu-aarch64 and
# gdb-multiarch, and programs for Windows, if there are wine and the packages
# gdb-mingw-w64 and gdb-mingw-w64-target.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DEBUG_W="$TMPDIR_TEST/debug"
mkdir -p "$DEBUG_W"

# Nothing here runs without an end: Windows shows a window that nobody closes
# when it cannot start a program, and gdb can wait for one that has gone. What is
# said goes through a file, because a pipe ends only with the last process that
# holds it, and gdb.exe can be a small program that starts the real one.
debug_run() {
    local code
    within "${DEBUG_LIMIT:-100}" "$@" >"$DEBUG_W/said" 2>&1 </dev/null
    code=$?
    tr -d '\r' <"$DEBUG_W/said"
    return "$code"
}

section "Debug information (omg --build --debug)"

assert_contains "--debug says which systems it is for" "only linux-x64, linux-arm64, macos-arm64, macos-x64, windows-x64 and windows-arm64 are supported" \
    "$("$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/program" --target c 2>&1)"

debug_lldb() { LC_ALL=C.UTF-8 debug_run lldb --no-use-colors -b -O "command script import scripts/lldb_omg.py" "$@" | sed -E 's/0x[0-9a-f]+/@/g'; }

# debug_apple PROGRAM: what lldb finds in it while it runs.
debug_apple() {
    local out
    out=$(debug_lldb -s tests/gdb/program.lldb "$1")
    assert_contains "lldb stops in a proc, after its frame is made" "add(a=1, b=10) at program.omg:18" "$out"
    assert_contains "and knows the calls that led there" "walk(n=5) at program.omg:34
    frame #2: @ program\`<top-level> at program.omg:40
    frame #3: @ program\`" "$out"
    assert_contains "with scripts/lldb_omg.py, parameters and variables as in the source" "a = 1
(value) b = 10
(value) sum = (not set)" "$out"
    assert_contains "globals, lists, and dicts without what was deleted" ' = 0
(value) names = ["Ada", 3, 2.5, true, none, [1, [2]]]
(value) ages = {ada: 36, linus: "a \"quoted\" ß"}' "$out"
    assert_contains "byte lists, procs, and what a nested proc shares" "(value) raw = <bytes [1, 2, 255]>
(value) half = 2.5
(value) count = 1
(value) step = <proc step>
(value) last = false
(value) x = 11" "$out"
    assert_contains "methods and their objects" 'Dog.speak(self=Dog {legs: 4, name: "Rex"}, times=3) at program.omg:7' "$out"
    assert_contains "the next line, with what it has done" '(value) text = "Rex says wuff"' "$out"
    assert_contains "and the program goes on to its end" "exited with status = 0" "$out"
}

# The same files that a Mac gets, read without running them.
if command -v lldb >/dev/null 2>&1; then
    if ! DEBUG_LIMIT=15 debug_run lldb --version >/dev/null 2>&1; then
        echo "  (lldb cannot start here: its part for macOS is skipped)"
    else
        for target in macos-arm64 macos-x64; do
            "$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/$target" --target "$target" >/dev/null 2>"$DEBUG_W/log" ||
                fail "a program for $target builds with --debug" "$(cat "$DEBUG_W/log")"
            out=$(debug_lldb -o "breakpoint set -s $target -n add" -o "image lookup -v -n Dog.speak" -o "image lookup -n rt_add" "$DEBUG_W/$target")
            assert_contains "lldb finds the lines of a program for $target" "add + " "$(grep "at program.omg:18," <<< "$out")"
            assert_contains "its variables ($target)" 'name = "text", type = "value"' "$out"
            assert_contains "and the names of its procs and the runtime's ($target)" "rt_add" "$(grep "omg:Dog.speak\|Summary: .*rt_add" <<< "$out" | tr -d '\n')"
        done
    fi
fi
if ! omg_linux && [ -z "$OMG_WINDOWS" ]; then
    case "$(omg_default_target)" in macos-*) ;; *) return 0 ;; esac
    command -v lldb >/dev/null 2>&1 || { echo "  (lldb is not installed: xcode-select --install brings it)"; return 0; }
    "$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/program" >/dev/null 2>"$DEBUG_W/log" ||
        fail "a program builds with --debug" "$(cat "$DEBUG_W/log")"
    "$OMG_NATIVE" --build tests/gdb/program.omg "$DEBUG_W/plain" >/dev/null 2>&1
    assert_eq "the program does what it does without" "$("$DEBUG_W/plain")" "$("$DEBUG_W/program")"
    assert_eq "macOS finds its signature right" "" "$(codesign --verify --strict "$DEBUG_W/program" 2>&1)"
    if debug_lldb -o run "$DEBUG_W/plain" | grep -q "exited with status = 0"; then
        debug_apple "$DEBUG_W/program"
    else
        echo "  (lldb may not run programs here: sudo DevToolsSecurity -enable)"
    fi
    return 0
fi

"$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/program" >/dev/null 2>"$DEBUG_W/log" ||
    fail "a program builds with --debug" "$(cat "$DEBUG_W/log")"
"$OMG_NATIVE" --build tests/gdb/program.omg "$DEBUG_W/plain" >/dev/null 2>&1
assert_eq "the program does what it does without" "$(debug_run "$DEBUG_W/plain")" "$(debug_run "$DEBUG_W/program")"
if [ -z "$OMG_WINDOWS" ]; then
    "$OMG_NATIVE" --build --raw -g tests/gdb/raw.omg "$DEBUG_W/raw" >/dev/null 2>"$DEBUG_W/log" ||
        fail "a raw-mode program builds with -g" "$(cat "$DEBUG_W/log")"
    "$DEBUG_W/raw"
    assert_eq "and so does one in raw mode" 42 $?
fi

assert_stdout "a kernel image gets a file for the debugger beside it" "the image is the same: true
without --debug there is no file: true
the file has the image in it: true" "$OMG_NATIVE" tests/gdb/bare.omg "$DEBUG_W/kernel.elf"

if [ -n "$OMG_WINDOWS" ]; then
    :
elif command -v readelf >/dev/null 2>&1; then
    for name in program raw; do
        readelf -SWs --debug-dump=info,abbrev,decodedline,frames "$DEBUG_W/$name" >"$DEBUG_W/$name.txt" 2>"$DEBUG_W/$name.err"
        assert_eq "readelf understands every section of $name" "0 0" \
            "$? $(grep -ciE '^readelf: |<corrupt|unknown (tag|at|form)' "$DEBUG_W/$name.err" "$DEBUG_W/$name.txt" | awk -F: '{ n += $NF } END { print n }')"
    done
    assert_contains "procs are symbols, for perf" "FUNC    LOCAL  DEFAULT    1 omg:Dog.speak" "$(cat "$DEBUG_W/program.txt")"
    assert_contains "and so are those of the runtime" "FUNC    LOCAL  DEFAULT    1 rt_add" "$(cat "$DEBUG_W/program.txt")"
    assert_contains "an interrupt in a kernel has a way back as well" "DW_CFA_def_cfa_expression (DW_OP_breg7 (rsp): 0; DW_OP_deref; DW_OP_plus_uconst: 136)" \
        "$(readelf --debug-dump=frames "$DEBUG_W/kernel.elf" 2>&1)"
    # Without --debug the names are there and nothing else. What strip leaves
    # still runs, also a program that the dynamic linker starts.
    printf 'alloc libc := ffi_open("libc.so.6")\nemit ffi_call(ffi_sym(libc, "abs"), "i32:i32", [-5])\nffi_close(libc)\n' >"$DEBUG_W/linked.omg"
    "$OMG_NATIVE" --build "$DEBUG_W/linked.omg" "$DEBUG_W/linked" >/dev/null 2>&1
    for name in plain linked; do
        readelf -aW "$DEBUG_W/$name" >"$DEBUG_W/$name.txt" 2>"$DEBUG_W/$name.err"
        assert_eq "readelf understands every section of $name" "0 0" "$? $(grep -ciE '^readelf: |<corrupt' "$DEBUG_W/$name.err")"
        assert_eq "strip takes the names of $name away" "0 0" \
            "$(strip -o "$DEBUG_W/$name.bare" "$DEBUG_W/$name" 2>&1; echo $?) $(readelf -sW "$DEBUG_W/$name.bare" 2>&1 | grep -c rt_add)"
        assert_eq "and it runs as before" "$("$DEBUG_W/$name")" "$("$DEBUG_W/$name.bare")"
    done
    assert_contains "procs have names without --debug too" "FUNC    LOCAL  DEFAULT    1 omg:Dog.speak" "$(cat "$DEBUG_W/plain.txt")"
    assert_eq "and nothing else of it is there" 0 "$(grep -c '\.debug_' "$DEBUG_W/plain.txt")"
    assert_eq "what the linker needs is in sections" ".interp .dynstr .dynsym .hash .rela.dyn .dynamic" \
        "$(grep -oE '^ +\[ *[0-9]+\] \.[a-z.]+' "$DEBUG_W/linked.txt" | awk '{ print $NF }' | grep -E 'interp|dyn|hash' | tr '\n' ' ' | sed 's/ $//')"
else
    echo "  (readelf is not installed: its part is skipped)"
fi

# debug_gdb SCRIPT PROGRAM: what gdb says, without addresses, which depend on
# the size of the runtime. On Windows it writes the sharp s in the code page of
# the console.
debug_gdb() {
    LC_ALL=C.UTF-8 debug_run gdb -nx -q -batch -x "$1" "$2" | LC_ALL=C sed $'s/\337/\303\237/g' |
        sed -E '/^\[(New )?Thread /d; s/0x[0-9a-f]+/@/g'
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

# The same for a program for Windows, on Linux: gdbserver runs it in Wine and
# keeps what it prints to itself, so that comes last.
debug_gdb_wine() {
    local script="$DEBUG_W/wine.${1##*.}" port tries=0
    port=$((20000 + RANDOM % 10000))
    case "$1" in
        *.py) sed "s|^gdb.execute(\"run\".*|gdb.execute('target remote localhost:$port')\ngdb.execute('continue', to_string=True)|" "$1" ;;
        *) sed "s|^run\$|target remote localhost:$port\ncontinue|" "$1" ;;
    esac > "$script"
    {
        timeout 100 wine "$DEBUG_GDBSERVER" "localhost:$port" "$2" > "$DEBUG_W/wine.out" 2>/dev/null &
        until grep -q Listening "$DEBUG_W/wine.out" || [ $tries = 200 ]; do sleep 0.05; tries=$((tries + 1)); done
        LC_ALL=C.UTF-8 timeout 100 x86_64-w64-mingw32-gdb -nx -q -batch -x "$script" "$2"
        wait
        cat "$DEBUG_W/wine.out"
    } 2>&1 | tr -d '\r' | sed -E 's/0x[0-9a-f]+/@/g'
}

# debug_looks GDB PROGRAM [RAW]: what gdb finds in both.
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
    assert_contains "and the program goes on to its end" "[Inferior 1 (" "$(grep "exited normally" <<< "$out")"
    assert_contains "and prints what it should" "Rex says wuff3
65
" "$(grep -v "^\[Inferior" <<< "$out")
"

    assert_contains "the way back is found from 3000 instructions in a row, also in the runtime" \
        "3000 instructions in many procs, 0 wrong" "$("$1" tests/gdb/stacks.py "$2" | grep -A 6 "instructions in")"
    [ -n "${3:-}" ] || return 0

    out=$("$1" tests/gdb/raw.gdb "$3")
    assert_contains "raw mode: numbers, and addresses of layouts" "touch (p=@, k=5) at $PWD/tests/gdb/raw.omg:15" "$out"
    assert_contains "a layout is shown with its fields" 'x = 15, y = 5, kind = 0 '"'\\000'"', name = "Hi' "$out"
    assert_contains "and the caller's variables too" "l = @
sum = 0
\$2 = {0, 77, 0}
\$3 = 1
\$4 = 1" "$out"
}

if ! command -v gdb >/dev/null 2>&1; then
    echo "  (gdb is not installed: its part is skipped)"
elif ! DEBUG_LIMIT=30 debug_run gdb -nx -q -batch -ex run "$DEBUG_W/plain" >"$DEBUG_W/first" || ! grep -q "Rex says" "$DEBUG_W/first"; then
    echo "  (gdb may not run programs here: its part is skipped)"
    head -n 20 "$DEBUG_W/first" | cut -c1-200 | sed 's/^/      /'
elif ! DEBUG_LIMIT=30 debug_run gdb -nx -q -batch -ex "python print(41 + 1)" | grep -q 42; then
    echo "  (gdb has no Python here: its part is skipped)"
elif [ -n "$OMG_WINDOWS" ]; then
    debug_looks debug_gdb "$DEBUG_W/program.exe"
else
    debug_looks debug_gdb "$DEBUG_W/program" "$DEBUG_W/raw"

    # Built for a debugger that goes from line to line: every variable is there.
    "$OMG_NATIVE" --build --steps tests/gdb/steps.omg "$DEBUG_W/steps" >/dev/null 2>"$DEBUG_W/log" ||
        fail "a program builds with --steps" "$(cat "$DEBUG_W/log")"
    out=$(debug_gdb tests/gdb/steps.gdb "$DEBUG_W/steps")
    assert_contains "--steps: every variable has a value, or says that it has none yet" "sum = 0
i = 1
x = 6
half = 3
later = (not set)" "$out"
    assert_contains "and so have those of the runtime" "= 0
8	" "$out"
    assert_contains "each statement once, also where the end of a proc runs through a finally" "8	        alloc half := x // 2
9	        sum += half * i
11	    alloc later := sum * 2
12	    try {
13	        if later > limit { return later }
15	        sum := 0
sum = 11
i = 2
x = 8
half = 4
later = 22
22" "$out"
    assert_contains "a variable that the program never changes can be changed" "7	    for i, x in xs {
0
" "$out"

    # What the compiler adds is of no line, so `step` goes over it.
    "$OMG_NATIVE" --build --debug tests/gdb/added.omg "$DEBUG_W/added" >/dev/null 2>"$DEBUG_W/log" ||
        fail "a program with operators of a class and a generator builds" "$(cat "$DEBUG_W/log")"
    out=$(debug_gdb tests/gdb/added.gdb "$DEBUG_W/added" | sed -E 's/^@ in //; s/@/ADDRESS/g')
    assert_contains "step goes from line to line, and not into what the compiler added" "14	    alloc sum := a + b
15	    for x in up(2) {
up (n=2) at tests/gdb/added.omg:8
8	proc up(n) {
both (a=Length {cm: 1}, b=Length {cm: 2}) at tests/gdb/added.omg:15
15	    for x in up(2) {
16	        emit x
0
16	        emit x
1
18	    alloc all := [*up(3)]" "$out"
    assert_contains "and a breakpoint in a generator" "up () at tests/gdb/added.omg:10
10	        yield i
i = 2
n = 3" "$out"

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

if omg_linux; then
    if ! command -v lldb >/dev/null 2>&1; then
        echo "  (lldb is not installed: its part is skipped)"
    elif ! debug_lldb -o run "$DEBUG_W/plain" | grep -q "exited with status = 0"; then
        echo "  (lldb may not run programs here: its part is skipped)"
    else
        debug_apple "$DEBUG_W/program"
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
    DEBUG_GDBSERVER=/usr/share/win64/gdbserver.exe
    if command -v wine >/dev/null && command -v x86_64-w64-mingw32-gdb >/dev/null && [ -f "$DEBUG_GDBSERVER" ]; then
        section "Debug information in programs for Windows"
        "$OMG_NATIVE" --build --debug tests/gdb/program.omg "$DEBUG_W/program.exe" --target windows-x64 >/dev/null 2>"$DEBUG_W/log" ||
            fail "a program for Windows builds with --debug" "$(cat "$DEBUG_W/log")"
        debug_looks debug_gdb_wine "$DEBUG_W/program.exe"
    else
        echo "  (programs for Windows skipped: needs wine and gdb-mingw-w64 with its -target)"
    fi
fi
