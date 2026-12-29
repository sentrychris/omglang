#!/bin/bash
# The conformance corpus (tests/conformance/) on the native backends:
#
#   - the way omg runs it      bin/omg prog.omg
#                              (machine code in memory; the same as the
#                              next one in an omg built through C)
#   - the interpreter          bin/omg --vm prog.omg
#   - ahead-of-time compiled   bin/omg --build prog.omg out
#   - the same through C       bin/omg --build prog.omg out --target c
#                              (where --build does not already mean
#                              that, and a C compiler is installed)
#   - compiled to JavaScript   bin/omg --emit-js prog.omg out.js, run under node
#
# Every program in the corpus states what it must print, so each back
# end is judged against the same answer and, through it, against the
# others.
#
# The last section holds the few checks that only make sense for a
# native executable, such as running out of machine stack.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

CONF_DIR="$TMPDIR_TEST/conformance"
mkdir -p "$CONF_DIR"
source tests/conformance/check.sh

# work_for WAY FOLDER FILE: the line for tests/run_many.omg that runs a program this way.
work_for() {
    local dir="$2" f="$3" omg="$OMG_NATIVE" t=$'\t' prog="$2/prog${OMG_WINDOWS:+.exe}"
    case "$1" in
        run) echo "$dir$t$omg$t$f" ;;
        vm) echo "$dir$t$omg$t--vm$t$f" ;;
        covered) echo "$dir$t$omg$t--covered$t$dir/ran$t--std$t$f" ;;       # what `omg --cover` starts
        aot) echo "$dir$t$omg$t--build$t$f$t$prog$t;$t$prog" ;;
        aot_c) echo "$dir$t$omg$t--build$t$f$t$prog$t--target${t}c$t;$t$prog" ;;
        js) echo "$dir$t$omg$t--emit-js$t$f$t$dir/p.js$t;${t}node$t$dir/p.js" ;;
    esac
}

# run_many LIST: runs them, several at a time, by one program: hundreds of small ones that a shell starts take ten times
# as long on Windows.
run_many() { "$OMG_NATIVE" tests/run_many.omg "$1" "$(test_jobs)" "${OMG_TEST_LIMIT:-600}" || fail "$1 is run"; }

# run_of FOLDER: what it said is looked at next. Sets CONF_DIR and CONF_RC, and says how long it took.
run_of() {
    local seconds=0
    CONF_DIR="$1" CONF_RC="none"
    [ ! -e "$1/code" ] || read -r CONF_RC seconds < "$1/code"
    CHECK_AT=$((SECONDS - seconds))
}

# corpus WAY LABEL: the whole corpus one way.
corpus() {
    local way="$1" label="$2" f name all="$CONF_DIR"
    for f in tests/conformance/*.omg tests/conformance/fail/*.omg; do
        name=${f#tests/conformance/} name=${name%.omg}
        work_for "$way" "$all/$way/$name" "$f"
    done > "$all/$way.list"
    run_many "$all/$way.list"
    for f in tests/conformance/*.omg tests/conformance/fail/*.omg; do
        name=${f#tests/conformance/} name=${name%.omg}
        run_of "$all/$way/$name"
        [ "$way" != covered ] || [ -s "$CONF_DIR/ran.ran" ] || CONF_RC="$CONF_RC, and nothing says what ran"
        conformance_judge "$label" "$f"
    done
    CONF_DIR="$all"
}

section "Conformance: omg prog.omg"
if [ "$(omg_default_target)" = c ]; then
    echo "  (same as the next section: this omg interprets)"
else
    corpus run "run"
fi

section "Conformance: the interpreter"
corpus vm "interpreter"

section "Conformance: AOT"
corpus aot "AOT"

section "Conformance: watched by omg --cover"
corpus covered "watched"

# The C back end is the route to every system the x86-64 one does not
# cover, and a second opinion on it where it does.
section "Conformance: AOT through C"
if [ "$(omg_default_target)" = c ]; then
    echo "  (same as the section above: --build goes through C here)"
elif [ -z "$(omg_c_compiler)" ]; then
    echo "  (skipped: no C compiler installed)"
else
    corpus aot_c "AOT through C"
fi

section "Conformance: native JS back end"
if command -v node >/dev/null 2>&1; then
    corpus js "omg --emit-js"
else
    echo "  (skipped: node not installed)"
fi

# === Where an error is =========================================
# Some ninety programs in one that end with an error, each at the letter that is marked in
# it, every way: the line, the column and all calls of the traceback.
section "Conformance: where errors are"

PLACES=tests/places/errors.omg
places_ways="" places_many=$("$OMG_NATIVE" "$PLACES" | tr -d '\r')
# places_way NAME COMMAND...: all of them this way, beside the other ways.
places_way() {
    local dir="$CONF_DIR/places/$1" k
    places_ways="$places_ways $1"
    shift
    mkdir -p "$dir"
    for ((k = 0; k < places_many; k++)); do
        "$@" "$k" > /dev/null 2> "$dir/$k"
        echo "exit $?" >> "$dir/$k"
    done &
}
places_way interpreter "$OMG_NATIVE" --vm "$PLACES"
[ "$(omg_default_target)" = c ] || places_way run "$OMG_NATIVE" "$PLACES"
"$OMG_NATIVE" --build "$PLACES" "$CONF_DIR/places_aot" >/dev/null 2>&1
places_way AOT "$CONF_DIR/places_aot"
if [ "$(omg_default_target)" != c ] && [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build --target c "$PLACES" "$CONF_DIR/places_c" >/dev/null 2>&1
    places_way C "$CONF_DIR/places_c"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$PLACES" "$CONF_DIR/places.js" >/dev/null 2>&1
    places_way JavaScript node "$CONF_DIR/places.js"
fi
wait
# shellcheck disable=SC2086
out=$("$OMG_NATIVE" tests/places/compare.omg "$PLACES" "$CONF_DIR/places" $places_ways 2>&1 | tr -d '\r')
case "$out" in
    *" 0 wrong") pass "each error is where it is marked ($out)" ;;
    *) fail "each error is where it is marked" "$(head -n 40 <<< "$out")" ;;
esac

section "Conformance: no memory left"
places_ways=(interpreter "'$OMG_NATIVE' --vm tests/places/memory.omg")
[ "$(omg_default_target)" = c ] || places_ways+=(run "'$OMG_NATIVE' tests/places/memory.omg")
"$OMG_NATIVE" --build tests/places/memory.omg "$CONF_DIR/memory" >/dev/null 2>&1
places_ways+=(AOT "'$CONF_DIR/memory'")
if [ "$(omg_default_target)" != c ] && [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build --target c tests/places/memory.omg "$CONF_DIR/memory_c" >/dev/null 2>&1
    places_ways+=("AOT through C" "'$CONF_DIR/memory_c'")
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js tests/places/memory.omg "$CONF_DIR/memory.js" >/dev/null 2>&1
    places_ways+=(JavaScript "node '$CONF_DIR/memory.js' texts")
fi
out=$("$OMG_NATIVE" tests/places/limited.omg tests/places/memory.omg "${places_ways[@]}" 2>&1 | tr -d '\r')
case "$out" in
    *" 0 wrong") pass "the program ends and says where that was ($out)" ;;
    *) fail "the program ends and says where that was" "$(head -n 40 <<< "$out")" ;;
esac

# === In a coroutine ===================================================
# Each program once more, as the body of a proc: called as it is, and in a coroutine
# that stands still at the start of every proc and block (inside.awk). What it has on
# its stack, in `try` blocks and in variables that are shared must all be there when it goes
# on. Programs that do not fit into a proc are left out: classes with static fields, procs
# that are used above where they stand. (deep_values is about how deep a stack is.) Through C, which
# has to compile each, it is every fourth, and with OMG_TEST_EVERY=1 all of them.
section "Conformance: in a coroutine that stands still all the time"
INSIDE_WAYS="run vm aot_c js"
[ "$(omg_default_target)" != c ] || INSIDE_WAYS="run js"
[ -n "$(omg_c_compiler)" ] || INSIDE_WAYS="run vm js"
command -v node >/dev/null 2>&1 || INSIDE_WAYS="${INSIDE_WAYS% js}"
INSIDE_BROKEN=$'\n(SyntaxError|UndefinedIdentError|ModuleImportError)'
INSIDE="$CONF_DIR/inside" INSIDE_BEFORE=$TEST_COUNT
mkdir -p "$INSIDE"
cp -r tests/conformance/modules "$INSIDE/"
INSIDE_ALL=""
for f in tests/conformance/*.omg tests/conformance/fail/*.omg; do
    case "$f" in */coroutine* | */deep_values.omg) continue ;; esac
    # In a task co_rest() is an error.
    conf_text text "$f"
    [[ $'\n'"$text" == *$'\n''import "std/tasks"'* ]] || INSIDE_ALL="$INSIDE_ALL $f"
done
# shellcheck disable=SC2086
awk -v to="$INSIDE" -f tests/conformance/inside.awk $INSIDE_ALL
for f in $INSIDE_ALL; do
    name=${f##*/} name=${name%.omg}
    work_for run "$INSIDE/direct/$name" "$INSIDE/$name.direct.omg"
done > "$INSIDE/direct.list"
run_many "$INSIDE/direct.list"
INSIDE_NAMES=""
for f in $INSIDE_ALL; do
    name=${f##*/} name=${name%.omg}
    run_of "$INSIDE/direct/$name"
    conf_text text "$CONF_DIR/err"
    [[ $'\n'"$text" =~ $INSIDE_BROKEN ]] || INSIDE_NAMES="$INSIDE_NAMES $name"
done
for way in $INSIDE_WAYS; do
    names=""
    for name in $INSIDE_NAMES; do
        [ "$way" != aot_c ] || [ -n "${OMG_TEST_EVERY:-}" ] || [ $((${#name} % 4)) = 0 ] || continue
        names="$names $name"
        work_for "$way" "$INSIDE/$way/$name" "$INSIDE/$name.standing.omg"
    done > "$INSIDE/$way.list"
    CFLAGS=-O0 run_many "$INSIDE/$way.list"
    for name in $names; do
        run_of "$INSIDE/direct/$name"
        conf_text expected "$CONF_DIR/out" exactly
        expected="${expected}exit code $CONF_RC"
        run_of "$INSIDE/$way/$name"
        conf_text text "$CONF_DIR/out" exactly
        text="${text}exit code $CONF_RC"
        if [ "$text" = "$expected" ]; then pass "$name ($way)"; continue; fi
        fail "$name ($way)" "$(diff <(echo "$expected") <(echo "$text") | head -n 5)$(
            case "$CONF_RC" in 0 | 1) ;; *) tail -n 3 "$CONF_DIR/err" ;; esac)"
    done
done
CONF_DIR="$TMPDIR_TEST/conformance"
assert_eq "most programs could be tried that way" "yes" \
    "$([ $((TEST_COUNT - INSIDE_BEFORE)) -gt $((95 * $(echo ${INSIDE_WAYS/aot_c/} | wc -w))) ] && echo yes)"

# === Native-only behaviour ============================================
section "Conformance: native stack limits"

# Recursion deep enough to exhaust the machine stack used to kill an AOT
# binary with a segfault and no message. It is now an ordinary
# RuntimeError: reported with exit code 1 when nothing catches it...
cat > "$CONF_DIR/deep.omg" <<'OMG'
;;;omg
proc depth(n) {
    if n == 0 {
        return 0
    }
    return 1 + depth(n - 1)
}
emit depth(200)
emit depth(10000000)
emit "unreachable"
OMG
"$OMG_NATIVE" --build "$CONF_DIR/deep.omg" "$CONF_DIR/deep" >/dev/null 2>&1
out=$("$CONF_DIR/deep" 2>"$CONF_DIR/deep.err"); rc=$?
assert_eq "AOT: runaway recursion exits with code 1" "1" "$rc"
assert_eq "AOT: output before the overflow is kept" "200" "$out"
assert_eq "AOT: runaway recursion is a RuntimeError" \
    "RuntimeError: maximum recursion depth exceeded" \
    "$(tail -n 1 "$CONF_DIR/deep.err")"
assert_contains "and it is in the proc's first statement" "line 3, column 8, in depth" \
    "$(tail -n 2 "$CONF_DIR/deep.err" | head -n 1)"
if command -v cc >/dev/null 2>&1; then
    # Of a call at the end of a proc the C compiler makes a loop.
    sed -e 's/return 1 + depth(n - 1)/return depth(n - 1) + depth(n - 2)/' -e '/depth(200)/d' "$CONF_DIR/deep.omg" > "$CONF_DIR/deep_c.omg"
    "$OMG_NATIVE" --build --target c "$CONF_DIR/deep_c.omg" "$CONF_DIR/deep_c" >/dev/null 2>&1
    "$CONF_DIR/deep_c" >/dev/null 2>"$CONF_DIR/deep.err"
    assert_contains "the same through C" "line 3, column 8, in depth
RuntimeError: maximum" "$(tail -n 2 "$CONF_DIR/deep.err")"
fi

# ...and catchable, after which the program carries on with a usable
# stack.
cat > "$CONF_DIR/deep_caught.omg" <<'OMG'
;;;omg
proc depth(n) {
    if n == 0 {
        return 0
    }
    return 1 + depth(n - 1)
}
try {
    emit depth(10000000)
} except err {
    emit err
}
emit depth(200)
OMG
"$OMG_NATIVE" --build "$CONF_DIR/deep_caught.omg" "$CONF_DIR/deep_caught" >/dev/null 2>&1
assert_stdout "AOT: runaway recursion can be caught" \
    "RuntimeError: maximum recursion depth exceeded
200" \
    "$CONF_DIR/deep_caught"

# The interpreter keeps its call stack on the heap, so the same depth
# that stops an AOT binary is fine there. (100,000 levels took minutes
# before the VM's stacks grew by doubling.)
cat > "$CONF_DIR/deep_ok.omg" <<'OMG'
;;;omg
proc depth(n) {
    if n == 0 {
        return 0
    }
    return 1 + depth(n - 1)
}
emit depth(100000)
OMG
assert_stdout "interpreter: 100,000-deep recursion" "100000" \
    "$OMG_NATIVE" --vm "$CONF_DIR/deep_ok.omg"

# === What the x86-64 runtime is stricter about =========================
# A sum, difference or product that does not fit in 64 bits is a
# ValueError there (C wraps round, JavaScript goes on as a float), a
# list or nothing in arithmetic is a TypeError, and so is a Bool in an
# ordering. The back end guesses that the operands of arithmetic in a
# loop are whole numbers, so these are also the cases where its guess
# is right about the kind and the result still has to be refused.
section "Conformance: x86-64 strictness"
case "$(omg_default_target)" in
linux-*|windows-*|macos-*)
cat > "$CONF_DIR/strict.omg" <<'OMG'
;;;omg
proc kind(err) {
    alloc s := "" + err
    alloc i := 0
    loop i < length(s) {
        if s[i] == ":" {
            return s[0:i]
        }
        i := i + 1
    }
    return s
}
proc nothing() {
}
alloc nil := nothing()

alloc BIG := 9223372036854775807

proc grow(start, step, n) {
    alloc v := start
    alloc i := 0
    alloc msg := "fits"
    try {
        loop i < n {
            v := v + step
            i := i + 1
        }
    } except err {
        msg := kind(err)
    }
    return [v, i, msg]
}
emit grow(1, 1, 5)
emit grow(BIG - 3, 1, 5)
emit grow(0 - BIG, -1, 5)

proc scale(start, n) {
    alloc v := start
    alloc i := 0
    alloc msg := "fits"
    try {
        loop i < n {
            v := v * 1024
            i := i + 1
        }
    } except err {
        msg := kind(err)
    }
    return [v, i, msg]
}
emit scale(3, 4)
emit scale(3, 9)
emit scale(-3, 9)

proc negate(x) {
    try {
        return 0 - x - 1
    } except err {
        return kind(err)
    }
}
emit [negate(5), negate(BIG), negate(0 - BIG), negate(0 - BIG - 1)]

# What only this runtime refuses: a list or nothing in arithmetic, and
# a Bool in an ordering.
proc total_safe(xs) {
    alloc acc := 0
    alloc bad := 0
    alloc i := 0
    loop i < length(xs) {
        try {
            acc := acc + xs[i] * 2
        } except err {
            bad := bad + 1
        }
        i := i + 1
    }
    return [acc, bad]
}
emit total_safe([1, nil, 3, [4], 5])

proc bump_all(xs) {
    alloc out := []
    alloc i := 0
    loop i < length(xs) {
        try {
            append(out, xs[i] + 1)
        } except err {
            append(out, kind(err))
        }
        i := i + 1
    }
    return out
}
emit bump_all([10, [1], nil, 2.5])

proc count_below(xs, limit) {
    alloc n := 0
    alloc i := 0
    loop i < length(xs) {
        try {
            if xs[i] < limit {
                n := n + 1
            }
        } except err {
            n := n + 100
        }
        i := i + 1
    }
    return n
}
emit count_below([1, nil, 9, true, 2], 5)
OMG
strict_expected="[6, 5, \"fits\"]
[9223372036854775807, 3, \"ValueError\"]
[-9223372036854775808, 1, \"ValueError\"]
[3298534883328, 4, \"fits\"]
[3458764513820540928, 6, \"ValueError\"]
[-3458764513820540928, 6, \"ValueError\"]
[-6, -9223372036854775808, 9223372036854775806, \"ValueError\"]
[18, 2]
[11, \"TypeError\", \"TypeError\", 3.5]
202"
assert_stdout "strict arithmetic (interpreter)" "$strict_expected" \
    "$OMG_NATIVE" --vm "$CONF_DIR/strict.omg"
"$OMG_NATIVE" --build "$CONF_DIR/strict.omg" "$CONF_DIR/strict" >/dev/null 2>&1
assert_stdout "strict arithmetic (AOT)" "$strict_expected" \
    "$CONF_DIR/strict"
;;
*)
    echo "  (skipped: --build goes through C here)"
;;
esac
