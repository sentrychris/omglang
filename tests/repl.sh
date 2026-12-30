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

# `help` and `?` as in other languages, unless a program has something of that name, and
# `exit()` leaves as `exit` does.
assert_contains "help says how to go on" "The guide is at https://" "$(run_repl 'help')"
assert_eq "? and help() say the same" "$(run_repl 'help')" "$(run_repl '?')"
assert_eq "help NAME, help(NAME) and ? NAME say what omg --doc says" "$(for i in 1 2 3; do "$OMG_NATIVE" --doc list.take; done | tr -d '\r' | grep .)" \
    "$(run_repl 'help list.take
help(list.take)
? list.take')"
assert_eq "a variable called help" "3" "$(run_repl 'alloc help := 3
help
exit()
emit 5')"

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
assert_contains "an empty line behind an operator" "SyntaxError: Unexpected token 'newline' on line 1" \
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
# Lines are counted from the first one that was typed for this turn.
assert_eq "undefined name doesn't kill REPL" "Traceback (most recent call last):
  File \"<repl>\", line 1, column 6, in <top-level>
UndefinedIdentError: nope has no value yet
99" \
    "$(run_repl 'alloc keep := 99
emit nope
emit keep
quit')"

# Division by zero is catchable in subsequent turns.
assert_eq "div0 reported, REPL continues" "Traceback (most recent call last):
  File \"<repl>\", line 1, column 14, in <top-level>
ZeroDivisionError: integer division or modulo by zero
hello" \
    "$(run_repl 'alloc x := 1 / 0
emit "hello"
quit')"

# After an error in a proc the next line is at the top level again.
assert_eq "an error in a proc leaves the proc" "Traceback (most recent call last):
  File \"<repl>\", line 1, column 1, in <top-level>
  File \"<repl>\", line 2, column 14, in inner
ZeroDivisionError: integer division or modulo by zero
Traceback (most recent call last):
  File \"<repl>\", line 1, column 6, in <top-level>
UndefinedIdentError: held has no value yet" \
    "$(run_repl 'proc inner(held) {
    return 1 // held
}
inner(0)
emit held
quit')"

# A variable keeps its type from one line to the next.
assert_eq "a type holds on later lines" "Traceback (most recent call last):
  File \"<repl>\", line 1, column 1, in <top-level>
TypeError: n must be Int, not String
4" \
    "$(run_repl 'alloc n: Int := 3
n := "a"
n := 4
emit n
quit')"

echo ';;;omg
type T := Int | String' > "$TMPDIR_TEST/repl_types.omg"
assert_eq "a type of a file is there on later lines, and one that was wrong can be written again" "1
SyntaxError
2" \
    "$(run_repl 'import "'"$TMPDIR_TEST"'/repl_types.omg" as n
alloc x: n.T := 1
emit x
type P := P
type P := Int
alloc y: P := 2
emit y
quit' | sed 's/^\(SyntaxError\):.*/\1/;/^ /d')"

assert_eq "an f-string with an error does not move the columns of later lines" '  File "<repl>", line 1, column 3, in <top-level>' \
    "$(run_repl 'alloc xs := [1, 2]
emit f"{1 $ 2}"
xs[7]
quit' | grep '^  File' | tail -n 1)"
# A proc may use what a later line declares, but a line with only the name of a builtin does nothing.
assert_eq "the name of a builtin alone, in a proc" "UndefinedIdentError: raise (it is called like a proc: 'raise(\"ValueError\", \"what went wrong\")', or 'raise()' for the same error once more) on line 1 in <repl>
  1:39 | proc again() { try { f() } except e { raise } }
       |                                       ^^^^^
3" \
    "$(run_repl 'proc again() { try { f() } except e { raise } }
proc later() { return more() }
proc more() { return 3 }
emit later()
quit')"

# So does an interface, until it is typed again.
assert_eq "an interface holds on later lines" "true false true
true
false
Traceback (most recent call last):
  File \"<repl>\", line 1, column 7, in <top-level>
TypeError: s must be Shape, not Dog, which has no 'size'" \
    "$(run_repl 'interface Shape { alloc legs: Int }
type Some := Shape | None
class Dog { alloc legs := 4 }
alloc dog := Dog()
emit "" + (dog is Shape) + " " + (5 is Shape) + " " + (none is Some)
dog is Some
interface Shape { alloc size: Int }
dog is Shape
alloc s: Shape := dog
quit')"

# And type parameters.
assert_eq "type parameters hold on later lines" "[\"a\", 1]
Traceback (most recent call last):
  File \"<repl>\", line 1, column 3, in <top-level>
  File \"<repl>\", line 3, column 18, in Stack.push
TypeError: x of push() must be Int | String, not Float
2" \
    "$(run_repl 'type Few<T> := T | None
class Stack<T: Int | String> {
    alloc items: [T] := []
    proc push(x: T): Stack<T> {
        append(self.items, x)
        return self
    }
}
alloc s: Few<Stack<Int>> := Stack()
s.push("a").push(1).items
s.push(1.5)
proc last<T>(all: [T]): T { return all[-1] }
last([1, 2])
quit')"

# Compile errors don't kill the REPL either.
assert_contains "syntax error keeps REPL alive" "ok" \
    "$(run_repl 'this is not valid OMG
emit "ok"
quit')"

section "REPL: values are shown"

assert_eq "an expression shows its value, as it is written in a program" '42
"Ada \"L\"\n"
[1, "1", 2.5, none, {a: true, "b c": []}]
3
3
"a # b"' \
    "$(run_repl 'alloc a := 2
a * 21
"Ada \"L\"\n"
[1, "1", 2.5, none, {a: true, "b c": []}]
1 +
2
(1
+ 2)
"a # b" # c
quit')"

assert_eq "a call shows what it gives, and nothing for none" '3
[1]
P {x: 3}
<class P>
<proc>' \
    "$(run_repl 'proc f(x) { return x + 1 }
proc nothing() { }
f(2)
nothing()
none
alloc xs := []
append(xs, 1)
xs
class P { proc init(x) { self.x := x } }
P(3)
P
f
quit')"

assert_eq "a list that holds itself has an end" '[...]' \
    "$(run_repl 'alloc xs := []
append(xs, xs)
xs
quit' | sed 's/\[\[*/[/; s/\]\]*$/]/')"

assert_eq "a mistake in an expression is shown where it is" "SyntaxError: Unexpected token '*' on line 1 in <repl>
  1:4 | 1 +* 2
      |    ^" \
    "$(run_repl '1 +* 2
quit')"

section "REPL: what was typed before"

# Two procs of one name that are inside others, and two classes.
assert_eq "nested procs of one name stay apart" "[1, 2]
[\"A\", \"B\"]
[\"mk\", \"mk2\"]" \
    "$(run_repl 'proc f() { proc h() { return 1 } return h() }
proc g() { proc h() { return 2 } return h() }
emit [f(), g()]
class A { proc hi() { alloc z := proc() { return "A" } return z() } }
class B { proc hi() { alloc z := proc() { return "B" } return z() } }
emit [A().hi(), B().hi()]
proc mk() { class X { proc hi() { return "mk" } } return X() }
proc mk2() { class X { proc hi() { return "mk2" } } return X() }
emit [mk().hi(), mk2().hi()]
quit')"

assert_eq "super is the class above, not the last one typed" "puppy dog animal 4" \
    "$(run_repl 'class Animal { proc init(n) { self.n := n } proc who() { return "animal " + self.n } }
class Dog extends Animal { proc init(n) { super.init(n + 1) } proc who() { return "dog " + super.who() } }
class Puppy extends Dog { proc who() { return "puppy " + super.who() } }
emit Puppy(3).who()
quit')"

assert_eq "two modules with procs of one name" "[1, 2]
true" \
    "$(run_repl 'import "tests/conformance/modules/only_procs.omg" as one
import "std/list" as list
import "std/path" as path
emit list.sort([2, 1])
emit list.contains(["a/b"], path.join("a", "b"))
quit')"

# A proc that is typed later, with other arguments than it is called with.
assert_eq "a call of a proc that comes later" "UndefinedIdentError: notyet has no value yet
[1, 10]
TypeError: function 'notyet' expects 1 argument, got 2
100" \
    "$(run_repl 'proc now(x) { return notyet(x) }
now(1)
proc notyet(x, y := 10) { return [x, y] }
emit now(1)
proc notyet(x) { return x * 100 }
notyet(1, 2)
emit now(1)
quit' | grep -v '^Traceback\|^  File')"

# Typed again, it is another one, and who has the old one keeps it.
assert_eq "a proc that is typed again" "[1, 2]
[120, 3]
300000" \
    "$(run_repl 'proc f() { return 1 }
alloc old := f
proc f() { return 2 }
emit [old(), f()]
proc fact(n) { return n < 2 ? 1 : n * fact(n - 1) }
alloc first := fact
proc fact(a, b) { return a + b }
emit [first(5), fact(1, 2)]
proc count(n, k) { if n == 0 { return k } return count(n - 1, k + 1) }
emit count(300000, 0)
quit')"

assert_eq "a line with an error leaves nothing behind" "UndefinedIdentError
8" \
    "$(run_repl 'proc f(a, b := zz ? 1 : b) { return a }
proc h() { return b }
try { h() } except e { emit e[:19] }
proc k(x: [Int]) { return x }
class Dict { proc init() { self.a := 8 } }
emit Dict().a
quit' | grep -v 'default value\|^ ')"

section "REPL: classes with operators"

# A line has to know what the classes of the lines before it say, and a proc what
# those say that come after it.
assert_eq "operators of a class that was typed before" "P5
sum: P5
true
3
P4
neg" \
    "$(run_repl 'proc add(a, b) { return a + b }
class P { proc init(x) { self.x := x }
proc __add__(o) { return P(self.x + o.x) }
proc __eq__(o) { return self.x == o.x }
proc __str__() { return "P" + self.x } }
alloc p := P(2)
emit p + P(3)
emit "sum: " + add(p, P(3))
emit [p] == [P(2)]
emit add(1, 2)
p += p
emit p
class N extends P { proc __neg__() { return "neg" } }
emit -N(1)
quit')"

# What an expression gives is shown as its class says; inside of others as it is written.
assert_eq "an object with __str__ alone, and in a list" "P5
[P5]
none there
Q {}" \
    "$(run_repl 'class P { proc init(x) { self.x := x }
proc __str__() { return "P" + self.x }
proc __getitem__(k) { return {x: self.x}[k] } }
P(5)
[P(5)]
P(5)["y"] ?? "none there"
class Q { }
Q()
quit' | sed 's/^"\(.*\)"$/\1/')"

section "REPL: the rest is in the next line"

assert_eq "try and except, a question and its answers" "got ZeroDivisionError
2" \
    "$(run_repl 'try { emit 1 / 0 }
except e { emit "got " + e[:17] }
emit false ? 1
: 2
quit')"

assert_contains "an empty line ends it" "Expected 'except' or 'finally' after 'try' block" \
    "$(run_repl 'try { emit 5 }

quit')"

section "REPL: procs with a yield"

# What was compiled before the first `yield` goes through a generator too.
assert_eq "a generator across turns" "0
3
2
true
[0, 1]
[4]
true
9" \
    "$(run_repl 'proc total(xs) { alloc n := 0 for x in xs { n += x } return n }
proc up(n) { for i in 0..n { yield i } }
alloc g := up(3)
g.next()
total(g)
total([1, 1])
g is Generator
[*up(2)]
proc up(n) { yield n }
[*up(4)]
4 in up(4)
alloc Generator := 9
Generator
quit')"
assert_contains "and one that has been gone through" "ValueError: this generator has been gone through already" \
    "$(run_repl 'proc one() { yield 1 }
alloc g := one()
[*g]
for x in g { x }
quit')"

section "REPL: arguments with names"

# What calls a proc by names can come many lines after the proc.
assert_eq "names for procs and classes of earlier turns" "[1, 2, 5]
[2, 1, 4]
[1, 2, 5]
8
[2, 1, 1]
1
[1, 5]" \
    "$(run_repl 'proc f(a, b := 1, c := a * 2) { return [a, b == 1 ? 2 : b, c] }
f(1, c: 5)
f(c: 4, b: 1, a: 2)[0:1] + [1, 4]
alloc g := f
g(1, c: 5)
class P { proc init(x, y := 2) { self.x := x self.y := y } proc sum(plus := 0, times := 1) { return (self.x + self.y) * times + plus } }
P(1, y: 3).sum(times: 2)
proc h(a, b := 1, c := a * 2) { return [c, b, a] }
[f, h][1](1, c: 2)
proc f(q) { return q }
f(q: 1)
proc g2(q, b := 1) { return [q, b] }
1 |> g2(b: 5)
quit')"
assert_contains "one that the new proc does not have" "'f' has no parameter 'a'" \
    "$(run_repl 'proc f(a) { return a }
f(a: 1)
proc f(q) { return q }
f(a: 1)
quit')"

section "REPL: at a terminal"

repl_typed=$("$OMG_NATIVE" "$REPO_ROOT/tests/repl/typing_test.omg" "$OMG_NATIVE" 2>&1 | tr -d '\r')
assert_contains "arrows, the lines before, and names that Tab completes" "checks passed" "$repl_typed"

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
