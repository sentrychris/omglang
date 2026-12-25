#!/bin/bash
# Raw mode through C (tools/rg35xxsp/raw-c.omg), for processors without a
# machine code back end: the programs of tests/raw have to print the same
# as when `omg --build --raw` builds them. On x86-64 and, where a compiler
# and an emulator for it are installed, on 64-bit ARM.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

RAWC_W="$TMPDIR_TEST/raw-c"
mkdir -p "$RAWC_W"

section "Raw mode through C"

if [ "$(uname -s)" != Linux ]; then
    echo "  (skipped: the programs are for Linux)"
    end_suite
fi
if ! rawc_out=$("$OMG_NATIVE" --build tools/rg35xxsp/raw-to-c.omg "$RAWC_W/raw-to-c" 2>&1); then
    fail "the translator builds" "$rawc_out"
    end_suite
fi
pass "the translator builds"

RAWC_FLAGS=(-ffreestanding -fno-builtin -fno-strict-aliasing -fno-stack-protector -nostdlib -static -w -Itools/rg35xxsp)

# rawc_programs <what> <what runs them, or ""> <compiler and its options...>
rawc_programs() {
    local what=$1 runner=$2 name src out; shift 2
    for src in tests/raw/*.omg; do
        name=$(basename "$src" .omg)
        case $name in lib|privileged) continue ;; esac      # the second is only about x86-64
        cat tests/raw/lib.omg "$src" > "$RAWC_W/$name.omg"
        # fxsave is an instruction of x86-64.
        [[ $what == "64-bit ARM"* ]] &&
            sed -i 's/^    state()$/    show("mxcsr", 8064)\n    show("changed", 7936)/' "$RAWC_W/$name.omg"
        if ! out=$("$RAWC_W/raw-to-c" "$RAWC_W/$name.c" "$RAWC_W/$name.omg" 2>&1 &&
            "$@" "${RAWC_FLAGS[@]}" -o "$RAWC_W/$name" "$RAWC_W/$name.c" 2>&1); then
            fail "$name on $what" "$out"
            continue
        fi
        out=$($runner "$RAWC_W/$name" 2>&1; echo "exit $?")
        assert_eq "$name on $what" "$(cat "tests/raw/$name.expected")" "$out"
    done
}

case "$(uname -m)" in
    x86_64) rawc_programs "x86-64" "" cc -O2 -fno-tree-loop-distribute-patterns ;;
    aarch64) rawc_programs "64-bit ARM" "" cc -O2 -fno-tree-loop-distribute-patterns -mno-outline-atomics ;;
esac
if command -v aarch64-linux-gnu-gcc > /dev/null && command -v qemu-aarch64 > /dev/null; then
    rawc_programs "64-bit ARM" qemu-aarch64 aarch64-linux-gnu-gcc -O2 -fno-tree-loop-distribute-patterns -mno-outline-atomics
    # As the kernel for the handheld is built, for several cores.
    rawc_programs "64-bit ARM, in order" qemu-aarch64 aarch64-linux-gnu-gcc -O2 -fno-tree-loop-distribute-patterns -mno-outline-atomics -DRAW_ORDERED
elif [ "$(uname -m)" != aarch64 ]; then
    echo "  (64-bit ARM skipped: needs aarch64-linux-gnu-gcc and qemu-aarch64)"
fi

section "Raw mode through C: mistakes are reported, with their line"

rawc_error() {
    printf '%s\n' "$3" > "$RAWC_W/wrong.omg"
    local out rc
    out=$("$RAWC_W/raw-to-c" "$RAWC_W/wrong.c" "$RAWC_W/wrong.omg" 2>&1)
    rc=$?
    case "$rc:$out" in
        0:*) fail "$1" "it was built" ;;
        *"$2"*) pass "$1" ;;
        *) fail "$1" "$out" ;;
    esac
}

rawc_error "too few arguments" 'wrong.omg:2): an intrinsic is called with the wrong number' 'proc main() {
    __poke64(1)
    return 0
}'
rawc_error "a builtin" 'wrong.omg:2): the builtin length is not available in raw mode' 'proc main() {
    return length("abc")
}'
rawc_error "a name that is no intrinsic" 'wrong.omg:2): call to the undefined proc __nope' 'proc main() {
    return __nope(1)
}'
rawc_error "a field that is not there" 'Task has no field pad' 'alloc Task := __layout({pid: 8})
proc main() {
    alloc a := Task(0)
    return a.pad
}'
rawc_error "what only Windows has" 'wrong.omg:2): __import is not available through C' 'proc main() {
    return __import("ExitProcess")
}'
