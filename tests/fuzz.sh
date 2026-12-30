#!/bin/bash
# Fuzzing, the short and repeatable part of it. Every program here comes
# from a fixed seed, so a failure is the same on every machine and every
# time. tests/fuzz/README.md says how to look for new ones by hand.
#
#   - the fuzzer's own reference interpreter against the conformance
#     corpus, whose answers are stated, and with it the standard library
#   - damaged copies of real programs through the compiler, the back
#     ends and the formatter
#   - random programs every way, each held to the reference, and with them
#     programs that are nothing but loops over lists, and some in which the
#     kinds of all values are certain
#   - random programs of tasks, which say by themselves whether what std/tasks
#     promises has held
#   - the differences in tests/fuzz/known: a fixed one has to be deleted

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

FUZZ_DIR="$TMPDIR_TEST/fuzz"
mkdir -p "$FUZZ_DIR"

# fuzz_start ID ARGS...: one run of the fuzzer, in the background and in
# a folder of its own. fuzz_result ID NAME waits for it and reports. The
# fuzzer says what it found, with the seed or the file to find it again.
fuzz_start() {
    local id="$1"
    shift
    (
        "$FUZZ_DIR/fuzz" "$@" --omg "$OMG_NATIVE" --dir "$FUZZ_DIR/$id" >"$FUZZ_DIR/$id.log" 2>&1
        echo $? >"$FUZZ_DIR/$id.rc"
    ) &
    eval "FUZZ_PID_$id=$!"
}

fuzz_result() {
    local id="$1" name="$2" pid="FUZZ_PID_$1" out
    wait "${!pid}"
    out=$(tr -d '\r' <"$FUZZ_DIR/$id.log")
    if [ "$(cat "$FUZZ_DIR/$id.rc")" = 0 ]; then
        pass "$name ($(printf '%s\n' "$out" | grep -v '^  ' | tail -n 1))"
    else
        fail "$name" "$(printf '%s\n' "$out" | head -n 40)"
    fi
}

section "Fuzz"

if "$OMG_NATIVE" --build tests/fuzz/fuzz.omg "$FUZZ_DIR/fuzz" >"$FUZZ_DIR/build.log" 2>&1; then
    pass "the fuzzer builds"
    fuzz_out=$("$OMG_NATIVE" tests/fuzz/mistakes.omg --texts 2>&1)
    assert_eq "the mistakes to put in on purpose fit the toolchain" "exit 0" "${fuzz_out:+$fuzz_out
}exit $?"

    FUZZ_CORPUS=(tests/conformance/*.omg std/*.omg)
    # The C compiler takes seconds for each of these programs, 20 of them
    # at -O1, so that way gets fewer programs and no optimisation. Where
    # --build goes through C too there is nothing else to be had from it.
    FUZZ_WAYS=vm,check,fmt
    FUZZ_C=""
    FUZZ_CC="$(omg_c_compiler) $QUICK_C_FLAGS -w"
    FUZZ_LIBS="-lm -ldl"
    # The same as build_c in src/omg.omg uses there.
    [ -z "$OMG_WINDOWS" ] || FUZZ_LIBS="-static -lm -lws2_32"
    [ -z "$(omg_c_compiler)" ] || FUZZ_C=c
    if command -v node >/dev/null 2>&1; then
        FUZZ_WAYS="$FUZZ_WAYS,js"
    else
        echo "  (JavaScript skipped: node not installed)"
    fi
    if [ "$(omg_default_target)" = c ]; then
        # omg and the fuzzer are programs built through C here, so the VM
        # and the reference do single operations as the C runtime does.
        # There is then nothing to learn from comparing the VM with C.
        FUZZ_KNOWN="$FUZZ_WAYS"
    else
        FUZZ_WAYS="$FUZZ_WAYS,built"
        FUZZ_KNOWN="$FUZZ_WAYS${FUZZ_C:+,$FUZZ_C}"
    fi

    fuzz_start corpus corpus "${FUZZ_CORPUS[@]}"
    fuzz_start damaged syntax tests/conformance/*.omg std/*.omg examples/*.omg \
        --seed 1 --count 1200 --slow 60000
    fuzz_start random programs --seed 1 --count 60 --ways "$FUZZ_WAYS"
    fuzz_start loops programs --seed 1 --count 50 --loops 20 --ways "$FUZZ_WAYS"
    fuzz_start sure programs --seed 1 --count 60 --sure 1 --ways "$FUZZ_WAYS"
    fuzz_start fields programs --seed 1 --count 60 --fields 4 --ways "$FUZZ_WAYS"
    fuzz_start typed programs --seed 1 --count 60 --typed 3 --ways "$FUZZ_WAYS"
    fuzz_start coroutines programs --seed 1 --count 60 --coroutines 1 --ways "$FUZZ_WAYS"
    fuzz_start newer programs --seed 1 --count 60 --with operators,generators,keys,names,cases --ways "$FUZZ_WAYS"
    fuzz_start imports programs --seed 1 --count 60 --imports 4 --ways "$FUZZ_WAYS"
    fuzz_start small programs --seed 1 --count 60 --small 1 --ways "$FUZZ_WAYS"
    # These need no reference: they look at each group, channel and time limit themselves.
    FUZZ_TASKS="--vm"
    ! command -v node >/dev/null 2>&1 || FUZZ_TASKS="--vm --js"
    mkdir -p "$FUZZ_DIR/tasks"
    (
        "$OMG_NATIVE" tests/fuzz/tasks.omg "$OMG_NATIVE" "$FUZZ_DIR/tasks" 1 60 $FUZZ_TASKS >"$FUZZ_DIR/tasks.log" 2>&1
        echo $? >"$FUZZ_DIR/tasks.rc"
    ) &
    FUZZ_PID_tasks=$!
    fuzz_result corpus "the reference gives the corpus's stated answers"
    if [ -n "$FUZZ_C" ]; then
        fuzz_start through_c programs --seed 1001 --count 12 --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
        fuzz_start loops_c programs --seed 1001 --count 8 --loops 20 --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
        fuzz_start sure_c programs --seed 1001 --count 8 --sure 1 --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
        fuzz_start fields_c programs --seed 1001 --count 8 --fields 4 --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
        fuzz_start typed_c programs --seed 1001 --count 8 --typed 3 --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
        fuzz_start coroutines_c programs --seed 1001 --count 8 --coroutines 1 --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
        fuzz_start newer_c programs --seed 1001 --count 8 --with operators,generators,keys,names,cases --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
        fuzz_start imports_c programs --seed 1001 --count 8 --imports 4 --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
    fi
    fuzz_result tasks "random programs of tasks: what std/tasks promises has held"
    fuzz_result damaged "damaged programs get a proper error, never a crash"
    fuzz_start known known --ways "$FUZZ_KNOWN" --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
    fuzz_result random "random programs: $FUZZ_WAYS agree with the reference"
    fuzz_result loops "random loops over lists: $FUZZ_WAYS agree with the reference"
    fuzz_result sure "random programs of certain kinds: $FUZZ_WAYS agree with the reference"
    fuzz_result fields "random programs with many fields: $FUZZ_WAYS agree with the reference"
    fuzz_result typed "random programs with types of fields: $FUZZ_WAYS agree with the reference"
    fuzz_result coroutines "random programs with coroutines: $FUZZ_WAYS agree with the reference"
    fuzz_result newer "random programs with operators, generators, arguments with names and tests in cases: $FUZZ_WAYS agree with the reference"
    fuzz_result imports "random files that import each other: $FUZZ_WAYS agree with the reference"
    fuzz_result small "random programs of small procs: $FUZZ_WAYS agree with the reference"
    if [ -n "$FUZZ_C" ]; then
        fuzz_result through_c "random programs through C, the same"
        fuzz_result loops_c "random loops through C, the same"
        fuzz_result sure_c "programs of certain kinds through C, the same"
        fuzz_result fields_c "programs with many fields through C, the same"
        fuzz_result typed_c "programs with types of fields through C, the same"
        fuzz_result coroutines_c "programs with coroutines through C, the same"
        fuzz_result newer_c "programs with operators, generators and arguments with names through C, the same"
        fuzz_result imports_c "files that import each other through C, the same"
    else
        echo "  (through C skipped: no C compiler installed)"
    fi
    fuzz_result known "every file in tests/fuzz/known is still needed"
else
    fail "the fuzzer builds" "$(tail -n 5 "$FUZZ_DIR/build.log")"
fi
