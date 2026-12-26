#!/bin/bash
# Raw mode: the part of the language the runtime of machine code and the
# OMG OS kernel are written in (docs/12-raw-mode.md). `omg --build --raw`
# turns such a program into a Linux executable, so what it does can be tested
# without an operating system under construction around it.
#
# Building works on every host, for x86-64 and for 64-bit ARM. Running takes
# Linux on one of them; those for ARM run on x86-64 as well if qemu-aarch64 is
# installed, and those through C (--target c) if a compiler for it is too.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

RAW_W="$TMPDIR_TEST/raw"
mkdir -p "$RAW_W"

section "Raw mode: programs with no runtime (tests/raw)"

raw_runs=""                     # does this computer run them, and as which?
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) raw_runs=linux-x64 ;;
    Linux-aarch64) raw_runs=linux-arm64 ;;
esac

# raw_run <target> <program>: "not run here" where that cannot be.
raw_run() {
    if [ "$1" = "$raw_runs" ]; then
        "$2"
    elif [ "$1-$raw_runs" = linux-arm64-linux-x64 ] && command -v qemu-aarch64 >/dev/null; then
        qemu-aarch64 "$2"
    else
        echo "not run here"
    fi
}

for raw_target in linux-x64 linux-arm64; do
    for raw_file in tests/raw/*.omg; do
        raw_name=$(basename "$raw_file" .omg)
        case "$raw_name-$raw_target" in lib-*|x86-linux-arm64|privileged-linux-arm64) continue ;; esac
        cat tests/raw/lib.omg "$raw_file" > "$RAW_W/$raw_name.omg"
        raw_out=$("$OMG_NATIVE" --build --raw --target $raw_target "$RAW_W/$raw_name.omg" "$RAW_W/$raw_name-$raw_target" 2>&1)
        if [ "$(file_magic "$RAW_W/$raw_name-$raw_target")" != 7f454c46 ]; then
            fail "$raw_name builds for $raw_target" "$raw_out"
            continue
        fi
        raw_out=$(raw_run $raw_target "$RAW_W/$raw_name-$raw_target" 2>&1; echo "exit $?")
        case "$raw_out" in
            "not run here"*) pass "$raw_name builds for $raw_target (not run here)" ;;
            *) assert_eq "$raw_name ($raw_target)" "$(cat "tests/raw/$raw_name.expected")" "$raw_out" ;;
        esac
    done
done
raw_out=$("$OMG_NATIVE" --build --raw --target linux-arm64 "$RAW_W/x86.omg" "$RAW_W/x86-arm64" 2>&1)
assert_contains "what only x86-64 has is an error for ARM" "is only there on x86-64" "$raw_out"

# The program the manual starts with.
awk '/^```/ { if (on) exit } on { print } /^```omg/ { on = 1 }' docs/12-raw-mode.md > "$RAW_W/hello.omg"
raw_out=$("$OMG_NATIVE" --build --raw "$RAW_W/hello.omg" "$RAW_W/hello" 2>&1)
[ -n "$raw_runs" ] && raw_out=$("$RAW_W/hello" 2>&1)
assert_contains "the first program in docs/12-raw-mode.md" "${raw_runs:+Hello from raw mode}" "$raw_out"

# raw_through_c <where> <what runs them, or ""> <compiler and its options...>:
# the same programs from the C that --emit-c writes.
raw_flags=(-w -O2 -ffreestanding -fno-builtin -fno-strict-aliasing -fno-stack-protector
    -fno-tree-loop-distribute-patterns -nostdlib -static)
raw_through_c() {
    local where=$1 runner=$2 file name out; shift 2
    for file in tests/raw/*.omg; do
        name=$(basename "$file" .omg)
        case "$name:$where" in lib:*|privileged:*|x86:*ARM*) continue ;; esac
        cat tests/raw/lib.omg "$file" > "$RAW_W/$name.omg"
        if ! out=$("$OMG_NATIVE" --emit-c --raw "$RAW_W/$name.omg" "$RAW_W/$name.c" 2>&1 &&
            "$@" "${raw_flags[@]}" -o "$RAW_W/$name.c.out" "$RAW_W/$name.c" -lgcc 2>&1); then
            fail "$name, through C on $where" "$out"
            continue
        fi
        out=$($runner "$RAW_W/$name.c.out" 2>&1; echo "exit $?")
        assert_eq "$name, through C on $where" "$(cat "tests/raw/$name.expected")" "$out"
    done
}

# raw_line <name> <expected> <runner> <program> <compiler...>: one that needs
# what only the back end for C has.
raw_line() {
    local name=$1 expected=$2 runner=$3 out; shift 3
    { cat tests/raw/lib.omg; printf '%s\n' "$1"; } > "$RAW_W/line.omg"; shift
    out=$("$OMG_NATIVE" --emit-c --raw "$RAW_W/line.omg" "$RAW_W/line.c" 2>&1 &&
        "$@" "${raw_flags[@]}" -o "$RAW_W/line" "$RAW_W/line.c" -lgcc 2>&1 && $runner "$RAW_W/line" 2>&1)
    assert_eq "$name" "$expected" "$out"
}
raw_x86_line='alloc count := 41
proc twice(v) { __asm1("incq (%0)", v) return __asm0("") }
proc main() {
    twice(__addr(count))
    __asm1("incq (%0)\n\tdecq (%0)", 0 + __addr(count) + 0)
    show("count", count + __asm0("nop"))
    return 0
}'
raw_arm_line='alloc count := 41
proc main() {
    __asm1("str xzr, [%0]", __addr(count))
    show("count", count)
    __msr("tpidr_el0", 40 + 2)
    show("thread", __mrs("tpidr_el0"))
    __asm0("isb")
    show("clock", __mrs("cntfrq_el0") > 1000000)
    return 0
}'

raw_arm=$(command -v aarch64-linux-gnu-gcc)
[ -n "$raw_arm" ] && command -v qemu-aarch64 >/dev/null || raw_arm=""
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64)
        if command -v cc >/dev/null; then
            raw_through_c "x86-64" "" cc
            raw_line "an instruction in the text of the program" "count 42" "" "$raw_x86_line" cc
        else
            echo "  (through C on x86-64 skipped: no cc)"
        fi ;;
    Linux-aarch64) raw_arm=cc ;;
    *) raw_arm="" ;;
esac
if [ -n "$raw_arm" ]; then
    raw_runner=qemu-aarch64
    [ "$raw_arm" = cc ] && raw_runner=""
    raw_through_c "64-bit ARM" "$raw_runner" "$raw_arm" -mno-outline-atomics
    raw_through_c "64-bit ARM, in the order of x86-64" "$raw_runner" "$raw_arm" -mno-outline-atomics -DRAW_ORDERED
    raw_line "instructions and system registers of ARM" "count 0
thread 42
clock 1" "$raw_runner" "$raw_arm_line" "$raw_arm" -mno-outline-atomics
else
    echo "  (64-bit ARM skipped: needs aarch64-linux-gnu-gcc and qemu-aarch64)"
fi
if [ -n "$raw_runs" ] && command -v cc >/dev/null; then
    raw_out=$("$OMG_NATIVE" --build --raw --target c "$RAW_W/hello.omg" "$RAW_W/hello.c.out" 2>&1 && "$RAW_W/hello.c.out" 2>&1)
    assert_eq "omg --build --raw --target c" "built: $RAW_W/hello.c.out
Hello from raw mode" "$raw_out"

    # Procs of raw mode in a C program, as a kernel has them.
    cat > "$RAW_W/user.c" <<'C'
#include <stdint.h>
#include <stdio.h>
uint64_t raw_globals(void), next(uint64_t), sum(uint64_t, uint64_t), end_of_program(void);
extern char __bss_start[];
int main(void) {
    uint32_t points[3][2] = {{1, 2}, {3, 4}, {5, 0xffffffff}};
    raw_globals();
    next(1);
    printf("%d %lld %d\n", (int)next(1), (long long)sum((uint64_t)points, 3), end_of_program() == (uint64_t)__bss_start);
    return 0;
}
C
    raw_out=$("$OMG_NATIVE" tests/raw/check/called.omg "$RAW_W/called.c" 2>&1 &&
        cc -w -O2 -ffreestanding -fno-strict-aliasing -Isrc/runtime -c -o "$RAW_W/called.o" "$RAW_W/called.c" 2>&1 &&
        cc -w -o "$RAW_W/user" "$RAW_W/user.c" "$RAW_W/called.o" 2>&1 && "$RAW_W/user" 2>&1)
    assert_eq "procs that a C program calls" "42 21474836489 1" "$raw_out"
fi

# Random procs with many variables, in loops and beside calls: the same ones
# as ordinary OMG have to give the same numbers.
raw_random() {
    local seed out=""
    for seed in "$@"; do
        "$OMG_NATIVE" tests/raw/check/random.omg "$seed" 60 plain > "$RAW_W/plain.omg"
        { cat tests/raw/lib.omg; "$OMG_NATIVE" tests/raw/check/random.omg "$seed" 60 raw; } > "$RAW_W/random.omg"
        "$OMG_NATIVE" "$RAW_W/plain.omg" > "$RAW_W/plain.out" 2>&1
        out+=$("$OMG_NATIVE" --build --raw "$RAW_W/random.omg" "$RAW_W/random" 2>&1 | grep -v '^built')
        out+=$("$RAW_W/random" 2>&1 | diff "$RAW_W/plain.out" - | head -5)
        if [ "$raw_runs" = linux-x64 ] && command -v qemu-aarch64 >/dev/null; then
            out+=$("$OMG_NATIVE" --build --raw --target linux-arm64 "$RAW_W/random.omg" "$RAW_W/random.arm" 2>&1 | grep -v '^built')
            out+=$(qemu-aarch64 "$RAW_W/random.arm" 2>&1 | diff "$RAW_W/plain.out" - | head -5 | sed 's/^/for ARM: /')
        fi
        if command -v cc >/dev/null; then
            out+=$("$OMG_NATIVE" --build --raw --target c "$RAW_W/random.omg" "$RAW_W/random.c.out" 2>&1 | grep -v '^built')
            out+=$("$RAW_W/random.c.out" 2>&1 | diff "$RAW_W/plain.out" - | head -5 | sed 's/^/through C: /')
        fi
        [ "$(wc -l < "$RAW_W/plain.out")" = 60 ] || out+="60 lines were expected"
        [ -n "$out" ] && { out="seed $seed: $out"; break; }
    done
    printf '%s' "$out"
}
if [ -n "$raw_runs" ]; then
    assert_eq "360 random procs keep their variables" "" "$(raw_random 1 2 3 4 5 6)"
fi

section "Raw mode: what only a kernel can run (tests/raw/check)"

raw_out=$("$OMG_NATIVE" tests/raw/check/encodings.omg "$RAW_W/privileged-linux-x64" 2>&1 | tr -d '\r')
assert_eq "privileged instructions have the right bytes" "17 of 17 as expected" "$raw_out"

if command -v aarch64-linux-gnu-as >/dev/null && command -v aarch64-linux-gnu-objcopy >/dev/null; then
    aarch64-linux-gnu-as -o "$RAW_W/arm64.o" tests/raw/check/arm64.s
    aarch64-linux-gnu-objcopy -O binary -j .text "$RAW_W/arm64.o" "$RAW_W/arm64.want"
    "$OMG_NATIVE" tests/raw/check/arm64.omg "$RAW_W/arm64.got"
    assert_eq "the longer pieces for ARM are what an assembler makes of them" \
        "$(od -An -tx4 "$RAW_W/arm64.want")" "$(od -An -tx4 "$RAW_W/arm64.got" 2>&1)"
fi

# vectors.omg has the whole compiler in it: a built one starts in no time.
if [ "$(omg_default_target)" != c ] &&
    "$OMG_NATIVE" --build tests/raw/check/vectors.omg "$RAW_W/vectors" >/dev/null 2>&1; then
    raw_out=$("$RAW_W/vectors" 2>&1 | tr -d '\r')
else
    raw_out=$("$OMG_NATIVE" tests/raw/check/vectors.omg 2>&1 | tr -d '\r')
fi
assert_eq "a kernel image has a stub for each of the 256 interrupt vectors" \
    "$(cat tests/raw/check/vectors.expected)" "$raw_out"

section "Raw mode: mistakes are reported, with their line"

# raw_error <name> <text the message must have> <program>
raw_error() {
    printf '%s\n' "$3" > "$RAW_W/wrong.omg"
    local out rc way
    for way in --build --emit-c; do
        out=$("$OMG_NATIVE" $way --raw "$RAW_W/wrong.omg" "$RAW_W/wrong" 2>&1)
        rc=$?
        case "$rc:$out" in
            0:*) fail "$1" "$way: it was built"; return ;;
            *Traceback*) fail "$1" "$way: $out"; return ;;
            *"$2"*) ;;
            *) fail "$1" "$way: $out"; return ;;
        esac
    done
    pass "$1"
}

raw_error "too few arguments" 'wrong.omg:2): an intrinsic is called with the wrong number' 'proc main() {
    __poke64(1)
    return 0
}'
raw_error "too few arguments, in a loop" 'wrong.omg:4): an intrinsic is called with the wrong number' 'proc main() {
    alloc i := 0
    loop i < 3 {
        __poke64(i)
        i := i + 1
    }
    return 0
}'
raw_error "too many arguments, in a loop" 'wrong.omg:4): an intrinsic is called with the wrong number' 'proc main() {
    alloc i := 0
    loop i < 3 {
        __cli(5)
        i := i + 1
    }
    return 0
}'
raw_error "too many arguments, in a return" 'wrong.omg:2): an intrinsic is called with the wrong number' 'proc main() {
    return __peek64(1, 2)
}'
raw_error "the address of something that is not a variable" 'wrong.omg:2): __addr needs the name of a variable' 'proc main() {
    return __addr(1 + 2)
}'
raw_error "a name that is no intrinsic" 'wrong.omg:2): call to the undefined proc __nope' 'proc main() {
    return __nope(1)
}'
raw_error "a statement raw mode does not have" 'wrong.omg:3): EMIT is not available in raw mode' 'proc main() {
    alloc a := 1
    emit a
    return 0
}'
raw_error "a type" 'wrong.omg:1): types are not available in raw mode' 'proc main(n: Int) {
    return n
}
'
raw_error "a builtin" 'wrong.omg:2): the builtin length is not available in raw mode' 'proc main() {
    return length("abc")
}'
raw_layout='alloc Part := __layout({a: 8, b: [2, 4]}, 16)
alloc Task := __layout({pid: 8, part: Part, next: "Nobody"})
proc f(t) {
    alloc a := Task(t)
'
raw_error "a layout whose size is not as stated" 'the top level (' 'alloc Task := __layout({pid: 8, port: 2}, 12)
proc main() { return 0 }'
raw_error "and it says which size it is" 'wrong.omg:1): the fields take 10 bytes, not 12' 'alloc Task := __layout({pid: 8, port: 2}, 12)
proc main() { return 0 }'
raw_error "a field of three bytes" 'the field port is not 1, 2, 4 or 8 bytes' 'alloc Task := __layout({port: 3})
proc main() { return 0 }'
raw_error "a layout from a variable" 'in a __layout, room is neither a layout nor a constant above it' 'alloc room := 5 + 3
alloc Task := __layout({name: [1, room]})
proc main() { return 0 }'
raw_error "a layout in a proc" 'wrong.omg:2): a dict (outside a __layout at the top level) is not available in raw mode' 'proc main() {
    alloc Task := __layout({pid: 8})
    return 0
}'
raw_error "a field that is not there" 'wrong.omg:5): Task has no field pad' "$raw_layout"'    return a.pad
}
proc main() { return f(0) }'
raw_error "a field of a plain address" 'wrong.omg:5): .pid needs an address with a layout' "$raw_layout"'    return t.pid
}
proc main() { return f(0) }'
raw_error "setting a field of a plain address" 'wrong.omg:5): .pid needs an address with a layout' "$raw_layout"'    t.pid := 1
    return 0
}
proc main() { return f(0) }'
raw_error "an index past the end" 'wrong.omg:5): there are only 4 here, from 0 on' "$raw_layout"'    return a.part.b[4]
}
proc main() { return f(0) }'
raw_error "an index of a plain address" 'wrong.omg:5): [i] needs the address of a list' "$raw_layout"'    return t[4]
}
proc main() { return f(0) }'
raw_error "setting a part of 16 bytes" 'wrong.omg:5): part is 16 bytes; copy them with __memcpy' "$raw_layout"'    a.part := t
    return 0
}
proc main() { return f(0) }'
raw_error "a pointer to a layout that is not there" 'wrong.omg:5): there is no layout Nobody' "$raw_layout"'    return a.next.pid
}
proc main() { return f(0) }'
raw_error "a variable that would be two things" 'wrong.omg:5): a is the address of Task elsewhere and of Part here' "$raw_layout"'    a := Part(t)
    return a.pid
}
proc main() { return f(0) }'
raw_error "a layout as a value" 'wrong.omg:5): Task is a layout, not a value' "$raw_layout"'    return Task + 1
}
proc main() { return f(0) }'
raw_error "no main" 'needs a proc main()' 'proc other() {
    return 0
}'

raw_out=$("$OMG_NATIVE" --build --raw --target windows-x64 "$RAW_W/wrong.omg" 2>&1)
assert_contains "only for Linux" "only linux-x64" "$raw_out"

raw_one_way() {
    printf 'proc main() {\n    %s\n    return 0\n}\n' "$3" > "$RAW_W/wrong.omg"
    raw_out=$("$OMG_NATIVE" $1 --raw "$RAW_W/wrong.omg" "$RAW_W/wrong" 2>&1) && raw_out="it was built"
    assert_contains "$2" "wrong.omg:2): ${4}" "$raw_out"
}
raw_one_way --build "an instruction as text, in machine code" '__asm0("nop")' "__asm0 is only there with --target c"
raw_one_way --emit-c "an instruction that is no text" '__asm0(5)' "__asm0 needs a string literal"
raw_one_way --emit-c "what only a kernel for x86-64 does" '__outb(128, 0)' "__outb is not available through C"

# Without --raw it would be a program that defines a few procs and ends.
printf 'proc main() {\n    __syscall(1, 1, "hello\\n", 6, 0, 0, 0)\n    return 0\n}\n' > "$RAW_W/forgot.omg"
raw_forgot() {
    raw_out=$("$OMG_NATIVE" "${@:2}" 2>&1) && raw_out="nothing was wrong: $raw_out"
    assert_contains "$1" "is a program in raw mode (it calls __syscall): omg --build --raw makes" "$raw_out"
}
raw_forgot "built without --raw" --build "$RAW_W/forgot.omg" "$RAW_W/forgot"
raw_forgot "written as C without --raw" --emit-c "$RAW_W/forgot.omg" "$RAW_W/forgot.c"
raw_forgot "written as JavaScript" --emit-js "$RAW_W/forgot.omg" "$RAW_W/forgot.js"
raw_forgot "run" "$RAW_W/forgot.omg"
raw_forgot "run on the interpreter" --vm "$RAW_W/forgot.omg"
