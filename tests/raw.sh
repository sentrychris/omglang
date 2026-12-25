#!/bin/bash
# Raw mode: the part of the language the x86-64 runtime and the OMG OS
# kernel are written in (docs/12-raw-mode.md). `omg --build --raw` turns
# such a program into a Linux executable, so what it does can be tested
# without an operating system under construction around it.
#
# Building works on every host. Running takes Linux on x86-64.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

RAW_W="$TMPDIR_TEST/raw"
mkdir -p "$RAW_W"

section "Raw mode: programs with no runtime (tests/raw)"

raw_runs=""
[ "$(uname -s)-$(uname -m)" = Linux-x86_64 ] && raw_runs=1

for raw_file in tests/raw/*.omg; do
    raw_name=$(basename "$raw_file" .omg)
    [ "$raw_name" = lib ] && continue
    cat tests/raw/lib.omg "$raw_file" > "$RAW_W/$raw_name.omg"
    raw_out=$("$OMG_NATIVE" --build --raw "$RAW_W/$raw_name.omg" "$RAW_W/$raw_name" 2>&1)
    if [ "$(file_magic "$RAW_W/$raw_name")" != 7f454c46 ]; then
        fail "$raw_name builds" "$raw_out"
    elif [ -z "$raw_runs" ]; then
        pass "$raw_name builds (not run here)"
    else
        raw_out=$("$RAW_W/$raw_name" 2>&1; echo "exit $?")
        assert_eq "$raw_name" "$(cat "tests/raw/$raw_name.expected")" "$raw_out"
    fi
done

# The program the manual starts with.
awk '/^```/ { if (on) exit } on { print } /^```omg/ { on = 1 }' docs/12-raw-mode.md > "$RAW_W/hello.omg"
raw_out=$("$OMG_NATIVE" --build --raw "$RAW_W/hello.omg" "$RAW_W/hello" 2>&1)
[ -n "$raw_runs" ] && raw_out=$("$RAW_W/hello" 2>&1)
assert_contains "the first program in docs/12-raw-mode.md" "${raw_runs:+Hello from raw mode}" "$raw_out"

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
        [ "$(wc -l < "$RAW_W/plain.out")" = 60 ] || out+="60 lines were expected"
        [ -n "$out" ] && { out="seed $seed: $out"; break; }
    done
    printf '%s' "$out"
}
if [ -n "$raw_runs" ]; then
    assert_eq "360 random procs keep their variables" "" "$(raw_random 1 2 3 4 5 6)"
fi

section "Raw mode: what only a kernel can run (tests/raw/check)"

raw_out=$("$OMG_NATIVE" tests/raw/check/encodings.omg "$RAW_W/privileged" 2>&1 | tr -d '\r')
assert_eq "privileged instructions have the right bytes" "17 of 17 as expected" "$raw_out"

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
    local out rc
    out=$("$OMG_NATIVE" --build --raw "$RAW_W/wrong.omg" "$RAW_W/wrong" 2>&1)
    rc=$?
    case "$rc:$out" in
        0:*) fail "$1" "it was built" ;;
        *Traceback*) fail "$1" "$out" ;;
        *"$2"*) pass "$1" ;;
        *) fail "$1" "$out" ;;
    esac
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
