#!/bin/bash
# Tests for the REPL embedded in the unified `omg` driver. Each test
# pipes a sequence of input lines and checks the output. The REPL is
# stateful, so the test fixture matters — a `proc` defined on turn 1
# must still be callable on turn 5.
#
# Pattern: extract the REPL's own output (after `>>> `, ignoring banner
# and prompt lines) and compare to a known-good string.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

# Strip the REPL banner and prompts (`>>> ` and `... `) so we can
# compare just the user-visible output. The banner is always two lines.
# We only strip leading prompts — orphan leading whitespace stays
# intact so multi-line tracebacks keep their `  File ...` indent.
#
# `-E` (extended regex) rather than `\|`: alternation in a basic regex
# is a GNU extension that BSD/macOS sed treats as literal text, which
# left every prompt in place there.
strip_repl() {
    sed -E -e '1,2d' -e 's/^(>>> |\.\.\. )*//' | sed '/^$/d'
}

# Run a session and capture (banner-stripped) stdout + stderr combined.
run_repl() {
    echo "$1" | "$OMG_NATIVE" 2>&1 | strip_repl
}

section "REPL: basic eval"

# Single-turn arithmetic.
assert_eq "single expression evaluation" "42" \
    "$(run_repl 'emit 6 * 7
quit')"

# Two emits in one turn produce two output lines.
assert_eq "multi-statement turn" "1
2" \
    "$(run_repl 'emit 1
emit 2
quit')"

section "REPL: persistent state"

# A binding from turn 1 is visible on turn 2.
assert_eq "alloc persists across turns" "12" \
    "$(run_repl 'alloc x := 12
emit x
quit')"

# Reassignment via := updates the persistent binding.
assert_eq ":= reassigns persistent binding" "5
8" \
    "$(run_repl 'alloc n := 5
emit n
n := 8
emit n
quit')"

# A proc defined on turn 1 is callable later.
assert_eq "proc survives across turns" "100" \
    "$(run_repl 'proc square(x) { return x * x }
emit square(10)
quit')"

# Closure: returned proc still has access to its captured env.
assert_eq "closures across turns" "15" \
    "$(run_repl 'proc make_adder(n) { proc inner(x) { return x + n } return inner }
alloc add5 := make_adder(5)
emit add5(10)
quit')"

# Mutating a list defined in a previous turn.
assert_eq "mutable list across turns" "[1, 2, 3, 4]" \
    "$(run_repl 'alloc xs := [1, 2, 3]
xs := xs + [4]
emit xs
quit')"

section "REPL: multi-line input"

# A proc body spanning several lines: the REPL should buffer until
# braces balance, then compile the whole block at once.
assert_eq "multi-line proc body" "55" \
    "$(run_repl 'proc fib(n) {
    if n < 2 { return n }
    return fib(n - 1) + fib(n - 2)
}
emit fib(10)
quit')"

# Multi-line list literal.
assert_eq "multi-line list literal" "[10, 20, 30]" \
    "$(run_repl 'alloc xs := [
    10,
    20,
    30
]
emit xs
quit')"

# Multi-line dict.
assert_eq "multi-line dict literal" "Ada" \
    "$(run_repl 'alloc d := {
    name: "Ada",
    age: 36
}
emit d.name
quit')"

# Behind an operator the rest is expected too. An empty line gives up.
assert_eq "an operator at the end of a line" "3
true" \
    "$(run_repl 'emit 1 +
2
emit 1 == 1 and
    2 == 2
quit')"
assert_contains "an empty line behind an operator" "SyntaxError: Unexpected token 'newline' on line 2" \
    "$(run_repl 'emit 1 +

emit 5
quit')"
assert_eq "an operator in front, in parentheses" "3" \
    "$(run_repl 'emit (1
    + 2)
quit')"

# Brackets and quotes in a comment open nothing.
assert_eq "a comment opens nothing" "1
2
3" \
    "$(run_repl 'emit 1 # (
emit 2 # it'"'"'s {
/* [
*/ emit 3
quit')"

section "REPL: error recovery"

# An undefined name triggers an error but the REPL keeps going.
# Each turn compiles to its own chunk anchored at line 2 of <repl> (the
# synthesized header takes line 1), and the new traceback format prepends
# the `Traceback (most recent call last):` header + a single
# `File "<repl>", line 2, in <top-level>` frame above the error.
assert_eq "undefined name doesn't kill REPL" "Traceback (most recent call last):
  File \"<repl>\", line 2, in <top-level>
UndefinedIdentError: nope
99" \
    "$(run_repl 'alloc keep := 99
emit nope
emit keep
quit')"

# Division by zero is catchable in subsequent turns.
assert_eq "div0 reported, REPL continues" "Traceback (most recent call last):
  File \"<repl>\", line 2, in <top-level>
ZeroDivisionError: integer division or modulo by zero
hello" \
    "$(run_repl 'alloc x := 1 / 0
emit "hello"
quit')"

# After an error in a proc the next line is at the top level again.
assert_eq "an error in a proc leaves the proc" "Traceback (most recent call last):
  File \"<repl>\", line 2, in <top-level>
  File \"<repl>\", line 3, in inner
ZeroDivisionError: integer division or modulo by zero
Traceback (most recent call last):
  File \"<repl>\", line 2, in <top-level>
UndefinedIdentError: held" \
    "$(run_repl 'proc inner(held) {
    return 1 // held
}
inner(0)
emit held
quit')"

# A variable keeps its type from one line to the next.
assert_eq "a type holds on later lines" "Traceback (most recent call last):
  File \"<repl>\", line 2, in <top-level>
TypeError: n must be Int, not String
4" \
    "$(run_repl 'alloc n: Int := 3
n := "a"
n := 4
emit n
quit')"

# Compile errors don't kill the REPL either.
assert_contains "syntax error keeps REPL alive" "ok" \
    "$(run_repl 'this is not valid OMG
emit "ok"
quit')"

section "REPL: termination"

# `exit` ends the session cleanly.
assert_exit_code "exit cleanly" 0 \
    bash -c "echo 'exit' | '$OMG_NATIVE'"

# `quit` does the same.
assert_exit_code "quit cleanly" 0 \
    bash -c "echo 'quit' | '$OMG_NATIVE'"

# EOF (closed stdin without quit) also exits 0.
assert_exit_code "EOF cleanly" 0 \
    bash -c "echo 'emit 1' | '$OMG_NATIVE'"

# `exit` only triggers at the start of a turn, not mid-line. (A user
# typing `alloc x := exit` would not exit the REPL.)
assert_eq "alloc x := \"exit\" doesn't exit REPL" "ok" \
    "$(run_repl 'alloc s := "exit"
emit "ok"
quit')"
