#!/bin/bash
# Regression tests for specific bugs we've fixed. Each test exists
# because the bug was real, was caught (often painfully), and needs
# to stay fixed. Run via every applicable path.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

# === control_flow_in_try ==============================================
# Bug: `return`, `break`, and tail calls inside a `try` block didn't
# emit POP_BLOCK before exiting, leaving a stale SETUP_EXCEPT on the
# block stack. A *later* panic would then unwind to the dead handler
# and produce VmInvariant errors elsewhere in the program.
#
# The regression test has been part of the repo for a while; we just
# wire it through every path here.

section "Regression: control flow inside try"

CFT="$REPO_ROOT/tests/regression/control_flow_in_try.omg"
expected_cft=$(tr -d '\r' < "$REPO_ROOT/tests/regression/control_flow_in_try.expected")

assert_stdout "control_flow_in_try via native interpreted" "$expected_cft" \
    "$OMG_NATIVE" --vm "$CFT"

# AOT path
"$OMG_NATIVE" --build "$CFT" "$TMPDIR_TEST/cft-aot" >/dev/null 2>&1
assert_stdout "control_flow_in_try via native AOT" "$expected_cft" \
    "$TMPDIR_TEST/cft-aot"

# === PUSH_FLOAT decoding in compile_source ============================
# Bug: the OMG compiler emits `PUSH_FLOAT` with the f64's i64 bit
# pattern as the payload; bytecode decoders convert via bits_to_float.
# When `compile_source` returns code straight to the VM (no serialise/
# parse round-trip), that decode never happens, and PUSH_FLOAT pushes
# an int instead of a float. The unified `omg` driver hit this on
# every program with float literals.

section "Regression: float-bits decoding"

cat > "$TMPDIR_TEST/floats_smoke.omg" <<'EOF'
;;;omg
emit 1.5 + 2.5
emit sqrt(2)
emit 10 / 3.0
EOF

# Run via every path.
expected="4.0
1.4142135623730951
3.3333333333333335"

assert_stdout "floats: native interpreted" "$expected" \
    "$OMG_NATIVE" --vm "$TMPDIR_TEST/floats_smoke.omg"

"$OMG_NATIVE" --build "$TMPDIR_TEST/floats_smoke.omg" "$TMPDIR_TEST/floats_aot" >/dev/null
assert_stdout "floats: AOT binary" "$expected" \
    "$TMPDIR_TEST/floats_aot"

# === args[0] semantics across all paths ===============================
# Documented behaviour: args[0] is the user-typed path when `omg` runs
# a program, and the binary's own path for a built one.
# Earlier the native subprocess driver leaked tempfile paths through
# args[0], breaking programs that printed "usage: " + args[0].

section "Regression: args[0] semantics"

cat > "$TMPDIR_TEST/argv0.omg" <<'EOF'
;;;omg
emit args[0]
EOF

# Native unified omg: same — source path the user typed (NOT a tempfile).
out=$("$OMG_NATIVE" "$TMPDIR_TEST/argv0.omg")
assert_eq "args[0] via native = source path (not a tempfile)" \
    "$TMPDIR_TEST/argv0.omg" "$out"

# AOT binary: args[0] is the binary's own path.
"$OMG_NATIVE" --build "$TMPDIR_TEST/argv0.omg" "$TMPDIR_TEST/argv0-aot" >/dev/null
out=$("$TMPDIR_TEST/argv0-aot")
assert_program_path "args[0] via AOT = binary path" \
    "$TMPDIR_TEST/argv0-aot" "$out"

# === Error format: no doubled "RuntimeError:" prefix ==================
# Bug: vm.omg's panic-display path produced "RuntimeError:
# UndefinedIdentError: x" (doubled prefix) because vm_lookup called
# panic() and the host's panic-display added another "RuntimeError:"
# on top. Now stripped in step()'s except handler.

section "Regression: no doubled RuntimeError prefix"

cat > "$TMPDIR_TEST/undef_caught.omg" <<'EOF'
;;;omg
try {
    emit undefined_xyz
} except err {
    emit "caught: " + err
}
alloc undefined_xyz := 1
EOF

# Should emit a SINGLE prefix: "UndefinedIdentError: undefined_xyz".
# The fix lives in vm.omg's step() handler; only the bytecode-VM paths
# (omg --vm) exercise it. The built paths have no such wrapper;
# tests/conformance/undefined_names.omg covers them.
expected="caught: UndefinedIdentError: undefined_xyz has no value yet"
assert_stdout "no doubled prefix: native interpreted" "$expected" \
    "$OMG_NATIVE" --vm "$TMPDIR_TEST/undef_caught.omg"

# === ;;;omg header is optional ========================================
# Bug: the README and several docs claimed the `;;;omg` header was
# required and the compiler would refuse a file without it. Actually
# the lexer just strips it if present.

section "Regression: ;;;omg header is optional"

cat > "$TMPDIR_TEST/no_header.omg" <<'EOF'
emit "no header here"
EOF

assert_stdout "no header via native" "no header here" \
    "$OMG_NATIVE" "$TMPDIR_TEST/no_header.omg"

# === Output buffering: stderr after stdout ============================
# Bug: native binaries used C's default block-buffered stdout when
# piped, causing stderr (unbuffered) to "jump" ahead of stdout in the
# merged output. A test program that printed N emits then errored
# would show the error BEFORE the emits. Now `setvbuf(stdout, _IOLBF)`
# is called at startup so stdout line-buffers like Rust's println!.

section "Regression: stdout/stderr ordering"

cat > "$TMPDIR_TEST/buffer_order.omg" <<'EOF'
;;;omg
emit "first"
emit "second"
emit "third"
panic("boom")
EOF

# When merged with 2>&1, the stderr traceback should come AFTER all
# the stdout emits — i.e. setvbuf(stdout, _IOLBF) is doing its job.
# The traceback prefix landed in 0x000200 (v2 .omgb format); before
# that the test compared against a bare `Kind: msg` line.
"$OMG_NATIVE" --build "$TMPDIR_TEST/buffer_order.omg" "$TMPDIR_TEST/buffer-aot" >/dev/null
actual=$("$TMPDIR_TEST/buffer-aot" 2>&1)
expected="first
second
third
Traceback (most recent call last):
  File \"buffer_order.omg\", line 5, column 1, in <top-level>
RuntimeError: boom"
assert_eq "AOT stdout flushes before stderr" "$expected" "$actual"

# === Self-host: compiler.omg compiles itself byte-identically =========
# A core invariant: the compiler gives the same bytes for its own
# source every time it is asked. (tests/parity.sh has the stronger
# check, the compiler running on the OMG-written VM.)

section "Regression: compiler.omg fixed point"

"$OMG_NATIVE" --compile src/compiler.omg "$TMPDIR_TEST/cmp-1.omgb"
"$OMG_NATIVE" --compile src/compiler.omg "$TMPDIR_TEST/cmp-2.omgb"
if [ -s "$TMPDIR_TEST/cmp-1.omgb" ] && cmp -s "$TMPDIR_TEST/cmp-1.omgb" "$TMPDIR_TEST/cmp-2.omgb"; then
    pass "compiler.omg compiles to the same bytes twice"
else
    fail "compiler.omg byte-identical" \
         "two compiles of compiler.omg produced different bytecode"
fi

# === Compile-source uses no ambient state =============================
# Bug we *almost* hit: compiler.omg has module-level state
# (cc_code, cc_funcs, etc.). Without explicit reset between
# compile_source calls, leftover state from a previous compile would
# corrupt the next. compile_reset() exists for this.

section "Regression: compile_source isolates state"

# Place the test program in src/ so the relative `import
# "compiler.omg"` resolves against src/compiler.omg.
cat > "$REPO_ROOT/src/_two_progs_test.omg" <<'EOF'
;;;omg
import "compiler.omg" as cc

# Compile two structurally-identical programs through compile_source.
# If module state leaks (e.g. cc_code accumulates between calls), the
# second compile produces longer bytecode than the first. With proper
# isolation via compile_reset(), the two should match in length.
cc.compile_reset()
alloc a := cc.compile_source(";;;omg\nemit \"first\"\n", "<a>")
cc.compile_reset()
alloc b := cc.compile_source(";;;omg\nemit \"second\"\n", "<b>")

emit "len_a: " + length(a[0])
emit "len_b: " + length(b[0])
EOF

actual=$("$OMG_NATIVE" "$REPO_ROOT/src/_two_progs_test.omg" 2>&1)
rm -f "$REPO_ROOT/src/_two_progs_test.omg"
# The two programs are structurally identical, so their bytecode
# lengths must match. Specific lengths can change with compiler
# tweaks; we only assert equality.
len_a=$(echo "$actual" | sed -n 's/^len_a: //p')
len_b=$(echo "$actual" | sed -n 's/^len_b: //p')
if [ -n "$len_a" ] && [ "$len_a" = "$len_b" ]; then
    pass "compile_source: identical programs produce same-length bytecode (len=$len_a)"
else
    fail "compile_source: state isolation" \
         "len_a=$len_a len_b=$len_b ($actual)"
fi

# === Closure-as-arg across module boundary ================================
# Two related bugs hit while building tools/db (omgdb), where exec.omg
# needed to pass an alloc-page closure to btree.btree_insert across
# the module boundary:
#
# Bug 1 (VM half — vm.rs / vm.omg): the compiler mangles names with
# `__mod_N__` for module isolation, so the nested-proc body lives in
# the funcs table under e.g. `__mod_1__capt`. MakeFunc bound the env
# entry under that mangled key, but `Load("capt")` (the source-level
# reference) used the bare name. UndefinedIdentError.
#
# Bug 2 (AOT half — omg_rt.h's omg_dict_keys + native-c.omg's
# MAKE_FUNC emitter):
#   (a) omg_dict_keys returned aliases into the dict's owned key
#       storage. When the dict was freed, the list of returned keys
#       dangled; the captured_list inside the back end's analyze
#       step ended up containing freed memory, so the wrong variable
#       got marked as captured.
#   (b) The MAKE_FUNC C-emission only assigned to the mangled C
#       variable; cross-module Load(bare) read a different,
#       never-assigned variable and saw omg_none() — surfacing as
#       "cannot call non-function value".
#
# Both halves are fixed; this regression locks them down across
# native interpreter AND AOT.

section "Regression: nested-closure-as-arg across module boundary"

cat > "$REPO_ROOT/src/_closure_mod_lib.omg" <<'OMG_LIB'
;;;omg
proc invoke_zero_arg(f) {
    return f()
}
proc identity(x) {
    return x
}
proc apply_with_closure(seed) {
    proc capt() {
        return identity(seed) + 1
    }
    return invoke_zero_arg(capt)
}
OMG_LIB

cat > "$TMPDIR_TEST/closure_mod_main.omg" <<MAIN_EOF
;;;omg
import "$REPO_ROOT/src/_closure_mod_lib.omg" as lib
emit lib.apply_with_closure(41)
MAIN_EOF

# All three paths must produce 42 (41 + 1 with `seed` correctly captured).
actual=$("$OMG_NATIVE" "$TMPDIR_TEST/closure_mod_main.omg" 2>&1)
assert_eq "Native interp: closure-as-arg across module" "42" "$actual"

"$OMG_NATIVE" --build "$TMPDIR_TEST/closure_mod_main.omg" "$TMPDIR_TEST/closure_aot" >/dev/null
actual=$("$TMPDIR_TEST/closure_aot" 2>&1)
assert_eq "AOT binary: closure-as-arg across module" "42" "$actual"

rm -f "$REPO_ROOT/src/_closure_mod_lib.omg"

# === Regression: closures capture by reference ============================
#
# Closures must share the *cell* of an outer binding, not a snapshot
# of its value at MAKE_FUNC time. Without this, the classic
# `make_counter` pattern (mutate `n` from inside an inner proc) would
# return 1, 1, 1 instead of 1, 2, 3 — and each call to make_counter
# would also share state with previous calls.
#
# Three scenarios are covered:
#   1. Counter: inner proc mutates an outer local. Three calls to the
#      same counter must observe 1, 2, 3.
#   2. Independence: two counters built from the same factory must
#      have independent state (each call to the factory creates a
#      fresh cell).
#   3. Two-closure shared state: two closures returned together share
#      the same cell — a get/set pair.
#
# Verified across the backends: OMG VM, native
# interp, AOT, and (if node is available) native-js.

section "Regression: closures capture by reference"

cat > "$TMPDIR_TEST/closure_byref.omg" <<'OMG_EOF'
;;;omg
proc make_counter() {
    alloc n := 0
    proc tick() {
        n := n + 1
        return n
    }
    return tick
}

# Independent counters from the same factory must not share state.
alloc a := make_counter()
alloc b := make_counter()
emit a()
emit a()
emit a()
emit b()
emit b()
emit a()

# Two closures sharing the same cell — one reads, one writes.
proc make_pair() {
    alloc v := 100
    proc get() { return v }
    proc set(x) { v := x }
    return [get, set]
}
alloc pair := make_pair()
alloc g := pair[0]
alloc s := pair[1]
emit g()
s(7)
emit g()
s(g() + 1)
emit g()
OMG_EOF

EXPECTED=$'1\n2\n3\n1\n2\n4\n100\n7\n8'

actual=$("$OMG_NATIVE" --vm "$TMPDIR_TEST/closure_byref.omg" 2>&1)
assert_eq "Native interp: closures by reference" "$EXPECTED" "$actual"

# OMG VM (bin/omg --vm interprets a .omgb it compiled earlier).
"$OMG_NATIVE" --compile "$TMPDIR_TEST/closure_byref.omg" "$TMPDIR_TEST/closure_byref.omgb" >/dev/null
actual=$("$OMG_NATIVE" --vm "$TMPDIR_TEST/closure_byref.omgb" 2>&1)
assert_eq "OMG VM: closures by reference" "$EXPECTED" "$actual"

"$OMG_NATIVE" --build "$TMPDIR_TEST/closure_byref.omg" "$TMPDIR_TEST/closure_byref_aot" >/dev/null
actual=$("$TMPDIR_TEST/closure_byref_aot" 2>&1)
assert_eq "AOT binary: closures by reference" "$EXPECTED" "$actual"

if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js \
        "$TMPDIR_TEST/closure_byref.omgb" "$TMPDIR_TEST/closure_byref.js" >/dev/null
    actual=$(node "$TMPDIR_TEST/closure_byref.js" 2>&1)
    assert_eq "native-js: closures by reference" "$EXPECTED" "$actual"
fi

# === Line numbers in a file with no ;;;omg header =========================
section "Regression: line numbers without a header"

# A file that starts with blank lines and has no header had every line
# counted one too high: the blank lines before the first statement
# were counted twice.
printf '\n\n# no header here\nemit 1\nemit 1 / 0\n' > "$TMPDIR_TEST/no_header_lines.omg"
actual=$("$OMG_NATIVE" "$TMPDIR_TEST/no_header_lines.omg" 2>&1 | grep -c 'no_header_lines.omg", line 5,')
assert_eq "no header: the error is reported on line 5 (interpreted)" "1" "$actual"
"$OMG_NATIVE" --build "$TMPDIR_TEST/no_header_lines.omg" "$TMPDIR_TEST/no_header_lines" >/dev/null 2>&1
actual=$("$TMPDIR_TEST/no_header_lines" 2>&1 | grep -c 'no_header_lines.omg", line 5,')
assert_eq "no header: the error is reported on line 5 (built)" "1" "$actual"

# === An import that is not reached ========================================
section "Regression: a module whose first import is not reached"
UNREACHED="$REPO_ROOT/tests/regression/unreached_import.omg"
EXPECTED=$'halves\n2\n5\n["half", "quarter"]'
assert_eq "its procs are there for the next import (run)" "$EXPECTED" "$("$OMG_NATIVE" "$UNREACHED" 2>&1)"
assert_eq "its procs are there for the next import (VM)" "$EXPECTED" "$("$OMG_NATIVE" --vm "$UNREACHED" 2>&1)"

section "Regression: an import with the name of a variable in the module"
ALIKE="$REPO_ROOT/tests/regression/import_named_alike.omg"
assert_eq "both are there (run)" "[45, 100, 45]" "$("$OMG_NATIVE" "$ALIKE" 2>&1)"
assert_eq "both are there (VM)" "[45, 100, 45]" "$("$OMG_NATIVE" --vm "$ALIKE" 2>&1)"
"$OMG_NATIVE" --emit-c "$ALIKE" "$TMPDIR_TEST/alike.c" >/dev/null 2>&1
assert_eq "what nobody calls is left out" "add_up" "$(grep -o 'add_up\|nobody_calls_this' "$TMPDIR_TEST/alike.c" | sort -u)"

# === The same line of two files ===========================================
# Two errors of the same kind on line 4, one in a module and one in the program: machine
# code had one piece of code for both, and named the wrong file.
section "Regression: errors on the same line of two files"
cat > "$TMPDIR_TEST/line_four.omg" <<'EOF'
;;;omg
alloc big := 9223372036854775807
alloc one := length(args)
if one > 5 { emit big + one } elif one > 4 { emit gone }
alloc gone := 1
EOF
cat > "$TMPDIR_TEST/line_four_too.omg" <<'EOF'
;;;omg
import "line_four.omg" as a
alloc [big, one] := [a.big, a.one]
if one == 1 { emit big + one } elif one == 2 { emit gone }
alloc gone := 1
EOF
for way in "" --vm; do
    for what in "" more; do
        assert_eq "it is the program's (${way:-machine code}, ${what:-overflow})" 1 \
            "$("$OMG_NATIVE" $way "$TMPDIR_TEST/line_four_too.omg" $what 2>&1 | grep -c 'line_four_too.omg", line 4,')"
    done
done

# === What looks like an object ============================================
# The hint for a field that is missing asked for the methods of whatever the dict has as
# its class, and the VM failed there itself.
section "Regression: a dict with something else as its class"
printf ';;;omg\nalloc d := {"__class__": {a: 1}}\nemit d.foo\n' > "$TMPDIR_TEST/odd_class.omg"
for way in "" --vm; do
    assert_eq "the error is the program's (${way:-machine code})" "KeyError: Key 'foo' not found" \
        "$("$OMG_NATIVE" $way "$TMPDIR_TEST/odd_class.omg" 2>&1 | tail -n 1 | tr -d '\r')"
done

# === Objects that are not like the ones before ============================
# What a place in the program notes about an object holds only for those that
# are like it. The conformance programs object_shapes and class_changes have each
# case once; here are 100,000 changes at random, beside a model.
section "Regression: objects and classes changed at random"
OBJECTS="$REPO_ROOT/tests/regression/random_objects.omg"
assert_eq "100,000 steps are as the model says" "[47919, 1014, 60]" "$("$OMG_NATIVE" "$OBJECTS" 5 100000 2>&1)"
assert_eq "10,000 on the VM" "[4791, 121, 60]" "$("$OMG_NATIVE" --vm "$OBJECTS" 6 10000 2>&1)"
assert_eq "12,000 classes" $'216209970\n[[101, 200, 300], [102, 200, 300], [103, 200, 300], [104, 200, 300], [105, 200, 300]]\n[8, 9, 10, 11, 12]' \
    "$("$OMG_NATIVE" "$REPO_ROOT/tests/regression/many_classes.omg" 2>&1)"

# === Memory of objects ====================================================
# Every object with a method used to hold closures that held the object,
# so its count never reached 0 and a program that made objects grew by
# about a kilobyte for each. The program prints a second line if it grows.
section "Regression: objects are freed"
OBJ="$REPO_ROOT/tests/regression/object_memory.omg"
assert_eq "objects are freed on the VM" "20000900000" "$("$OMG_NATIVE" --vm "$OBJ" 2>&1)"
"$OMG_NATIVE" --build "$OBJ" "$TMPDIR_TEST/object_memory" >/dev/null 2>&1
assert_eq "objects are freed in x86-64 builds" "20000900000" "$("$TMPDIR_TEST/object_memory" 2>&1)"
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build "$OBJ" "$TMPDIR_TEST/object_memory_c" --target c >/dev/null 2>&1
    assert_eq "objects are freed in C builds" "20000900000" "$("$TMPDIR_TEST/object_memory_c" 2>&1)"
fi

# === Memory of strings ====================================================
# Strings, conversions, dict keys and the messages of caught errors. Built
# through C, every one of them used to stay until the program ended.
section "Regression: strings are freed"
STR="$REPO_ROOT/tests/regression/string_memory.omg"
strings_freed() {
    local label="$1"
    shift
    assert_eq "$label" "$(printf '%s: freed\n' joined converted keys raised "runtime error" closure sometimes)" "$("$@" 2>&1)"
}
strings_freed "strings are freed on the VM" "$OMG_NATIVE" --vm "$STR"
"$OMG_NATIVE" --build "$STR" "$TMPDIR_TEST/string_memory" >/dev/null 2>&1
strings_freed "strings are freed in builds" "$TMPDIR_TEST/string_memory"
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build "$STR" "$TMPDIR_TEST/string_memory_c" --target c >/dev/null 2>&1
    strings_freed "strings are freed in C builds" "$TMPDIR_TEST/string_memory_c"
fi

# === Memory of what an error interrupts ===================================
# The values that an expression was working with, and the variables, in every
# proc between the error and the `try`. Nobody else's may go with them.
section "Regression: what an error interrupts is freed"
ERR="$REPO_ROOT/tests/regression/error_memory.omg"
err_ways="text index list dict argument twelve overflow unknown type no_proc no_method method"
err_ways+=" constructor key deep again file rename count many bound called handler finally_ captured"
err_ways+=" bytes byte frozen loop_"
err_end="the others are as they were"
err_freed="$(printf '%s: freed\n' $err_ways)"$'\n'"$err_end"
"$OMG_NATIVE" --build "$ERR" "$TMPDIR_TEST/error_memory" >/dev/null 2>&1
assert_eq "an error leaves nothing in builds" "$err_freed" "$("$TMPDIR_TEST/error_memory" 2>&1)"
if [ -n "$(omg_c_compiler)" ] && [ "$(omg_default_target)" != c ]; then
    "$OMG_NATIVE" --build "$ERR" "$TMPDIR_TEST/error_memory_c" --target c >/dev/null 2>&1
    assert_eq "nor in C builds" "$err_freed" "$("$TMPDIR_TEST/error_memory_c" 2>&1)"
fi
assert_eq "nor takes what others hold, on the VM" \
    "$(printf '%s\n' $err_ways)"$'\n'"$err_end" "$("$OMG_NATIVE" --vm "$ERR" 2000 2>&1)"

# === Programs that share a log =============================================
# What is said about an error was several writes, and the lines of two
# programs that ended at the same moment came apart.
section "Regression: the errors of several programs in one log"
printf ';;;omg\nproc f(l) { return l[5] }\nf([1])\n' > "$TMPDIR_TEST/log.omg"
log_together() {
    "$OMG_NATIVE" --build "$TMPDIR_TEST/log.omg" "$TMPDIR_TEST/log_$1" --target "$1" >/dev/null 2>&1
    # A pipe, because `>>` lets programs of Windows write over each other.
    (
        for _ in 1 2 3 4; do
            (for _ in {1..40}; do "$TMPDIR_TEST/log_$1"; done) &
        done
        wait
    ) 2>&1 >/dev/null | cat > "$TMPDIR_TEST/log.txt"
    assert_eq "160 errors in 640 whole lines ($1)" "640 4" \
        "$(wc -l < "$TMPDIR_TEST/log.txt" | tr -d ' ') $(sort -u "$TMPDIR_TEST/log.txt" | wc -l | tr -d ' ')"
}
if [ "$(omg_default_target)" != c ]; then log_together "$(omg_default_target)"; fi
if [ -n "$(omg_c_compiler)" ]; then log_together c; fi

# === a class that nobody uses ==========================================
# A class of a module stayed in every program that imports it, with all its
# methods and what they call: a program that wants one digest of std/crypto had
# all of them, 309 kB in place of 95.

section "Regression: a class that nobody uses is left out"

"$OMG_NATIVE" --emit-c tests/conformance/needed_classes.omg "$TMPDIR_TEST/classes.c" >/dev/null 2>&1
"$OMG_NATIVE" --emit-c tests/conformance/needed_classes_all.omg "$TMPDIR_TEST/classes_all.c" >/dev/null 2>&1
assert_eq "it is not in the program, and it is when the module is used as a value" "0 1" \
    "$(grep -c 'nobody calls this' "$TMPDIR_TEST/classes.c") $(grep -c 'nobody calls this' "$TMPDIR_TEST/classes_all.c")"

# === Several programs, one process ========================================
section "Regression: a program is compiled the same after another one"
# builtin_values names a module by its path, and others find the same one as std/...
SEVERAL="tests/conformance/builtin_values.omg tests/raw/memory.omg tests/conformance/indexing.omg tests/conformance/sure_kinds.omg tests/conformance/typed_parents.omg tests/conformance/typed_fields.omg tests/conformance/values.omg $(cd "$REPO_ROOT" && ls tests/conformance/*.omg | awk 'NR % 7 == 0') tests/raw/layouts.omg"
# (built first: on macOS `omg` interprets a program as large as this one, which takes
# 13 minutes instead of seconds)
# shellcheck disable=SC2086
assert_eq "with every back end" "$(echo $SEVERAL | wc -w | tr -d ' ') programs, 0 differences" \
    "$(cd "$REPO_ROOT" && "$OMG_NATIVE" --build tests/regression/several_programs.omg "$TMPDIR_TEST/several_programs" > /dev/null &&
        "$TMPDIR_TEST/several_programs" $SEVERAL 2>&1 | tail -5 | tr -d '\r')"

# === Only a program that makes coroutines carries them ====================
section "Regression: a program without coroutines has nothing of them"
printf ';;;omg\nproc twice(work, x) { return work(work(x)) }\nemit twice(proc(x) { return x + 1 }, 1)\n' > "$TMPDIR_TEST/without.omg"
printf ';;;omg\nalloc c := co_make(proc() { co_rest(3) })\nco_run(c)\nemit co_value(c)\n' > "$TMPDIR_TEST/with.omg"
for co_name in without with; do
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/$co_name.omg" "$TMPDIR_TEST/$co_name.js" > /dev/null
    "$OMG_NATIVE" --emit-c "$TMPDIR_TEST/$co_name.omg" "$TMPDIR_TEST/$co_name.c" > /dev/null
done
assert_eq "the plain JavaScript has no generators" "0 of 1" \
    "$(grep -c 'function\*\|omg_co_\|class OmgCo' "$TMPDIR_TEST/without.js") of $(grep -c 'class OmgCo' "$TMPDIR_TEST/with.js")"
assert_eq "the plain C does not ask for stacks" "0 of 1" \
    "$(grep -c '^#define OMG_COROUTINES' "$TMPDIR_TEST/without.c") of $(grep -c '^#define OMG_COROUTINES' "$TMPDIR_TEST/with.c")"

# === Every operator with every kind of value ==============================
# About 50,000 lines. Nothing says what they should be, only that each way
# of running the program prints the same ones.
section "Regression: every operator and every kind of value"
ALL="$REPO_ROOT/tests/regression/all_values.omg"
"$OMG_NATIVE" --vm "$ALL" > "$TMPDIR_TEST/all_values.vm" 2>&1
assert_eq "all_values runs to the end on the VM" "yes" \
    "$([ "$(wc -l < "$TMPDIR_TEST/all_values.vm")" -gt 50000 ] && echo yes)"
# all_values_agree <name> <command...>: its output is the VM's.
all_values_agree() {
    local name="$1"
    shift
    "$@" > "$TMPDIR_TEST/all_values.out" 2>&1
    assert_eq "the $name build agrees with the VM" "" \
        "$(diff "$TMPDIR_TEST/all_values.vm" "$TMPDIR_TEST/all_values.out" | head -n 10)"
}
"$OMG_NATIVE" --build "$ALL" "$TMPDIR_TEST/all_values_x64" >/dev/null 2>&1
all_values_agree "$(omg_default_target)" "$TMPDIR_TEST/all_values_x64"
all_values_agree "in-memory" "$OMG_NATIVE" "$ALL"
if [ -n "$(omg_c_compiler)" ] && [ "$(omg_default_target)" != "c" ]; then
    "$OMG_NATIVE" --build "$ALL" "$TMPDIR_TEST/all_values_c" --target c >/dev/null 2>&1
    all_values_agree "c" "$TMPDIR_TEST/all_values_c"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$ALL" "$TMPDIR_TEST/all_values.js" >/dev/null 2>&1
    all_values_agree "JavaScript" node "$TMPDIR_TEST/all_values.js"
fi

# === Output of a JavaScript build that ends early =========================
# What a full pipe had not taken yet was thrown away when the program
# ended with an error or exit(): a slow reader got the first 64 KB.
if command -v node >/dev/null 2>&1; then
    section "Regression: JavaScript output is complete"
    cat > "$TMPDIR_TEST/long_output.omg" <<'OMG_EOF'
for i in 0..60000 { emit "line number " + i }
panic("the end")
OMG_EOF
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/long_output.omg" "$TMPDIR_TEST/long_output.js" >/dev/null
    actual=$(node "$TMPDIR_TEST/long_output.js" 2>"$TMPDIR_TEST/long_output.err" | (sleep 1; wc -l) | tr -d ' ')
    assert_eq "native-js: a slow reader gets every line" "60000" "$actual"
    assert_eq "native-js: and the error comes after them" "RuntimeError: the end" "$(tail -n 1 "$TMPDIR_TEST/long_output.err")"
fi

# A program that never stops talking ends when nobody listens any more, as in `prog | head`.
# Node has no signal for that and went on for ever. (The other ways: tests/process.sh.)
if command -v node >/dev/null 2>&1; then
    printf ';;;omg\nalloc n := 0\nloop true { emit "line number " + n n += 1 }\n' > "$TMPDIR_TEST/talks.omg"
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/talks.omg" "$TMPDIR_TEST/talks.js" >/dev/null
    first=$({ within 60 node "$TMPDIR_TEST/talks.js" 2>/dev/null; [ $? -ne 124 ] && echo ended > "$TMPDIR_TEST/ended"; } | head -n 1 | tr -d '\r')
    assert_eq "native-js: a program ends when nobody reads its output" "line number 0, ended" "$first, $(cat "$TMPDIR_TEST/ended" 2>/dev/null)"
fi

# x := x + [y] and s := s + t write at the end of a value that nobody
# else holds. Copying it each time takes these loops over 20 seconds.
cat > "$TMPDIR_TEST/grow.omg" <<'OMG_EOF'
proc grow(n) {
    alloc x := []
    alloc s := ""
    for i in 0..n {
        x := x + [i]
        s := s + "0123456789"
    }
    return length(x) + length(s)
}
alloc t := time_ms()
emit grow(120000)
emit time_ms() - t < 5000
OMG_EOF
"$OMG_NATIVE" --build "$TMPDIR_TEST/grow.omg" "$TMPDIR_TEST/grow" >/dev/null 2>&1
assert_eq "a list and a text grow in place, in builds" "1320000 true" "$("$TMPDIR_TEST/grow" 2>&1 | tr -d '\r' | tr '\n' ' ' | sed 's/ $//')"
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build "$TMPDIR_TEST/grow.omg" "$TMPDIR_TEST/grow_c" --target c >/dev/null 2>&1
    assert_eq "a list and a text grow in place, in C builds" "1320000 true" "$("$TMPDIR_TEST/grow_c" 2>&1 | tr -d '\r' | tr '\n' ' ' | sed 's/ $//')"
fi

# Two texts that are equal and not the same one: JavaScript compared all of both for each
# letter, which took this loop 20 seconds.
if command -v node >/dev/null 2>&1; then
    cat > "$TMPDIR_TEST/equal_texts.omg" <<'OMG_EOF'
proc filled(n) { alloc parts := [] for i in 0..n { append(parts, "aΣ'") } return list_join(parts, "") }
alloc [a, b] := [filled(160000), filled(160000)]
alloc t := time_ms()
alloc k := length(a)
for i in 0..length(b) { if b[i] == "a" { k += 1 } }
emit k
emit time_ms() - t < 5000
OMG_EOF
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/equal_texts.omg" "$TMPDIR_TEST/equal_texts.js" >/dev/null 2>&1
    assert_eq "going through one of two equal texts, in JavaScript" "640000 true" "$(node "$TMPDIR_TEST/equal_texts.js" 2>&1 | tr '\n' ' ' | sed 's/ $//')"
fi

BROKEN="$REPO_ROOT/tests/regression/broken_text.omg"
BROKEN_WANT=$(tr -d '\r' < "$REPO_ROOT/tests/regression/broken_text.expected")
assert_eq "text that is not UTF-8, on the VM" "$BROKEN_WANT" "$("$OMG_NATIVE" --vm "$BROKEN" 2>&1 | tr -d '\r')"
"$OMG_NATIVE" --build "$BROKEN" "$TMPDIR_TEST/broken_text" >/dev/null 2>&1
assert_eq "text that is not UTF-8, in builds" "$BROKEN_WANT" "$("$TMPDIR_TEST/broken_text" 2>&1 | tr -d '\r')"
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build "$BROKEN" "$TMPDIR_TEST/broken_text_c" --target c >/dev/null 2>&1
    assert_eq "text that is not UTF-8, in C builds" "$BROKEN_WANT" "$("$TMPDIR_TEST/broken_text_c" 2>&1 | tr -d '\r')"
fi

# A proc that calls itself last can do that as often as it likes.
cat > "$TMPDIR_TEST/last_call.omg" <<'OMG_EOF'
proc down(n, sum) {
    if n == 0 { return sum }
    return down(n - 1, sum + n)
}
emit down(300000, 0)
OMG_EOF
assert_stdout "300,000 calls at the end of a proc, on the VM" "45000150000" "$OMG_NATIVE" --vm "$TMPDIR_TEST/last_call.omg"
"$OMG_NATIVE" --build "$TMPDIR_TEST/last_call.omg" "$TMPDIR_TEST/last_call" >/dev/null 2>&1
assert_stdout "... in a build" "45000150000" "$TMPDIR_TEST/last_call"
if [ -n "$(omg_c_compiler)" ]; then
    CFLAGS= "$OMG_NATIVE" --build "$TMPDIR_TEST/last_call.omg" "$TMPDIR_TEST/last_call_c" --target c >/dev/null 2>&1
    assert_stdout "... in a C build" "45000150000" "$TMPDIR_TEST/last_call_c"
    # A program with a `try` has a second stack there, for what an error frees.
    # Only a C compiler that makes the program fast turns such a call into a jump,
    # so what CFLAGS says does not count here.
    cat > "$TMPDIR_TEST/second_stack.omg" <<'OMG_EOF'
proc after(n, xs) {
    if n == 0 { return xs }
    return after(n - 1, [n, xs[0]])
}
emit after(300000, ["a"])
proc without_end(n) { return [n, without_end([n])] }
for _ in 0..3 { try { emit without_end(0) } except e { emit e } }
OMG_EOF
    CFLAGS= "$OMG_NATIVE" --build "$TMPDIR_TEST/second_stack.omg" "$TMPDIR_TEST/second_stack" --target c >/dev/null 2>&1
    assert_eq "... in one with a try, which also has an end" \
        "[1, 2] $(printf 'RuntimeError: maximum recursion depth exceeded %.0s' 1 2 3)" \
        "$("$TMPDIR_TEST/second_stack" 2>&1 | tr -d '\r' | tr '\n' ' ')"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/last_call.omg" "$TMPDIR_TEST/last_call.js" >/dev/null
    assert_stdout "... and as JavaScript" "45000150000" node "$TMPDIR_TEST/last_call.js"
fi

# A long row of tests was one `switch` inside of a block for each of them, and an
# engine with a small stack, such as a worker of Chrome on Windows, could not read
# that.
if command -v node >/dev/null 2>&1; then
    {
        echo 'proc number_of(name) {'
        for k in $(seq 1500); do echo "    if name == \"w$k\" { return $k }"; done
        echo '    return 0'
        echo '}'
        echo 'emit number_of("w1") + number_of("w1499") + number_of("x")'
    } > "$TMPDIR_TEST/long_row.omg"
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/long_row.omg" "$TMPDIR_TEST/long_row.js" >/dev/null
    assert_stdout "1500 tests of one name as JavaScript, with a small stack" "1500" node --stack-size=400 "$TMPDIR_TEST/long_row.js"
fi

# Machine code kept what a proc works with in a table with 4096 places, and a list
# that is written out has all its items there before it is made.
{
    echo 'proc table(n) { return ['
    seq -s ', ' 1 9000
    echo '][n] }'
    echo 'alloc names := {'
    for k in $(seq 3000); do echo "    k$k: $k,"; done
    echo '}'
    echo 'emit table(8999) + length(names) + names.k3000'
} > "$TMPDIR_TEST/long_list.omg"
assert_stdout "a list of 9000 items and a dict of 3000 that are written out, on the VM" "15000" "$OMG_NATIVE" --vm "$TMPDIR_TEST/long_list.omg"
"$OMG_NATIVE" --build "$TMPDIR_TEST/long_list.omg" "$TMPDIR_TEST/long_list" >/dev/null 2>&1
assert_stdout "... in a build" "15000" "$TMPDIR_TEST/long_list"

# The compiler looked for a constant in each part of an expression, from the whole
# down: a sum of 45,000 terms took a minute.
{
    echo 'alloc x := 1'
    printf 'emit x'
    awk 'BEGIN { for (i = 1; i < 45000; i++) printf " + x" }'
    echo
} > "$TMPDIR_TEST/long_sum.omg"
sum_from=$SECONDS
"$OMG_NATIVE" --compile "$TMPDIR_TEST/long_sum.omg" "$TMPDIR_TEST/long_sum.omgb" >/dev/null 2>&1 &
sum_pid=$!
while kill -0 $sum_pid 2>/dev/null && [ $((SECONDS - sum_from)) -lt 30 ]; do sleep 0.2; done
kill $sum_pid 2>/dev/null
assert_stdout "a sum of 45,000 terms is compiled soon" "45000" "$OMG_NATIVE" --vm "$TMPDIR_TEST/long_sum.omgb"

section "Regression: how long compiling takes goes with the length of a program"
# Each of these took time by the square of its length once: a list of so many items 60 s, the texts
# of a `match` 100 s, the keys of a dict 20 s and the constants 40 s. Together they take 3 s now.
awk 'BEGIN {
    printf "alloc items := [0"
    for (i = 1; i < 200000; i++) printf ", %d", i
    printf "]\nalloc fields := {k0: 0"
    for (i = 1; i < 60000; i++) printf ", k%d: %d", i, i
    print "}\nproc number(word) {\n    match word {"
    for (i = 0; i < 40000; i++) printf "        case \"w%d\" { return %d }\n", i, i
    print "    }\n    return -1\n}"
    for (i = 0; i < 20000; i++) printf "alloc v%d := 1 << %d\n", i, i % 50
    print "emit [items[199999], fields.k59999, number(\"w39999\"), number(\"no\"), v19949]"
}' > "$TMPDIR_TEST/long.omg"
assert_eq "a long list, a long dict and a long match" "[199999, 59999, 39999, -1, 562949953421312]" \
    "$(within 40 "$OMG_NATIVE" "$TMPDIR_TEST/long.omg" 2>&1 | head -c 300)"
within 40 "$OMG_NATIVE" --emit-c "$TMPDIR_TEST/long.omg" "$TMPDIR_TEST/long.c" > /dev/null 2>&1
assert_eq "as C" 0 "$?"
within 40 "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/long.omg" "$TMPDIR_TEST/long.js" > /dev/null 2>&1
assert_eq "as JavaScript" 0 "$?"
# So did loops, a `try` and lists in a dict: what is known of the variables of each loop went along
# to all that come after it. 12,000 loops took 500 s, half of them in a proc. Now all take 3 s.
awk 'BEGIN {
    print "alloc sum := 0"
    for (i = 0; i < 6000; i++) printf "for a%d in 0..2 { sum += a%d }\n", i, i
    print "proc loops(n) {"
    for (i = 0; i < 6000; i++) printf "    for b%d in 0..2 { n += b%d }\n", i, i
    print "    return n\n}\nproc tries(n) {"
    for (i = 0; i < 8000; i++) printf "    try { n := n // %d } except e%d { n += 1 }\n", i % 2, i
    printf "    return n\n}\nalloc lists := {k0: [0]"
    for (i = 1; i < 10000; i++) printf ", k%d: [%d, %d]", i, i, i
    print "}\nemit [sum, loops(1), tries(5), length(lists)]"
}' > "$TMPDIR_TEST/long.omg"
assert_eq "many loops, many tries and a dict of many lists" "[6000, 6001, 4005, 10000]" \
    "$(within 40 "$OMG_NATIVE" "$TMPDIR_TEST/long.omg" 2>&1 | head -c 300)"
rm -f "$TMPDIR_TEST"/long.*
