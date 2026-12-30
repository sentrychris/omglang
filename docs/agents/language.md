# The OMG language, exactly

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

A reference for agents who must write correct OMG on the first try.
Everything here was checked by running it with `bin/omg --vm` and
with a built executable. Where the back ends differ, it says so; the
full list is in [known-issues.md](known-issues.md). The grammar lives
in `src/compiler.omg` (`tokenize`, `parse_*`), and that file wins over
this page.

For a gentler tour with more prose, see
[`docs/03-language-tour.md`](../03-language-tour.md).

## Source files

- Extension `.omg`. A first line `;;;omg` is conventional and optional.
- Comments: `# to end of line` and `/* block */` (block comments do
  not nest).
- **Newlines and semicolons are not statement separators.** Statements
  simply follow each other; `alloc x := 1 emit x` on one line is two
  statements. A `;` is a syntax error.
- **An expression ends with its line**, except in two places. Behind an
  operator with two sides it goes on in the next line (`a +⏎ b`,
  `x and⏎ y`, `v ??⏎ w`), and between parentheses that hold an expression
  line ends mean nothing, so there the operator may also come first:
  `(a⏎ + b⏎ .name)`. The parentheses of a call and `[ ]` are not such a
  place: their items may stand on lines of their own, but an operator at
  the start of a line is an error there.
- Indentation does not matter. Braces delimit blocks.
- Keywords (cannot be names): `alloc emit if elif else loop for in
  break continue proc return match case try except finally class
  extends super self static is facts import as not and or true false
  none`. `defer` is a word only in front of a statement, and a name
  everywhere else.

## Values

| Kind | Literals and notes | `type_of` |
| ---- | ------------------ | --------- |
| none | `none`. Also the value of a proc that ends without `return`. Shown as `none`; no key of a dict | 0 |
| Bool | `true`, `false` | 1 |
| Int | `42`, `-7`, `0xff`, `0o755`, `0b1010`, `1_000_000`. Signed 64-bit. Decimal, hex (`0x`/`0X`), octal (`0o`/`0O`) and binary (`0b`/`0B`); internal `_` digit separators allowed. A literal of 2^63 or more is a SyntaxError | 2 |
| Float | `1.5`, `1e3`, `2.5e-10`, `3.141_592`. IEEE double. Needs a digit after `.`; internal `_` digit separators allowed | 3 |
| String | `"double quotes only"`, `f"hi {name}"`, may span lines. UTF-8, indexed by code point on all back ends (a source file that is not UTF-8 is a SyntaxError; `bytes_to_string` checks nothing); embedded NUL (`\0` / `chr(0)`) is preserved everywhere. Immutable | 4 |
| List | `[1, "a", [2]]`, spread `[*a, *b]`, trailing comma allowed. Shared by reference | 5 |
| Byte list | No literal: `bytes_repeat(0, n)`, `to_bytes(x)`. A list that holds only Ints 0..255, one byte each | 5 |
| Dict | `{name: 1, "two words": 2}`, spread `{**d1, **d2}`. Keys are identifiers, words of the language (`{if: 1}`), string literals or, in brackets, any expression, as in `{[name]: 1}`; always strings at run time. (In a comprehension the key is an expression anyway: `{k: v for ...}`, and `[k]` a list.) Insertion ordered. Shared by reference. Classes and class instances are dicts (a dict carrying `"__call__"` is callable) | 6 |
| Frozen dict | `freeze(d)`: read only, shallowly | 6 |
| Proc | A top-level, nested, or anonymous `proc(...) { ... }`, or a closure | 7 |

String escapes: `\n \t \r \\ \" \' \0`, `\xNN` (two hex digits, code
point `0..255` encoded as UTF-8), `\uNNNN` (four hex digits) and
`\u{H...}` (1–6 hex digits, Unicode scalar value `0..0x10FFFF`,
excluding UTF-16 surrogates `0xD800..0xDFFF`). Invalid `\x` or `\u`
escapes are a SyntaxError. Any other backslash stays as written (`"\d"`
is two characters).

Interpolated strings: `f"hello {name}, {1 + 2}"` evaluates expressions
inside `{...}` and concatenates their string forms (matching
`"" + expr`). Double braces `{{` and `}}` give literal `{` and `}`;
an empty `{}` or lone `}` is a SyntaxError. Standard escapes and nested
`f"..."` strings work inside them.

`{value:format}` lays the value out. A format is these parts in this
order, each only if it is wanted:

| Part | Meaning |
| ---- | ------- |
| `<`, `>`, `^`, or a character and one of them (`*^`) | left, right or in the middle, filled with spaces or that character. Numbers are at the right by default, everything else at the left |
| `+` | a sign in front of numbers that have none |
| `0` | fill with zeros behind the sign |
| `12` | the width, in characters. Longer text stays whole |
| `,` | a comma after every three digits |
| `.2` | digits behind the point, for an Int too; for a String the most characters it may have |
| `x` `X` `b` `o` | an Int in base 16, 2 or 8 (`-ff` for -255). `f` changes nothing, but alone it means `.6` |

`0` goes with neither a side nor a comma, and `x`, `X`, `b` and `o` with
neither a comma nor digits (a SyntaxError). `f"{7:02}"` is `07`, `f"{2.5:8.2}"` is `    2.50`, `f"{n:,}"` is
`1,234,567`, `f"{255:08b}"` is `11111111`, `f"{name:<{width}}"` takes the
width from an expression, and so may the digits. The digits are those of
the exact value, rounded to the nearest and from the middle to the even one
(`f"{2.5:.0}"` is `2`), and a number that is rounded to nothing has no
minus. Unlike in Python, `.2` alone means two digits behind the point, and
there is no `e`, `%` or `_`. The fill character cannot be a bracket, a
quote or `#`. An unknown format is a SyntaxError; a value that does not fit
(`f"{"a":x}"`) a TypeError, and a negative width a ValueError.

How values print with `emit`, and what text `+` and f-strings make of them:
strings as they are and none as `none`, but inside a list, dict or object as
they are written in a program (`[1, "a", none, {k: "v", "two words": 2}]`, with
`\"`, `\\`, `\n`, `\t`, `\r` and `\xNN` in the quotes). `"" + [x]` is the way to a
quoted text, `list_join(xs, ", ")` to one without quotes. An object is its class and
fields (`P {x: 1}`) or what its `__str__` gives, a class as `<class P>`, a proc
as `<proc>`; floats with the fewest
digits that read back as the same number, in plain decimal from `0.0001`
up to `1e+17` (`2.0`, `0.1`, `0.30000000000000004`), outside of that with
an exponent (`1e-05`, `1e+20`), and `nan`, `inf`, `-inf`.

## Statements

<!-- omg: part -->
```omg
alloc x := 1            # declare a name (and give it a value)
alloc [a, b] := [1, 2]  # destructuring declaration (nested patterns and `_` wildcard ok)
x := x + 1              # assign to a name that exists
[a, b] := [b, a]        # simultaneous destructuring assignment
x += 1                  # compound assignment (+= -= *= /= //= %= &= |= ^= <<= >>=)
alloc xs := [0, 0]
xs[0] := 5              # store into a list, byte list or dict
xs[0] += 1              # compound assignment on index or attr (target evaluated once)
alloc d := {}
d.key := 5              # same as d["key"] := 5
emit x                  # print the value and a newline

proc add(a, b,) {       # trailing comma allowed
    if a == 0 {
        return          # bare `return` returns `none`
    }
    return a + b
}
add(1, 2,)              # trailing comma allowed; expression statement must be
                        # a call chain (f(x), m.h(x), xs[0](x)) or a pipe (x |> f(y))

proc near(a, b := 10, c := a + b) {   # default values, for the last parameters
    return [a, b, c]    # worked out by each call that leaves them out
}
near(1)                 # [1, 10, 11]; near(1, 2) gives [1, 2, 3]
near(1, c: 5)           # [1, 10, 5]: arguments with names come last, in any order
proc third(_, _, a) { return a }      # `_` for what is not used; other names only once

if x < 2 {
    emit "small"
} elif x == 2 {         # `else if` also works; newlines allowed before elif/else
    emit "two"
} else {
    emit "big"
}

match x {               # structural `==` dispatch; subject evaluated once
    case 0 { emit "zero" }
    case 1, 2, 3 { emit "small" }
    else { emit "other" }
}

alloc i := 0
loop i < 3 {            # the only conditional loop (no while)
    i += 1
}
loop true {             # endless loop
    break
}
for k in 0..5 {         # zero-allocation counted range loop (`..` excl, `..=` incl)
    emit k
}
for item in xs {        # list, byte list, string (characters), or dict (keys)
    if item == 0 {
        continue
    }
    emit item
}
for idx, item in xs {   # (index, item) on list, byte list, range, or string
    emit f"{idx}: {item}"
}
for k, v in d {         # (key, value) on dict, in insertion order
    emit f"{k}={v}"
}
for [a, b] in pairs {   # destructuring in `for` (nested patterns & `_` ok)
    emit a + b
}
for i, [a, b] in pairs { # 2-var destructuring (index + pattern, or dict k + pattern)
    emit f"{i}: {a}-{b}"
}

try {
    emit d.missing
} except err {          # err is a string "Kind: message"; newline before except ok
    emit err
} finally {             # always runs on normal exit, except, re-raise, return, break, continue
    emit "cleanup"      # no return, break or continue leads out of here: SyntaxError
}
try { emit d.missing } except { }   # the name may be left out
try { emit load(path) } except _: KeyError | IndexError {   # for these kinds only
    raise("ConfigError", "incomplete: " + path)             # an error with a kind of its own
} except err {                                              # what is left; comes last
    raise()                                                 # the same error again
}
try { emit work() } finally { cleanup() }   # `except` is optional when `finally` is present

proc first_line(path) {
    alloc f := file_open(path, "r")
    defer file_close(f)          # when the block ends: here after the `return`, or by an error
    alloc all := file_read(f)
    return all[:str_find(all, "\n")]
}

facts x > 0             # assertion: AssertionError when false
# import "lib/util.omg" as util     # path relative to this file
# import "std/json" as json         # standard library module (`.omg` optional)
```

Rules:

- At the top level of a file each name is declared once, by `alloc`,
  `proc`, `class` or `import`. Anything else is a SyntaxError. Only `alloc`
  may stand again in a block that is neither around the first one nor in it,
  as in the two branches of an `if` or in the next loop: it is the same
  variable. For a proc put the `if` into it, or give the two different
  names. Inside a proc, `alloc` again just rebinds, and each branch can
  have a proc of its own.
- A proc of the top level can be called above the place where it stands, and
  its name can be used as a value there: `alloc table := {add: do_add}` may
  come before `proc do_add`. (Classes and variables are there only below
  their declaration.) `f := other` gives the name another value, like that
  of any variable: every call of `f` in the file means what the name holds
  then, so `f := memo(f)` works for a proc that calls itself.
- A name that nothing declares, read, called or given a value with `:=` or
  `+=`, is an UndefinedIdentError before the program begins, also in a line
  that never runs and in a type. For `a[i] += v` and `a.k += v`, the base object and index are evaluated once.
- Destructuring (`alloc [a, [b, _]] := expr`, `[a, b] := expr`,
  `for [a, b] in pairs`, `for i, [a, b] in pairs`, and inside list/dict
  comprehensions) evaluates the right-hand side once, requires a list or
  byte list (`TypeError` otherwise) of the exact pattern length
  (`ValueError` otherwise), and supports `_` to discard elements without
  binding.
- `try` may have `except` blocks, `finally`, or both (`try`/`except`/
  `finally`). `except err: Kind | Kind` takes errors of these kinds only
  (there is no `except Kind`: a kind comes behind a name and a colon, and
  `_` is a name). The first that fits runs. One without kinds takes all but
  `CancelledError`, so it has to be the last. An error that none of them takes goes on, and is not
  changed by that. A `finally` block always executes whether the `try` or
  `except` exits normally, raises an uncaught error (which is re-raised
  preserving its exact error kind), or transfers control via `return`,
  `break`, or `continue`. An error raised inside `finally` takes the
  place of a pending return value or error; `return`, `break` and `continue` that
  lead out of it are a SyntaxError.
- `defer STATEMENT` or `defer { ... }` is carried out when the block that it
  stands in ends: at its end, by `return`, `break` or `continue`, or by an
  error, and only if the program got as far as the `defer`. It is `try { the
  rest of the block } finally { STATEMENT }`. So the last one comes first, the
  statement is worked out at the end with what its variables hold then, a
  value to return is worked out before, and `exit()` carries out none. In a
  loop it is done at the end of each turn, and at the top level of a file when
  the file ends. Unlike in Go it belongs to the block, not to the proc: a
  `defer` with nothing behind it in its block is a SyntaxError (`if f != none
  { defer file_close(f) }`; write `defer { if f != none { file_close(f) } }`).
  `return`, `break` and `continue` cannot lead out of it, and `alloc`,
  `proc`, `class`, `import` and `defer` cannot stand directly behind it.
- `return` outside a proc is a SyntaxError. Bare `return` (followed by a
  newline, `}`, or EOF) returns `none`.
- `match` evaluates its subject once, tests comma-separated `case`
  expressions left-to-right with `==` (short-circuiting on the first
  match), and runs the optional `else` block if none matched. `break`,
  `continue` and `return` work inside `match` arms.
- A call with the wrong number of arguments is a SyntaxError before the
  program begins where the call names what it calls: a proc or class of the
  file, a builtin, `super.init`, or `module.name` of a file that is imported
  at the top level (decision 107). Through a value (a closure, a parameter, an item of a list)
  and for `call_builtin` it is a TypeError at run time.
- `f(1, width: 3)` names a parameter (decision 86). The values are worked out as they stand,
  then the default values of what is missing. It works for procs, methods, classes (names of
  `init`), `super.m(...)`, `x |> f(b: 1)` and procs in variables. A wrong, double or missing name
  is the same error as a wrong number of arguments. Builtins take no names, and a
  parameter that begins with `_` has none for callers.
- `module.name` where the module has no such name is an
  UndefinedIdentError before the program begins, too, when the file imports
  the module at its top level; for an `import` inside of a proc, when the
  line is reached. `str.newer ?? older` asks whether it has.

## Expressions and precedence

Lowest to highest. Binary operators are left associative, except the
ternary conditional `?:` and exponentiation `**`, which are right
associative.

| Level | Operators |
| ----- | --------- |
| 1 | `cond ? a : b` (ternary conditional, right-associative) |
| 2 | `??` (nullish coalescing) |
| 3 | `\|>` (pipe) |
| 4 | `or` |
| 5 | `and` |
| 6 | `not` (prefix, logical) |
| 7 | `== != < <= > >=`, `in`, `not in`, `is`, `is not` |
| 8 | `..` (exclusive range) and `..=` (inclusive range; non-chaining) |
| 9 | `\|` |
| 10 | `^` |
| 11 | `&` |
| 12 | `<< >>` |
| 13 | `+ -` |
| 14 | `* / // %` |
| 15 | unary `- + ~` (note: `-2 ** 2` is `-(2 ** 2)` while `2 ** -1` is `2 ** (-1)`) |
| 16 | `**` (exponentiation, right-associative: `2 ** 3 ** 2` is `512`) |
| 17 | postfix: call `f(x)`, index `x[i]`, slice `x[a:b]` / `x[a:b:s]`, attribute `x.name` |

So `not a == b` is `not (a == b)`, `not x in xs` is `not (x in xs)`,
`1 << 2 + 1` is `8`, `0..1 << 3` is `0..(1 << 3)`,
`5 & 3 | 8 ^ 1` is `(5 & 3) | (8 ^ 1)`, and `2 + 3 |> dbl` is
`dbl(2 + 3)`. Parentheses work as usual.

Comparisons do not chain: `1 < 2 < 3` is `(1 < 2) < 3`, which orders a
Bool against an Int and raises TypeError.

### Ternary, nullish coalescing, pipes, ranges, membership, spread and comprehensions

- **Ternary (`cond ? a : b`)**: tests truthiness of `cond` and evaluates
  only the taken branch. Right-associative (`a ? b : c ? d : e` parses
  as `a ? b : (c ? d : e)`), and newlines are allowed after `?` and `:`.
- **Nullish coalescing (`a ?? b`)**: evaluates `a` once; if `a == none`,
  evaluates and returns `b`, otherwise returns `a` without evaluating `b`.
  Only `none` triggers the fallback (`false`, `0`, `0.0`, `""`, `[]`,
  and `{}` are all kept). **What is not there counts as `none`** when the
  last step of `a` is `[key]` or `.name`: a key or field that a dict or an
  object does not have, an index outside a list, a byte list or a text
  (`d["port"] ?? 8080`, `opts.color ?? "red"`, `args[1] ?? "."`,
  `counts[w] := (counts[w] ?? 0) + 1`). Everything else is an error as
  before: a missing step further left (`d.x.y ?? 0` without `d.x`), an error
  while the key is worked out, `none["x"] ?? 0`, `xs["a"] ?? 0`. In
  `a ?? b ?? c`, however it is bracketed, all but the last may be missing.
- **Pipe (`x |> f`, `x |> f(a, b)`)**: feeds `x` as the first argument
  to the right-hand callable. `x |> f` calls `f(x)`, and `x |> f(a, b)`
  calls `f(x, a, b)`. Works with top-level procs, builtins (`"hi" |>
  length`), static module calls (`x |> json.pretty(2)`), closures,
  anonymous procs, class constructors, and callable objects (`__call__`).
  May also be used as a standalone expression statement.
- **Exponentiation (`a ** b`)**: same semantics as `pow(a, b)` — returns
  an Int when both operands are Ints and `b >= 0` (raising `ValueError`
  on 64-bit signed overflow), else a Float (`2 ** -1` is `0.5`,
  `9.0 ** 0.5` is `3.0`). `0 ** -1` is a ZeroDivisionError, `(-8) ** 0.5`
  a ValueError. Right-associative (`2 ** 3 ** 2` is `512`).
- **Ranges (`a..b` / `a..=b`)**: `a..b` is half-open `[a, b)` and
  `a..=b` is closed `[a, b]`. Both bounds must be Ints (`TypeError`
  otherwise); empty ranges yield `[]`; ranges cannot be chained
  (`1..2..3` is a SyntaxError); inclusive bounds up to `INT64_MAX` do
  not overflow. As a value expression, a range builds a list; directly
  inside `for i in a..b`, `for idx, v in a..=b`, or a comprehension,
  it iterates with zero list allocation.
- **Membership (`x in c` / `x not in c`)**: always yields a Bool.
  - Dict / frozen dict: key membership (non-string keys coerce to text,
    like `d[k]`).
  - String: substring test (NUL-safe; non-string needle raises TypeError).
  - List / byte list: structural `==` linear scan.
  - Range (`x in a..b` / `x in a..=b`): O(1) bounds check with no list
    allocation (matches exact Int/Float equality; non-numbers return `false`).
  - Any other right-hand side raises TypeError.
- **List and dict spread (`[*a, *b]`, `{**d1, **d2}`)**:
  - Inside a list literal, `*expr` unpacks a list, byte list, or range
    in place (`[*a, 3, *b]`, `[0, *1..4]`). Non-list/byte-list values
    (such as strings, ints, or dicts) raise `TypeError`.
  - Inside a dict literal, `**expr` copies all key-value pairs of a dict
    (or frozen dict) into the new mutable dict in insertion order; later
    entries overwrite earlier keys (`{**defaults, port: 8080}`). Non-dict
    values raise `TypeError`.
- **List and dict comprehensions**:
  - List: `[expr for x in iter]`, `[expr for x in iter if cond]`,
    2-variable forms (`for i, v in xs`, `for k, v in d`), and
    destructuring targets (`[a + b for [a, b] in pairs if a > 0]`).
  - Dict: `{k_expr: v_expr for x in iter}`, with optional `if cond`,
    2-variable iteration (`{k: v * 10 for k, v in d}`), and destructuring
    targets (`{k: v for [k, v] in pairs}`).
  - Works on lists, byte lists, strings, dicts, and zero-allocation
    `a..b` / `a..=b` ranges. Loop variable(s) are scoped to the
    comprehension (they do not leak or overwrite outer variables). In a
    proc, closures created inside capture each iteration's own value; at the
    top level they share one variable and see the last, as in a loop there.

### Arithmetic

- `+`: if either side is a string, both are turned into text and
  joined (`"a" + 1` is `a1`, `"x" + [1]` is `x[1]`). Two lists (or byte
  lists) are joined into a new one. Otherwise numeric.
- `- * / // % **`, the bit operators, `+x` and `-x` want numbers, and a Bool
  counts as 1 or 0. A string is none, whatever is in it:
  `"5" - 2` is a TypeError (`int("5") - 2` is `3`), `true + 1` is `2`.
  `none` and lists raise TypeError in arithmetic everywhere (`none + 1`,
  `[1] + 1`), and `floor`/`ceil`/`round` reject non-numbers such as
  Bool or String with TypeError. There is no string or list repetition;
  use `list_repeat`.
- `/` always gives a Float (`10 / 5` is `2.0`). `//` and `%` floor
  (`-7 // 2` is `-4`, `-7 % 3` is `2`, the sign follows the divisor).
  On Floats they give Floats (`7.5 // 2` is `3.0`).
- `%` and `//` on Floats are exact: `x % y` is what is left of `x`, with
  the sign of `y`, rounded once if at all, and `x // y` how often `y`
  goes into it as a whole Float. `7.3 % 0.1` is `0.09999999999999942`
  and `7.3 // 0.1` is `72.0`, although `7.3 / 0.1` rounds to `73.0`.
- Division or modulo by zero, Int or Float, raises ZeroDivisionError.
- Signed 64-bit Int overflow on `+`, `-`, `*`, unary `-`, `abs`, `//`
  (`INT64_MIN // -1`) and `pow` raises ValueError on all four back
  ends; `INT64_MIN % -1` is `0` everywhere. `<<` wraps silently
  (`1 << 63` is the most negative Int). `>>` is arithmetic. `~` is
  bitwise NOT.
- Int mixed with Float gives Float.

### Logic and comparison

- `and`, `or` short-circuit and always give a Bool (`0 or ""` is
  `false`, not `""`). `not x` is a Bool.
- Falsy: `false`, `0`, `0.0`, `""`, `[]`, `{}`, `none`. All else is
  truthy.
- `==` and `!=` compare structure: `[1, 2] == [1, 2]`,
  `{a: 1} == {a: 1}`, `1 == 1.0` are true. Int vs Float comparisons are
  exact even above `2^53` (`9007199254740993 == 9007199254740992.0` is
  `false`). `1 == true`, `3 == "3"` and `[] == false` are false. A byte
  list equals a plain list with the same numbers.
- `< <= > >=` work on two numbers (Int/Float only; Bool raises
  TypeError everywhere) or two strings (UTF-8 byte / code-point order).
  With `NaN`, `< <= > >= ==` are all `false` and `nan != nan` is `true`.
  Anything else is TypeError.

### Indexing and slicing

- Lists, byte lists and strings: `x[i]`, negative counts from the end.
  Out of range raises IndexError.
- Slices `x[a:b]`, `x[a:]`, `x[:b]`, `x[:]`, and 3-argument stepped
  slices `x[a:b:step]` (`xs[::2]`, `xs[::-1]`, `"hello"[::-1]`,
  `bytes[::-2]`). Omitting `step` defaults to `1`; negative steps walk
  backwards (with omitted start/end defaulting to the end and before
  index 0 respectively). A step of `0` raises `ValueError`; non-int
  bounds or step raise `TypeError`. Slices clamp to the length, preserve
  kind (string, list, or byte list), and always copy. `x[0:0]` is an
  empty value of the same kind.
- Strings cannot be assigned into (`s[0] := "z"` is a TypeError).
- Dicts: `d["k"]` and `d.k` are the same. A missing key raises
  KeyError; test with `has_key(d, "k")`, or give another value for it with
  `d["k"] ?? 0`. A non-string index is turned
  into text: `d[1]` is `d["1"]`. Remove a key in place with
  `dict_delete(d, "k")`.

## Procs, scope and closures

- Two levels of scope only: globals (the file's top level) and one
  flat scope per call. There is no block scope: an `alloc` inside an
  `if` or `loop` is visible in the rest of the proc.
- A proc reads and assigns globals with plain names and `:=`.
- A name that a proc `alloc`s is its own variable in the whole proc, also
  above the `alloc` and when the `alloc` is in a branch that did not run.
  Reading it before it has a value raises UndefinedIdentError; it never
  means the global of that name. In a nested proc, the lines above the
  `alloc` still mean the enclosing proc's variable, so
  `alloc i := i` makes a copy of it.
- Procs can be passed around as values (`alloc f := add`,
  `[add, sub]`, `{run: run}`). A string that names a proc is not one:
  `alloc g := "add"  g(1, 2)` is a TypeError.
- The name of a builtin, and `panic` and `raise`, is a value too where it
  means nothing else: `list.map(words, length)`. It is a proc that takes
  what the builtin takes, and the same one everywhere (`length == length`
  is `true`). As a statement of its own (`raise`, `exit`) it is an
  UndefinedIdentError before the program begins, because it would do nothing.
- Anonymous inline procs work in any expression position:
  `alloc double := proc(x) { return x * 2 }`, or passed directly as a
  callback. They capture enclosing locals by reference under the same
  declared-above rule as named nested procs.
- A nested proc captures the enclosing proc's locals **by reference**
  (they share the variable). It may only use enclosing locals declared
  **above** it: using one declared further down is a SyntaxError
  ("used in a nested proc before the enclosing proc declares it").
  Declare state first, then the nested procs.
- Sibling nested procs cannot call each other before both exist; mutual
  recursion between nested procs is not expressible. Lift one to the
  top level. A nested proc can call itself.
- Inside a proc, `alloc` in a loop body makes a fresh variable each
  turn, so closures made in different turns see different values. At
  the top level the name is a single global, so they all see the last
  value.
- `return f(x)` to a top-level proc — or to an exported proc of a
  static import alias (`return m.f(x)`) — outside a `try` is a real
  tail call in the VM, machine code and C (unbounded depth); not in
  JavaScript, and not when the file gives `f` another value somewhere.

### Generators

A proc with a `yield` in it is a generator proc. A call runs nothing of its
body (but tests the types of its arguments and works out default values): it gives an object of the class
`Generator`, and `for` runs the body from one `yield` to the next.

```omg
proc evens(to) {
    for i in 0..to { if i % 2 == 0 { yield i } }
}
for x in evens(7) { emit x }            # 0, 2, 4, 6
emit [x * x for x in evens(7)]          # [0, 4, 16, 36]
alloc g := evens(4)
emit [g.next(), g.next(), g.next(), g.next("over")]     # [0, 2, none, "over"]
```

- `yield VALUE` is a statement and gives nothing back. It belongs to the nearest proc
  around it. At the top level and in `init` it is a SyntaxError, and so is `return VALUE` in the
  same proc; a plain `return` ends the generator.
- `for x in g` and `for i, x in g` (`i` counts from 0). When the loop ends in any way
  (`break`, `return`, an error), the generator ends too: `CancelledError` is raised at
  its `yield`, so `finally` and `defer` in it are carried out. An `except` without kinds
  lets it pass. A `yield` on this way out is a RuntimeError.
- An error in the generator comes out at the `for`, or at `next()`.
- `[... for x in g]`, `{... for x in g}` and `[*g]` make a list of all values
  first. `x in g` stops at the first that is equal. `__iter__` of a class may be a generator proc.
- Each of these has the generator for good: another loop over it is a
  ValueError. After some `next()` a loop takes what is left.
- `g.next()` gives `none` when there is none left, `g.next(v)` gives `v`; `g.close()` ends
  it. One that is not gone through to its end by a loop and not closed is given back
  without its `finally`.
- As a type: `Generator`, which `is` knows too, or `Generator<Int>` for one that yields Ints. That is a promise like the items of a
  `[Int]`: only `omg --check` compares it with what stands behind `yield`. `length(g)`, `g[0]` and destructuring do not work on it.
- `yield` is a word only at the beginning of a statement with a value behind
  it in the same line. In a file that declares something called `yield`, `yield (x)`,
  `yield [x]`, `yield -x` and `yield +x` go on with that name.
- A value costs about 100 ns in machine code, and a generator that stands still 5 to
  6 KB. Hand out blocks rather than bytes, and use a list where there is one anyway.

The closure-object pattern is still widely used across the repository
for lightweight encapsulation (state in locals, methods as nested procs,
a frozen dict of them returned):

```omg
proc make_stack() {
    alloc items := []
    proc push(v) { append(items, v) }
    proc pop() { return list_pop(items) }
    proc size() { return length(items) }
    return freeze({push: push, pop: pop, size: size})
}

alloc s := make_stack()
s.push(1)
s.push(2)
emit s.pop()      # 2
emit s.size()     # 1
```

## Types that are written

A type may be written behind a parameter, a parameter list (for the
result) and a variable. None is needed anywhere, and a program without
types means what it always meant.

```omg
proc find(xs: [Int], wanted: Int): Int? {
    for i, x in xs {
        if x == wanted { return i }
    }
    return none
}
alloc total: Int := 0
alloc double := proc(x: Int): Int { return x * 2 }
class Dog { proc speak(times: Int): String { return "woof" + times } }

type Json := None | Bool | Int | Float | String | [Json] | {Json}
type Test := proc(Int): Bool
proc count(xs: [Int], fits: Test): Int { return length([x for x in xs if fits(x)]) }
alloc [width: Int, [name: String]] := [80, ["main"]]
for key: String, value: Int in {a: 1} { emit key + value }
```

| Type | Values |
| ---- | ------ |
| `None` `Bool` `Int` `Float` `String` `List` `Dict` `Proc` | of that kind; a byte list is a `List` |
| `Bytes` | a byte list, and no other list |
| `Dog`, `zoo.Dog` | an object of the class, or of one that extends it |
| `[Int]`, `{Int}` | a list of Ints; a dict whose values are Ints |
| `Int?` | an Int or `none` |
| `Int \| Float` | one or the other |
| `proc(Int, String): Bool` | what can be called: a proc, a class, an object with `__call__`. What it takes and gives is for `--check`. Parameters may have names, `proc(line: Int)`; without `: Bool` nothing is said of the result |
| `(proc(): Int)?` | brackets put a type together. `proc(): Int?` gives an `Int?`; `proc(): Int \| Bool` is a SyntaxError that asks for them |
| `Json`, `m.Json` | what stands behind `type Json :=` here, or in the file that is imported as `m` |
| `Shape`, `m.Shape` | what has all that the [interface](#interfaces) asks for |
| `T` | in what is declared with `<T>` behind its name: a [type parameter](#type-parameters) |
| `Stack<Int>`, `m.Pair<Int, String>` | a class, interface or `type` that has type parameters, with these for them. `Stack` alone has `Any` for each |
| `Any` | everything, the same as no type |

- **What is written holds.** A value of another kind raises a TypeError
  when it is given to the parameter, stored into the variable or
  returned, and so does falling off the end of a proc whose result cannot
  be `none`. A parameter or variable keeps its type for as long as it is
  there, in nested procs too. A class in a type is looked up for each
  value, so a wrong name there is an error whatever the value is.
- `type NAME := TYPE` stands at the top level of a file, before or after it is
  used, and can be in its own type inside `[ ]`, `{ }` or `proc( )`. It is no
  value: `emit Json` is a SyntaxError, and `emit m.Json` finds no such name in `m`. A file declares a name once,
  as a type, a variable, a proc or a class. `type` is a word only in front of a name;
  a variable may be called so. A type of another file is reached through an `import` at the top level.
- Nothing is converted: an Int is no `Float`, and a Bool is no `Int`.
- Only the outside is tested while the program runs. `[Int]` tests that
  it is a list; that its items are Ints is only looked at by `--check`.
- Write `Bytes` where a loop goes over many bytes, for a parameter (`px: Bytes`)
  or a variable (`alloc px: Bytes := picture.px`): what comes out of a dict or
  an object could be anything, and behind the test the compiler knows that it
  is one. `b[i] | b[i + 1] << 8 | ...` is one load then, and
  `b[i] := v & 255`, `b[i + 1] := v >> 8 & 255`, ... one store.
- `omg --check` finds lines that cannot be right without running them,
  also where no types are written: it follows values through the whole program,
  so it knows a misspelt field, a key that nothing puts into a dict, and a proc
  that gets too few arguments through a variable. It says nothing when it does
  not know, and nothing about a proc that nothing calls. It also says when a
  proc with a type for its result can get to its end without a `return`.
- The names in `alloc [a: Int, b] := ...`, in `for` and in a comprehension can have
  types, and so can the [fields of a class](#fields-with-types). The name in `except` and names in
  `[a, b] := ...` (declared elsewhere) never. Raw mode has no types.
- `return f(x)` stays a tail call only when the result of `f` is known to
  fit the type of the result.

### Fields with types

```omg
class Dog {
    alloc legs: Int := 4
    alloc name: String                  # nothing there until it is stored
    alloc owner: Person?                # a class further down
    static alloc made: Int := 0
    proc init(name) { self.name := name  Dog.made += 1 }
}
class Person { alloc dogs: [Dog] := [] }

alloc rex := Dog("Rex")
rex.owner := Person()
```

`rex.legs := "four"` raises `TypeError: Dog.legs must be Int, not String`.

- **Every store is tested**, whoever makes it and however: in a method, from outside,
  `rex[key] := v`, `rex.legs += 1`, `{**rex, legs: v}`, and giving a dict that class. What does not
  fit is a TypeError, and the object stays as it was. `bytes_to_value` raises its ValueError.
- With a type a field may go without a value. It is not there then until
  something is stored: `has_key(rex, "name")` is false and reading it is a KeyError. It is no `none`.
- A type holds for objects of classes that extend this one. One that writes a type for a field it
  inherits adds to it: a value has to fit both. A method can take the
  place of an inherited field only if that takes a `Proc`; else making the class is a TypeError.
- The type may name the class itself and classes further down in the same block or at the top
  level of the file. Such a class is looked up once, when the class with the field is made. Any other name
  that is not there yet is an UndefinedIdentError at that moment.
- An object whose class (or one above it) has types for fields **keeps its class**: `dict_delete(rex, "__class__")`
  and `rex.__class__ := Other` are a TypeError, unless `Other` extends the class it has. For a plain dict with
  the same fields write `{k: v for k, v in rex if k != "__class__"}`.
- Fields that no class wrote down can be stored as ever, and `dict_delete(rex, "legs")` works.
- A class with such types has `__types__` or `__static_types__`, which belong to the language: replacing them or taking them away is a TypeError.

### Interfaces

```omg
interface Named { alloc name: String }
interface Shape extends Named {
    proc area(): Float
    proc grow(by: Float)
}

class Square {
    alloc name: String := "square"
    alloc side := 2.0
    proc area(): Float { return self.side * self.side }
    proc grow(by: Float) { self.side *= by }
}
proc twice(s: Shape): Shape {
    s.grow(2.0)
    return s
}
emit twice(Square()).area()             # 16.0
emit {name: "x"} is Named               # true
emit {name: "x"} is Shape               # false
```

`twice({name: "dot"})` raises `TypeError: s of twice() must be Shape, not Dict, which has no 'area'`.

- An interface says what an object has: `alloc NAME: TYPE` without a value and `proc NAME(...): TYPE`
  without a body, nothing else. It `extends` any number of others.
- **Nobody declares that they fit one.** What has all the names fits: an object, a dict, a class with
  `static` members, an imported module. `class Square extends Shape` is a SyntaxError.
- While the program runs only the names are looked for (`has_key` for a dict, methods and fields for an object), so a
  field that has got no value yet is missing. What the fields hold and how the procs are called is for `omg --check`.
- It is declared at the top level of a file, before or after it is used, and is a type like those of `type NAME :=`:
  no value, one of the names that the file declares once, `m.Shape` in another file. `interface` is a word only in
  front of a name; a variable may be called so.

### Type parameters

```omg
class Box<T> {
    alloc of: T
    proc init(of: T) { self.of := of }
    proc map<U>(f: proc(T): U): Box<U> { return Box(f(self.of)) }
}
type Maybe<T> := T | None
interface Source<T> { proc next(): T? }
class Counter extends Box<Int> { proc next(): Int? { self.of += 1  return self.of } }

proc take<T>(from: Source<T>, n: Int): [T] {
    alloc out: [T] := []
    for _ in 0..n {
        alloc x: Maybe<T> := from.next()
        if x == none { break }
        append(out, x)
    }
    return out
}
proc sum<N: Int | Float>(xs: [N], zero: N): N {
    for x in xs { zero += x }
    return zero
}
emit sum(take(Counter(0), 3), 0)            # 6
```

- `<A, B: Bound>` stands behind the name of a proc, a method, a class, an interface or a `type`, never behind a `proc` without a name.
  A bound is a type and may speak of the parameters before it.
- **They are gone while the program runs.** A value for `T` only has to fit the bound, and without one everything does. `Box<Int>` tests for a
  `Box`. Only what `type` names is tested with the types put in: `Maybe<Int>` takes an Int or `none`.
- So `T` is no value (`T()`, `x is T` and `emit T` are UndefinedIdentErrors), and calls, `is` and what makes an object take the name alone:
  `Box(5)`, `x is Box`. `Box<Int>(5)` compares, and is a SyntaxError in the end.
- `T` hides a class or type of the file with that name. The name of a kind (`Int`), a name twice, and that of a parameter around it are SyntaxErrors,
  and so is a class's `T` in something `static`, which belongs to no object.
- As many types as there are parameters, or none at all. A list of Ints is `[Int]`, not `List<Int>`.
- `omg --check` works out what they stand for: `Box(5)` is a `Box<Int>`, `sum([1, 2], 0)` an Int, and `box.of` of a `Box<Int>` an Int. A variable that is to
  hold Ints from the start says so: `alloc xs: Stack<Int> := Stack()`. Where the values say nothing of a parameter, or `init` does not use it, it is `Any`,
  and nothing is reported.

### Asking with `is`

`x is TYPE` and `x is not TYPE` ask what a parameter of that type would test: `x is Int`, `x is Shape`,
`x is m.Json`. Behind `is` stands one name. Give anything longer a name first: `type Id := Int | String` and
`x is Id`; `x is Int | String` and `x is [Int]` are SyntaxErrors that say so. A variable, class or parameter of that
name comes first, wherever the file or the proc declares it: `alloc Int := 4` makes `x is Int` a TypeError.
`omg --check` goes by the answer: in `if x is Shape { ... }` it knows that `x` is one.

## Classes and OOP

OMG has first-class single-inheritance classes lowered directly to
existing opcodes and runtime dicts (with `"__call__"` callable-dict
dispatch supported across all four runtimes):

```omg
class Animal {
    alloc species := "unknown"          # per-instance default (fresh per construction)
    alloc tags := []                    # fresh list per instance (no shared mutable default)
    static alloc count := 0             # class-level static field

    proc init(name) {                   # constructor (`self` is implicit!)
        self.name := name
        Animal.count += 1
    }

    proc speak() { return f"{self.name} makes a sound" }
    proc describe() { return f"[{self.species}] {self.speak()}" }
    static proc kingdom() { return "Animalia" }
}

class Dog extends Animal {
    alloc species := "canine"           # overrides parent field default

    proc init(name, breed) {
        super.init(name)                # calls parent's `init` bound to `self`
        self.breed := breed
    }

    proc speak() {
        return f"{self.name} ({self.breed}) barks!"
    }
}

class Scaler {
    proc init(k) { self.k := k }
    proc __call__(x) { return self.k * x }   # callable object
}

alloc rex := Dog("Rex", "Corgi")
emit rex.describe()                     # [canine] Rex (Corgi) barks!
emit rex is Dog                         # true
emit rex is Animal                      # true
emit rex is not Scaler                  # true
alloc triple := Scaler(3)
emit 14 |> triple                       # 42
```

Rules and semantics:

- **Implicit `self`**: instance methods (`proc name(...)`) and field
  initializers receive `self` automatically — do **not** declare `self`
  in the parameter list. Methods are bound to the instance, so extracting
  a method (`alloc fn := rex.speak  fn()`) preserves `self` (and closures
  or comprehensions inside methods capture `self` and `super` cleanly).
- **What an instance holds**: an instance is a dict with its fields and
  `__class__`, nothing else: `dict_keys(rex)`, printing it, `for` and
  `{**rex}` show no methods. A name that is not a field is looked up in
  the class, for `rex.speak`, `rex["speak"]`, `rex.speak()` and
  `has_key(rex, "speak")` alike, so a field that is given the name of a
  method hides it, until `dict_delete(rex, "speak")`.
  A copy made with `{**rex}` is an instance too, with methods that see
  the copy. Two instances are equal when their class and fields are;
  two bound methods are when the method is the same and the objects are
  equal. (Any other closure equals only itself.)
- **Per-instance `alloc` defaults**: field declarations (`alloc x :=
  expr`) are evaluated fresh on each construction, in inheritance order
  (parent defaults before child defaults, and later defaults may read
  earlier `self.*` fields), before `init` runs.
- **Types**: `alloc legs: Int := 4`, see [fields with types](#fields-with-types).
- **A field and a method with one name**: in one class it is a syntax
  error. Between a class and one that extends it, the lower one decides:
  a `proc hook` takes the place of an inherited `alloc hook := none`,
  and the other way around. What `init` or anybody else assigns to
  `self.hook` later is a field, and hides a method.
- **Constructors & inherited `init`**: instantiate by calling the class
  like a function (`Dog("Rex", "Corgi")`). If a class omits `proc init`,
  it inherits its nearest parent's `init` (or a zero-argument default
  constructor if no ancestor defines `init`). Calling with the wrong
  argument count raises `TypeError`.
- **`extends` & `super`**: `class Sub extends BaseExpr { ... }` supports
  arbitrary-depth single inheritance and dynamic base expressions
  (`class Cat extends get_base() { ... }`). `BaseExpr` must evaluate to
  a class (`TypeError` otherwise). Inside methods, `super.method(...)`
  dispatches to the superclass implementation bound to `self` (missing
  superclass method raises `KeyError`). Virtual dispatch works through
  `self.method()` (e.g., `Animal.describe()` calls `Dog.speak()`).
- **Order**: `obj.name(args)` evaluates `obj`, then the arguments, then
  looks `name` up (`KeyError` if there is none).
- **Statics**: `static alloc name := expr` and `static proc name(...)`
  live on the class object (`Animal.count`, `Animal.kingdom()`). Subclasses
  inherit parent static procs and may override them or declare their own
  `static alloc` fields. They have the parent's static fields too, but as a
  copy from when the class was made: `Animal.count += 1` leaves `Dog.count`
  as it is.
- **First-class & local classes**: classes are runtime values — they can
  be assigned to variables, returned from procs, passed to functions,
  used with `|>`, or declared inside procs (capturing enclosing locals,
  with distinct runtime class identity per instantiation). Top-level
  classes may also be forward-referenced from top-level procs declared
  above them.
- **Callable objects (`__call__`)**: defining `proc __call__(...)` on a
  class (or setting `"__call__"` on any dict) makes its instances
  directly callable (`triple(14)`, `14 |> triple`, passing `triple` as a
  callback). `__call__` participates in inheritance and `super.__call__`.
  Cycles deeper than 16 `"__call__"` hops raise `TypeError`.
- **Operators (`__add__` and others)**: a class can say what operators do
  with its objects, see [below](#operators-of-a-class).
- **Instance checks (`is` / `is not`)**: `obj is Cls` returns `true` iff
  `obj` is an instance of `Cls` or any subclass of `Cls`, and `false`
  for primitives, plain dicts, or classes themselves (`Dog is Animal` is
  `false`). The right-hand operand must be a class (`TypeError`
  otherwise) or [the name of a type](#asking-with-is). `obj is not Cls` is the logical negation of `obj is Cls`.

### Operators of a class

A class with a method of one of these names decides what the operator does
with its objects ([ADR 80](../adr/0080-operators-for-classes.md)):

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

```omg
class Money {
    proc init(cents) { self.cents := cents }
    proc __add__(other) { return Money(self.cents + other.cents) }
    proc __mul__(times) { return Money(self.cents * times) }
    proc __rmul__(times) { return self * times }
    proc __cmp__(other) { return self.cents - other.cents }
    proc __str__() { return f"{self.cents / 100:.2} EUR" }
}
emit 3 * Money(250) + Money(1)          # 7.51 EUR
emit [Money(5) < Money(7), Money(5) == Money(5)]    # [true, true]
```

- Only the class is asked (and those it extends), not a field with such a name.
- The operands are worked out from left to right first. Then the object on the
  left is asked, and if its class has no method, the one on the right: with
  the `r` method for arithmetic, with the same method the other way round for `==`
  and the orderings. For `x in list` and lists that are compared, the item of the
  list is on the left; for `match` the value that is matched is.
- A String on either side of `+` always makes a text: `__str__` is asked, not
  `__add__`.
- An object is equal to itself without being asked, alone and inside lists.
  `a == none` is `false` for every object, and nobody is asked either.
- `==` asks `__cmp__` only about an object of the same class, or of one above or below it; all else
  is unequal without asking. So `money == "x"` is `false` and no error. A number class that is to be equal
  to an Int needs an `__eq__`.
- `none` or NaN from `__cmp__` means that the two have no order: `<`, `<=`, `>`,
  `>=` and `==` are all `false`.
- What a method gives has to be of the kind in the table (TypeError), and
  `__len__` not negative (ValueError). An error in a method is an error of
  the line with the operator.
- `a += b` is `a := a + b`. `f"{a:>10}"` pads the text of an object; digits
  (`:.2`) and signs are for numbers. Slices (`a[1:2]`), destructuring, truth
  (`if a`) and `list_join` (it takes Strings) do not ask.
- `a[key] ?? other` is `other` when `__getitem__` raises a KeyError or an
  IndexError, or gives `none`. It is asked once.
- `a.name` is a field or a method, always. `a["name"]` too, unless the class has
  `__getitem__`.
- `omg --check` follows these methods like calls: it knows what `a + b` gives.
- Other methods whose names begin and end with `__` are SyntaxErrors (the
  message names the nearest one that exists), except `__call__`, and so is a
  wrong number of parameters.

## Modules

<!-- omg: part -->
```omg
import "geometry/shapes.omg" as shapes
emit shapes.area(3)
```

- The path is relative to the importing file, and is resolved at
  compile time: the module's code is inlined into the program. A module
  body runs once however many times it is imported: where an import of
  it is first reached, or, if that is inside a proc or a loop, before the
  statement that has the proc or the loop.
- So an import in an `if` or a `try` at the top level runs the module only
  when it is reached, and otherwise the next one does. A module that ended
  with an error runs again at the next import
  ([decision 108](../adr/0108-an-import-runs-where-it-is-reached.md)).
- The two branches of an `if` cannot import two files under one name, which
  would declare it twice. Import both, and choose one:
  `alloc sys := WINDOWS ? a : b`.
- The alias is a frozen dict built at the import site: each top-level
  proc, class and `alloc` as a **snapshot of its value at import time**. A module global that is
  later reassigned is not seen through `m.value`; export a getter proc,
  or keep state in a list or dict and change it in place.
- Inside the module, its names are renamed `__mod_N__name`, which
  `--disasm` shows.
- Calls through an unconditional, unreassigned, unshadowed top-level
  import alias (`alias.proc(...)` with matching arity) compile directly
  to `CALL`/`TCALL` with no dict-lookup overhead. Reassigned, shadowed,
  or conditional aliases — as well as wrong-arity calls and calls to
  non-proc exports — fall back to dynamic `ATTR` + `CALL_VALUE`.

### Standard library (`std/`)

```omg
import "std/str" as str          # `.omg` suffix is optional for `std/...`
import "std/json" as json
```

Paths starting with `std/` automatically append `.omg` if omitted and
resolve in order: (1) relative to the importing file, (2) beside the
running executable (`bin/std/`), (3) relative to `current_dir`, and
(4) the parent of the executable's directory (`<repo>/std/`). Both
`"std/str"` and `"std/str.omg"` resolve to the same cached module.

Paths starting with `packages/` are first taken as they are written, like
any other. If there is no such file, the compiler goes up from the
importing file to the first directory with a manifest, `omg.toml`, and
looks in the folder `packages` there, or, for a file that belongs to a
package in such a folder itself, among its neighbours. `"packages/shapes"`
is `packages/shapes/shapes.omg`, and `"packages/shapes/round"` is
`packages/shapes/round.omg`. Nothing outside the project is searched.

**Look into [the library on one page](../std/all.md) before you write a helper**: every proc of
every module, with its parameters, their types and one sentence. Each module has
[a page](../std/README.md) with examples that the tests run. In short:

- `str`, `list`, `dict`, `set`, `heap`, `math`, `decimal` (exact, for money), `random`, `uuid`, `regex`, `bytes`,
  `charset` (texts that are not UTF-8)
- `files`, `path`, `cli`, `term` (colours, tables and questions), `process`, `test`
- `errors` (the kind and the words of an error that a program holds)
- `time` (dates and zones; a moment is an Int, the milliseconds of `time_ms()`)
- `json`, `yaml`, `toml`, `csv`, `url`, `crypto`
- `ui` (programs with windows), `tasks` (waiting for many things at once), `workers` (the same work on all processors), `ffi` (libraries in C)

These pages are made from the comments in `std/`
([how](../../tools/doc/README.md)). A new proc needs a comment there, and no line here.

## Errors

- In `std/json`, `std/csv`, `std/regex` and `std/bytes`, catch `ValueError`
  for malformed input and `TypeError` for the wrong type of value.
  The integer readers and writers in `std/bytes` raise `IndexError` when
  the requested bytes are outside the buffer.
- `panic(msg)` and `raise(msg)` raise a RuntimeError with that text.
- `raise(kind, msg)` raises an error of that kind, a string: one of the
  kinds below or any other name (`raise("ConfigError", "no port")`). Nothing
  declares a kind. A literal that is no name is a SyntaxError.
- **A kind can have parts**, with dots between them: `raise("ConfigError.Missing", msg)`.
  `except e: ConfigError` takes it as well as any other `ConfigError`, and
  `except e: ConfigError.Missing` only that one and what is below it.
- `raise()` in an `except` block raises what was caught again with the
  same kind and text. The traceback keeps the original location, also when
  the block has caught other errors in between.
  Elsewhere, also in a proc that is written in the block, it is a
  RuntimeError without a text.
- `traceback()` in an `except` block gives where the error came from: "Traceback
  (most recent call last):" and a line `  File "...", line N, column N, in NAME` for each
  call, from the proc with the `try` on, joined by line ends, without the text of the
  error. Where `omg FILE` runs the program, the line of the source and a mark stand below
  each, as in what an uncaught error prints. Other errors caught in the block do not
  change it. Elsewhere, also in a proc that the block calls, it is about the error that was
  caught last, and "" if there was none.
- `try`/`except e` catches everything but a `CancelledError`, `except e: KeyError`
  errors of that kind. A `CancelledError` tells what runs to end, so it goes on through
  every `except` that does not name it (`finally` runs). Raise other kinds for
  errors of your own. `e` is a string: `"Kind: message"`. To look at the kind some other
  way compare the front, `e[0:9] == "KeyError:"`. Never compare the message.
- `omg --check` says when an `except` is for a kind that nothing in the
  program raises and that is nearly one that is (`KeyEror`).
- Kinds: RuntimeError, SyntaxError, TypeError, ValueError, IndexError,
  KeyError, ZeroDivisionError, AssertionError, UndefinedIdentError,
  FrozenWriteError, ModuleImportError, and what the system refuses:
  FileError, NetError, ProcessError and SystemError, most of them
  [with a part](#errors-of-the-system).
- An error can end with a guess: `UndefinedIdentError: totel (did you mean
  'total'?)`. So never compare the text behind the kind, also because it differs
  between back ends; name kinds in `except`.
- Uncaught, an error prints a Python-style traceback on stderr (with the
  lines of the source where `omg FILE` runs it; of more than 40 calls the
  outermost and innermost 20) and the program exits with status 1. `exit(n)` exits with `n`;
  `exit_with_error(msg)` prints `msg` to stderr and exits 1 (cannot be
  caught).
- `break`, `continue` and `return` inside `try` work.

### Errors of the system

What the system refuses has one of four groups for its kind, and behind a
dot what a program would act on, the same words on every system and back
end:

| Group | Of |
| ----- | -- |
| `FileError` | paths, files, folders, disks; `read_file`; `emit` and `print` when the output takes no more |
| `NetError` | connections, UDP, names of hosts; pipes and terminals behind `tcp_read` and `tcp_write` |
| `ProcessError` | starting programs, waiting for them, signals |
| `SystemError` | the clock, terminals, shared memory, windows, sound, foreign libraries |

| Part | Means |
| ---- | ----- |
| `NotFound` | nothing has that name: a file, a program, a process, a host. Also a name below a file, `"notes.txt/one"` |
| `Exists` | something has that name already |
| `Denied` | this user or this program may not |
| `WrongKind` | something else is there: a folder and not a file or the other way round, no program, no terminal, a link that may not be followed |
| `NotEmpty` | a folder with something in it |
| `Full` | the disk is full, or the share of this user |
| `Busy` | somebody uses it: a file, an address with a port |
| `OtherDisk` | a file cannot be renamed to another disk |
| `Limit` | too many open files or programs, no memory |
| `Refused` | nobody listens there |
| `Closed` | the other end is gone |
| `Unreachable` | no way leads there |
| `Timeout` | it took longer than allowed |
| `Damaged` | the disk or the device cannot be read |
| `Unsupported` | this system, or this back end, does not have it |

```omg
proc settings(path) {
    try { return read_file(path) } except _: FileError.NotFound { return "" }
}
```

- Where nothing more is known the kind is the group alone, so catch the
  group last: `except e: FileError.Full { ... } except e: FileError { ... }`.
- **A wrong argument is no error of the system**: a handle that is closed
  or was opened for the other direction, a mode or an option that there is
  not, a negative size are a ValueError.
- An `import` whose file is missing stays a ModuleImportError.
- Up to 0.2.0 all of this was a ValueError, and ModuleImportError from
  `read_file`. A program for both writes `except e: ValueError | FileError`.
- `std/errors` takes an error apart: `kind(e)`, `group(e)`, `text(e)` (what
  to show to people), `is_kind(e, "FileError")`.

## Globals every program has

- `args`: list of strings. `args[0]` is the script (or executable)
  path; the user's arguments start at `args[1]`.
- `module_file`: path of the running source file (empty in JavaScript
  output).
- `current_dir`: directory `omg` was started from.

An imported file can have a variable, import, class or proc with one of these
names at its top level. It is its own then; the program and its other files still
have theirs. In the file that is run, `alloc args := ...` is what all files see.

## Builtins

Always available, no import. Calls to them compile
to one `BUILTIN` instruction. The authoritative list is `cc_builtins` in
`src/compiler.omg`. What the program declares with a builtin's name
takes its place where it is in reach (see [pitfalls.md](pitfalls.md)), so
a program does not break when a later version brings a builtin with a
name that it uses.

### Text and conversion

| Call | Result |
| ---- | ------ |
| `length(x)` | length of a string (code points), list, byte list, or entries of a dict |
| `chr(n)` | one-character string for Unicode scalar value `n` (`0..0x10FFFF`, excluding UTF-16 surrogates `0xD800..0xDFFF`). Inverse of `ascii` on all back ends; out of range raises ValueError, non-int raises TypeError |
| `ascii(c)` | code point of a one-character string (`ascii("é")` is 233) |
| `str_find(s, sub)` / `str_find(s, sub, start)` | code-point index of first occurrence of `sub` in `s` at or after `start` (negative counts from end), or `-1`. NUL-safe |
| `string_bytes(s)` | UTF-8 bytes of `s` as a byte list |
| `bytes_to_string(b)` | string from a byte list or list of bytes (UTF-8 not validated) |
| `int(x)` | Int from a Float (truncates), Bool, or a decimal string. `int("0x10")`, `int(" 12 ")` and a number that does not fit are a ValueError, `int([])` and `int(none)` are a TypeError |
| `float(x)` | Float from an Int or a decimal string: an optional sign, digits with an optional `.`, an optional exponent; or `inf`, `infinity`, `nan` in any case. No blanks, no `_`, no hexadecimal. Too large gives `inf`, too small `0.0` |
| `hex(n)` | lowercase hex, no prefix; `hex(-255)` is `-ff` |
| `binary(n)` / `binary(n, w)` | binary digits; with `w`, the low `w` two's-complement bits, zero padded |
| `float_bits(s)` / `bits_to_float(i)` | a float literal's IEEE bits as an Int, and back |
| `type_of(v)` | 0 none, 1 bool, 2 int, 3 float, 4 string, 5 list or byte list, 6 dict, 7 proc |
| `same(a, b)` | are they one and the same list, dict, object or proc? `==` compares what is in them. Texts, numbers, Bools and `none` are the same when they are of one kind and equal. Asks no `__eq__` |

### Numbers

| Call | Result |
| ---- | ------ |
| `abs(x)` | keeps Int or Float |
| `floor(x)`, `ceil(x)`, `round(x)` | Int. `round` is half to even: `round(2.5)` is 2 |
| `sqrt(x)`, `log(x)`, `sin(x)`, `cos(x)`, `tan(x)` | Float (natural log, radians) |
| `pow(a, b)` | Int when both are Ints and `b >= 0`, else Float |
| `add_wrap(a, b)`, `sub_wrap(a, b)`, `mul_wrap(a, b)` | the low 64 bits of `a + b`, `a - b`, `a * b`, as a signed Int; never a ValueError. Two Ints only: a Bool or a Float is a TypeError |
| `mul_high(a, b)` | the upper 64 bits of the product of 128 bits, with `a` and `b` read as unsigned (`-1` is 2⁶⁴ - 1). For signed numbers take `b` away once if `a < 0`, and `a` once if `b < 0`, with `sub_wrap` |

### Lists, byte lists and dicts

| Call | Result |
| ---- | ------ |
| `append(xs, v)` | adds to the end in place (list or byte list) |
| `list_pop(xs)` / `list_pop(xs, index)` | removes and returns the last item (O(1)) or item at `index` (negative counts from end) in place on a list or byte list; empty or out of range raises IndexError |
| `list_truncate(xs, n)` | shortens a list or byte list in place to at most `n` items (no-op if `n >= length(xs)`); raises ValueError if `n < 0`; returns `none` |
| `list_join(parts, sep)` | joins a plain list of strings with separator `sep` in linear time (NUL-safe; rejects byte lists or non-string items with TypeError) |
| `list_repeat(v, n)` | new list of `n` copies of `v`; SystemError.Limit when there is not so much memory |
| `bytes_repeat(v, n)` | new byte list of `n` copies of `v` (0..255); SystemError.Limit when there is not so much memory |
| `bytes_shared(n)` | byte list of `n` zeros in memory that this program and the copies that `fork()` makes of it afterwards have together: what one writes there, the others see. Its length cannot change (`append`, `list_pop` and `list_truncate` are a ValueError); slices, `+` and `b[:]` give ordinary byte lists. Where there is no `fork` (JavaScript, and through C on Windows) it is a byte list like others, with that one rule. **There is no lock, and nothing says in which order others see what was written.** So tell them, over a `tcp_pair()` or a pipe: what was written before the message is there once it has been read |
| `shared_make(n)`, `shared_open(number)`, `shared_remove(number)` | the same between programs that were started apart. `shared_make` gives `[number, bytes]`; another program of the same user gets the bytes with the number, and the X server knows it too (MIT-SHM). `shared_remove` when all have opened it: nobody else can then, and the memory goes with the last one who has it. **What is never removed stays when all have ended.** The bytes are let go of when nothing refers to them any more (on the VM perhaps a few calls later). They are segments of System V; macOS takes 4 MB at once at most. Not on Windows and not in JavaScript (`Unsupported`) |
| `to_bytes(x)` | new byte list from a list of 0..255, a string's UTF-8, or a byte list. `to_bytes([])` is an empty one |
| `value_to_bytes(v)`, `value_to_bytes(v, classes)` | any value as a byte list, the same on all back ends: for a socket, a file, another program. Lists and dicts are copied. A proc, or an object of a class that is not in the list `classes`, is a TypeError; more than 1,000 lists and dicts in each other, or a cycle, a ValueError |
| `bytes_to_value(b)`, `bytes_to_value(b, classes)` | the value again; `classes` as it was given before, in the same order. Anything else than such bytes is a ValueError, never harm |
| `bytes_copy(src, from, dst, to, count)` | copy bytes between byte lists (may overlap, never grows `dst`, no negative indexes) |
| `bytes_find(b, what)`, `bytes_find(b, what, from)` | index in the byte list `b` where `what` stands first at or after `from` (negative counts from the end), or `-1`. `what` is an Int 0 to 255 (else ValueError), a String (its UTF-8) or a byte list; an empty one is found at `from`. A plain list is a TypeError. Billions of bytes a second for one byte, and never more than a few steps for each byte, whatever is looked for |
| `dict_keys(d)` | list of keys in insertion order |
| `has_key(d, k)` | Bool; `false` if `d` is not a dict |
| `dict_delete(d, k)` | deletes key `k` from dict `d` in place preserving insertion order; returns `true` if deleted, `false` if absent; raises FrozenWriteError on a frozen dict |
| `freeze(d)` | a read-only copy of a dict (writes raise FrozenWriteError; `d` itself stays writable); shallow |

A byte list behaves like a list (index, slice, `for`, `length`,
`append`, `list_pop`, `list_truncate`, `+`, printing) but storing
anything other than an Int 0..255 raises (ValueError or TypeError;
nothing wraps). Reading gives an Int.
`bytes + bytes` is a byte list; mixing with a plain list gives a plain
list; `[] + b` turns one into a plain list.

### Files

A path is absolute, or counts from the folder the program is in (`"."`).
An empty one names nothing, and neither does one with a zero byte in it:
there is no file, and what needs one raises FileError.NotFound.

What goes wrong is a FileError, and most often [a part of it](#errors-of-the-system):
`NotFound` when there is nothing at the path, `Denied` when this user may
not. The table names those that are not so plain.

In place of a path every call in this table also takes `[folder, name]`:
the thing called `name` in a folder that `open_dir` has opened. See
[below](#names-in-an-open-folder).

| Call | Result |
| ---- | ------ |
| `read_file(path)` | whole text file as a string |
| `file_open(path, mode)`, `file_open(path, mode, permissions)` | handle; modes `r rb w wb a ab`, `rb+` and `wb+` to read and write, and `x xb xb+` for a file that must not be there yet (a link counts as something, wherever it leads): of several programs that try, one gets it. `permissions` (`0o600`) are those of a file that this makes, less `umask`; left out: `0o666`. Windows does not keep them. A mode that there is not: ValueError. The paths `/dev/stdin`, `/dev/stdout` and `/dev/stderr` give another handle for the program's own stream, on every system; closing it leaves the stream open. `/dev/fd/N` does the same for a descriptor N that the program was started with |
| `file_read(h)` / `file_read(h, max)` | rest of the file, or at most `max` bytes: a string, or a byte list in binary mode. Open only to write: ValueError |
| `file_write(h, data)` | a string, or in binary mode a byte list or list of bytes. Open only to read: ValueError |
| `file_seek(h, pos)`, `file_tell(h)`, `file_close(h)` | |
| `file_exists(p)`, `is_dir(p)` | Bool |
| `file_size(p)`, `file_mtime(p)` | bytes; ms since 1970 |
| `file_set_mtime(p, ms)` | set the time of the last write, also of a directory; follows a link |
| `file_set_times(p, read, written)`, `file_set_times(p, read, written, follow)` | the same with the time of the last read before it; `none` leaves one of them. With `false` as `follow` those of a link itself. Ms since 1970, to the ms |
| `file_truncate(h, size)` | cut a file to that length, or make it that long with zeros. Where the handle stands stays the same. Not open for writing: ValueError |
| `file_sync(h)` | wait until the disk has what was written to a file; with a handle of `open_dir` the names in that folder. For a file that must survive a power cut: write a new one, `file_sync`, `file_close`, `file_rename`, then `file_sync` the folder. On Windows only for a file that is open for writing, and for a folder it does nothing |
| `disk_sync()` | the same for all disks and everything written so far. Not on Windows or in JS |
| `read_dir(p)` | sorted entry names, no `.` or `..` |
| `file_info(p)`, `file_info(p, follow)` | `{kind, size, mtime, mode, uid, gid, links, dev, inode, blocks, atime, ctime, special, rdev, block_size}`, or `none` when there is nothing. `kind` is `"file"`, `"dir"`, `"link"` or `"other"`, and `special` tells more of the last: `"char"`, `"block"`, `"pipe"`, `"socket"`, else `""`. `mode` the permission bits; `links` how many names it has; `dev` and `inode` are the same for two names of one file; `blocks` the room it takes, in 512 bytes; `mtime`, `atime` and `ctime` the last write, read and change of any sort, in ms since 1970; `rdev` the number of a device; `block_size` how many bytes are best read or written at once. A link is a link unless `follow` is `true`. For a program that goes through directories: `is_dir` is also true for a link to one |
| `make_dir(p)` | like `mkdir -p` |
| `open_dir(p)` | handle for `[folder, name]`; close it with `file_close`. No directory: FileError.WrongKind |
| `remove_dir(p)` | delete an empty directory; returns `none`. One with something in it: FileError.NotEmpty. `files.remove_tree` of `std/files` deletes one with everything in it |
| `file_remove(p)` | delete a file or a link; returns `none`. A directory: FileError.WrongKind |
| `file_rename(old, new)` | rename or move a file or directory (overwriting an existing destination file); returns `none`. To another disk: FileError.OtherDisk |
| `make_link(target, p)` | a symbolic link at `p`. `target` is kept as it is written: a relative one counts from the directory of `p`, and it need not exist. Something at `p` already: FileError.Exists |
| `link_target(p)` | what a link leads to, as it was written. Something else there: FileError.WrongKind |
| `make_hard_link(old, new)` | one more name for a file, on the same disk; `links` in `file_info` counts them. Not for a directory (FileError.Denied), and nothing may be at `new` (FileError.Exists). For a link it is one more name of the link (not on Windows) |
| `make_fifo(p, permissions)` | a pipe with a name: opening it waits for somebody at the other end. Not on Windows or in JS, and on macOS not with `[folder, name]` |
| `disk_space(p)` | `{total, used, free, files, files_free, block_size}` for the disk that a path is on, in bytes; `free` is what this user can still write. `files` is how many files the disk can hold and `files_free` how many more it takes, both 0 where there is no such limit (Windows, some file systems). In JS only with Node 18.15 or later |
| `umask()`, `umask(mask)` | the permissions that a new file does not get, as an Int; with an argument it sets them and returns the ones before. Always 0 on Windows |
| `file_set_owner(p, uid, gid)` | whom a file belongs to; `-1` leaves one of them; a link itself, not what it leads to. Returns `none`. On Windows: FileError.Unsupported |
| `chmod(p, mode)` | permission bits as an Int (`0o755`, or `493`); Windows keeps one of them, whether a file may be written |

There is no `write_file`: open, write, close. What `file_write` returned
from is in the file, for every program that looks, before `file_close`
and also when that never comes. A full disk is
FileError.Full from `file_write` or `file_close` (folders of other computers
and devices take a file or refuse
it at the end: whoever moves a file must not delete the old one when
`file_close` raises; the handle is closed all the same), and from `emit` and `print`; a program that catches nothing ends
with exit code 1. An output that nobody reads any longer (`prog | head`) ends the
program without a word: by the signal PIPE, on Windows with exit code 1. Opening a directory,
and reading a file that was opened to write, are ValueErrors too.

#### Names in an open folder

A path is looked up anew by each call. While a program goes through
directories that others can write to, somebody can put a link where a
directory was, and `file_remove("a/b/c")` then removes `c` somewhere else.
`[folder, name]` leads nowhere else:

<!-- omg: part -->
```omg
alloc home := open_dir("/home/ada")
for name in read_dir([home, "."]) {
    if not is_dir([home, name]) { file_remove([home, name]) }
}
file_close(home)
```

- The folder is the one that was opened, also after it was renamed.
  Windows does not let anybody rename or remove it, or a directory that
  it is in, while it is open.
- `name` is one name, or `"."` for the folder itself. An empty one, `".."`
  and one with a `/` (or `\` on Windows) are a ValueError.
- A link of that name is not followed. `is_dir` is false for it,
  `file_exists` true, `file_size`, `file_mtime` and `file_set_mtime` mean
  the link, and what would have to follow it raises FileError.WrongKind: `file_open`,
  `open_dir`, `read_dir`, `read_file`, `chmod`. Only
  `file_info([folder, name], true)` looks at what it leads to.
- To go deeper, open the next one: `open_dir([folder, name])`. A program
  has at most 256 files and folders open, and some systems allow fewer.
  `remove_tree` of `std/files` works this way at any depth.
- In JavaScript this holds on Linux. On macOS and Windows Node has no way
  to do it: there the folder is a path that is looked up again.

### Console and process

| Call | Result |
| ---- | ------ |
| `print(s)` | write a string with no newline (string only) |
| `stdin_readline()` | a line without its newline, or `false` at end of input |
| `stdin_read()`, `stdin_read_bytes()` | all of stdin as a string or a byte list |
| `stdin_set_raw(on)`, `stdin_read_key()` | terminal raw mode; a key as a string or `false` (does not wait) |
| `time_zone()` | where the computer is, as the variable TZ would say it: `":/etc/localtime"` on Unix, a rule on Windows, a name in JavaScript. `std/time` uses it |
| `time_ms()`, `sleep_ms(n)` | the time of day in ms since 1970, which jumps when somebody sets the clock |
| `time_set(ms)` | sets the machine's clock, in ms from 1970 to the end of 9999; who may not: SystemError.Denied |
| `clock_ms()` | ms on a clock that nobody sets and that never goes back, from a moment that means nothing: for how long something takes, and until when to wait |
| `time_us()`, `clock_us()` | the same two clocks in microseconds. In JavaScript `time_us` moves in steps of a millisecond |
| `clock_adjust(changes)` | how the system steers its clock (Linux, adjtimex): for a program that keeps the time. `changes` is a dict with any of `offset`, `freq`, `maxerror`, `esterror`, `status`, `constant`, `tai`, `tick`, and `jump` (move the clock by so much at once); `{}` only asks, and everybody may. Returns `{state, offset, freq, maxerror, esterror, status, constant, tai, tick, time, raw}`, where `time` is the time of day and `raw` a clock that nobody steers, read right after it. Times are in microseconds, `freq` in ppm times 65536. Another name: ValueError; who may not change it: SystemError.Denied; other systems: SystemError.Unsupported |
| `subprocess([cmd, args...])` | runs a program, returns its exit code; cannot start: ProcessError |
| `process_start(argv, options)` | starts a program and goes on. Options (a dict, all optional): `stdin`, `stdout`, `stderr` (`"pipe"`, `"null"`, `"<path"`, `">path"`, `">>path"`, a handle, for `stderr` also `"stdout"`; left out: shared), `dir`, `env` (changes to the environment, `none` removes a name), `group` (`true`: a process group of its own, which Ctrl-C does not reach; a number: that group), `foreground` (`true`: a group of its own that has the terminal), `session` (`true`: a session of its own without a terminal; not on Windows), `ignore` (names of signals it is not to hear), `fds` (`{"3": handle}`: more descriptors for it, 3 to 1023, `none` closes one; not on Windows), `user` (`{uid, gid, groups}`: runs as that user, in no other groups, and the files of its streams are opened with its rights; only root may, else ProcessError.Denied; not on Windows), `pty` (`true` or `[rows, columns]`: a terminal of its own, a session of its own and `TERM=xterm-256color` unless `env` names it; not together with a stream; Windows 10 1809 or later). Returns `{process, pid, stdin, stdout, stderr}`, the last three a pipe's handle or `none`, and with `pty` also `pty` for the `pty_` calls. Cannot start: ProcessError; a FileError for `dir` and the files of streams; an option that means nothing: ValueError |
| `process_exec(argv, options)` | this program becomes another one, in the same process: same pid, and whoever waits for it gets the exit code of the other. Options as for `process_start`, but no `"pipe"` and no `pty`. What was emitted is written first; open files are closed, but for those in `fds`. Returns only by an error, the same as of `process_start`, and then nothing has changed, except for `user`, `group` and `session`. On Windows this program stays, waits for the other, and ends with its exit code. Not in JS |
| `process_nice(pid)`, `process_nice(pid, nice)` | how much a process gives way to others, -20 to 19; 0 is this one and `-g` a process group. The second changes it (only root may lower it) and returns what it was. Not on Windows |
| `process_limit(name)`, `process_limit(name, now, most)` | how much this program and those it starts may have: `[now, most]`, `none` for no limit. The second changes it and returns what it was; only root may raise `most`. Names: `cpu_time` (seconds), `file_size`, `data`, `stack`, `core`, `memory`, `locked_memory`, `resident` (bytes), `open_files`, `processes`; on Linux also `locks`, `signals`, `messages`, `nice`, `realtime`, `realtime_time`. Not on Windows or in JS |
| `process_confine()` | for good and for all threads, this program can only use what it has open: read, write, seek, sync, cut and close files; read, write and poll pipes and sockets that are connected; memory, clocks, `sleep_ms`, `random_bytes`, `process_wait` for what it started before, and ending. All else is an error, `Denied` of its group: opening or listing files, connecting, listening and accepting, UDP, `dns_lookup`, starting programs, `fork`, signals to others, `shared_make`, a second `process_confine`. `read_file` raises what it does for any file that it cannot read, `file_exists` and `is_dir` are false. No memory can be run as code any more (`ffi_open` of a library that is not loaded, `ffi_callback`), nobody but root looks into the program, and it leaves no core file. **Before it: open what you need, and read the time zone, fonts and certificates.** ProcessError.Unsupported when the system cannot do it, and then nothing was given up. Linux and OMG OS (seccomp). macOS has a set of rules of its own ("pure-computation"), which says nothing about memory that can be run, and leaves a few more things: accepting at a socket that listens already, `tcp_pair`, `open_dir` (but nothing in the folder can be listed or opened), `disk_space`, `process_limit`. Not on Windows and not in JavaScript (`Unsupported`) |
| `process_wait(p, ms)` | the exit code once the program has ended (128 + signal when one ended it), or `none` when the time is up; negative waits for ever. The code is given once |
| `process_stop(p, force)` | ask it to end (SIGTERM), or with `true` end it (SIGKILL); wait for it afterwards |
| `process_kill(pid, force)` | the same for any process, by its number, or for the process group g with `-g` (not on Windows). `true`, or `false` when there is no such process; one that this user may not end: ProcessError.Denied |
| `process_event(p, ms)`, `process_signal(pid, name)`, `signal_action(name[, how])`, `signals_seen()`, `terminal_group([group])` | [signals and job control](#signals-and-job-control) |
| `user_ids()` | `{uid, gid, groups}` this program runs as (the effective ones); SystemError.Unsupported on Windows |
| `fork()`, `fork(keep)` | Unix fork: 0 in the copy, its number in the program. `process_wait`, `process_event` and `process_stop` take that number too. Nobody has to wait for a copy; how the last 256 that ended did is kept. With a list of handles only these of the sockets and pipes are open in the copy; the others are closed there, so that a connection still ends when the program closes it. In a task (`std/tasks`) only that one goes on in the copy, which ends with it. On Windows the program starts itself anew and takes over the memory, which takes as long as starting a program; ProcessError.Unsupported there after `ffi_open` or `ffi_alloc`, and through C. One process too many: ProcessError.Limit |
| `pty_spawn(argv)`, `pty_read(h)`, `pty_write(h, s)`, `pty_resize(h, rows, cols)`, `pty_close(h)` | pseudo-terminals (not in JS; on Windows from 10 1809 on, and what is read is the screen in Windows' words, not the bytes the program wrote). `pty_read` gives `""` when there is nothing new and `false` at the end; `pty_write` how much was taken, 0 when the program takes no more for now. `pty_resize` also takes every terminal that `terminal_size` does. `tcp_poll`, `tcp_read` (`[]` at the end), `tcp_write` and `tcp_close` take the handle too. With a directory, an environment or a size: `process_start` with `pty`. On macOS a program does not end before what it wrote there has been read, or the terminal is closed: read to the end, then `process_wait` |
| `terminal_size(t)` | `[rows, columns]` of a terminal: the one behind stdin (0), stdout (1) or stderr (2), one from `pty`, or a path such as `"/dev/tty"`; `none` when it is no terminal |
| `terminal_settings(t)` | its settings as the system has them (`man termios`), `{input, output, control, local, chars}`: four Ints with a bit for each setting, and the keys with a meaning as a byte list; `none` when it is no terminal. The bits differ between Linux and macOS |
| `terminal_settings(t, changes)` | change any of them, once what was written before is out. They stay when the program ends (what `stdin_set_raw` changed does not). SystemError.WrongKind without a terminal; none of it on Windows or in JavaScript |
| `exit(code)`, `exit_with_error(msg)`, `getpid()` | |
| `env_get(name)` | value of environment variable `name` as a string, or `none` if unset (or invalid name) |
| `executable_path()` | path of the running native executable, `false` where there is none |
| `interrupted()` | count of Ctrl-C / SIGTERM since the first call (which takes them over). On Windows closing the console, logging off and shutting down count too, and the program has five seconds left |
| `random_bytes(n)` | `n` unpredictable bytes from the system, as a byte list |
| `system_authorities()` | `{trusted, refused}`: the certificates that Windows and macOS trust as authorities for servers of TLS, and those that they refuse, as lists of byte lists (DER), in no order. What is refused goes before what is trusted. For `std/tls`; most programs want that. SystemError.Unsupported on Linux, where the list is a file, and in JavaScript |
| `call_builtin(name, args)` | call a builtin by name with a list of up to 5 arguments |

The builtins `co_make`, `co_run`, `co_fail`, `co_value`, `co_rest`, `co_wait` and `co_ready` are for the standard
library only ([decision 76](../adr/0076-tasks.md)): they may change with any version.

#### Signals and job control

What a shell needs, and a program that looks after others. A signal is a
name without `SIG` (`"INT"`, `"TSTP"`, `"USR1"`); one that has no name is
its number as a text.

| Call | Result |
| ---- | ------ |
| `process_event(p, ms)` | what happened to a program that `process_start` began, or `none` when the time is up (as in `process_wait`): `{what, code, signal}`. `what` is `"ended"` (`code` is its exit code), `"killed"` (`signal`, and `code` is 128 + its number), `"stopped"` (`signal`) or `"continued"`. Of a stop and a going on that follow each other before anybody asks, only the last is told. After the first two the process is gone, as after `process_wait` |
| `process_signal(pid, name)` | send any signal to a process, or to the group g with `-g`; `"0"` only looks. `true`, or `false` when there is no such process; not permitted: ProcessError.Denied; the pids 0 and -1: ValueError |
| `signal_action(name)` | what happens in this program when that signal comes: `"default"`, `"ignore"` or `"count"` |
| `signal_action(name, how)` | change that; returns what it was. KILL, STOP and those of a fault (SEGV, BUS, ILL, FPE, TRAP) cannot be changed: ValueError |
| `signals_seen()` | the names of the counted signals that came since the last call, each once, in the order of their numbers |
| `terminal_group()` | the process group that has the terminal, or `none` without one |
| `terminal_group(g)` | give the terminal to the group g, 0 for the one this program is in; returns the one before |

- A counted signal has no other effect, and ends a `tcp_poll` that is
  waiting. `interrupted()` has INT and TERM counted, so `signals_seen()`
  names them too.
- Programs that are started get none of this: for them every signal does
  what it did when this program was started, but for those in `ignore`.
  In a terminal of its own (`pty`, `pty_spawn`) a program hears them all.
- With CHLD ignored the system forgets how programs ended, and
  `process_wait` raises.
- A program in front: start it with `foreground: true`, wait with
  `process_event`, then take the terminal back with `terminal_group(0)`.
  The program that does so should ignore TSTP, TTIN and TTOU.
- On Windows `process_event` only tells of an end, `process_signal` knows
  `"KILL"`, `"TERM"` and `"0"`, nothing can be ignored or counted, and
  there is no terminal group. In JavaScript there is only
  `process_signal`.

### Network, window, sound

`tcp_listen(host, port)`, `tcp_accept(l)`, `tcp_connect(host, port[, ms])`
(the host `"fd:3"` in both: the socket that whoever started this program gave it as
descriptor 3, see `fds` of `process_start`; none there: NetError.NotFound; not on Windows;
with `ms`, NetError.Timeout when nobody answered in that time; looking up a
name is not counted, and a negative number is no limit),
`tcp_read(h, max)` (byte list, empty at end), `tcp_write(h, data
[, offset])` (bytes sent), `tcp_finish(h)` (nothing more will be written:
the other side reads the end, and its answer can still be read here),
`tcp_close(h)`, `tcp_peer(h)`
(`"address:port"` of the other end), `tcp_local(h)` (of this end, also of
a listener: with the port 0 the system chose one),
`tcp_pair()` (two connected sockets, for `fork`; not through C on Windows),
`tcp_nonblocking(h, on)`, `tcp_poll(reads, writes, ms)` →
`[readable, writable]`. Not available in JavaScript output. Details:
[`docs/09-http-server.md`](../09-http-server.md#the-builtins-underneath).
A host is an IPv4 or an IPv6 address (`"::1"`, no brackets), or a name;
all its addresses are tried, IPv4 first. `"::"` listens for both, and an
IPv6 peer is written `"[2001:db8:0:0:0:0:0:7]:80"`, never shortened.
The host `"unix:<path>"` is a socket that is a file on this machine (1
to 107 bytes of path; the port is ignored; `tcp_peer` gives `"unix"`,
and `tcp_peer_user(h)` says who is there: `{pid, uid, gid}`, or `none`
for a connection over a network; NetError.Unsupported on Windows).
Only the same user can connect until the server calls `chmod`.
Single packets (UDP): `udp_open(host, port)`, `udp_send(h, data, host,
port)` (the number of bytes) and `udp_recv(h, ms)` → `[bytes, host,
port]`, or `none` when the time is up or a counted signal came.
`tcp_local`, `tcp_close` and `tcp_poll` take these handles too.
`udp_open` with the address of a group (`"224.0.0.251"`, `"ff02::fb"`)
enters it, at a port that others can have open as well.
`udp_set(h, changes)` takes a dict with any of `hops` (1 to 255: how many
routers a packet may pass), `whole` (`true`: none may take it apart),
`tell_hops` (`udp_recv` gives a fourth item, the hops left) and `errors`
(what became of packets is kept). `udp_error(h)` gives the next of those,
or `none`: `{error, kind, code, info, from, host, port, data}`, with the
system's number of the error, the kind and code of the ICMP message, its
MTU, who said it (`""`: this machine), where the packet was going and how
it began. `udp_open("icmp:0.0.0.0", 0)` or `"icmp:::"` sends and takes the
messages of ping, with the port 0. The last four are for Linux and OMG OS:
NetError.Unsupported elsewhere.
`dns_lookup(name)` gives the addresses of a name as strings, IPv4 first,
and raises NetError.NotFound when it has none.
`tcp_read`, `tcp_write` and `tcp_poll` also take the pipes and the `pty`
of `process_start` and the handles of open files; `tcp_nonblocking` and
`tcp_close` take the pipes and the `pty`, which starts out not waiting.
Of a file that is a pipe or a terminal (`file_open("/dev/stdin", "rb")`), `tcp_read` gives what is
there by now, where `file_read(h, max)` waits for all `max` bytes. For files
`tcp_read` and `tcp_write` work in JavaScript, too.

`window_open(title, w, h)`, `window_draw(win, pixels, width)` (one Int
`0xRRGGBB` per pixel, plain list, or a byte list with four bytes per pixel:
blue, green, red, unused), `window_poll(win)` (every key and
mouse event ends with `held`: 1 Shift, 2 Ctrl, 4 Alt, added up),
`window_title`, `window_cursor(win, shape)` (`"arrow"`, `"hand"`,
`"text"`, `"wait"`, `"move"`, `"size-h"`, `"size-v"`, `"size-down"`,
`"size-up"`), `window_close`; up to 64 windows, each polled by its own
handle, also so that the desktop sees that the program still listens.
`clipboard_get(win)`,
`clipboard_set(win, text)`; `audio_open(rate, channels)`,
`audio_write(a, samples, from)`, `audio_played`, `audio_pause`,
`audio_close`. Linux (X11, PulseAudio protocol) and Windows, on the VM
or built to machine code; programs built through C raise SystemError.Unsupported. Details: [`docs/10-video.md`](../10-video.md).

### Native C FFI

10 builtins covering dynamic shared-library loading, raw heap buffers,
typed memory access, and re-entrant C callbacks:

| Call | Result |
| ---- | ------ |
| `ffi_open(path)` | load a shared library (`.dll` via `LoadLibraryW` on Windows; `.so`/`.dylib` via `dlopen` on Linux and macOS) and return an Int handle; failure raises SystemError |
| `ffi_sym(lib, name)` | resolve an exported C symbol address (`GetProcAddress` / `dlsym`) as an Int pointer; missing symbol raises SystemError.NotFound |
| `ffi_call(fn_ptr, sig, args)` | call a C function with up to 6 typed arguments (`args` is a list). `sig` is `"<ret>:<t0>,<t1>,..."` (empty after `:` for 0 args) using type codes `void`, `i8`, `u8`, `i16`, `u16`, `i32`, `u32`, `i64`, `u64`, `f32`, `f64`, `ptr` (also accepts `none` as `NULL` and a byte list as zero-copy `uint8_t*`), and `str` |
| `ffi_close(lib)` | unload a shared library (`FreeLibrary` / `dlclose`); returns `none` |
| `ffi_alloc(size)` | allocate `size` bytes of zero-initialized native heap memory; returns an Int pointer |
| `ffi_free(ptr)` | free memory from `ffi_alloc` (`0` is a no-op); returns `none` |
| `ffi_read(ptr, kind, offset)` | read at `ptr + offset`: typed scalar (`"i8"`..`"u64"`, `"f32"`, `"f64"`, `"ptr"`), `"cstr"` (NUL-terminated string), or an Int byte count (returns a byte list) |
| `ffi_write(ptr, kind, offset, value)` | write at `ptr + offset`: typed scalar (`"i8"`..`"u64"`, `"f32"`, `"f64"`, `"ptr"`), `"cstr"`, or `"bytes"` (byte list); returns `none` |
| `ffi_callback(sig, fn)` | wrap any OMG proc, closure, or callable object (`__call__`) as a callable native C function pointer matching `sig` (`"<ret>:<t0>,<t1>,..."`, up to 6 typed args) and return its Int pointer; backed by a static 64-slot trampoline table (zero `libffi`, zero RWX/W^X JIT) with full re-entrancy (`qsort`, Win32 `WndProc`, `EnumWindows`, C event hooks) |
| `ffi_callback_free(cb_ptr)` | release a callback slot from `ffi_callback` and its retained OMG callable (`0` is a no-op; unknown pointer raises ValueError); returns `none` |

Platform notes:
- **Windows x86-64 (`--build`) & Windows VM (`bin/omg.exe`)**: full C FFI
  (all 10 builtins) via `LoadLibraryW`/`GetProcAddress`/`FreeLibrary`,
  `HeapAlloc`/`HeapFree`, zero-`libffi` raw-mode ABI dispatch, and a
  static 64-slot callback trampoline table.
- **C back end (`--build --target c` on Windows, Linux, macOS)**: full C
  FFI including callbacks (`LoadLibraryW`/`dlopen` with `-ldl` on POSIX;
  zero-`libffi` dispatch and static trampoline pools for Windows x64,
  System V AMD64, and AArch64).
- **Linux (`omg foo.omg`, `--build`, `--vm`, `--profile`, the REPL)**: full
  C FFI with the C library of the system, and no C compiler. A program with
  `ffi_open` or `ffi_sym` in it (or in what it imports, such as `std/ffi`) is
  started by the system's dynamic linker, so it needs a C library
  (glibc or musl) where it runs; every other program stays static and
  needs nothing. A system without a C library raises
  SystemError.Unsupported in `ffi_open` and `ffi_sym`; the other eight
  builtins work there too.
- **macOS on ARM (`omg foo.omg`, `--build` and `--vm`)**: full C FFI. The C
  library is `/usr/lib/libSystem.B.dylib`.
- **JavaScript (`--emit-js` / browser)**: all 10 `ffi_*` builtins raise
  SystemError.Unsupported.
- Higher-level OOP wrappers (`Library`, `Buffer`, ABI-aligned `Struct`,
  and `Callback`) live in `std/ffi`.

### Not builtins but special

`panic(msg)`, `raise(msg)`, `raise(kind, msg)` and `raise()` compile to a
RAISE instruction. They cannot be used as values either.

## What OMG does not have

Do not write these; they do not parse or do not exist:

`while` (use `loop`), `!` (use `not`), `;`, single-quoted strings,
`null`/`nil` (use `none`), variadic parameters, Python-style
`lambda` or arrow functions (use `proc(x) { ... }`), methods on
built-in strings or lists (`s.upper()`, `xs.push()` — use `std/str` /
`std/list` or builtins), `del` statement (use `dict_delete` /
`list_pop`), tuples, set literals (use `std/set`), integer-keyed dict
literals (`{1: 2}`), multiple inheritance.

<!-- {% endraw %} -->
