# 5. Statements

The statements of a file, a block or a proc are carried out in the order in which they stand there.

## Giving values

**[statements.alloc]** `alloc x := e` works out `e`, makes [the variable](03-names.md) and gives it the value. In `e` the name still means what it meant above.

```omg
;;;omg
proc f(n) {
    alloc inner := proc() {
        alloc n := n + 1
        return n
    }
    return [inner(), n]
}
emit f(1)                       # [2, 1]
```

**[statements.assign]** `x := e` works out `e` and gives the value to a variable that is there. The variable of a proc comes before one of the procs around it, and that before one of the file.

```omg
;;;omg
alloc n := 1
proc f() { n := n + 1 }
f()
emit n                          # 2
```

**[statements.store]** `x[i] := e` puts a value into a List or a Dict, and `x.name := e` into a Dict. `x` is worked out first, then `i`, then `e`. An index has to be there already, or it is an
IndexError; a negative one counts from the end. A key that is not there is added.

```omg
;;;omg
alloc xs := [1, 2]
xs[-1] := 20
alloc d := {}
d.a := 1
d["b"] := 2
emit [xs, d]                    # [[1, 20], {a: 1, b: 2}]
xs[2] := 3                      # IndexError
```

**[statements.change]** `x += e` is `x := x + e`, and so for `-=`, `*=`, `/=`, `//=`, `%=`, `&=`, `|=`, `^=`, `<<=` and `>>=`. For `a[i] += e` and `a.b += e` what stands on the left is worked out once, and its old value is taken before `e` is worked
out.

```omg
;;;omg
alloc xs := [1, 2, 3]
alloc i := 0
proc next() {
    i += 1
    return i
}
xs[next()] += 10
emit [xs, i]                    # [[1, 12, 3], 1]
alloc a := [1]
alloc b := a
a += [2]                        # a new list, since it is a := a + [2]
emit [a, b]                     # [[1, 2], [1]]
```

**[statements.pattern]** `alloc [a, b] := e` and `[a, b] := e` take a List apart: one name for each item, and patterns in patterns. `e` is worked out once and wholly before the first name gets a value. What is no List is a TypeError, and
a List with more or fewer items a ValueError. `_` takes nothing. The parts are gone through from left to right, so when one of them is an error, the names in front of it have got their values.

```omg
;;;omg
alloc [a, [b, _]] := [1, [2, 3]]
[a, b] := [b, a]
emit [a, b]                     # [2, 1]
[a, b] := [1, 2, 3]             # ValueError
```

**[statements.pattern-rest]** One name in the `[ ]` of a pattern, at any place, can have a `*` in front of it. It gets a new List of the items that the others leave, which may be none. A List that has not enough for the others is a ValueError.

```omg
;;;omg
alloc [first, *rest] := [1, 2, 3]
alloc [*init, [x, *_], last] := [[4, 5], 6]
emit [first, rest, init, x, last]       # [1, [2, 3], [], 4, 6]
[first, last, *rest] := [1]     # ValueError
```

**[statements.pattern-fields]** `{name}` in the place of a name gives `name` what `e.name` gives, of a Dict, an object, a class or a module, with the errors that this has: a KeyError if there is no such field, a TypeError if `e` has no fields.
What `e` has besides does not matter. `{key as other}` gives it to another name or to a pattern, and there the key may also be a word of the language or a text. A statement cannot begin with `{`, so fields are given to names that are there already only within `[ ]`.

```omg
;;;omg
import "std/math" as math
alloc person := {name: "Ada", "born in": 1815, address: {city: "London", zip: "W1"}}
alloc {name, "born in" as born, address as {city}} := person
alloc {gcd} := math
emit [name, born, city, gcd(12, 18)]    # ["Ada", 1815, "London", 6]
for {name as key, on} in [{name: "a", on: true}] { emit [key, on] }     # ["a", true]
alloc {phone} := person         # KeyError
```

## Showing and testing

**[statements.emit]** `emit e` writes the [text](02-values.md#how-values-are-shown) of `e` and a line end to the output of the program.

```omg
;;;omg
emit [1, "two"]                 # [1, "two"]
```

**[statements.emit-full]** When the disk is full to which the output goes, `emit` and `print` raise a `FileError.Full`. An output that nobody reads any longer, as in `program | head -1`, ends the program without a word: on Linux and macOS by the signal PIPE, on Windows with the exit code 1. That is also so when whoever started the program has that signal ignored; only a program that itself asks for that, with `signal_action`, goes on. To have no output at all is no error.

Tested with `tests/builtins.sh` and `tests/process.sh`.

**[statements.facts]** `facts e` does nothing when `e` [counts as true](02-values.md), and is an AssertionError otherwise. It is never left out.

```omg
;;;omg
facts 1 + 1 == 2
facts length([])                # AssertionError
```

**[statements.call]** An expression is a statement when it begins with a name, `self`, `super` or `[`, and is a call, an index or the like, or something handed on with `|>`. Its value is dropped. Other
expressions are none: a SyntaxError. A name of a [built-in function](12-builtins.md) alone is an error before the program runs, since it would do nothing.

```omg
;;;omg
alloc xs := []
append(xs, 1)
[3, 4] |> length
xs |> append(2)
emit xs                         # [1, 2]
```

```omg
;;;omg
1 + 2                           # SyntaxError
```

## Decisions

**[statements.if]** `if c { }` carries out its block if `c` [counts as true](02-values.md). Otherwise the conditions behind `elif` are worked out one after the other until one is true, and if none is, the block behind `else`
is carried out. `else if` is the same as `elif`.

```omg
;;;omg
proc size(n) {
    if n < 10 { return "small" } elif n < 100 { return "middling" } else { return "large" }
}
emit [size(5), size(50), size(500)]     # ["small", "middling", "large"]
```

**[statements.match]** `match e { case a, b { } case c { } else { } }` works out `e` once and then the values behind `case`, one after the other, until one is [equal](02-values.md) to it. The block of that one
is carried out and no other, or that of `else` if there is none. Without `else` nothing happens then.

```omg
;;;omg
proc kind(x) {
    match x {
        case 0 { return "nothing" }
        case 1, 2, 3 { return "few" }
        case [1, 2] { return "a list" }
        else { return "something" }
    }
}
emit [kind(0), kind(2.0), kind([1, 2]), kind("0")]      # ["nothing", "few", "a list", "something"]
```

**[statements.case-test]** A comparison without its left side, `case < e`, stands in the place of a value and is [the comparison](04-expressions.md) of the value of the `match` with `e`: `==`, `!=`, `<`, `<=`, `>`, `>=`, `in`, `not in`, `is` and `is not`. It has the errors of that comparison too. There is one of them, and no `and` or `or` behind it.

```omg
;;;omg
class Circle { }
proc kind(x) {
    match x {
        case is Circle { return "a circle" }
        case < 0, in 10..20 { return "below 0 or 10 to 19" }
        case not in [1, 2] { return "neither 1 nor 2" }
    }
}
emit [kind(Circle()), kind(-1), kind(12), kind(3), kind(2)]     # ["a circle", "below 0 or 10 to 19", "below 0 or 10 to 19", "neither 1 nor 2", none]
kind("a")                       # TypeError
```

**[statements.case-if]** `case a, b if c { }` works out `c` when the value fits `a` or `b`, and the block is carried out when `c` [counts as true](02-values.md). Otherwise the next `case` is tried.

```omg
;;;omg
proc sign(x, strict) {
    match x {
        case 0 if strict { return "zero" }
        case >= 0 { return "plus" }
        else { return "minus" }
    }
}
emit [sign(0, true), sign(0, false), sign(-3, true)]    # ["zero", "plus", "minus"]
```

**[statements.case-pattern]** `case alloc p { }` asks whether the value of the `match` fits the pattern `p`. It fits

- a name, whatever it is, and `n: T` if it [fits the type](08-types.md);
- `[ ]` if it is a List with as many items, or with a `*` at least as many as the others, and each of them fits its part;
- `{ }` if it is a Dict, an object, a class or a module that has each of the fields, and each of them fits its part;
- a number, a text, `true`, `false`, `none` and a name with a dot, such as `limits.MOST`, if it is equal to that. These can stand for an item, behind `as`, and behind the key of a field: `{kind: "circle"}`.

What does not fit is no error, the next `case` is tried then. A case has one pattern and nothing beside it but `if` and a condition.

```omg
;;;omg
proc told(m) {
    match m {
        case alloc ["move", dx: Int, dy: Int] { return f"by {dx} and {dy}" }
        case alloc [command, *more] if length(more) > 0 { return f"{command} with {length(more)}" }
        case alloc {error as {code: 404, text}} { return text }
        case alloc {error} { return f"error {error}" }
        case alloc n: Int | Float { return n + 1 }
    }
}
emit [told(["move", 1, 2]), told(["move", "a", 2]), told(["stop"])]     # ["by 1 and 2", "move with 2", none]
emit [told({error: {code: 404, text: "not there"}}), told({error: 5, at: 1}), told(7)]     # ["not there", "error 5", 8]
```

**[statements.case-names]** The names of such a pattern are declared as if an `alloc` stood in the block of the case, so [other cases may declare the same](03-names.md), and have no type: a type behind them is only asked for. All of them get their values when the whole pattern fits, and before the condition is worked out.

```omg
;;;omg
proc last(m) {
    match m {
        case alloc [a, 5] { return a }
        case alloc {a: Int} if a > 9 { return -a }
        else { return a }
    }
}
emit [last([1, 5]), last({a: 10}), last({a: 3})]        # [1, -10, 3]
```

**[statements.case-type]** Behind the key of a field a name with a dot is a type if the file that is imported by the name in front of it has a class or a type of the other name, and else a value. `{at: zoo.Pet}` declares `at`, `{level: log.WARN}` compares.

<!-- file: zoo.omg -->
```omg
;;;omg
class Pet { proc init(name) { self.name := name } }
alloc HOME := "a cage"
```

```omg
;;;omg
import "zoo.omg" as zoo
for x in [{at: zoo.Pet("Rex")}, {at: "a cage"}, {at: 1}] {
    match x {
        case alloc {at: zoo.HOME} { emit "at home" }
        case alloc {at: zoo.Pet} { emit at.name }
        else { emit "nobody" }
    }
}
```

```output
Rex
at home
nobody
```

## Loops

**[statements.loop]** `loop c { }` works out `c` and carries out the block as long as it counts as true.

```omg
;;;omg
alloc n := 100
loop n > 1 { n := n // 3 }
emit n                          # 1
```

**[statements.for]** `for x in y { }` carries out its block once for each item of a List, each number of a range, each character of a String or each key of a Dict, in their order. Another value is a TypeError. `y` is worked out once. For [a generator](06-procs.md) see [procs.generator-for], for an object [classes.op-for].

```omg
;;;omg
for x in [1, "b"] { emit x }
for i in 2..4 { emit i }
for c in "hé" { emit c }
for k in {one: 1, two: 2} { emit k }
```

```output
1
b
2
3
h
é
one
two
```

**[statements.for-two]** `for i, x in y { }` has the place, from 0, and the item, and for a Dict the key and the value. For each of the names a pattern may stand, as in [statements.pattern], [statements.pattern-rest] and [statements.pattern-fields].

```omg
;;;omg
for i, c in "ab" { emit f"{i}{c}" }
for k, [a, b] in {sum: [1, 2]} { emit f"{k} {a + b}" }
```

```output
0a
1b
sum 3
```

**[statements.for-changes]** The loop has its own copy of what it goes over only for a Dict: its keys as they were at the beginning. In a List that changes meanwhile, it goes on with what stands at the next place, and ends behind the
last item that is there then. A value that the block gives to `x` does not change the next turn.

```omg
;;;omg
alloc xs := [1, 2, 3]
alloc seen := []
for x in xs {
    append(seen, x)
    if x == 1 { append(xs, 4) }
    x := 100
}
emit seen                       # [1, 2, 3, 4]
alloc d := {a: 1, b: 2}
for k in d { d[k + k] := 0 }
emit dict_keys(d)               # ["a", "b", "aa", "bb"]
```

**[statements.jumps]** `break` ends the innermost loop around it in the same proc, and `continue` its turn. Outside of a loop they are a SyntaxError, and so is `return` outside of a proc.

```omg
;;;omg
for i in 0..10 {
    if i == 1 { continue }
    if i == 3 { break }
    emit i
}
```

```output
0
2
```

```omg
;;;omg
return 5                        # SyntaxError
```

## At the end of a block

**[statements.defer]** `defer S`, with a statement or a block `S`, carries out `S` when the block that it stands in ends, however that happens: at its end, by `return`, `break` or `continue`, or by an error. It does the same as
`try { what follows in the block } finally { S }`. So of several the last one comes first, and what the program has not reached is not carried out.

```omg
;;;omg
proc work(n) {
    defer emit "one"
    if n == 0 { return "early" }
    defer emit "two"
    return "late"
}
emit work(1)
emit work(0)
```

```output
two
one
late
one
early
```

**[statements.defer-when]** `S` is worked out at the end of the block, with the values that its variables have then. A value behind `return` is worked out before.

```omg
;;;omg
proc f() {
    alloc n := 1
    defer { n := 100 }
    defer emit n
    n := 2
    return n
}
emit f()
```

```output
2
2
```

**[statements.defer-place]** In a loop it is the end of the turn, and at the top level of a file the end of the file. When nothing follows in the block, `defer` is a SyntaxError. `return`, `break` and `continue` cannot lead out of `S`, and a declaration cannot stand directly behind `defer`.

```omg
;;;omg
defer emit "the end"
for i in 0..2 {
    defer emit f"turn {i} ends"
    emit f"turn {i}"
}
```

```output
turn 0
turn 0 ends
turn 1
turn 1 ends
the end
```

```omg
;;;omg
alloc file := none
if file != none { defer file_close(file) }      # SyntaxError
```
