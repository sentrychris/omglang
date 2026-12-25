#!/bin/bash
# Fuzzing, the short and repeatable part of it. Every program here comes
# from a fixed seed, so a failure is the same on every machine and every
# time. tests/fuzz/README.md says how to look for new ones by hand.
#
#   - the fuzzer's own reference interpreter against the conformance
#     corpus, whose answers are stated
#   - damaged copies of real programs through the compiler, the back
#     ends and the formatter
#   - random programs every way, each held to the reference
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

    # syntax_ergonomics has a proc inside an f-string, and the parser
    # numbers the lines in there from the string's own first line, which
    # makes the printed program differ in line numbers and nothing else.
    FUZZ_CORPUS=()
    for f in tests/conformance/*.omg std/*.omg; do
        [ "$f" = tests/conformance/syntax_ergonomics.omg ] || FUZZ_CORPUS+=("$f")
    done
    # The C compiler takes seconds for each of these programs, 20 of them
    # at -O1, so that way gets fewer programs and no optimisation. Where
    # --build goes through C too there is nothing else to be had from it.
    FUZZ_WAYS=vm,check,fmt
    FUZZ_C=""
    FUZZ_CC="$(omg_c_compiler) -O0 -w"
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
        # There is then nothing to learn from comparing the VM with C, and
        # a Float `%` can have another last digit than in JavaScript
        # (docs/agents/known-issues.md), which Linux and Windows check.
        FUZZ_KNOWN="$FUZZ_WAYS"
        FUZZ_WAYS=vm,check,fmt
    else
        FUZZ_WAYS="$FUZZ_WAYS,built"
        FUZZ_KNOWN="$FUZZ_WAYS${FUZZ_C:+,$FUZZ_C}"
    fi

    fuzz_start corpus corpus "${FUZZ_CORPUS[@]}"
    fuzz_start damaged syntax tests/conformance/*.omg std/*.omg examples/*.omg \
        --seed 1 --count 1200 --slow 60000
    fuzz_start random programs --seed 1 --count 60 --ways "$FUZZ_WAYS"
    fuzz_result corpus "the reference gives the corpus's stated answers"
    if [ -n "$FUZZ_C" ]; then
        fuzz_start through_c programs --seed 1001 --count 12 --ways c --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
    fi
    fuzz_result damaged "damaged programs get a proper error, never a crash"
    fuzz_start known known --ways "$FUZZ_KNOWN" --cc "$FUZZ_CC" --libs "$FUZZ_LIBS"
    fuzz_result random "random programs: $FUZZ_WAYS agree with the reference"
    if [ -n "$FUZZ_C" ]; then
        fuzz_result through_c "random programs through C, the same"
    else
        echo "  (through C skipped: no C compiler installed)"
    fi
    fuzz_result known "every file in tests/fuzz/known is still needed"
else
    fail "the fuzzer builds" "$(tail -n 5 "$FUZZ_DIR/build.log")"
fi
