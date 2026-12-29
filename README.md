# OMG

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

[![CodeQL](https://github.com/sentrychris/omglang/actions/workflows/codeql.yml/badge.svg)](https://github.com/sentrychris/omglang/actions/workflows/codeql.yml)
[![CI](https://github.com/sentrychris/omglang/actions/workflows/ci.yml/badge.svg)](https://github.com/sentrychris/omglang/actions/workflows/ci.yml)

OMG is a small programming language made for fun and for learning how
languages get put together end-to-end.

OMG has the usual stuff every language has — variables, math, strings,
lists, dictionaries, conditionals, loops, functions, first-class classes
and inheritance, pipes (`|>`), comprehensions, `try`/`except`/`finally`,
files, native C FFI (zero-`libffi` dynamic library calls, re-entrant C
callbacks, heap buffers, and C structs), and a 20-module pure-OMG
standard library — plus a
self-hosted compiler with a bytecode peephole optimizer and native
x86-64 (with inline SSE2 floats), C, and JavaScript back ends. It exists
so I could see what it takes to build a working programming language, all
the way up to writing OMG's own compiler **in OMG**.

It is also what [OMG OS](tools/os/README.md) is written in: an operating
system for PCs, from the boot sector to the web browser, that runs the
same programs as Linux does. Nearly all of it was only seen running in QEMU;
[one laptop](docs/handoff/disks-and-devices.md#the-first-laptop) runs it,
installed on its disk. [STATUS](STATUS.md) says how far each part is.

You can try it without installing anything: the
[playground](https://versyx.digital/omglang/playground/) runs OMG in
your browser, and shows what the compiler makes of your program at
every stage.

## Contents

- [Get it running](#get-it-running)
  - [Hello, world](#hello-world)
- [A tour of the language](#a-tour-of-the-language)
  - [Variables](#variables)
  - [Numbers and math](#numbers-and-math)
  - [Floats](#floats)
  - [Strings](#strings)
  - [Booleans and comparisons](#booleans-and-comparisons)
  - [Conditionals](#conditionals)
  - [Loops](#loops)
  - [Lists](#lists)
  - [Byte lists](#byte-lists)
  - [Dictionaries](#dictionaries)
  - [Functions](#functions)
  - [Classes and OOP](#classes-and-oop)
  - [Multi-file programs: `import`](#multi-file-programs-import)
  - [Files](#files)
  - [Errors and `try` / `except` / `finally`](#errors-and-try--except--finally)
- [Standard library (`std/`)](#standard-library-std)
- [Built-in functions](#built-in-functions)
- [The REPL](#the-repl)
- [Compile to a native binary](#compile-to-a-native-binary)
- [Editor support (VS Code)](#editor-support-vs-code)
- [What's in this repo](#whats-in-this-repo)
- [A small piece of trivia](#a-small-piece-of-trivia)
- [More reading](#more-reading)
- [License](#license)

---

## Get it running

On Linux and Windows (x86-64) you need nothing installed. `omg` is
checked into the repository, and it is the whole toolchain:

```sh
git clone https://github.com/sentrychris/omglang
cd omglang
bin/omg examples/hello_world.omg        # Windows: bin\omg.exe examples\hello_world.omg
```

Without git, take the file for your system from the
[releases](https://github.com/sentrychris/omglang/releases), which have one for
Linux on ARM and for Macs as well, and OMG OS as a disk that starts.

From here on this README assumes you have it on your `PATH` as `omg`.
The simplest way is an alias:

```sh
alias omg=$(pwd)/bin/omg
```

```powershell
# Windows (PowerShell)
Set-Alias omg "$PWD\bin\omg.exe"
```

`omg` is written in OMG and builds itself. It runs programs, turns
them into executables and rebuilds itself from its own source, with no
C compiler, no linker and no other language involved.

### Platform support

|                                              | Linux x86-64, ARM | Windows x86-64 | macOS |
| -------------------------------------------- | :---: | :---: | :-----: |
| `omg` ready to run after a clone             | ✓ (`bin/omg`); for ARM [make it](docs/01-quickstart.md#linux-on-arm) with one command | ✓ (`bin\omg.exe`) | [make it](docs/01-quickstart.md#macos) with one command |
| Run programs, REPL, `-e`, `--fmt`, `--test`, `--check`, `--compile`, `--emit-c`, `--emit-js` | ✓ | ✓ | ✓ |
| `omg --build` (make an executable)           | ✓, nothing needed | ✓, nothing needed | ✓, nothing needed; on Intel through a C compiler |
| Build for the other system (`--target`)      | ✓ | ✓ | ✓ |
| Raw-mode keyboard input (`stdin_set_raw`, `stdin_read_key`), so the games run | ✓ | ✓ | ✓ |
| Pseudo-terminals and `fork` (`pty_*`, `fork`) | ✓ | raise a catchable `ValueError` | ✓ |
| Native C FFI (`ffi_*`, `std/ffi`)            | ✓, with the C library of the system | ✓ (`bin\omg.exe`, `--build`, `--target c`) | ✓ |

OMG writes machine code itself: for x86-64 on Linux and Windows, and for
64-bit ARM on Linux (a Raspberry Pi, for instance) and macOS (Apple's own
processors). Anywhere else it goes through C: `omg` there is built from one generated C file
with `cc`, and `--build` hands its output to `cc` too.
[`docs/01-quickstart.md`](docs/01-quickstart.md#other-systems) has the
three commands, and [`docs/08-windows.md`](docs/08-windows.md) the
Windows specifics. CI builds and tests all three systems on every
push, and on Linux and Windows it does so on machines with no compiler
installed at all.

[`docs/HANDOFF.md`](docs/HANDOFF.md) says where the project stands and how
to go on with it.

[`docs/toolchain.md`](docs/toolchain.md) is one page that says what
each part of the toolchain is for.

The tests are bash scripts (`tests/run.sh`); on Windows run them from
Git Bash.

### Hello, world

Make a file called `hello.omg`:

```omg
;;;omg

emit "Hello, world!"
```

Run it:

```sh
omg hello.omg
```

You should see:

```
Hello, world!
```

A few things to know up front:

- OMG files conventionally start with `;;;omg` on the first non-empty
  line. The lexer strips it if present. It's optional but recommended —
  editors and tools key off it.
- `emit` prints something to the screen.
- `#` starts a comment. Comments run to the end of the line.

---

## A tour of the language

Each section is a few lines you can paste into a `.omg` file and run with `omg yourfile.omg`.

### Variables

You introduce a brand-new variable with `alloc`. You change an existing
one with `:=`:

```omg
;;;omg

alloc name := "Chris"        # introduce a new variable
emit name                    # → Chris

name := "Bob"                # update it (no `alloc` the second time)
emit name                    # → Bob
```

If you forget the `alloc` for a brand-new name, OMG complains with a
Python-style traceback:

```
Traceback (most recent call last):
  File "/path/to/script.omg", line 4, in <top-level>
    name := "Bob"
UndefinedIdentError: name
```

The full rules — they're worth reading once because they save you from
typos and accidental shadowing:

1. **Every new binding needs `alloc`.** `:=` only works on names
   that already exist somewhere in scope. `cont := 5` when you meant
   `count := 5` is an error, not a silent new variable.
2. **Re-assignment uses `:=` (or compound assignment like `+=`)** — no
   `alloc` the second time:
   ```omg
   alloc x := 1
   x := 2          # fine
   x += 3          # compound assignment (+= -= *= /= //= %= &= |= ^= <<= >>=)
   ```
   Compound assignment also works on dict attributes (`d.n += 1`) and
   list slots (`xs[i] += 1`), evaluating the target object and index
   only once. Lists and byte lists also support **destructuring**
   declarations and simultaneous swaps (including nested patterns and
   `_` wildcards):
   ```omg
   alloc [first, _, last] := [10, 20, 30]
   [first, last] := [last, first]    # swap without a temp variable
   ```
3. **Bindings declared inside a function are local to that function.**
   They aren't visible outside:
   ```omg
   proc round2(n) { alloc r := 2 }
   round2(0)
   emit r          # UndefinedIdentError: r
   ```
4. **Globals can be read *and updated* from inside a function** with
   plain `:=`:
   ```omg
   alloc r := 1
   proc bump() { r += 1 }
   bump()
   emit r          # → 2
   ```
   If you instead want a fresh local that *shadows* an outer name, use
   `alloc` again inside the function. `alloc r := 2` would create a
   new local without touching the global.
5. **`alloc` twice for the same name at the top level is an error**:
   ```omg
   alloc count := 0
   alloc count := 5    # → SyntaxError: 'count' is already declared at the top level
   ```

Run `omg --check yourfile.omg` to catch undefined names and static-module
export or argument-count mismatches without running the program.

### Numbers and math

OMG has two kinds of numbers: integers (whole numbers, signed 64-bit)
and floats (decimals). Most integer math returns integers, but `/` is
**true division** and always returns a float — use `//` when you want
integer (floor) division:

```omg
;;;omg

emit 1 + 2          # 3
emit 10 - 3         # 7
emit 4 * 5          # 20
emit 10 / 3         # 3.3333…  ← `/` is true division, always a float
emit 10 // 3        # 3        ← `//` is integer (floor) division
emit 10 % 3         # 1        ← remainder ("modulo")
emit 2 ** 10        # 1024     ← exponentiation (right-associative: 2 ** 3 ** 2 == 512)
emit -7 // 2        # -4       ← floor rounds toward minus infinity
emit 7 // -2        # -4       ← still floors when the divisor is negative
```

Hex (`0x`), octal (`0o`), and binary (`0b`) literals, `_` digit
separators, and bitwise operators (integers only) are all built in:

```omg
;;;omg

emit 6 & 3          # 2        bitwise AND
emit 6 | 3          # 7        bitwise OR
emit 6 ^ 3          # 5        bitwise XOR
emit ~1             # -2       bitwise NOT
emit 1 << 3         # 8        left shift
emit 16 >> 2        # 4        right shift
emit 0xff           # 255      hex literal
emit 0o755          # 493      octal literal
emit 0b1010_0101    # 165      binary literal with `_` separator
emit 1_000_000      # 1000000  decimal literal with `_` separator
```

Signed 64-bit integer overflow (`+`, `-`, `*`, unary `-`, `abs`, `//`,
`pow`) raises `ValueError` consistently across every back end.

### Floats

Write a float by including a decimal point or an exponent (internal `_`
separators are allowed here too):

```omg
;;;omg

emit 1.5            # 1.5
emit 2.0 + 3.5      # 5.5
emit 3.141_592      # 3.141592
emit 1.0e3          # 1000.0  (scientific notation)
emit 6.022e23       # 6.022e23
```

`/` is always true division and always returns a float, matching
Python 3. `//` is floor division — it keeps the integer type when both
operands are integers, and rounds toward minus infinity for floats:

```omg
;;;omg

emit 10 / 3         # 3.3333…  ← `/` always returns a float
emit 10 / 3.0       # 3.3333…
emit 10 // 3        # 3        ← `//` keeps the integer type
emit 10.5 // 3      # 3.0      ← floor div on float still rounds toward -∞
emit 7 % -2         # -1       ← `%` carries the sign of the divisor
```

Other things to know:

- `5 == 5.0` is `true`. Cross-type numeric comparisons compare values.
- Bitwise operators (`&`, `|`, `^`, `~`, `<<`, `>>`) reject floats with a
  TypeError. Same for indexing a list with a float (`xs[1.5]`).
- Float math is IEEE-754 double precision, so `0.1 + 0.2 == 0.3` is
  `false`. That's not an OMG bug — it's how floats work everywhere.
- `int(x)` truncates toward zero; `float(x)` widens an int to a float.

The standard math kit is built in: `floor`, `ceil`, `round` (banker's
rounding), `abs`, `sqrt`, `pow`, `log` (natural), `sin`, `cos`, `tan`.
See the [built-ins table](#built-in-functions) for the full list.

### Strings

Strings are written between double quotes, and prefixing with `f` gives
interpolated strings (`{{` and `}}` for literal braces):

```omg
;;;omg

alloc greeting := "Hello"
alloc name := "world"
emit greeting + ", " + name + "!"   # Hello, world!
emit f"{greeting}, {name}!"         # Hello, world!
emit f"{3.14159:.2} {7:03} {1234567:,} [{name:>8}]"   # 3.14 007 1,234,567 [   world]

emit length(greeting)               # 5
emit greeting[0]                    # H
emit greeting[:2]                   # He     ← omitted start defaults to 0
emit greeting[1:4]                  # ell    ← slice from 1 up to (not including) 4
emit greeting[-1]                   # o      ← negative index counts from the end
emit str_find(greeting, "ll")       # 2      ← code-point index, or -1
```

Inside a string these escapes work: `\n` (newline), `\t` (tab), `\r`,
`\\`, `\"`, `\'`, `\0`, `\xNN`, `\uNNNN`, and `\u{H...}` (Unicode scalar
values, e.g. `"\u{1F600}"`). Strings are UTF-8, indexed by code point,
and preserve embedded NUL bytes (`\0` / `chr(0)`) across every back end.
Use `list_join(parts, sep)` to join many strings in linear time.

### Booleans and comparisons

```omg
;;;omg

emit 5 > 3              # true
emit 5 == 5             # true
emit 5 != 4             # true
emit "abc" < "abd"      # true     ← strings compare alphabetically
emit true and false     # false
emit true or false      # true
emit not true           # false
emit not 5 > 3          # false    ← `not` applies to the whole comparison
emit "ell" in "hello"   # true     ← substring, list, dict-key, or O(1) range check
emit 9 not in 0..5      # true
```

Things considered **falsy** (treated as false in `if` and `loop`):

- `false`
- `none`
- `0` and `0.0`
- `""` (the empty string)
- `[]` (the empty list)
- `{}` (the empty dictionary)

Everything else is truthy.

### Conditionals

```omg
;;;omg

alloc score := 75

if score >= 90 {
    emit "A"
} elif score >= 80 {
    emit "B"
} else if score >= 70 {
    emit "C"
} else {
    emit "F"
}
```

Both `elif` and `else if` work, and newlines are allowed before `elif`,
`else`, and `except`. You can have any number of branches, and `else`
is optional.

For inline choices, fallbacks, pipelines, and multi-way value dispatch,
OMG also has the ternary operator `cond ? a : b`, nullish coalescing
`a ?? b` (fallback only when `a == none`), the pipe operator `x |> f`,
and `match` / `case` (structural `==` matching, with comma-separated
values per arm):

```omg
;;;omg

alloc label := score >= 70 ? "pass" : "retry"
alloc port := configured_port ?? 8080

proc shout(s) { return s + "!" }
emit label |> shout                  # pass!

match label {
    case "pass", "honors" { emit "moving on" }
    case "retry" { emit "try again" }
    else { emit "unknown" }
}
```

### Loops

OMG has one looping construct: `loop <condition> { ... }`. It keeps
running the body as long as the condition is truthy. Same idea as a
`while` loop in other languages:

```omg
;;;omg

alloc i := 0
loop i < 5 {
    emit i
    i := i + 1
}
```

Output:

```
0
1
2
3
4
```

`break` exits the innermost loop early:

```omg
;;;omg

alloc n := 1
loop true {
    if n > 100 {
        break
    }
    n := n * 2
}
emit n              # 128: the first power of 2 greater than 100
```

`continue` skips the rest of the body and goes back to the test:

```omg
;;;omg

alloc i := 0
loop i < 6 {
    i := i + 1
    if i % 2 == 0 {
        continue
    }
    emit i          # 1, 3, 5
}
```

To walk a range, list, byte list, string, or dictionary, use `for ... in`:

```omg
;;;omg

for i in 0..4 {             # zero-allocation counted loop (0, 1, 2, 3); `0..=4` includes 4
    emit i
}

for name in ["ada", "grace", "linus"] {
    emit f"hello, {name}"
}

for i, ch in "omg" {
    emit f"{i}: {ch}"   # 0: o, 1: m, 2: g
}

alloc scores := {ada: 100, grace: 95}
for k in scores {
    emit k              # ada, grace (insertion order)
}
for k, v in scores {
    emit f"{k} = {v}"   # ada = 100, grace = 95
}

for [a, b] in [[1, 2], [3, 4]] {
    emit a + b          # 3, 7 (destructuring works in `for` and comprehensions)
}
```

`break` and `continue` work in a `for` loop too. The sequence is
evaluated once, before the first turn. With two variables, `for k, v in d`
yields `(key, value)` pairs on a dictionary and `for i, v in xs` yields
`(index, item)` on a list, byte list, or string.

### Lists

```omg
;;;omg

alloc xs := [10, 20, 30]
emit xs                 # [10, 20, 30]
emit length(xs)         # 3
emit xs[0]              # 10
emit xs[-1]             # 30          ← negative indices count from the end
emit xs[:2]             # [10, 20]    ← omitted start defaults to 0 (`xs[:]` copies)
emit xs[1:3]            # [20, 30]    ← slicing also works on lists
emit xs[::-1]           # [30, 20, 10] ← 3-arg slice steps (`xs[::2]`, `"abc"[::-1]`)
emit [0, *xs, *40..42]  # [0, 10, 20, 30, 40, 41] ← spread lists, byte lists, ranges

xs[0] := 99             # replace one element
emit xs                 # [99, 20, 30]

xs := xs + [40]         # joins two lists into a new one
emit xs                 # [99, 20, 30, 40]

append(xs, 50)          # adds to the end of this list, in place
emit list_pop(xs)       # 50          ← removes and returns in place (optional index)
list_truncate(xs, 2)    # shrinks in place to at most 2 elements
emit xs                 # [99, 20]
```

Use `append` when you build a list one item at a time: `xs := xs + [v]`
copies the whole list on every step. For concise transforms and
filtering, **list comprehensions** (and `a..b` / `a..=b` ranges) work
over any iterable, including 2-variable forms:

```omg
;;;omg

emit [x * x for x in 1..=5 if x % 2 == 1]      # [1, 9, 25]
emit [f"{k}={v}" for k, v in {a: 1, b: 2}]     # [a=1, b=2]
```

Two variables holding the "same" list share it, changing one is
visible through the other:

```omg
;;;omg

alloc a := [1, 2, 3]
alloc b := a
b[0] := 99
emit a              # [99, 2, 3]: `a` and `b` point at the same list
```

### Byte lists

A byte list is a list that holds only whole numbers from 0 to 255, and
keeps each one in a single byte. An ordinary list spends sixteen bytes
on every element, so a megabyte of file data costs sixteen megabytes
in a list and one megabyte in a byte list. Reading and writing its
elements is as fast as with a list.

```omg
;;;omg

alloc b := bytes_repeat(0, 4)   # four zeros
b[1] := 200
append(b, 7)
emit b                  # [0, 200, 0, 0, 7]
emit length(b)          # 5
emit b[1] + 100         # 300         ← what you read is an ordinary Int
emit b[1:3]             # [200, 0]    ← a slice of a byte list is a byte list

emit to_bytes([72, 105])        # [72, 105]   ← from a list
emit to_bytes("Hi")             # [72, 105]   ← from the bytes of a string
emit to_bytes([72, 105]) == [72, 105]   # true
```

It works wherever a list of numbers does: indexing, slicing, `for`,
`length`, `append`, `list_pop`, `list_truncate`, `==`, and it prints
the same way. The one
difference is what it accepts. Storing a number below 0 or above 255
raises `ValueError`, and storing anything that is not an Int raises
`TypeError`; nothing is wrapped round or cut down for you. Joining two
byte lists with `+` gives a byte list; joining a byte list and an
ordinary list gives an ordinary list.

`bytes_copy(src, from, dst, to, count)` copies a run of bytes from one
byte list into another in one step, where a loop would store them one
at a time:

```omg
;;;omg

alloc row := to_bytes([1, 2, 3, 4])
alloc picture := bytes_repeat(0, 8)
bytes_copy(row, 0, picture, 2, 4)       # 4 bytes of row, from index 0, to index 2
emit picture            # [0, 0, 1, 2, 3, 4, 0, 0]

bytes_copy(picture, 2, picture, 3, 4)   # within one list, even overlapping
emit picture            # [0, 0, 1, 1, 2, 3, 4, 0]
```

Nothing grows: both runs have to lie inside their lists, or it raises
`IndexError`.

Everything that hands you raw bytes hands you a byte list:
`file_read` on a binary handle, `tcp_read`, `stdin_read_bytes` and
`string_bytes`. `file_write`, `tcp_write` and `bytes_to_string` take
either kind.

### Dictionaries

A dictionary maps keys to values. Keys are strings. You can read or
write entries either with dot notation (`d.name`) or with brackets
(`d["name"]`):

```omg
;;;omg

alloc person := {name: "Chris", age: 32}

emit person.name        # Chris
emit person["age"]      # 32

person.age := 33                # change a value
person["job"] := "engineer"     # add a new key
emit dict_delete(person, "job") # true: remove in place, preserving key order

emit person                     # {name: Chris, age: 33}
emit length(person)             # 2

alloc full := {**person, role: "builder"}              # dict spread (later keys win)
alloc sq := {f"n{i}": i ** 2 for i in 1..=3}           # dict comprehension
```

### Functions

`proc` (short for "procedure") defines a function. `return` returns a
value (or bare `return` to return `none`; trailing commas are allowed in
parameter lists and calls):

```omg
;;;omg

proc square(x) {
    return x * x
}

emit square(4)          # 16
emit square(7)          # 49
```

Functions are **first class** — you can pass them as arguments, store
them in variables, return them from other functions, or write them
inline as anonymous `proc(params) { ... }` expressions:

```omg
;;;omg

proc apply_twice(f, x) {
    return f(f(x))
}

proc inc(n) {
    return n + 1
}

emit apply_twice(inc, 5)                        # 7   (5 → 6 → 7)
emit apply_twice(proc(n) { return n * 2 }, 3)   # 12  (3 → 6 → 12)
```

A function defined inside another function remembers the variables it
saw at the time it was defined. That's called a **closure**:

```omg
;;;omg

proc make_adder(n) {
    proc add(x) {
        return x + n        # `n` was captured from `make_adder`
    }
    return add
}

alloc add5 := make_adder(5)
alloc add100 := make_adder(100)

emit add5(10)           # 15
emit add100(7)          # 107
```

Each call to `make_adder` produces its own `add` that remembers its
own `n`. The capture is **by reference**, not a snapshot — if the
inner proc mutates the captured name, the next call sees the new
value:

```omg
;;;omg

proc make_counter() {
    alloc n := 0
    proc tick() {
        n := n + 1
        return n
    }
    return tick
}

alloc c := make_counter()
emit c()        # 1
emit c()        # 2
emit c()        # 3
```

Same semantics as Python and JavaScript — closures share storage with
their enclosing scope, not just the values that were there at
definition time.

A nested proc can call itself, and still sees everything it captured:

```omg
;;;omg

proc sum_to(limit, step) {
    proc walk(k) {
        if k > limit {
            return 0
        }
        return k + walk(k + step)
    }
    return walk(0)
}

emit sum_to(10, 5)      # 15   (0 + 5 + 10)
```

One rule to remember: a nested proc can only use variables that the
enclosing proc has *already declared* at the point where the nested proc
is written. Using one that is declared further down is a `SyntaxError`
(`'x' is used in a nested proc before the enclosing proc declares it`).
Move the `alloc` above the nested proc. Variables declared at the top
level of a file are globals and can be used from anywhere.

### Classes and OOP

OMG has first-class single-inheritance classes with implicit `self`,
per-instance field defaults, `super`, `static` members, callable objects
(`proc __call__`), and `is` / `is not` instance checks:

```omg
;;;omg

class Shape {
    static alloc created := 0
    alloc color := "indigo"             # fresh default per instance

    proc init(name, color) {            # `self` is implicit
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
        super.init("Rect", "teal")
        self.w := w
        self.h := h
    }
    proc area() { return float(self.w * self.h) }
}

class Scaler {
    proc init(k) { self.k := k }
    proc __call__(shape) { return shape.area() * self.k }
}

alloc r := Rect(3, 4)
emit r.describe()                       # Rect (teal): 12.0
emit r is Rect and r is Shape           # true
alloc double_area := Scaler(2.0)
emit r |> double_area                   # 24.0
```

See [`examples/oop_shapes.omg`](examples/oop_shapes.omg) for a complete
3-level inheritance & Wave 6 showcase.

### Multi-file programs: `import`

Save this as `mathlib.omg`:

```omg
;;;omg

proc square(x) {
    return x * x
}

proc cube(x) {
    return x * x * x
}
```

Then in another file in the same folder:

```omg
;;;omg

import "mathlib.omg" as math

emit math.square(5)     # 25
emit math.cube(3)       # 27
```

The path inside the quotes is **relative to the importing file's
directory**, except paths starting with `std/` which resolve OMG's
built-in [standard library](#standard-library-std) (with `.omg`
optional, e.g. `import "std/json" as json`). The name after `as` is what
you'll call it from the other file. Imports run the imported file once,
and capture its top-level `proc` and `alloc` definitions under that
name. Unconditional, unreassigned, unshadowed top-level imports compile
`math.square(5)` directly to a direct call with no dict-lookup overhead,
and `omg --check` verifies module exports and argument counts statically.

### Files

Read a file as text in one shot:

```omg
;;;omg

if not file_exists("notes.txt") {
    emit "couldn't read notes.txt"
} else {
    alloc text := read_file("notes.txt")
    emit f"got {length(text)} characters"
}
```

Or open a handle for finer control:

```omg
;;;omg

# write text to a file
alloc h := file_open("greeting.txt", "w")
file_write(h, "hi from OMG\n")
file_close(h)

# and read it back
alloc h2 := file_open("greeting.txt", "r")
emit file_read(h2)              # hi from OMG
file_close(h2)
```

Binary mode (`"rb"`, `"wb"`, `"ab"`) reads a [byte list](#byte-lists)
and writes a byte list or a list of integers 0–255:

```omg
;;;omg

alloc h := file_open("photo.jpg", "rb")
alloc bytes := file_read(h)
file_close(h)

emit length(bytes)              # how many bytes long the file is
emit bytes[0]                   # the first byte, as an integer
```

Relative paths in `read_file` and `file_open` are resolved against
**your shell's current directory**, the same way `cat`, `wc`,
`python`, etc. behave.

### Errors and `try` / `except` / `finally`

Things sometimes go wrong. A bad index or a missing key, dividing by zero... By
default the program prints a Python-style traceback to stderr and exits
non-zero — for example:

```
Traceback (most recent call last):
  File "/path/to/main.omg", line 17, in <top-level>
    emit outer()
  File "/path/to/main.omg", line 13, in outer
    alloc got := inner([])
  File "/path/to/main.omg", line 4, in inner
    return xs[5] * 2
IndexError: index 5 out of range for length 0
```

To recover, wrap the risky bit in `try` / `except` — the traceback is
suppressed when the error is caught:

```omg
;;;omg

try {
    alloc xs := [1, 2, 3]
    emit xs[99]                 # IndexError: index 99 out of range
} except err {
    emit "oops: " + err
} finally {
    emit "cleanup always runs"
}
emit "still running"
```

`finally` is optional (and `except` is optional when `finally` is
present): a `finally` block always executes on normal exit, after
`except`, before re-raising an uncaught error (preserving its exact
error kind), and on `return`, `break`, or `continue`.

`defer` does the same without a level more, for what has to be closed when the
block ends:

```omg
;;;omg

proc first_line(path) {
    alloc f := file_open(path, "r")
    defer file_close(f)         # whether it returns or fails
    alloc all := file_read(f)
    return all[:str_find(all, "\n")]
}
```

You can raise your own errors with `panic`:

```omg
;;;omg

proc divide(a, b) {
    if b == 0 {
        panic("division by zero")
    }
    return a / b
}

try {
    emit divide(10, 0)
} except err {
    emit "caught: " + err       # caught: RuntimeError: division by zero
}
```

An error can have a kind of its own, and an `except` can say which kinds it
is for. The others go on to the next `try` around. `raise()` passes on what
was caught:

```omg
;;;omg

proc connect(settings) {
    try {
        return settings.host + ":" + settings.port
    } except _: KeyError {
        raise("ConfigError", "host or port is missing")
    }
}

try {
    emit connect({host: "localhost"})
} except err: ConfigError | ValueError {
    emit err                    # ConfigError: host or port is missing
} except {
    raise()
}
```

`facts` is shorthand for "assert this is true; if not, error out". It's
useful inside tests:

```omg
;;;omg

alloc x := 1 + 1
facts x == 2            # silent (passes)
facts x == 3            # AssertionError: assertion failed
```

---

## Standard library (`std/`)

OMG ships a 20-module, zero-dependency standard library written in pure
OMG under [`std/`](std/). Import any module directly with
`import "std/<name>" as <alias>` (the `.omg` suffix is optional):

| Module | What it provides |
| ------ | ---------------- |
| `std/str` | Trimming, splitting, line splitting, joining, searching, counting, replacing, ASCII case conversion, padding, reversing, character predicates |
| `std/list` | `map`, `filter`, `reduce`, `any`, `all`, `find`, stable O(N log N) `sort` / `sort_by`, `binary_search`, `chunk`, `zip`, `enumerate`, `unique`, `flatten`, `range`, `group_by` |
| `std/dict` | `keys`, `values`, `items`, `get`, `copy`, `merge`, `from_items`, `filter`, `map_values`, `invert`, `pick`, `omit` |
| `std/math` | Constants (`PI`, `TAU`, `E`, `SQRT2`, `LN2`, `LN10`), `clamp`, `gcd`, `lcm`, `is_prime`, `factorial`, `hypot`, `exp`, `log2`, `log10`, `atan`/`atan2`/`asin`/`acos`, `mean`/`median`/`variance`/`stddev`, deterministic `make_rng` (xoshiro128++) |
| `std/path` | Cross-platform POSIX/Windows `normalize`, `join`, `join_all`, `dirname`, `basename`, `ext`, `stem`, `with_ext`, `is_abs`, `split_parts` |
| `std/files` | Whole directories: `walk(dir)` (every path below it), `remove_tree(path)`; neither follows a link. `save(path, data)` replaces a file as a whole, also when the power fails |
| `std/test` | Lightweight `suite(name)` test runner (`check`, `eq`, `ne`, `approx`, `raises`, `summary`, `finish`) |
| `std/json` | RFC 8259 `parse`, `stringify`, and `pretty` (with `\uXXXX` and UTF-16 surrogate pairs) |
| `std/bytes` | Hex and RFC 4648 Base64 codecs, little/big-endian `u16`/`u32`/`u64` pack/read/write, `concat`, `find`, repeating-key `xor` |
| `std/crypto` | FIPS 180-4 `sha256` / `sha256_hex`, RFC 2104 `hmac_sha256` / `hmac_sha256_hex`, IEEE `crc32`, `fnv1a_64`, `constant_time_eq` |
| `std/csv` | RFC 4180 `parse`, `parse_dicts`, `stringify`, and custom-delimiter variants (`*_with_delim`) |
| `std/regex` | Linear-time Thompson-NFA `compile`, `is_match`, `find`, `find_all`, `replace`, `replace_all`, `split` (immune to catastrophic backtracking) |
| `std/cli` | Declarative CLI parser `make_parser` (`--long`, `-s`, bundled `-vf`, `--no-flag`, typed `"str"`/`"int"`/`"float"`, `--`, auto `-h`/`--help`) |
| `std/process` | Run programs and pipelines: `run(argv, options)`, `pipeline(commands, options)` with `input`, `timeout_ms`, and the output and exit codes as the result |
| `std/workers` | `map(work, items)`: the same work for many items, spread over the processors, with the results in order |
| `std/heap` | Binary heap & priority queue `make_heap` / `make_min_heap` / `make_max_heap`, O(N log N) `heap_sort`, O(N log k) `nlargest` / `nsmallest` |
| `std/set` | Insertion-ordered, cross-type-safe hash set `make` / `from_list` with `union`, `intersect`, `diff`, `sym_diff`, subset/superset/disjoint |
| `std/url` | RFC 3986 `parse`, `format`, `encode_component`, `decode_component`, `parse_query`, `parse_query_pairs`, `build_query` (IPv6, userinfo, ports) |
| `std/time` | Dates and time zones: `fields` and `moment` (year to millisecond and back), `date`, `format`, `parse_as` (patterns such as `%d.%m.%Y %H:%M`), `iso`, `parse` (ISO 8601), `add`, `days_between`, `start_of`, `week_of`, in any zone of the world |
| `std/toml` | Pure-OMG TOML 1.0 `parse` and lossless `stringify` (tables, `[[arrays]]`, dotted keys, inline tables, multiline strings, Unicode escapes, radix ints) |
| `std/ffi` | Native C FFI OOP wrappers: `Library` (`open`, `sym`, `call`, `bind` for 0–6 arg closures, `close`), `Buffer`, `Struct` / `StructInstance` (64-bit C ABI alignment, inline arrays), `Callback` (`Callback(sig, fn)` / `callback(sig, fn)` with `.ptr`, `.sig`, idempotent `.free()`), `sizeof`, `alignof`, `libc` |

```omg
;;;omg

import "std/json" as json
import "std/crypto" as crypto
import "std/regex" as re

alloc payload := json.parse("{\"user\":\"ada\",\"tags\":[\"omg\",\"v5\"]}")
emit json.stringify({user: payload.user, count: length(payload.tags)})
# {"user":"ada","count":2}

emit crypto.sha256_hex("abc")
# ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad

emit re.replace_all("\\d+", "v1 -> v25", "#")
# v# -> v#
```

---

## Built-in functions

Always available, no import needed.

| Function                       | What it does                                          |
| ------------------------------ | ----------------------------------------------------- |
| **Strings & chars**            |                                                       |
| `length(x)`                    | length of a list, byte list or string, or number of entries in a dict |
| `chr(n)`                       | one-character string for Unicode code point `n` (`0..0x10FFFF`, excluding surrogates); inverse of `ascii` |
| `ascii(c)`                     | code point of a one-character string `c`              |
| `str_find(s, sub)` / `str_find(s, sub, start)` | first code-point index of `sub` in `s` (at or after `start`; negative counts from end), or `-1` |
| `string_bytes(s)`              | UTF-8 byte values of `s` as a byte list               |
| `bytes_to_string(bytes)`       | inverse of `string_bytes`: byte list or list of bytes → string |
| **Numeric & math**             |                                                       |
| `int(x)` / `float(x)`          | convert between int and float (or parse from string)  |
| `floor(x)` / `ceil(x)`         | round a float toward `-∞` / `+∞`, returns int         |
| `round(x)`                     | round-half-to-even (banker's rounding), returns int   |
| `abs(x)`                       | absolute value (preserves int/float type)             |
| `sqrt(x)`                      | square root, returns float                            |
| `pow(a, b)`                    | `a` to the power of `b` (int^int stays int)           |
| `log(x)`                       | natural log, returns float                            |
| `sin(x)` / `cos(x)` / `tan(x)` | trigonometry in radians, returns float                |
| **Formatting**                 |                                                       |
| `hex(n)`                       | lowercase hex string for integer `n` (`hex(-255)` is `-ff`) |
| `binary(n)` / `binary(n, w)`   | binary string for `n`; with `w`, the low `w` two's-complement bits, zero-padded |
| `float_bits(s)`                | parse a float literal to its IEEE-754 i64 bit pattern |
| `bits_to_float(i)`             | inverse: i64 bits → float                             |
| **Collections**                |                                                       |
| `freeze(d)`                    | turn a dict into a read-only one                      |
| `dict_keys(d)`                 | list of a dict's keys (strings, in insertion order)   |
| `has_key(d, k)`                | `true` iff `d` has key `k` (non-dict `d` → `false`)   |
| `dict_delete(d, k)`            | remove key `k` from dict `d` in place (preserving order); returns `true` if removed, `false` if absent |
| `append(list, item)`           | add `item` to the end of `list` (or byte list), in place |
| `list_pop(list)` / `list_pop(list, index)` | remove and return the last item (or item at `index`) of a list or byte list in place |
| `list_truncate(list, n)`       | shorten a list or byte list in place to at most `n` items |
| `list_join(parts, sep)`        | join a list of strings with separator `sep` in linear time |
| `list_repeat(item, n)`         | a new list holding `item` `n` times                   |
| `bytes_repeat(value, n)`       | a new byte list holding `value` (0–255) `n` times     |
| `bytes_shared(n)`              | a byte list of `n` zeros that this program and the copies that `fork()` makes of it have together; its length cannot change |
| `shared_make(n)`, `shared_open(number)`, `shared_remove(number)` | the same for programs that were started apart: `[number, bytes]`, the bytes of a number, and nobody else may open them (not on Windows) |
| `to_bytes(x)`                  | a new byte list from a list of integers 0–255, from the UTF-8 bytes of a string, or a copy of a byte list |
| `value_to_bytes(v)`            | any value as a byte list, to send or keep it; objects need `value_to_bytes(v, [Class, ...])` |
| `bytes_to_value(b)`            | the value again; `bytes_to_value(b, [Class, ...])` with the same classes |
| `bytes_copy(src, from, dst, to, count)` | copy `count` bytes of byte list `src`, from index `from`, into byte list `dst` at index `to` |
| **File I/O**                   |                                                       |
| `read_file(path)`              | read a whole text file as a string (raises `ModuleImportError` if missing) |
| `file_open(path, mode)`        | open and return a handle (`r`, `rb`, `w`, `wb`, `a`, `ab`); `/dev/stdin`, `/dev/stdout` and `/dev/stderr` are the program's own streams on every system |
| `file_read(handle)`            | read everything remaining from a handle: a string, or a byte list in binary mode |
| `file_read(handle, max)`       | read at most `max` bytes: for going through a large file a piece at a time |
| `file_write(handle, data)`     | write to a handle: a string, or in binary mode a byte list or a list of bytes |
| `file_close(handle)`           | close a handle                                        |
| `file_exists(path)`            | does the file exist?                                  |
| `file_size(path)`              | a file's length in bytes                              |
| `file_mtime(path)`             | when a file was last changed, in ms since 1970        |
| `file_set_mtime(path, ms)`     | set that time                                         |
| `file_set_times(path, read, written)` | set when it was read and written last; `none` leaves one of the two |
| `file_truncate(handle, size)`  | cut a file to that length, or make it that long with zeros |
| `file_sync(handle)`            | wait until the disk has what was written              |
| `disk_sync()`                  | the same for everything on all disks (not on Windows) |
| `file_info(path)`              | what is there: a dict with `kind` (`"file"`, `"dir"`, `"link"`, `"other"`), `size`, `mtime`, `mode` (permission bits), `uid`, `gid` and `links` (how many names it has), or `none` |
| `file_info(path, true)`        | the same for what a link leads to                     |
| `is_dir(path)`                 | is the path a directory?                              |
| `read_dir(path)`               | list of entry names (sorted, no `.`/`..`)             |
| `make_dir(path)`               | create directories (mkdir -p semantics)               |
| `remove_dir(path)`             | delete an empty directory; returns `none` (`std/files` has `remove_tree`) |
| `file_remove(path)`            | delete a file or a link (not a directory); returns `none` (missing/invalid path raises `ValueError`) |
| `file_rename(old, new)`        | rename or move a file or directory (overwriting an existing destination file); returns `none` |
| `make_link(target, path)`      | make a link at `path` that leads to `target`, which is kept as it is written and need not exist |
| `link_target(path)`            | what a link leads to, as it was written               |
| `make_hard_link(old, new)`     | one more name for the same file                       |
| `make_fifo(path, permissions)` | a pipe with a name (not on Windows)                   |
| `disk_space(path)`             | the disk that a path is on, in bytes: a dict with `total`, `used` and `free` (what this user can still write) |
| `umask()`, `umask(mask)`       | the permission bits that new files do not get; with an argument, sets them and returns the ones before |
| `file_set_owner(path, uid, gid)` | whom a file belongs to; `-1` leaves the user or the group as it is (not on Windows) |
| `chmod(path, mode)`            | set a file's permission bits (`0o755`, or `493`, is `rwxr-xr-x`); on Windows it only checks the file exists |
| **Standard input**             |                                                       |
| `stdin_readline()`             | read one line from stdin, or `false` on EOF           |
| `stdin_read()`                 | slurp all of stdin to EOF as a string (empty on no input) |
| `stdin_read_bytes()`           | slurp all of stdin to EOF as a byte list              |
| **Real-time terminal I/O**     |                                                       |
| `time_ms()`                    | the time of day, in ms since 1970                     |
| `time_zone()`                  | the time zone of the machine, as the variable `TZ` would say it; `std/time` turns it into dates |
| `time_set(ms)`                 | sets the clock of the machine; only its administrator may |
| `clock_ms()`                   | ms on a clock that nobody sets, for how long something takes |
| `time_us()`, `clock_us()`      | the same two in microseconds                          |
| `clock_adjust(changes)`        | how the system steers its clock, for a program that keeps the time; `{}` only asks. Linux only |
| `sleep_ms(n)`                  | pause the process for `n` milliseconds                |
| `stdin_set_raw(on)`            | toggle cbreak / no-echo mode (Unix terminals and the Windows console) |
| `stdin_read_key()`             | non-blocking one-byte read; returns char or `false`   |
| `terminal_size(t)`             | `[rows, columns]` of the terminal behind stdin (0), stdout (1) or stderr (2), or `none` when it is no terminal |
| `terminal_settings(t)`, `terminal_settings(t, changes)` | how it treats keys and output, as the system has it (Unix) |
| **Errors**                     |                                                       |
| `panic(msg)` / `raise(msg)`    | raise a runtime error (catchable with `try`/`except`) |
| `raise(kind, msg)`             | the same with a kind of its own, `raise("ValueError", "too long")` |
| `raise()`                      | in an `except` block: raise what was caught again |
| `exit_with_error(msg)`         | print `msg` to stderr verbatim and exit 1 (uncatchable) |
| **Networking**                 | (see [docs/09-http-server.md](docs/09-http-server.md)) |
| `tcp_listen(host, port)`       | a listening TCP socket at an IPv4 or IPv6 address, with the port 0 at one that is free; with the host `"unix:<path>"`, one that is a file on this machine |
| `tcp_accept(listener)`         | the next connection to it                             |
| `tcp_connect(host, port)`, `tcp_connect(host, port, ms)` | a connection to somewhere else; with `ms`, an error when nobody has answered by then |
| `tcp_pair()` | two sockets that are connected with each other, for a program that forks. Not on Windows |
| `tcp_read(h, max)`             | up to `max` bytes as a byte list; empty once the other side has closed |
| `tcp_write(h, data)` / `tcp_write(h, data, offset)` | send a string, a byte list or a list of bytes (from `offset` on); returns the number of bytes sent |
| `tcp_close(h)`                 | close a socket                                        |
| `tcp_peer(h)`                  | the other end's address, as `"203.0.113.9:53012"`     |
| `tcp_local(h)`                 | the address of this end, also of a listening socket   |
| `tcp_peer_user(h)`             | who is at the other end of a local socket: a dict with `pid`, `uid` and `gid`; `none` for one over a network |
| `tcp_nonblocking(h, on)`       | with it on, `tcp_accept` and `tcp_read` return `false` rather than wait, and `tcp_write` sends what fits |
| `tcp_poll(reads, writes, ms)`  | wait until one of these sockets, pipes or files can be read or written, or `ms` pass; returns `[readable, writable]` |
| `udp_open(host, port)`         | a handle for single packets at a port of this machine |
| `udp_send(h, data, host, port)` | send a string or bytes as one packet; returns the number of bytes |
| `udp_recv(h, ms)`              | the next packet as `[bytes, host, port]`, or `none` when `ms` pass first |
| `dns_lookup(name)`             | the addresses of a name as strings, IPv4 first       |
| **A window**                   | (programs run by `omg` or built to machine code, on Linux and Windows; see [docs/10-video.md](docs/10-video.md)) |
| `window_open(title, w, h)`     | open a window `w` x `h` pixels inside; returns a handle. There can be several |
| `window_draw(win, pixels, width)` | show a picture: a list with one int per pixel (`red * 65536 + green * 256 + blue`), in rows of `width`; scaled to fit the window |
| `window_poll(win)`             | what happened to the window: `false`, `["key", name, held]`, `["move", x, y, held]`, `["down", x, y, button, held]`, `["up", x, y, button, held]`, `["wheel", x, y, turn, held]`, `["resize", w, h]` or `["close"]`; never waits |
| `window_title(win, title)`     | give the window a new title                           |
| `window_cursor(win, shape)`    | the pointer over the window: `"arrow"`, `"hand"`, `"text"`, `"wait"`, `"move"`, `"size-h"`, `"size-v"`, `"size-down"` or `"size-up"` |
| `clipboard_get(win)`           | the text on the system's clipboard, `""` when there is none |
| `clipboard_set(win, text)`     | put a text on the system's clipboard                  |
| `window_close(win)`            | close the window                                      |
| **Sound**                      | (as the window; see [docs/10-video.md](docs/10-video.md#sound)) |
| `audio_open(rate, channels)`   | open the loudspeakers for 16-bit sound, 1 or 2 channels; returns a handle |
| `audio_write(a, samples, from)` | hand over ints from -32768 to 32767, starting at `samples[from]`; takes what there is room for and returns how many; never waits |
| `audio_played(a)`              | how many moments of sound have been heard: the clock to show pictures by |
| `audio_pause(a, on)`           | hold the sound, or let it go on                       |
| `audio_close(a)`               | stop at once and let go of the device                 |
| **Chance**                     |                                                       |
| `random_bytes(n)`              | `n` bytes nobody can guess, from the system, as a byte list |
| **Process control**            |                                                       |
| `subprocess([cmd, args...])`   | run a child process; returns its exit code (a program that cannot be started raises `ValueError`) |
| `process_start(argv, options)` | start a program and go on, with its own streams (`stdin: "pipe"`, `stdout: ">log.txt"`, ...), directory (`dir`), environment (`env`), process group (`group`, `foreground`), as another user (`user`), a terminal of its own (`pty`) and more descriptors (`fds`); see [Starting programs](docs/03-language-tour.md#starting-programs) |
| `user_ids()`                   | who the program runs as: a dict with `uid`, `gid` and `groups` (not on Windows) |
| `process_exec(argv, options)`  | become another program, in the same process; returns only by an error |
| `process_nice(pid[, nice])`    | how much a process gives way to others, -20 to 19; with `nice`, change it (not on Windows) |
| `process_limit(name[, now, most])` | how much of something (`"open_files"`, `"memory"`, ...) this program may have: `[now, most]`; with both, change it (not on Windows) |
| `process_confine()`            | from now on this program can only use what it has open (not on Windows) |
| `process_wait(p, ms)`          | its exit code once it has ended, or `none` when `ms` have passed first |
| `process_stop(p, force)`       | ask it to end, or with `true` end it                  |
| `process_kill(pid, force)`     | the same for any process, by its number, or with `-g` for the process group `g`; `false` when there is none |
| `process_event(p, ms)`         | what happened to it: a dict with `what` (`"ended"`, `"killed"`, `"stopped"` or `"continued"`), `code` and `signal`, or `none` when `ms` have passed first |
| `process_signal(pid, name)`    | send any signal, by its name (`"TSTP"`, `"CONT"`, `"HUP"`); `false` when there is no such process |
| `signal_action(name[, how])`   | what happens when a signal comes, `"default"`, `"ignore"` or `"count"`; with `how`, change it |
| `signals_seen()`               | the names of the counted signals that came since the last call |
| `terminal_group([group])`      | the process group that has the terminal, or `none`; with `group`, give it to that one |
| `exit(code)`                   | exit the current process with the given status       |
| `getpid()`                     | current process ID (useful for unique tempfile names) |
| `env_get(name)`                | value of environment variable `name` as a string, or `none` if unset |
| `interrupted()`                | how many times the program has been asked to stop (Ctrl-C, SIGTERM); from the first call on, those are counted instead of ending it |
| `executable_path()`            | path of the native OMG executable running the program, or `false` where there is none (in the browser) |
| **Native C FFI**               | (10 builtins: zero-`libffi` dynamic C calls & 64-slot static callback trampolines; full on Windows, Linux and macOS; on Linux not on the VM; JS raises `ValueError`; see `std/ffi`) |
| `ffi_open(path)`               | load a shared library (`.dll` via `LoadLibraryW`, `.so`/`.dylib` via `dlopen` on Linux and macOS); returns handle |
| `ffi_sym(lib, name)`           | resolve an exported C symbol address (`GetProcAddress` / `dlsym`) as an int pointer |
| `ffi_call(fn_ptr, sig, args)`  | call a C function with up to 6 typed args (`sig` = `"<ret>:<t0>,..."` with `void`, `i8`..`u64`, `f32`, `f64`, `ptr` [`none` → `NULL`, bytes → zero-copy `uint8_t*`], `str`) |
| `ffi_close(lib)`               | unload a shared library (`FreeLibrary` / `dlclose`)   |
| `ffi_alloc(size)`              | allocate `size` bytes of zero-initialized native heap memory; returns int pointer |
| `ffi_free(ptr)`                | free memory from `ffi_alloc` (`0` is a no-op)         |
| `ffi_read(ptr, kind, offset)`  | read typed scalar (`"i8"`..`"u64"`, `"f32"`, `"f64"`, `"ptr"`), `"cstr"`, or int byte count (returns byte list) at `ptr + offset` |
| `ffi_write(ptr, kind, offset, value)` | write typed scalar, `"cstr"`, or `"bytes"` at `ptr + offset` |
| `ffi_callback(sig, fn)`        | wrap any OMG proc, closure, or callable object (`__call__`) as a callable native C function pointer matching `sig` (up to 6 typed args; static 64-slot trampoline table, zero `libffi`, zero RWX/W^X JIT; re-entrant for `qsort`, Win32 `WndProc`, `EnumWindows`, C hooks) |
| `ffi_callback_free(cb_ptr)`    | release a callback slot and its retained OMG callable (`0` is a no-op; unknown pointer raises `ValueError`) |
| **Reflection**                 |                                                       |
| `type_of(v)`                   | what kind of value `v` is, as an int: `0` none, `1` bool, `2` int, `3` float, `4` string, `5` list, `6` dict, `7` proc |
| `call_builtin(name, args)`     | call a builtin by name (advanced)                     |

The runtime also hands you three special globals every program can read:

- `args`: a list of strings: the command-line arguments. `args[0]` is
  the script's path; `args[1]`, `args[2]` … are user-supplied arguments.
- `module_file`: the path of the running script.
- `current_dir`: the directory the user ran `omg` from.

---

## The REPL

Run `omg` with no arguments to drop into an interactive shell:

```
$ omg
OMG Language Interpreter - REPL
Type `exit` or `quit` to leave.
>>> alloc x := 21
>>> emit x * 2
42
>>> proc greet(name) {
...     return "Hello " + name
... }
>>> emit greet("OMG")
Hello OMG
>>> quit
```

Variables, functions, and imports persist across lines until you `quit`.

---

## Compile to a native binary

`omg --build` turns a program into a standalone executable:

```sh
omg --build foo.omg foo      # a native executable
./foo
```

On Linux and Windows (x86-64) `omg` writes the executable itself. The
compiler ([`src/compiler.omg`](src/compiler.omg)) runs a fixed-point
bytecode peephole optimizer (jump threading, CFG dead-code elimination,
and redundant literal push/pop removal) before handing bytecode to the
machine-code back end at
[`src/backends/native-x64.omg`](src/backends/native-x64.omg), which
emits x86-64 machine code — including speculative integer fast paths and
inline SSE2 scalar-double float fast paths (`ADD`/`SUB`/`MUL`/`DIV`/
`NEG`, comparisons, `sqrt`, and `int` for a `4×–8×` speedup on float
workloads) — and wraps it with a runtime that is also written in OMG
([`src/runtime/x64/`](src/runtime/x64/)) as an ELF or PE file. No C
compiler, assembler or linker takes part. The result is one small file
(about 23 KB for hello world) that depends on nothing: no libc on Linux,
only `kernel32.dll` on Windows.

Any `omg` can build for either system:

```sh
omg --build foo.omg foo --target windows-x64   # foo.exe, from Linux
omg --build foo.omg foo --target linux-x64     # an ELF, from Windows
omg --build foo.omg foo --target c             # through a C compiler instead
```

`--target c` uses the type-specializing optimizing C back end
([`src/backends/native-c.omg`](src/backends/native-c.omg)) and `cc`.
Whole-program type inference unboxes proven integer (`int64_t`), float
(`double`), and boolean locals, globals, parameters, and temporaries,
emits direct-arity C calls, and eliminates boxing and refcount churn on
hot byte-list and homogeneous numeric-list indexing. It is how OMG
reaches systems that it writes no machine code for, where it is the default.

`omg` also ships built-in CLI tooling for one-liners, formatting,
test discovery, static checking, and source emission:

| Command | What it does |
| ------- | ------------ |
| `omg` | Start the interactive REPL |
| `omg <file.omg> [args...]` | Compile and run, as machine code on x86-64 Linux and Windows |
| `omg --vm <file> [args...]` | Run on the bytecode interpreter |
| `omg --profile [--stacks <out>] <file> [args...]` | Run, and say which procs and lines took the time ([more](docs/07-debugging.md#measuring)) |
| `omg -e \| --eval <code> [args...]` | Evaluate an inline OMG snippet |
| `omg --fmt [--check] <file.omg>...` | Format source files (`--check` exits 1 if any file needs formatting) |
| `omg --test [path...]` | Discover and run `*_test.omg` suites with timing and pass/fail summary |
| `omg --check <file.omg>` | Static-check undefined names and static-module exports/arities (no run) |
| `omg --build <in.omg> [<out>] [--target <t>]` | Build a standalone executable (`linux-x64`, `windows-x64`, or `c`) |
| `omg --build --debug <in.omg> [<out>]` | The same with lines, variables and calls for gdb (Linux, Windows) and perf ([more](docs/07-debugging.md#looking-at-a-machine-code-executable)) |
| `omg --compile <in.omg> <out.omgb>` | Compile to portable `.omgb` bytecode |
| `omg --build --raw <in.omg> [<out>] [--target c]` | Build a program in [raw mode](docs/12-raw-mode.md), with no runtime in it, for Linux: x86-64, or through C the processor of this computer |
| `omg --emit-c [--raw] <in> <out.c>` | Emit standalone C source |
| `omg --emit-js <in> <out.js>` | Emit standalone JavaScript (runs under Node or in browsers) |
| `omg --disasm <file>` | Disassemble `.omg` or `.omgb` bytecode |

All of this is one program, `bin/omg` (`omg.exe` on Windows): the
compiler, a VM and the three back ends, written in OMG and built by
themselves. After changing anything under `src/`, rebuild it with:

```sh
scripts/build.sh               # Windows PowerShell: scripts\build.ps1
```

The full guide — architecture, language tour, pipeline, extension guide,
runtime internals, debugging, Windows — lives in [`docs/`](docs/).

---

## Editor support (VS Code)

The [`vscode/`](vscode/) directory holds a VS Code extension:

- **documentation on hover** for every builtin, keyword and operator, and
  for your own procs and variables (it shows the comment above them),
- **completion** and **signature help**, including the members of imported
  modules and dicts,
- **errors as you type**, worded as `omg` words them, plus what the
  compiler leaves to run time (wrong argument counts, undefined names,
  assignment without `alloc`, broken imports, values that cannot work),
- **a debugger**: F9 for a breakpoint, F5 to start,
- go to definition, find references and rename across files, an outline,
  and a formatter for indentation,
- syntax and semantic highlighting, two colour themes (OMG Dark and OMG
  Light, in the playground's colours), snippets, and file icons,
- commands to run the open file, build it, show its bytecode and open
  the REPL.

The extension isn't published on the marketplace; you build it from
this repo and install the resulting `.vsix` directly:

```sh
cd vscode
npm install                 # first time only
npm run package             # bundles the extension into omg-language-support.vsix
code --install-extension omg-language-support.vsix --force
```

It needs nothing else installed: the language server is part of the
extension, the one below, compiled to JavaScript. Only running, building and
debugging need the `omg` binary, which they find in `bin/` or on your
`PATH`. See [`vscode/README.md`](vscode/README.md).

### Other editors

[`tools/lsp`](tools/lsp/README.md) is the language server, written in OMG, for
every editor that knows the Language Server Protocol (Neovim, Emacs, Vim, Helix
and others). The README there says what to write into their settings:

```sh
bin/omg --build tools/lsp/lsp.omg omg-lsp
```

### Debugger

[`tools/debugger`](tools/debugger/README.md) goes through a program line by line: breakpoints,
steps, variables and expressions, and it stops where an error is raised. On Linux and OMG OS on
x86-64 the program runs as machine code, on Windows, macOS and ARM in the bytecode interpreter.
VS Code uses it through the extension. It is a command, and with `--dap` the debugger of any
editor:

```sh
bin/omg --build tools/debugger/debug.omg omg-debug
bin/omg --build --raw tools/debugger/raw/trace.omg omg-trace    # Linux on x86-64 only
./omg-debug hello.omg
```

---

## What's in this repo

```
omglang/
├── src/             the OMG toolchain, written in OMG
│   ├── omg.omg          the `omg` command; imports the modules below
│   ├── compiler.omg     the compiler: source to bytecode
│   ├── bytecode.omg     reads a .omgb file back in
│   ├── vm.omg           the bytecode interpreter (`omg --vm`, the REPL)
│   ├── profile.omg      adds up where a program spends its time (`omg --profile`)
│   ├── backends/        bytecode to something that runs without the VM
│   │   ├── backend.omg      what the back ends share (scope analysis)
│   │   ├── native-x64.omg   machine code, ELF and PE files (`omg --build`)
│   │   ├── arm64.omg        its instructions for 64-bit ARM
│   │   ├── dwarf.omg        debug information for those (`omg --build --debug`)
│   │   ├── needed.omg       leaves out the procs that nothing can reach
│   │   ├── kinds.omg        works out what each variable and list can hold
│   │   ├── sources.omg      guesses which lists hold bytes
│   │   ├── homes.omg        gives the variables of raw mode their registers
│   │   ├── inline.omg       puts small procs of raw mode in place of their calls
│   │   ├── rows.omg         finds rows of tests that can be one jump
│   │   ├── native-c.omg     optimizing, type-specializing C back end (`omg --build --target c`, `omg --emit-c`)
│   │   ├── raw-c.omg        raw mode as C, for other processors (`--raw --target c`)
│   │   └── native-js.omg    JS back end (`omg --emit-js`, the browser builds)
│   ├── runtime/         what a built program carries with it
│   │   ├── x64/             the runtime for machine code, written in OMG
│   │   │                    (core, float, builtins, and linux / windows)
│   │   ├── omg_rt.h         C runtime, pasted into generated C
│   │   ├── raw_rt.h         the same for raw mode: its intrinsics, no library
│   │   └── omg_rt.js        JS runtime, pasted into generated JavaScript
│   └── browser/         entry points of the two web bundles
│       ├── omg-web.omg      the playground: compiler + VM
│       └── omg-explorer.omg the compiler explorer: + the C and JS back ends
├── std/             20-module pure-OMG standard library (`str`, `list`, `dict`, `math`,
│                    `path`, `test`, `json`, `bytes`, `crypto`, `csv`, `regex`,
│                    `cli`, `heap`, `set`, `url`, `toml`, `ffi`, `files`, `process`)
├── bin/             the built toolchain, checked in: omg (Linux), omg.exe (Windows),
│                    and the runtime/stdlib copies they read (x64/, std/, omg_rt.h, raw_rt.h, omg_rt.js)
├── scripts/         build and check scripts
│   ├── build.sh         builds bin/omg and bin/omg.exe from src/
│   ├── build.ps1        the same build for Windows PowerShell (builds omg.exe)
│   ├── build-web.sh     builds the browser bundles from src/, into build/web/
│   └── update-site.sh   builds them, tests them, and copies them into the site
├── rust/            the Rust runtime OMG started from. Frozen: kept as the way to
│                    rebuild OMG from source alone, no longer built or needed
├── examples/        programs to read and run: one language feature each
│   └── games/           interactive terminal games (snake, pong, tetris, rogue)
├── tests/           shell-driven test suite (conformance, parity, regression, REPL, builtins)
├── tools/           programs written in OMG (a web server, a web browser, a video player, a database,
│   │                a command shell, commands, desktop applications)
│   ├── os/              OMG OS: the kernel, its drivers, the installer
│   ├── desktop/         its desktop: window server, bar and launcher, sound server
│   ├── ui/, draw/       buttons to dialogs, letters and shapes, for every program with a window
│   └── apps/            the applications
├── web/             two pages that forward old playground links to the site
├── docs/            the manual: quickstart, language tour, architecture, extending, Windows
└── vscode/          VS Code extension (highlighting, themes, what starts the server and the debugger)
```

Some interesting starting points:

- [`examples/prime_sieve.omg`](examples/prime_sieve.omg): finds primes up to 100.
- [`examples/maze_solver.omg`](examples/maze_solver.omg): breadth-first search over a grid.
- [`examples/higher_order.omg`](examples/higher_order.omg): closures + first-class functions.
- [`examples/oop_shapes.omg`](examples/oop_shapes.omg): first-class OOP
  (`class`, 3-level `extends`, `super`, `static`, `is` / `is not`,
  callable `__call__` objects) combined with Wave 6 pipes (`|>`), `??`,
  `**`, comprehensions, `match`/`case`, and `try`/`finally`.
- [`examples/stdlib_tour.omg`](examples/stdlib_tour.omg): real-world data
  pipeline combining `std/toml`, `std/cli`, `std/regex`, `std/set`,
  `std/heap`, `std/url`, `std/crypto`, and `std/json` with Wave 6 pipes
  and destructuring.
- [`examples/ffi_demo.omg`](examples/ffi_demo.omg): native C FFI showcase
  using `std/ffi` (`Library`, `Buffer`, ABI-aligned `Struct`) to call C
  stdlib (`msvcrt.dll`/`libc`), plus live Win32 `kernel32.dll` APIs
  (`GetTickCount64`, `GetSystemTime`, `GlobalMemoryStatusEx`) on Windows
  and `libc`/`libm` on POSIX.
- [`examples/win32_window.omg`](examples/win32_window.omg): pure-OMG
  native Win32 desktop GUI and graphics window using only `user32.dll`,
  `gdi32.dll`, and `kernel32.dll` (zero external DLLs) — registers a real
  OMG `WndProc` callback via `std/ffi`'s `ffi.Callback`, renders a live
  640×400 32-bit BGRA synthwave 3D torus with `CreateDIBSection`,
  `CreatePatternBrush`/`FillRect`, and ClearType `TextOutW`, handles
  interactive mouse and keyboard input, and supports `--screenshot <out.ppm>`
  headless capture mode.
- [`examples/donut.omg`](examples/donut.omg): Andy Sloane's spinning 3D
  ASCII donut, ported to OMG. Exercises the float kit and ANSI-escape
  animation — build it with `omg --build` for a smooth spin.
- [`examples/samurai.omg`](examples/samurai.omg): *Hanafubuki* — an
  intricate TrueColor animated ASCII ukiyo-e duel between two samurai
  in a moonlit courtyard framed by swaying sakura blossom trees, a
  five-story pagoda, a vermilion torii gate, stone lanterns, a
  shimmering reflection pond, and physics-driven petals and sparks.
- [`examples/games/`](examples/games/): interactive terminal games (Snake, Pong, Tetris,
  a small roguelike) driven by `time_ms` / `sleep_ms` /
  `stdin_set_raw` / `stdin_read_key`. See
  [`examples/games/README.md`](examples/games/README.md).
- [`tools/unix/wc.omg`](tools/unix/wc.omg), [`tools/unix/grep.omg`](tools/unix/grep.omg),
  [`tools/json.omg`](tools/json.omg): Unix-style utilities,
  written in OMG. See [`tools/README.md`](tools/README.md) for the
  full list.
- [`tools/lib/http.omg`](tools/lib/http.omg): an **HTTP server** written in
  OMG: one loop serving thousands of connections, with routing, static
  files, keep-alive, timeouts and a clean stop on Ctrl-C. About 45,000
  requests a second when built. See
  [`docs/09-http-server.md`](docs/09-http-server.md).
- [`tools/db/`](tools/db/): **omgdb**, a small SQL database written in OMG —
  a paged on-disk format, a recursive-descent SQL parser, and a SQLite-style
  REPL. See [`tools/db/README.md`](tools/db/README.md).
- [`tools/video/`](tools/video/): a **video player** written in OMG: an MP4
  reader, decoders for H.264, MPEG-2, VP8, VP9 and AV1, an AAC
  decoder for the sound, a window opened by speaking X11 (Linux) or
  calling user32 (Windows) directly, and sound sent to PulseAudio or
  PipeWire (Linux) or winmm (Windows) the same way, with no library in
  between. See [`docs/10-video.md`](docs/10-video.md).
- [`tools/browser/`](tools/browser/): a **web browser** written in OMG:
  HTTP and HTTPS (TLS 1.3 and 1.2, with the ciphers and the certificate
  checks), HTML, CSS with floats, tables, flexbox and grid, letters drawn
  from the system's TrueType fonts, PNG, JPEG and GIF pictures, links,
  history and forms, and a JavaScript engine of its own that runs the
  scripts of pages (jQuery, Vue and React among them). One executable
  of about 10 MB with no library behind it. See
  [`docs/11-browser.md`](docs/11-browser.md).
- [`tools/os/`](tools/os/): **OMG OS**, an operating system written in
  OMG. It starts from BIOS and UEFI, has processes, users, a file system,
  a network and drivers for the disks, USB and sound of today's PCs, and
  runs what `omg --build` makes for Linux, unchanged. One command builds
  a disk with all of it, which starts in QEMU. See
  [`tools/os/README.md`](tools/os/README.md#all-of-the-system).
- [`tools/desktop/`](tools/desktop/): the **desktop** of OMG OS: a window
  server, a shell with a bar, a launcher and messages, a sound server. It
  also runs in a window on Linux. The [applications](tools/apps/README.md)
  are an editor, one for projects in OMG with a debugger and git, a word
  processor, a spreadsheet, a terminal, a file manager, a system monitor,
  a picture viewer, a calculator, one that shows what takes room on a disk,
  and the settings. See
  [`tools/desktop/README.md`](tools/desktop/README.md).
- [`tools/doom/`](tools/doom/): **OMG-DOOM: Neon Citadel** — a pure-OMG
  3D textured raycaster FPS engine with OOP enemies, multi-floor levels,
  and a 22.05 kHz cyber-metal synth running at 1,300+ FPS headless on
  native x86-64. See [`tools/doom/README.md`](tools/doom/README.md).
- [`tools/pulse/`](tools/pulse/): **Pulse** — a full-stack pure-OMG web
  framework with typed routing, onion middleware, Jinja-style SSR
  templates, disk-backed ORM, HS256 JWT auth, and auto-generated OpenAPI
  3.0.3 `/docs`. See [`tools/pulse/README.md`](tools/pulse/README.md).
- [`tools/omgcraft/`](tools/omgcraft/): **OMG-Craft: *Sakura Highlands*** —
  a hardware-accelerated 3D OpenGL voxel world engine and interactive
  first-person sandbox game written 100% in pure OMG, calling Windows'
  built-in `opengl32.dll`, `user32.dll`, and `gdi32.dll` directly via
  `std/ffi` and `ffi.Callback` (zero external DLLs) — with a 64×40×64
  chunked world, 3-tier lantern-lit pagoda, vermilion Torii gate,
  floating sky island, 4-corner Ambient Occlusion `glDrawArrays` mesher,
  4 times of day, block mining/placing, and a 22.05 kHz Japanese
  Hirajoshi pentatonic koto synth. See
  [`tools/omgcraft/README.md`](tools/omgcraft/README.md).
- [`tools/omggpt/`](tools/omggpt/): **OMG-GPT** — a 100% pure-OMG
  multi-layer multi-head causal GPT Transformer training & inference
  engine (1.50 GFLOP/s native x86-64 tensor kernels, finite-difference-verified
  analytic backprop, BPE tokenizer, AdamW, binary `.omggpt` checkpoints)
  paired with a live `960×600` Native Win32 Neural Studio plotting
  real-time loss curves, 4-head Inferno causal self-attention heatmaps,
  top-8 next-token probabilities, and live autoregressive text/OMG-code
  generation — with zero Python, PyTorch, NumPy, or external DLLs. See
  [`tools/omggpt/README.md`](tools/omggpt/README.md).

---

## A small piece of trivia

OMG is written in OMG, all the way down.

It started the usual way: a runtime in another language (Rust, still
in [`rust/`](rust/), now frozen), and on top of it a compiler written
in OMG, [`src/compiler.omg`](src/compiler.omg), that could compile
itself. Then a VM in OMG, then a back end that wrote C, so that the
whole thing could become an ordinary program with a C compiler's help.

The last step removed the help. `omg` now writes machine code itself
([`src/backends/native-x64.omg`](src/backends/native-x64.omg)): its
own instruction encoder, its own linker, its own ELF and PE writers.
The runtime every program needs (memory, strings, floats, dictionaries,
files, sockets) is OMG as well, down to the system calls. So when
`omg` builds itself, nothing but OMG is running, and nothing but OMG
is in the result:

```sh
bin/omg  --build src/omg.omg bin/omg2    # omg builds its own source (about 1.5 s)
bin/omg2 --build src/omg.omg bin/omg3    # and what it built does it again
cmp bin/omg2 bin/omg3                    # the same file, byte for byte
```

That fixed point is checked on every push, on Linux and on Windows, on
machines with no compiler installed. It works across systems too: the
Windows `omg.exe` that is checked in was written by the Linux `omg`, and
Windows, macOS and ARM write the same two files. `scripts/check-bin.sh`
compares what is in `bin/` with its source on your computer.

---

## More reading

- [`docs/toolchain.md`](docs/toolchain.md): **what each part is for**,
  on one page. The `omg` command, the compiler, the VM, the three back
  ends, and where the Rust runtime went.
- [`docs/`](docs/): the manual. Quickstart, architecture, language
  tour, the pipeline from source to executable, the runtimes, how to
  add a feature in every place it has to go, debugging, Windows, the
  HTTP server.
- [`docs/compilation-pipeline.md`](docs/compilation-pipeline.md): how
  `omg foo.omg` actually runs your script, step by step.
- [`rust/README.md`](rust/README.md): the frozen Rust runtime, and how
  to bootstrap OMG from it.
- [`tools/README.md`](tools/README.md): the OMG-in-OMG tools.
- [The playground](https://versyx.digital/omglang/playground/), in your browser. It
  is part of the site, which is kept in another repository;
  [`docs/toolchain.md`](docs/toolchain.md#the-browser-builds) says how the two meet.
- [`vscode/README.md`](vscode/README.md): VS Code extension.

---

## License

[MIT](LICENSE), for all that was written for OMG. What comes from others is not under that
licence, but under its own, which lies beside it: the fonts, words of some languages, test
data, [the files of MediaTek and Intel for Wi-Fi chips](tools/wifi/firmware/README.md)
([MediaTek's licence](tools/wifi/firmware/mt7601u-LICENSE.txt),
[Intel's](tools/wifi/firmware/iwlwifi-LICENSE.txt)), [Intel's file for Bluetooth](tools/bluetooth/firmware/README.md)
([its licence](tools/bluetooth/firmware/ibt-LICENSE.txt)), and
[the networks that read scans](tools/ocr/models/README.md), which come from Tesseract
([Apache License 2.0](tools/ocr/models/LICENSE.txt)).

The AV1 decoder was written for OMG, but the MIT licence says nothing about the patents of
those who made AV1. They let everybody use them under
[a licence of theirs](tools/video/AV1-PATENTS.txt), whose text has to go with every program
that has this decoder in it. [The video guide](docs/10-video.md#patents) says what is known
about the other formats.

Educational project, not intended for production use.

<!-- {% endraw %} -->
