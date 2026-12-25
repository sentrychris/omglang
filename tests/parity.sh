#!/bin/bash
# Cross-implementation parity tests: the interpreter (bytecode on the
# OMG-written VM), a built executable, the same through C, and
# JavaScript should all produce the same output for the same inputs,
# and the compiler must be the same compiler whichever of them runs
# it. These are the load-bearing tests for self-hosting correctness.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

# Examples expected to match across all paths.
EXAMPLES=(
    "examples/assignment.omg"
    "examples/bitwise.omg"
    "examples/dictionaries.omg"
    "examples/file_ops.omg"
    "examples/floats.omg"
    "examples/hello_world.omg"
    "examples/hex_to_rgb.omg"
    "examples/higher_order.omg"
    "examples/import_modules.omg"
    "examples/matrix_ops.omg"
    "examples/maze_solver.omg"
    "examples/merge_sort.omg"
    "examples/permissions.omg"
    "examples/prime_sieve.omg"
    "examples/rot_13.omg"
    "examples/stack_vm.omg"
    "examples/stack_vm_and_asm.omg"
    "examples/tabula_recta.omg"
)

cd "$REPO_ROOT"

# === The compiler on two engines ======================================
section "Parity: the compiler as machine code and on the OMG VM"

# Compile src/compiler.omg twice: by `omg` itself, and by omg.omg run
# from source, which puts the same compiler on the OMG-written VM
# (vm.omg) instead. The bytes must match. This is the load-bearing
# self-hosting check: two different ways of executing the compiler
# agree on what the compiler is.
"$OMG_NATIVE" --compile src/compiler.omg "$TMPDIR_TEST/compiler-direct.omgb" >/dev/null 2>&1
"$OMG_NATIVE" --vm src/omg.omg --compile src/compiler.omg "$TMPDIR_TEST/compiler-on-vm.omgb" >/dev/null 2>&1
if [ -s "$TMPDIR_TEST/compiler-direct.omgb" ] && cmp -s "$TMPDIR_TEST/compiler-direct.omgb" "$TMPDIR_TEST/compiler-on-vm.omgb"; then
    pass "compiler.omg: built omg == omg.omg on the OMG VM"
else
    fail "compiler.omg: built omg == omg.omg on the OMG VM" \
         "the two produced different bytecode"
fi

# === Every way of running a program agrees ============================
# The examples carry no expected output of their own, so the back ends
# referee each other: the interpreter (bytecode on the OMG VM), a
# built executable, the same through C where a C compiler is
# installed, and JavaScript under node.
section "Parity: every example built, through C and as JavaScript"

PARITY_WAYS="built"
if [ "$(omg_default_target)" != c ] && [ -n "$(omg_c_compiler)" ]; then
    PARITY_WAYS="$PARITY_WAYS through-C"
fi
if command -v node >/dev/null 2>&1; then
    PARITY_WAYS="$PARITY_WAYS JS"
fi

# Run from the repo root, so that relative paths in the source resolve
# the same way for all of them.
parity_example() {
    local src="$1" name way made expected actual
    name=$(basename "$src" .omg)
    expected=$("$OMG_NATIVE" --vm "$src" 2>&1)
    for way in $PARITY_WAYS; do
        made=0
        case "$way" in
            built)
                "$OMG_NATIVE" --build "$src" "$TMPDIR_TEST/built" >/dev/null 2>&1 && made=1
                actual=$([ "$made" = 1 ] && "$TMPDIR_TEST/built" 2>&1) ;;
            through-C)
                "$OMG_NATIVE" --build "$src" "$TMPDIR_TEST/via-c" --target c >/dev/null 2>&1 && made=1
                actual=$([ "$made" = 1 ] && "$TMPDIR_TEST/via-c" 2>&1) ;;
            JS)
                "$OMG_NATIVE" --emit-js "$src" "$TMPDIR_TEST/p.js" >/dev/null 2>&1 && made=1
                actual=$([ "$made" = 1 ] && node "$TMPDIR_TEST/p.js" 2>&1) ;;
        esac
        if [ "$made" = 0 ]; then
            fail "$way == interpreted: $name" "it does not build"
        elif [ "$expected" = "$actual" ]; then
            pass "$way == interpreted: $name"
        else
            fail "$way == interpreted: $name" "stdout differs"
        fi
    done
}
side_by_side parity_example "${EXAMPLES[@]}"
