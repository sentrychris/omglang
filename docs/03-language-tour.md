# 03 · Language tour

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

All of the language on one page, for people who program already. If you've used Python or JS,
most of it will feel familiar, with a few quirks (declaration vs assignment, the `;;;omg` header,
keywords like `proc` and `facts`). To learn it step by step, with programs that are of use, take
[the guide](guide/README.md).

## The header

OMG files conventionally start with:

```omg
;;;omg
```

It's stripped by the lexer if present. The header isn't required — every
way of running a file (`omg`, `--compile`, `--check`, `--build`, `--disasm`)
accepts a file without it — but it's the canonical way to mark
a file as OMG source (so editors and tools can recognize it).

## Types

| Type    | Examples                            |
| ------- | ----------------------------------- |
| Int     | `42`, `-7`, `0xff`, `0o755`, `0b1010`, `1_000_000` (64-bit signed) |
| Float   | `3.14`, `1.0e-3`, `3.141_592`       |
| String  | `"hello"`, `"line\n"`, `f"hi {name}"` |
| Bool    | `true`, `false`                     |
| None    | `none`; also produced when a `proc` falls off the end without `return`. `emit none` prints `none`. |
| List    | `[1, 2, 3]`, `[]`, `["a", 5, true]` |
| Dict    | `{name: "Ada", age: 36}`            |
| Closure | from `proc` definitions or inline `proc(x) { ... }` expressions |

Hex (`0x...`), octal (`0o...`), and binary (`0b...`) integer literals
and internal `_` digit separators (`1_000_000`, `0xFF_00`, `3.141_592`)
are all supported; there are no `nan` / `inf` literals. Signed 64-bit
integer overflow on `+`, `-`, `*`, unary `-`, `abs`, `//`, and `pow`
raises `ValueError` consistently across every back end (and
`INT64_MIN % -1` is `0`). List and dict elements, call arguments, and
`proc` parameter lists are separated by commas (trailing commas are
allowed); leaving a comma out is a `SyntaxError`.

Lists and dicts are heterogeneous. Equality is structural (`[1,2] == [1,2]`).

## Variables

OMG distinguishes **declaration** (`alloc`) from **assignment** (`:=`).

<!-- omg: wrong -->
```omg
alloc x := 5     # introduces a new binding
x := 6           # reassigns the existing binding
x += 4           # compound assignment (now 10)
y := 7           # ERROR: y is not declared
```

Compound assignment (`+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `&=`, `|=`,
`^=`, `<<=`, `>>=`) works on variables, dict attributes (`d.count += 1`),
and indexed slots (`xs[i] += 1`), evaluating the target object and index
only once. Lists and byte lists also support **destructuring**
declarations and simultaneous swaps (including nested patterns and `_`
wildcards):

```omg
alloc [first, _, last] := [10, 20, 30]
[first, last] := [last, first]      # simultaneous swap without a temp
alloc [head, [mid, _]] := [1, [2, 3]]
```

This catches typos. Without `alloc`, a misspelled name like `cont` instead
of `count` would either silently create a new binding or shadow the outer
one. With `:=` requiring a declaration, a program with the typo does not even begin:

<!-- omg: wrong -->
```omg
alloc count := 0
cont := count + 1   # → UndefinedIdentError: cont (did you mean 'count'?)
```

Use `alloc` once per name per scope. Re-declaring inside a loop body is fine
(each iteration is a fresh scope).

## Output

```omg
emit "hello"        # hello   ← and ends the line
emit 42 + 8         # 50
emit [1, 2, 3]      # [1, 2, 3]
emit ["1", 1, none] # ["1", 1, none]
```

`emit` is a statement, not a function. It always takes one expression.

A text on its own is shown as it is, and `none` as `none`. Inside a list, a
dict or an object both are shown as they are written in a program: a text in
quotes, with `\n` for the end of a line, and `none`. A key of a dict has quotes
only when it is no word, `{name: "Ada", "two words": 2}`. The same goes for `+`
and f-strings, which make the same text of a list. To show texts to people,
put them together: `list_join(names, ", ")`.

## Long expressions

An expression ends with its line. It goes on in the next one behind an
operator, and anywhere between parentheses:

```omg
alloc [price, count, shipping] := [30, 4, 5]
alloc [country, paid_already] := ["Iceland", false]

alloc total := price * count +
    shipping
if (total > 100
    and country == "Iceland"
    or not (paid_already
        and total > 0)) {
    emit "free delivery"
}
alloc text := ("one part "
    + "and another")
```

## Control flow

```omg
alloc [x, status, ready] := [7, 404, false]

if x > 0 {
    emit "positive"
} elif x < 0 {                     # `else if` also works; newlines before elif/else ok
    emit "negative"
} else {
    emit "zero"
}

match status {                     # structural `==` dispatch; subject evaluated once
    case 200, 201 { emit "ok" }
    case 404 { emit "not found" }
    else { emit "other" }
}

loop x < 100 {
    x += 1
    if x % 2 == 0 { continue }     # back to the test
    if x == 51 { break }
}

for k in 0..5 {                    # zero-allocation range loop (`..` excl, `..=` incl)
    emit k
}

for item in [1, 2, 3] {            # lists, byte lists, strings, or dict keys
    emit item
}

for i, item in ["a", "b"] {        # (index, item) on lists, byte lists, ranges, and strings
    emit f"{i}: {item}"
}

for k, v in {a: 1, b: 2} {         # (key, value) on dicts, in insertion order
    emit f"{k}={v}"
}

for [a, b] in [[1, 2], [3, 4]] {   # destructuring in `for` (nested patterns & `_` ok)
    emit a + b
}

if not ready { emit "waiting" }
```

There's no `while`: `loop` is the while. Both `elif` and `else if` work,
and newlines are allowed before `elif`, `else`, `except`, and `finally`.
`match` tests comma-separated `case` expressions left-to-right with `==`
and runs the optional `else` arm if none match. `for x in xs` evaluates
`xs` once; ranges `a..b` and `a..=b` iterate directly without allocating
a list, dicts iterate in insertion order, and destructuring patterns work
in both 1-variable (`for [a, b] in pairs`) and 2-variable
(`for i, [a, b] in pairs`) loops. `not` binds looser than a comparison
and tighter than `and`, so `not a == b and c` is `(not (a == b)) and c`.

## Expressions: ranges, membership, pipes & coalescing

OMG packs expressive, composable operators that all compile down to its
core bytecode with zero extra runtime overhead:

```omg
# Ranges (`..` half-open, `..=` inclusive) & membership (`in` / `not in`)
emit 1..=5                         # [1, 2, 3, 4, 5]
emit 3 in 1..5                     # true  ← two comparisons, no list is made
emit "ell" in "hello"              # true  ← a part of a text; also a key of a dict, an item of a list
emit "z" not in {a: 1, b: 2}       # true

# Exponentiation (`**`, right-associative, same rules as `pow`)
emit 2 ** 10                       # 1024
emit 2 ** 3 ** 2                   # 512   ← 2 ** (3 ** 2)
emit 9.0 ** 0.5                    # 3.0

# Ternary conditional (`?:`) & nullish coalescing (`??`)
alloc [score, configured_port, options] := [75, none, {size: 10}]
alloc label := score >= 70 ? "pass" : "retry"
alloc port := configured_port ?? 8080   # only `none` triggers fallback (`0`, `false`, `""` kept)
alloc color := options.color ?? "red"   # also when options has no such key
alloc folder := args[1] ?? "."          # or the list is too short

# Pipe operator (`|>`): feeds the left value as the first argument on the right
proc dbl(x) { return x * 2 }
proc add(a, b) { return a + b }
emit 5 |> dbl |> add(3)            # 13    ← add(dbl(5), 3)
emit ["a", "b", "c"] |> list_join("-")  # a-b-c
```

`??` short-circuits (its right-hand side is evaluated only when the left
is `none`). A key, a field or an item that is not there counts as `none`, so
counting is `counts[word] := (counts[word] ?? 0) + 1`. That is only so for the
last step: `options.window.width ?? 80` raises a KeyError when there is no
`window`; `(options.window ?? {}).width ?? 80` does not. `|>` works with procs, builtins, static module calls
(`data |> json.pretty(2)`), closures, anonymous procs, classes, and
callable objects.

## Functions

```omg
proc add(a, b) {
    return a + b
}

proc make_adder(n) {
    return proc(x) {      # inline anonymous proc (captures `n` by reference)
        return x + n
    }
}

alloc add5 := make_adder(5)
emit add5(7)              # 12
```

Procs can be named (`proc add(a, b) { ... }`) or written inline as
anonymous closure expressions (`proc(x) { return x * 2 }`), passed
around as values, returned, and called via the result. So can builtins, by their name:
`list.map(words, length)`. Named nested
procs capture from their enclosing scope the same way.

A nested proc can call itself, and keeps what it captured while it does:

```omg
proc sum_to(limit, step) {
    proc walk(k) {
        if k > limit { return 0 }
        return k + walk(k + step)   # `limit` and `step` are still visible
    }
    return walk(0)
}
emit sum_to(10, 5)            # 15
```

A closure captures the variables that exist *at the point where the
nested proc is written*. Using a variable that the enclosing proc only
declares further down is therefore a compile-time error, rather than a
surprise at run time:

<!-- omg: wrong -->
```omg
proc outer() {
    proc get() { return late }    # SyntaxError: 'late' is used in a nested
    alloc late := 1               # proc before the enclosing proc declares it
    return get()
}
```

Move the `alloc` (or the sibling `proc`) above the nested proc that uses
it. Names declared at the top level of a file are globals and are exempt:
they are looked up when the proc runs.

Tail calls to top-level procs (and to exported procs of static top-level
imports) are optimized — recursion of any depth doesn't blow the stack:

```omg
proc count_down(n) {
    if n == 0 { return "done" }
    return count_down(n - 1)   # tail call — no stack growth
}
emit count_down(1000000)       # done
```

Three cases are ordinary calls instead, and do use a stack frame each:

- `return f(...)` inside a `try` block. The handler has to stay in place
  while `f` runs, otherwise an error raised by `f` would escape the
  `except` written around it.
- A call through a value: a nested proc (including one calling itself), a
  parameter, or anything held in a variable.
- A tail call to another proc in a program transpiled to JavaScript, which
  has no tail-call elimination. A proc that calls itself becomes a loop
  there, as deep as you like.

How deep ordinary recursion can go depends on how the program is run.
The interpreter (`omg --vm foo.omg`) keeps its call stack on the heap
and is limited only by memory. Machine code, which is what `omg foo.omg`
and a built executable are, uses the machine stack, 64 MiB of it: several
hundred thousand frames when built to machine code, and about 15,000 when
built through C, whose frames are much larger. JavaScript uses the engine's.
Running out is not a crash anywhere: it raises
`RuntimeError: maximum recursion depth exceeded`, which `try` /
`except` can catch.

### Default values

The last parameters can have a value for calls that leave them out:

```omg
proc greet(name, greeting := "Hello", mark := greeting == "Hello" ? "." : "!") {
    return greeting + ", " + name + mark
}
emit greet("Ada")               # Hello, Ada.
emit greet("Ada", "Welcome")    # Welcome, Ada!
emit greet("Ada", "Hi", "?")    # Hi, Ada?
```

The value is worked out by each call that needs it, so a list there is a
new one each time. It can use the parameters before its own, the names
around the proc and, in a method, `self`. `none` is an argument like any
other: whoever writes it does not get the default value.

```omg
proc add_to(item, items := []) {
    append(items, item)
    return items
}
emit add_to(1)                  # [1]
emit add_to(2)                  # [2]
```

It works for every kind of proc: methods, `init`, procs without a name
and procs in a variable. With a type, the value comes behind it:
`proc wait(seconds: Float := 1.0)`.

### Arguments with names

A call can say which parameter a value is for. Then nobody has to look up what
the `true` in `resize(photo, 800, none, true)` does, and one can leave out what
comes before it:

```omg
proc resize(photo, width := 800, height := width / 2, sharp := true) {
    return f"{photo}: {width} x {height}, {sharp ? "sharp" : "soft"}"
}
emit resize("cat", sharp: false)            # cat: 800 x 400.0, soft
emit resize("cat", height: 10, width: 20)   # cat: 20 x 10, sharp
```

- The arguments with names come last, in any order. Their values are worked out in
  the order in which they stand.
- Whoever writes the proc does nothing for it. It works for procs, methods,
  classes (`Point(x: 1, y: 2)`, with the names in `init`), `super.init(name: n)`,
  `x |> f(b: 1)` and a proc in a variable.
- A name that the proc does not have, one that gets two values and one that is
  missing are errors, before the program begins where the compiler knows what is
  called: `'resize' has no parameter 'widht' (did you mean 'width'?)`.
- **So the names of parameters belong to what a module offers.** One that begins
  with `_` has no name for callers: `proc sum(xs, _from := 0)` keeps it for itself.
- Built-in functions such as `length` have no names for their arguments.

It costs nothing where the compiler knows the proc; the call is the same as without
names. Otherwise finding the right place costs about as much as calling with fewer
arguments than there are parameters. The [decision record](adr/0086-arguments-with-names.md)
says why it is this way.

### Types, where you want them

You can write down what a parameter, a result or a variable is:

```omg
proc average(numbers: [Float]): Float? {
    if length(numbers) == 0 { return none }
    alloc sum: Float := 0.0
    for n in numbers { sum += n }
    return sum / length(numbers)
}
```

`Int?` is "an Int or `none`", `Int | Float` is one or the other, `[Int]`
is a list of Ints, `{Int}` a dict whose values are Ints, and the name of a
class means an object of that class or of one that extends it. `Any` says
nothing.

A proc that is handed to another one is `Proc`, or says what it is called with and
what it gives: `proc(Int): Bool`. A type that is long, or that you write often, gets a name:

```omg
type Json := None | Bool | Int | Float | String | [Json] | {Json}
type Test := proc(Float): Bool

proc first(numbers: [Float], fits: Test): Float? {
    for n: Float in numbers {
        if fits(n) { return n }
    }
    return none
}
emit first([1.5, 2.5], proc(n) { return n > 2.0 })     # 2.5
alloc [width: Int, height: Int] := [80, 24]
```

`type` stands at the top level of a file, and other files write `shapes.Json` for one of a file
that they import as `shapes`. As the lines above show, the names of a `for` and those that take a
list apart can have types too. So can the fields of a class:

```omg
class Account {
    alloc owner: String                 # no value to begin with
    alloc cents: Int := 0
    proc init(owner) { self.owner := owner }
    proc pay(amount: Int) { self.cents += amount }
}
alloc account := Account("Ada")
account.pay(500)
emit account.cents                      # 500
```

Such a field holds what it says for as long as the object is there. Each store is tested, in the methods and
from outside, so `account.cents := "all of it"` is a TypeError that says `Account.cents must be Int, not String`.

An interface says what something has to have, whatever it is. No class says that it fits one: it fits when the fields
and methods are there.

```omg
interface Shape {
    alloc name: String
    proc area(): Float
}
class Square {
    alloc name := "square"
    alloc side := 2.0
    proc area(): Float { return self.side * self.side }
}
proc describe(shape: Shape): String {
    return f"a {shape.name} of {shape.area()}"
}
emit describe(Square())                 # a square of 4.0
emit describe({name: "dot", area: proc() { return 0.0 }})       # a dot of 0.0
```

`is` asks whether a value fits a type. Any type that has a name can stand behind it:

```omg
type Id := Int | String
interface Named { alloc name: String }
proc show(x) {
    if x is Named { return x.name }
    if x is Id { return f"number {x}" }
    return x is None ? "nothing" : "something else"
}
emit [show({name: "Ada"}), show(7), show(none), show([])]     # ["Ada", "number 7", "nothing", "something else"]
```

A proc or a class that works with values of any type, but always the same one, has a *type parameter*. It stands in
`< >` behind the name, and is a type in everything below:

```omg
class Stack<T> {
    alloc items: [T] := []
    proc push(x: T) { append(self.items, x) }
    proc pop(): T? { return self.items == [] ? none : list_pop(self.items) }
}
proc first<T>(items: [T], fits: proc(T): Bool): T? {
    for x in items { if fits(x) { return x } }
    return none
}
proc larger<N: Int | Float>(a: N, b: N): N { return a > b ? a : b }

alloc numbers: Stack<Int> := Stack()
numbers.push(3)
emit numbers.pop()                                                      # 3
emit first(["Ada", "Linus"], proc(name) { return length(name) > 3 })    # Linus
emit larger(2.5, 1.5)                                                   # 2.5
```

`Stack<Int>` is a stack of Ints, and `first` gives a String for a list of Strings. What stands behind the colon, as in
`<N: Int | Float>`, is what the type has to be. Names for types and interfaces can have type parameters
as well: `type Maybe<T> := T | None`. Nobody writes them in a call: it is `Stack()` and
`first(names, f)`, and what they are is seen from the values.

These are for [`omg --check`](07-debugging.md#static-checking), which finds `numbers.push("four")` before the
program runs. While it runs, only what stands behind the colon is tested.

Types are never needed, but what is written holds. This raises a
TypeError that names the parameter, at the call and not three calls later:

<!-- omg: wrong -->
```omg
average("1, 2, 3")      # TypeError: numbers of average() must be [Float], not String
```

Nothing is converted on the way (`average([1])` takes the Int as it is,
because only the list itself is tested while a program runs, not every
item in it). [`omg --check`](07-debugging.md#static-checking) reads the
program without running it and finds the lines that cannot be right,
items included. It also knows what operators and builtins take, so it
finds `length(5)` in a program that has no types at all.

Two decision records say why it is this way: [the first types](adr/0013-optional-types.md) and
[types for whole programs](adr/0075-types-for-whole-programs.md).

### Generators: one value after the other

A proc with a `yield` in it hands out values one by one, and `for` takes them:

```omg
proc countdown(n) {
    emit "begin"
    loop n > 0 {
        yield n
        n -= 1
    }
    emit "end"
}
for x in countdown(3) { emit x }        # begin, 3, 2, 1, end
```

A call of such a proc runs nothing of it yet. It gives a `Generator`, and the
loop runs that from one `yield` to the next. So nothing has to be there before
it is needed, and the caller can stop at any time. That suits what comes bit by
bit, what is large, and what has no end:

```omg
proc pieces(path) {
    alloc f := file_open(path, "rb")
    defer file_close(f)
    loop true {
        alloc piece := file_read(f, 65536)
        if length(piece) == 0 { return }
        yield piece
    }
}

proc has_a_zero(path) {
    for piece in pieces(path) {
        if 0 in piece { return true }       # the file is closed here, too
    }
    return false
}
```

- **However the loop ends, the generator ends with it**: at the last value, by
  `break` or `return`, or by an error. Its `finally` and `defer` are carried out then.
- `return` without a value ends a generator early. With a value it is a
  SyntaxError: what it gives is what it yields.
- One generator is for one loop. A second loop over the same one is a
  ValueError; call the proc again for another.
- `[f(x) for x in g]`, `[*g]` and `x in g` take a generator too, and so does
  `for i, x in g`, where `i` counts from 0. The first two make a list of
  all the values, so not for one that never ends.

Without a loop, `g.next()` gives the next value, and `none` when there is none
left, or what stands in the brackets: `g.next("over")`. `g.close()` ends it. Two
side by side:

```omg
proc down(n) { loop n > 0 { yield n  n -= 1 } }
proc letters() { for c in "abc" { yield c } }
alloc first := down(2)
alloc second := letters()
loop true {
    alloc n := first.next()
    if n == none { break }
    emit f"{n}{second.next()}"          # 2a ← and 1b in the second turn
}
second.close()
```

A class whose objects go into `for` writes its [`__iter__`](#operators-for-your-own-classes)
best with `yield`:

```omg
class Tree {
    proc init(value, left := none, right := none) {
        self.value := value
        self.left := left
        self.right := right
    }
    proc __iter__() {
        if self.left != none { for x in self.left { yield x } }
        yield self.value
        if self.right != none { for x in self.right { yield x } }
    }
}
emit [*Tree(2, Tree(1), Tree(3))]       # [1, 2, 3]
```

As a type it is written `Generator`, or `Generator<Int>` to say what it yields:
`proc countdown(n: Int): Generator<Int>`. `omg --check` holds the `yield`s to that,
and knows it in the loop.

`yield` is a word only at the beginning of a statement, with a value behind it.
A value from a generator costs about 100 ns. Of a list that is there anyway, a
loop over the list is much faster. The
[decision record](adr/0084-generators.md) says why it is this way.

## Classes & inheritance

OMG has first-class single-inheritance classes with implicit `self`,
per-instance field defaults, `super`, `static` members, callable objects
(`__call__`), and `is` / `is not` instance checks:

```omg
class Shape {
    static alloc created := 0
    alloc color := "indigo"            # fresh default evaluated per instance

    proc init(name, color) {           # `self` is implicit — don't list it as a param
        self.name := name
        self.color := color ?? self.color
        Shape.created += 1
    }

    proc area() { return 0.0 }
    proc describe() { return f"{self.name} ({self.color}): {self.area()}" }
    static proc total() { return Shape.created }
}

class Rect extends Shape {
    proc init(w, h) {
        super.init("Rect", "teal")     # calls parent init bound to `self`
        self.w := w
        self.h := h
    }

    proc area() { return float(self.w * self.h) }
}

class Square extends Rect {
    proc init(side) {
        super.init(side, side)
        self.name := "Square"
    }

    proc describe() {
        return f"[square] {super.describe()}"
    }
}

class Scaler {
    proc init(k) { self.k := k }
    proc __call__(shape) { return shape.area() * self.k }
}

alloc sq := Square(5)
emit sq.describe()                     # [square] Square (teal): 25.0
emit sq is Square                      # true
emit sq is Rect                        # true
emit sq is Shape                       # true
emit sq is not Scaler                  # true
alloc double_area := Scaler(2.0)
emit sq |> double_area                 # 50.0
emit Shape.total()                     # 1
```

Key properties:

- **Implicit `self` and bound methods**: instance methods receive `self`
  automatically, and referencing `sq.describe` produces a bound method
  closure that keeps its `self`.
- **Instances are dicts**: they hold their fields and `__class__`.
  Methods stay in the class and are looked up there, so an instance
  costs what its fields cost, and is freed when the last reference to it
  goes.
- **Per-instance defaults**: `alloc tags := []` inside a class body
  creates a fresh list for every new instance (no shared mutable-default
  trap), evaluated in parent-to-child order before `init`.
- **Hooks**: `alloc on_click := none` in a class can become `proc
  on_click()` in one that extends it. The lower class decides what a
  name is.
- **Inherited `init`**: if a subclass omits `proc init`, it inherits its
  nearest parent's constructor automatically.
- **First-class & callable**: classes are runtime values (you can assign
  them, return them from procs, pass them to `|>`, or extend a dynamic
  base expression). Any class defining `proc __call__(...)` produces
  directly callable instances.

### Operators for your own classes

A class can say what `+`, `==`, `<`, `a[k]`, `for` and so on do with its
objects, with methods that have the names of Python's:

```omg
class Money {
    proc init(cents) { self.cents := cents }
    proc __add__(other) { return Money(self.cents + other.cents) }
    proc __mul__(times) { return Money(self.cents * times) }
    proc __rmul__(times) { return self * times }       # for 3 * money
    proc __cmp__(other) { return self.cents - other.cents }
    proc __str__() { return f"{self.cents / 100:.2} EUR" }
}

alloc lunch := Money(1250)
emit 2 * lunch + Money(99)             # 25.99 EUR
emit f"{lunch} each, {[lunch, lunch]}" # 12.50 EUR each, [12.50 EUR, 12.50 EUR]
emit lunch > Money(1000)               # true
emit lunch == Money(1250)              # true
```

| Methods | For |
| ------- | --- |
| `__add__(other)` `__sub__` `__mul__` `__truediv__` `__floordiv__` `__mod__` `__pow__` | `+` `-` `*` `/` `//` `%` `**` (and `pow`) |
| `__and__(other)` `__or__` `__xor__` `__lshift__` `__rshift__` | `&` `\|` `^` `<<` `>>` |
| `__radd__(other)`, and an `r` in front of each of the others | the same when only the object on the right has a method; `other` is what stands on the left |
| `__neg__()` `__invert__()` | `-a` `~a` |
| `__eq__(other)`: a Bool | `==` `!=`, `match`, `x in list`, and objects in lists and dicts that are compared |
| `__cmp__(other)`: a number below, at or above 0, or `none` | `<` `<=` `>` `>=`; without an `__eq__` also `==` for two objects of related classes |
| `__str__()`: a String | `emit`, f-strings, `+` with a String, `raise`, keys of dicts, and objects in lists and dicts that become a text |
| `__len__()`: an Int | `length(a)` |
| `__getitem__(key)` `__setitem__(key, value)` | `a[key]` and `a[key] := value` |
| `__contains__(x)`: a Bool | `x in a` |
| `__iter__()`: something that `for` goes through | `for`, comprehensions, `[*a]`, and `x in a` if there is no `__contains__` |

The object on the left is asked first, then the one on the right. With a
String on either side `+` always makes a text. `a == none` asks nobody: no
object is `none`. A method whose name begins and ends with `__` and that is
not in this table (nor `__call__`) is an error, so that a slip is found at once.

`__iter__` gives a list, a dict or a text to go through, or another object that
has an `__iter__`. It can also [`yield`](#generators-one-value-after-the-other) the values:

```omg
class Deck {
    proc init() { self.cards := ["ace", "king", "queen"] }
    proc __iter__() { return self.cards }
    proc __len__() { return length(self.cards) }
    proc __getitem__(i) { return self.cards[i] }
}
alloc deck := Deck()
for card in deck { emit card }         # ace, king, queen
emit [length(deck), deck[-1], "king" in deck]      # [3, "queen", true]
```

The [decision record](adr/0080-operators-for-classes.md) says why it is this way,
and what a class cannot change.

Without a `__str__` an object is shown with its fields, `Money {cents: 1250}`,
and a class as `<class Money>`.

See [`examples/oop_shapes.omg`](../examples/oop_shapes.omg) for a full
runnable walkthrough.

## Strings

```omg
alloc s := "hello"
emit length(s)             # 5
emit s[0]                  # h
emit s[:2]                 # he     ← without a start: from the beginning
emit s[1:4]                # ell
emit s[::-1]               # olleh  ← the third number is the step
emit s + " world"          # hello world
emit f"greeting: {s}!"     # greeting: hello!
emit str_find(s, "ll")     # 2
emit chr(0x20AC)           # €
emit ascii("€")            # 8364
```

Strings are UTF-8 and preserve embedded NUL bytes (`\0` / `chr(0)`)
across every back end. Indexing, slicing, `length`, and `str_find`
operate on **code points**, not bytes:

```omg
alloc s := "héllo"
emit length(s)             # 5   ← not 6
emit s[1]                  # é
```

Supported string escapes include `\n`, `\t`, `\r`, `\\`, `\"`, `\'`,
`\0`, `\xNN`, `\uNNNN`, and `\u{H...}` (e.g. `"\u{1F600}"`). Prefix a
string with `f` for interpolation (`f"{a} + {b} = {a + b}"`; use `{{`
and `}}` for literal braces). Behind a `:` in the braces stands how the value
is laid out: a side, a width, zeros in front, digits behind the point, commas,
another base:

```omg
emit f"{9:02}:{5:02}"                       # 09:05
emit f"{3.14159:.2} {1234567:,}"            # 3.14 1,234,567
emit f"[{"left":<8}] [{42:8}] [{"mid":*^9}]"    # [left    ] [      42] [***mid***]
emit f"{255:x} {5:08b} {7:+}"               # ff 00000101 +7
alloc width := 10
emit f"[{"right":>{width}}]"                # [     right]
```

`chr(n)` accepts any Unicode scalar value
`0..0x10FFFF` (excluding UTF-16 surrogates) on all back ends, making
`chr` and `ascii` true inverses. To join many strings in linear time,
use `list_join(parts, sep)`.

For raw byte access use `string_bytes(s)`, which gives a
[byte list](#byte-lists), and `bytes_to_string(bytes)`.

## Lists

```omg
alloc xs := [1, 2, 3]
emit length(xs)            # 3
emit xs[0]                 # 1
emit xs[-1]                # 3   ← negative numbers count from the end
emit xs[:2]                # [1, 2]   ← `xs[:]` copies the whole list
emit xs[::2]               # [1, 3]   ← the third number is the step; `xs[::-1]` reverses
emit xs + [4, 5]           # [1, 2, 3, 4, 5]   ← a new list
emit [0, *xs, *4..6]       # [0, 1, 2, 3, 4, 5]   ← lists, byte lists and ranges
xs[0] := 99                # in-place mutation
emit xs                    # [99, 2, 3]
append(xs, 4)              # in-place push, amortized O(1)
emit list_pop(xs)          # 4   ← takes it out of this list; a second argument says which
list_truncate(xs, 2)       # in-place shrink to at most 2 items
emit xs                    # [99, 2]
```

**List comprehensions** build filtered/transformed lists concisely over
any iterable (including 2-variable and destructuring forms, with scoped
loop variables):

```omg
emit [x * x for x in 1..=5 if x % 2 == 1]           # [1, 9, 25]
emit [a + b for [a, b] in [[1, 2], [3, 4]]]         # [3, 7]
```

## Byte lists

A byte list holds only Ints from 0 to 255 and stores each in one
byte, where a list spends sixteen. It is what `file_read` on a binary
handle, `tcp_read`, `stdin_read_bytes` and `string_bytes` return, and
the thing to keep a picture, a sound or a file's contents in.

```omg
alloc b := bytes_repeat(0, 3)      # [0, 0, 0]
b[0] := 255
append(b, 16)
emit b                     # [255, 0, 0, 16]
emit b[0] + 1              # 256   ← what is read is an ordinary Int
emit b[1:]                 # [0, 0, 16]   ← a byte list as well
emit to_bytes([1, 2]) == [1, 2]    # true
emit to_bytes("hi")        # [104, 105]
```

<!-- omg: wrong -->
```omg
alloc b := bytes_repeat(0, 3)
b[0] := 256                # ValueError: a byte list holds whole numbers from 0 to 255, not 256
```

Indexing, slicing, `for`, `length`, `append`, `list_pop`,
`list_truncate`, `==` and printing work as on a list. The differences:

- Storing or appending an Int outside 0..255 raises `ValueError`, and
  anything that is not an Int raises `TypeError`. Nothing wraps round.
- `bytes + bytes` is a byte list. `bytes + list` and `list + bytes`
  are ordinary lists.
- `to_bytes(x)` always makes a new byte list: from a list of Ints
  0..255, from the UTF-8 bytes of a string, or as a copy of a byte
  list. There is no builtin for the other direction; `[] + b` gives
  an ordinary list with the same numbers.
- `bytes_copy(src, from, dst, to, count)` copies `count` bytes of
  `src`, starting at index `from`, into `dst` starting at index `to`.
  Both are byte lists and may be the same one, with the runs
  overlapping. It never grows `dst`: a run that does not lie inside
  its list is an `IndexError`, and indexes do not count from the end.
  Use it for any copy of more than a few bytes: it is one move where a
  loop is a store per byte.

## Dicts

```omg
alloc d := {name: "Ada", age: 36}
emit d.name                # Ada
emit d["age"]              # 36
d.email := "ada@example.com"
emit dict_delete(d, "age") # true   ← it was there
emit dict_keys(d)          # ["name", "email"]
for k, v in d {
    emit f"{k}: {v}"
}

# Spread (`**`) merges dicts into a new mutable dict (later keys win):
alloc merged := {**d, role: "architect", name: "Ada Lovelace"}

# A key in brackets is worked out:
alloc field := "email"
alloc change := {[field]: "ada@example.org", ["old " + field]: none}

# Dict comprehensions:
alloc squares := {f"n{i}": i * i for i in 1..=3}    # {n1: 1, n2: 4, n3: 9}
alloc doubled := {k: v * 2 for k, v in {a: 1, b: 2} if v > 1}
```

`d.x` and `d["x"]` are interchangeable; the key is always a string. In braces a
key needs quotes only when it is no word: `{if: 1, "two words": 2}`.
`dict_delete(d, k)` removes a key in place and returns `true` if it was
present or `false` if absent (`FrozenWriteError` on a frozen dict).

## Try / except / finally

```omg
try {
    alloc result := 10 // 0
} except err {
    emit "caught: " + err   # caught: ZeroDivisionError: integer division or modulo by zero
} finally {
    emit "always runs"
}
```

`except` and `finally` may appear on the same line as `}` or on the next
line. `err` is a string with the formatted error: `"<Kind>: <message>"`,
and `except` is optional when `finally` is present (`try { ... } finally { ... }`).
A `finally` block always executes on normal exit, after `except`, before
re-raising an uncaught error (preserving its exact error kind), and on
`return`, `break`, or `continue`. No jump leads out of the block itself: it would make an error
disappear, so that is a SyntaxError.

### `defer`

What is opened has to be closed, also when something goes wrong in between.
`defer` says so in the line behind the opening:

```omg
proc first_line(path) {
    alloc f := file_open(path, "r")
    defer file_close(f)
    alloc all := file_read(f)
    return all[:str_find(all, "\n")]
}
```

The statement behind `defer`, or a block `defer { ... }`, is carried out when the
`{ }` around it ends, whichever way: at its end, by `return`, `break` or
`continue`, or by an error. Of several the last one comes first:

```omg
proc work() {
    emit "open"
    defer emit "close"
    emit "connect"
    defer emit "disconnect"
    emit "read"
}
work()          # open, connect, read, disconnect, close
```

- In a loop it is carried out at the end of each turn, and at the top level of
  a file when the file ends.
- It is worked out at the end, with what its variables hold then.
- It belongs to the block it stands in, not to the whole proc as in Go. In
  `if f != none { defer file_close(f) }` it would run at once, so that is a
  SyntaxError. Write `defer { if f != none { file_close(f) } }`.
- `return`, `break` and `continue` cannot lead out of it.

It does the same as `try { the rest of the block } finally { ... }`, without
moving the rest one level in.

### Kinds of errors

The error kinds you'll see: `RuntimeError`, `TypeError`, `ValueError`,
`IndexError`, `KeyError`, `ZeroDivisionError`, `AssertionError`,
`UndefinedIdentError`, `ModuleImportError`, `FrozenWriteError`, those of the
system (`FileError`, `NetError`, `ProcessError`, `SystemError`), and those
that programs make themselves.

An `except` can say which kinds it is for. The first one that fits runs, one
without a kind takes what is left and comes last, and an error that none of
them is for goes on to the next `try` around:

```omg
proc port_of(settings) {
    try {
        return int(settings.port)
    } except _: KeyError {
        return 80                       # nobody said
    } except err: TypeError | ValueError {
        raise("ConfigError", "the port is not a number")
    }
}

emit port_of({})                        # 80
try {
    port_of({port: "http"})
} except err: ConfigError {
    emit err                            # ConfigError: the port is not a number
}
```

A kind can have parts, with a dot between them: `raise("ConfigError.Missing", text)`.
Then `except err: ConfigError` takes it together with every other `ConfigError`, and
`except err: ConfigError.Missing` that one alone.

What the system refuses has such a kind. The first name says what it was about, the
second what a program could do about it, in the same words on Linux, Windows and
macOS:

```omg
proc notes(path) {
    try {
        return read_file(path)
    } except _: FileError.NotFound {
        return ""                       # the first time: there are none yet
    }                                   # everything else goes on to whoever called
}

try {
    alloc c := tcp_connect("127.0.0.1", 9, 2000)
} except err: NetError.Refused | NetError.Timeout {
    emit "nobody is there: try later"
} except err: NetError {
    emit "no way to get there: " + err
}
```

| | |
| - | - |
| `FileError` | files, folders and disks: `.NotFound`, `.Exists`, `.Denied`, `.WrongKind`, `.NotEmpty`, `.Full`, `.Busy`, `.OtherDisk`, `.Limit`, `.Damaged` |
| `NetError` | connections and names of computers: `.NotFound`, `.Refused`, `.Timeout`, `.Closed`, `.Unreachable`, `.Busy`, `.Denied` |
| `ProcessError` | other programs: `.NotFound`, `.Denied`, `.WrongKind`, `.Limit` |
| `SystemError` | the clock, terminals, windows, sound, foreign libraries |

Each of them can also be `.Unsupported`: this system does not have it. What
[each part means](agents/language.md#errors-of-the-system) is in the reference. A
wrong argument, such as a file handle that is closed, stays a `ValueError`.

One kind is not for an `except` without kinds: `CancelledError`, which tells
work to end that others no longer wait for. It goes on through all blocks that do
not name it, and `finally` runs on its way. Raise other kinds for errors of
your own.

**Uncaught** errors print a Python-style traceback to stderr — file,
line, its text, and the chain of `proc` calls that led to the failure — before
the program exits non-zero. Catching with `try`/`except` suppresses the
traceback and binds just the formatted error message to `err`. See
[07-debugging.md → Reading a traceback](07-debugging.md#reading-a-traceback)
for examples.

## Errors

<!-- omg: part -->
```omg
panic("something went wrong")         # → RuntimeError: something went wrong
raise("bad input")                    # functionally identical to panic
raise("ValueError", "bad input")      # → ValueError: bad input
raise("ConfigError", "no port")       # a kind of its own: any name will do
facts x > 0                           # like `assert x > 0` — fails as AssertionError
```

`panic(text)` and `raise(text)` produce the same `RuntimeError: ...` and are
catchable with try/except. `exit_with_error("msg")` prints to stderr verbatim
(no kind prefix) and exits 1; mostly used by `vm.omg`.

`raise()` in an `except` block passes on the original error with its kind
and message intact. The traceback shows where the error began, also when the
handler has caught other errors before it calls `raise()`.

<!-- omg: part -->
```omg
try {
    save(document)
} except err {
    log("could not save: " + err)
    raise()
}
```

A kind is a name, not a class: there is nothing to declare and nothing to
import. `omg --check` says when an `except` is for a kind that nothing raises
and that looks like one that is: `did you mean 'KeyError'?`

## Imports

<!-- file: modules/shapes.omg -->
```omg
;;;omg
proc area(width, height) { return width * height }
```

```omg
import "modules/shapes.omg" as shapes

emit shapes.area(3, 4)                # 12
```

The imported file's top-level bindings become attributes of the alias.
Its code runs once, where an import of it is first reached: one in an `if`
that is not taken does not count. An import inside a proc
or a loop runs it before the statement that defines the proc or before the
loop, not each time.
Imports are resolved at compile time and inlined into the bytecode.
Calls through an unconditional, unreassigned, unshadowed top-level
import alias (`shapes.area(3, 4)`) compile directly to a direct call
with no dict-lookup overhead. A name that the module does not have is an
error before the program begins; `shapes.newer ?? older` asks for one.

Other people's modules come as packages: `omg-pkg add shapes`, and then
`import "packages/shapes" as shapes` anywhere in the project. See
[packages](13-packages.md).

## The standard library (`std/`)

What most programs need is in the library: texts, lists, files, dates, JSON, CSV and TOML,
regular expressions, options of the command line, tests, other programs, windows. It is written
in OMG, and nothing has to be installed for it. `import "std/str" as str` imports a module;
the `.omg` at the end of its name may be left out.

[**Every module, with all it can do and examples**](std/README.md)

The modules say with [types](#types-where-you-want-them) what their procs take and give, so
`omg --check` finds a wrong call without running it
(`argument 1 of trim() must be String, not Int`), and one that is
reached raises a TypeError that names the parameter.

In `std/json`, `std/csv`, `std/regex` and `std/bytes`, malformed input
raises `ValueError`. A value of the wrong type, such as a proc passed to
`json.stringify`, raises `TypeError`. Reading or writing an integer that
doesn't fit at the given byte offset raises `IndexError` before any bytes
are changed. You can handle just the failure you expect.

```omg
import "std/json" as json

proc try_json(text) {
    try {
        return {ok: true, value: json.parse(text)}
    } except err: ValueError {
        return {ok: false, error: err}
    }
}
```

See [`examples/stdlib_tour.omg`](../examples/stdlib_tour.omg) for a
pipeline combining `toml`, `cli`, `regex`, `set`, `heap`, `url`,
`crypto`, and `json`.

## Built-in functions

About 160 functions are there without an import. [**A page of their own**](built-in-functions.md)
has them all, by what they are for.

## Starting programs

`subprocess(["git", "status"])` runs a program that shares the screen
and the keyboard, waits for it, and returns its exit code. To have what
it prints, use `std/process`:

```omg
;;;omg
import "std/process" as process

alloc r := process.run(["git", "status", "--short"], {})
if r.code == 0 { emit r.stdout } else { emit "git says: " + r.stderr }

# ls | wc -l
emit process.pipeline([["ls"], ["wc", "-l"]], {}).stdout

# Feed it, and do not wait longer than two seconds.
alloc sorted := process.run(["sort"], {input: "pear\napple\n", timeout_ms: 2000})
if not sorted.timed_out { emit sorted.stdout }
```

No shell is involved: the first word is the program and every other one
is an argument, exactly as it stands. Below the module are three
builtins, for a program that goes on while the other one runs:

```omg
;;;omg
alloc p := process_start(["sort"], {stdin: "pipe", stdout: "pipe", env: {LC_ALL: "C"}})
tcp_write(p.stdin, "pear\napple\n")
tcp_close(p.stdin)                                # the end of its input
emit bytes_to_string(tcp_read(p.stdout, 1000))
tcp_close(p.stdout)
emit process_wait(p.process, -1)
```

The options of `process_start`, all of them optional:

| Option | What it can be |
| ------ | -------------- |
| `stdin` | `"pipe"`, `"null"` (nothing to read), `"<path"`, or a handle |
| `stdout`, `stderr` | `"pipe"`, `"null"` (thrown away), `">path"`, `">>path"` (added to the end), or a handle; for `stderr` also `"stdout"`, to go where the output goes |
| `dir` | the directory to start in |
| `env` | a dict of changes to the environment it inherits; `none` as a value takes a name away |
| `group` | `true` puts it in a process group of its own, so that Ctrl-C in the terminal ends your program and not this one; a number puts it in that group (not on Windows) |
| `foreground` | `true` puts it in a group of its own and gives that the terminal: Ctrl-C and Ctrl-Z reach this program and not yours; see [Signals and job control](#signals-and-job-control) |
| `session` | `true` puts it in a session of its own without a terminal, as a service: Ctrl-C does not reach it, and it cannot open `/dev/tty`. Not on Windows |
| `ignore` | a list of signals that it does not hear, such as `["HUP"]`. Not on Windows |
| `pty` | `true` or `[rows, columns]` gives it a terminal of its own instead of streams; see below |
| `user` | `{uid: 1000, gid: 1000, groups: [29, 44]}`: who it runs as. Only root may; see below. Not on Windows |
| `fds` | a dict of more descriptors for it: numbers from 3 on, written as strings, and the handles it gets under them; `none` closes one that it would inherit. How the other program finds a socket: [here](09-http-server.md#sockets-that-somebody-hands-over). Not on Windows |

A stream that is not named is the one your program has. A handle is one
from `file_open`, the pipe of another program or a connection; give the
`stdout` of one program as the `stdin` of the next, then close it, and
the two talk to each other directly. Your own streams have handles too:
`file_open("/dev/stdin", "rb")`, and `/dev/stdout` and `/dev/stderr`
with `"wb"`, on every system, and `"/dev/fd/5"` is descriptor 5 if your
program was started with one. What `emit` wrote before comes out before
what goes through such a handle; what `stdin_readline` has read ahead is
not in it any more. The result is a dict: `process` for
the two other builtins, `pid`, and in `stdin`, `stdout` and `stderr`
your ends of the pipes, or `none`. They are read, written, waited for
and closed with `tcp_read`, `tcp_write`, `tcp_poll` and `tcp_close`.

`process_wait(process, timeout_ms)` gives the exit code once the program
has ended, or `none` when the time is up first; `0` only looks, and a
negative time waits for ever. A program ended by a signal has 128 and
the signal's number. `process_stop(process, false)` asks a program to
end, `true` makes it, and it still has to be waited for. On Windows both
end it at once.

`process_kill(pid, force)` does the same to any process, by the number
that `getpid()` and `pid` give, and `process_kill(-pid, force)` to every
process of the group that began with that one (see `group`; not on
Windows). It returns `false` when there is no such process, and raises
`ProcessError.Denied` when the process belongs to somebody else.

With `pty` the program has a terminal of its own, as in a terminal
window: 24 rows of 80 columns, or the size you name. The result then has
its other end under `pty`, for `pty_read` (what the program showed, `""`
when there is nothing new, `false` once it is over), `pty_write` (what
is typed; it returns how much was taken, 0 when the program takes no
more for now), `pty_resize(p.pty, rows, columns)` and `pty_close`. `TERM`
is `xterm-256color` unless `env` says otherwise. `pty_spawn(argv)` is the
short form, and gives only that end. `tcp_poll` waits for it together with
connections and pipes, and `tcp_read` (an empty list once it is over),
`tcp_write` and `tcp_close` take it too.

On Windows it needs Windows 10 1809 or later, and what you read is what Windows makes of
the program's output: the same screen, not always the same bytes.

Two things are different on macOS. A program does not end while something
it wrote to its terminal is still unread, so read until `false` before
you wait for it. And of a line that is typed, what is more than 1,024
bytes is dropped instead of not being taken.

With `user` the program has the rights of that user and of no one else:
it is in the groups named and in no other, and it cannot go back. The
files after `<` and `>` are opened with those rights as well, and a
terminal it is given with `pty` belongs to that user. What your program
opened before and hands on as a handle stays open for it. `HOME`, `USER`
and the rest of the environment are yours to set, with `env`.

A pipe holds only so much. A program that writes a lot to one pipe while
nobody empties the other waits for ever, so when both are in use wait
for either with `tcp_poll`, or leave it to `std/process`.

### Becoming another program

A program that only prepares something for another one need not stay
beside it. `process_exec(argv, options)` puts the other one in its place:

<!-- omg: not on a page -->
```omg
;;;omg
# As `nice` does it: run a program that lets all others go first.
process_nice(0, 10)
process_exec(args[1:], {})
```

It is the same process afterwards, with the same number, and whoever
started your program waits for the other one and gets its exit code.
The options are those of `process_start`, without `"pipe"` and `pty`,
because nobody would be there for your end of them. What `emit` wrote is
out before, and what your program has open is closed, except for the
streams and what `fds` hands on.

It returns only by an error, for example because there is no such
program. Then everything is as it was, and your program can go on; only a
`user`, a `group` or a `session` cannot be taken back. Windows cannot do
this: there your program stays, waits for the other one, and ends with its
exit code.

`process_limit` is for the same kind of program. What it sets holds for
every program that comes after it:

<!-- omg: not on a page -->
```omg
;;;omg
emit process_limit("open_files")            # [1024, 524288]   ← now, and the most
process_limit("open_files", 64, 64)
process_limit("cpu_time", 10, none)         # a signal after ten seconds of work
process_exec(args[1:], {})
```

### Giving up rights

A program that reads what strangers have made, such as a web page, a
picture or an archive, can be made to do what they want when it has a
mistake. It should not have the rights to do much. `process_confine()`
takes them away: from then on the program can use the files, pipes and
sockets that it has open, compute, and end. It cannot open a file, call
another computer or start a program, and nothing takes that back.

So do it in a program of its own that is given its work over a pipe:

```omg
;;;omg
alloc [ours, theirs] := tcp_pair()
if fork() == 0 {
    process_confine()
    alloc text := bytes_to_string(tcp_read(theirs, 65536))
    alloc answer := f"{length(text)} letters"          # what is hard to get right
    tcp_write(theirs, answer)
    exit(0)
}
tcp_write(ours, "from a stranger")
emit bytes_to_string(tcp_read(ours, 65536))    # 15 letters
```

Everything it needs has to be open or read before. A system that cannot
do it (Windows) raises `ProcessError.Unsupported`. Do not go on without it then, or say
so to whoever uses the program.

### The settings of a terminal

A terminal collects a line until Enter, shows what is typed, and turns
some keys into signals. `stdin_set_raw(true)` switches that off, which is
all that most programs need. A program like `stty`, or one that passes
every key on to another computer, needs to see and set the rest:

<!-- omg: part -->
```omg
alloc was := terminal_settings(0)
emit was                       # {input: 1280, output: 5, control: 191, local: 35387, chars: [3, 28, ...]}
terminal_settings(0, {local: was.local & ~8})      # ECHO: do not show it
alloc password := stdin_readline()
terminal_settings(0, was)
```

`input`, `output`, `control` and `local` are numbers with a bit for each
setting, and `chars` has the keys with a meaning, among them the ones for
an interrupt and for the end of the input. They are what the system
calls `c_iflag`, `c_oflag`, `c_cflag`, `c_lflag` and `c_cc`; its manual
page `termios` explains them. The numbers above are those of Linux and
OMG OS, and macOS has others for many of the bits.

A terminal is 0, 1 or 2 for the one behind standard input, output or
errors, the `pty` of a program that was started, or a path such as
`"/dev/tty"` or `"/dev/ttyS0"`. `terminal_size` takes the same, and so
does `pty_resize(terminal, rows, columns)`, which gives it another size.
The result is `none` for what is no terminal, and changing that is
`SystemError.WrongKind`.

What is changed is changed for every program that uses the terminal, and
stays when yours ends. (`stdin_set_raw` is undone then.) Windows has
nothing like it: there `terminal_settings` raises `SystemError.Unsupported`.

### Signals and job control

On Linux and macOS a program can be told more than to end. Ctrl-Z in a
terminal stops it, `fg` in the shell makes it go on, and Ctrl-C is a
signal as well. Six builtins are for programs that look after others: a
shell, a supervisor, a program that must not end in the middle of its
work.

```omg
;;;omg
alloc p := process_start(["sleep", "60"], {})
process_signal(p.pid, "STOP")
emit process_event(p.process, -1).what          # stopped
process_signal(p.pid, "CONT")
emit process_event(p.process, -1).what          # continued
process_signal(p.pid, "HUP")
alloc e := process_event(p.process, -1)
emit [e.what, e.signal, e.code]                 # ["killed", "HUP", 129]
```

`process_event(process, timeout_ms)` waits as `process_wait` does, but
also tells of a stop and of what follows it, and whether a program ended
by itself (`"ended"`, with its exit code in `code`) or was ended by a
signal (`"killed"`, with the name in `signal`). `process_signal(pid,
name)` sends any signal, by its name without `SIG`; `-pid` stands for a
process group, and the signal `"0"` only looks whether the process is
there.

What a signal does to your own program is up to it, but for KILL, STOP
and those that come from a fault:

```omg
;;;omg
signal_action("HUP", "ignore")                  # returns what it was
signal_action("WINCH", "count")
process_signal(getpid(), "WINCH")
emit signals_seen()                             # ["WINCH"]
signal_action("WINCH", "default")
```

A signal that is counted has no other effect. `signals_seen()` names
those that came since it was last called, and a `tcp_poll` that is
waiting ends when one comes, so a loop around `tcp_poll` can look at
sockets, pipes and signals together: CHLD tells that a program which was
started has ended or stopped. A program you start hears all signals as
usual, whatever yours does with them; what it is not to hear goes into
the option `ignore`. (What your program did not hear when it was started
itself, as in a script's `omg program.omg &`, they do not hear either,
unless they get a terminal of their own.)

Of all programs in a terminal one process group is in front: it can read
what is typed, and Ctrl-C and Ctrl-Z go to it. This is how a shell runs a
program there and takes the terminal back:

```omg
;;;omg
for name in ["INT", "QUIT", "TSTP", "TTIN", "TTOU"] { signal_action(name, "ignore") }
alloc job := process_start(["cat"], {foreground: true})
alloc e := process_event(job.process, -1)
terminal_group(0)                               # ours again
if e.what == "stopped" {
    terminal_group(job.pid)                     # what `fg` does
    process_signal(0 - job.pid, "CONT")
}
```

The programs of a pipeline belong together: start the first one with
`foreground: true` and the others with `group: first.pid`.

## Several things at once

A proc that waits holds up the program. With `std/tasks`, the others go on meanwhile:

```omg
;;;omg
import "std/tasks" as tasks

alloc words := tasks.group(proc(g) {
    alloc a := g.start(proc() { sleep_ms(30) return "slow" })
    alloc b := g.start(proc() { sleep_ms(20) return "faster" })
    return [a.result(), b.result()]
})
emit list_join(words, " and ")    # slow and faster
```

That takes 30 milliseconds, not 50.

`g.start` makes a **task** of a proc. A proc in a task is written as anywhere else, and may call what it
likes. Another task can run only while this one waits: in `sleep_ms`, for a connection
(`tcp_read` and its neighbours), a name, a packet, another program, a typed line, or another
task. Between two of these nobody else changes what tasks share, so there is nothing to lock.

`group` returns when all its tasks have ended. The first error in one of them ends the others
where they wait, and is raised by `group`, so none is lost:

```omg
;;;omg
import "std/tasks" as tasks

try {
    tasks.group(proc(g) {
        g.start(proc() { try { sleep_ms(10000) } finally { emit "tidied up" } })
        g.start(proc() { raise("NoTea", "the pot is empty") })
    })
} except err {
    emit err
}
try {
    tasks.within(20, proc() { sleep_ms(10000) })
} except err: TimeoutError {
    emit "it took too long"
}
```

A server that answers all who call, each in a task of its own:

<!-- omg: not on a page -->
```omg
;;;omg
import "std/tasks" as tasks

tasks.serve(tcp_listen("127.0.0.1", 8080), proc(connection) {
    loop true {
        alloc some := tcp_read(connection, 65536)
        if length(some) == 0 { break }
        tcp_write(connection, some)
    }
})
```

[`std/tasks`](std/tasks.md) also has channels, through which tasks hand each other values, and
locks, and `map`, which does the same for many items at a time.

**A task is ended with an error**, a `CancelledError`, where it waits. `finally` and `defer` run, but an
`except` that names no kinds does not take it, because the task would go on. Reading
and writing files, `emit` and calculations let nobody else run. JavaScript has no connections.

## Work on several processors

A program uses one processor. When the same work is to be done for many
items, `std/workers` spreads it over all of them:

```omg
;;;omg
import "std/workers" as workers

proc primes_below(n) {
    alloc found := 0
    for k in 2..n {
        alloc d := 2
        loop d * d <= k and k % d != 0 { d += 1 }
        if d * d > k { found += 1 }
    }
    return found
}
emit workers.map([10000, 20000, 30000, 40000], primes_below)
```

It gives what `[primes_below(n) for n in ...]` gives, in the same order.
The work is done by copies of the program, which see everything it has at
that moment. What `work` changes, it changes in its copy; only what it
returns comes back. That can be anything but a proc; for objects, name
their classes: `workers.map_with(items, work, {classes: [Point]})`. An
error in `work` is an error of `map`, which names the item.

It is worth it when the work takes longer than starting the copies, which
is about half a millisecond for four. On Windows each copy takes as long as
starting a program. In JavaScript, and through C on Windows, programs cannot
copy themselves, and the work is done one item after the other.

When the work does not come all at once, a **crew** stays and gets one piece after the other. A piece costs a message and not a
start, and while a task waits for the answer, others go on:

```omg
;;;omg
import "std/workers" as workers

alloc crew := workers.crew(proc(n) { return n * n }, 2)
emit crew.ask(12)             # 144
emit crew.map([1, 2, 3])      # [1, 4, 9]
crew.close()
```

A server that should use all processors is a program that runs in copies. They accept from the same
listener, one that crashes is replaced, and Ctrl-C ends them in order:

<!-- omg: not on a page -->
```omg
;;;omg
import "std/tasks" as tasks
import "std/workers" as workers

alloc listener := tcp_listen("127.0.0.1", 8080)
workers.copies(proc(number) {
    tasks.serve(listener, proc(connection) { tcp_write(connection, f"copy {number} is here\n") })
})
```

Such a server can become a newer version of itself while people use it. It listens with `workers.listen`, and says which signal
means that, and how long a copy may take to finish what it has begun:

<!-- omg: not on a page -->
```omg
;;;omg
import "std/json" as json
import "std/tasks" as tasks
import "std/workers" as workers

alloc settings := json.parse(read_file("settings.json"))
alloc listener := workers.listen("127.0.0.1", 8080)
workers.copies(proc(number) {
    tasks.serve(listener, proc(connection) { tcp_write(connection, settings.greeting) })
}, workers.count(), {renew: "HUP", leave_ms: 10000})
```

After `kill -HUP` with its number the program is started once more, from its file as it is then, and reads its settings again. It gets
the listening socket, and only when its own copies are at work do the older ones leave. No connection is refused in between. When the new one
cannot begin, the old one goes on and says why ([`std/workers`](std/workers.md)). Not on Windows.

The copies send their results with `value_to_bytes(v)`, which makes a
byte list of any value, and `bytes_to_value(b)`, which gives the value
again. Both are there for programs too: to keep a value in a file, or to
send it to another program.

## Dates and time zones

`time_ms()` gives a moment as a number, the milliseconds since 1970. It is
the same number everywhere on earth. `std/time` says what a clock on the
wall shows then, which depends on where the wall is:

```omg
import "std/time" as time

alloc t := time.parse("2026-12-26T10:30:00Z")          # time_ms() would be now
emit time.format(t, "%A, %-d %B %Y, %H:%M", "UTC")     # Saturday, 26 December 2026, 10:30
emit time.format(t, "%H:%M %Z", "Asia/Tokyo")          # 19:30 JST
emit time.iso(t)                                       # 2026-12-26T10:30:00Z
emit time.fields(t, "UTC").yearday                     # 360

alloc party := time.moment({year: 2027, month: 1, day: 1, hour: 20}, "UTC")
emit time.days_between(t, party, "UTC")                # 6
emit time.iso(time.add(party, {months: 1, days: -1}, "UTC"))
emit time.parse("2026-12-26T09:30:00+01:00")           # 1798273800000
emit time.parse_as("26.12.2026 9:30", "%d.%m.%Y %H:%M")
```

The last argument of all of them is a zone: a name such as
`"Europe/Berlin"`, `"UTC"`, an offset such as `"+05:30"`, or a rule as
POSIX has them for the variable `TZ`. Without one it is the zone of the
computer. `time.add` knows calendars: a month after the 31st of January is
the last day of February, and a day later it is the same time of day, also
when the clocks were changed in the night. An hour is always an hour.

The past of a zone is in the files of the system (`/usr/share/zoneinfo`).
Windows and browsers have none, and there the library's own table has it
since 1970. The names of months and days are English.

## CLI args

```omg
;;;omg
emit "args: " + args
emit "first: " + args[0]
emit "count: " + length(args)
```

`args[0]` is your "argv[0]"; user-supplied args start at `args[1]`. What
exactly `args[0]` is depends on how you invoke the program:

| Invocation                              | `args[0]` is                  |
| --------------------------------------- | ----------------------------- |
| `bin/omg foo.omg a b`                   | absolute path of `foo.omg`    |
| `./foo a b` (after `omg --build`)       | `./foo` (the binary)          |

Most programs only care that `args[1..]` are their user-supplied arguments;
`args[0]` is mainly useful in usage messages.

## Two more globals

| Global         | What it is                                       |
| -------------- | ------------------------------------------------ |
| `module_file`  | path to the running script (or binary)           |
| `current_dir`  | working directory at startup; consulted by `read_file`, `file_open`, etc. for relative paths. Mutating it changes path resolution. |

## Idioms

### Read a file as lines

```omg
import "std/files" as files
import "std/str" as str

alloc data := files.temp_dir() + "/data.txt"
files.save(data, "first\nsecond\n")
emit str.split_lines(read_file(data))            # ["first", "second"]
```

### Sort

```omg
import "std/list" as list

emit list.sort([3, 1, 2])                        # [1, 2, 3]
alloc people := [{name: "Linus", age: 21}, {name: "Ada", age: 36}]
emit [p.name for p in list.sort_on(people, proc(p) { return p.name })]   # ["Ada", "Linus"]
```

### Map & comprehensions (`std/list` also provides `map`, `filter`, `sort`)

```omg
# With a list comprehension:
emit [x * x for x in [1, 2, 3]]                 # [1, 4, 9]

# Or using std/list:
import "std/list" as list
emit list.map([1, 2, 3], proc(x) { return x * x })   # [1, 4, 9]
```

## Read next

- [04-pipeline.md](04-pipeline.md) — what happens between `.omg` and `./foo`
- [examples/](../examples/) — working programs of varying size,
  from `hello_world.omg` to `oop_shapes.omg`, `stdlib_tour.omg`, and the
  spinning ASCII `donut.omg`

<!-- {% endraw %} -->
