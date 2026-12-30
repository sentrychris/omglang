# Pitfalls

Mistakes that agents (and people) make in OMG, roughly in the order
they bite. Each one was reproduced with `bin/omg`. The rules behind
them are in [language.md](language.md).

## Habits from other languages

| You write | What happens | Write instead |
| --------- | ------------ | ------------- |
| `x = 1` or `let x = 1` | SyntaxError | `alloc x := 1` the first time, `x := 1` after |
| `while c { }` | SyntaxError | `loop c { }` |
| `!done` | SyntaxError | `not done` |
| `'text'` | SyntaxError | `"text"` |
| `print(x)` for a line | `print` takes a string and adds no newline | `emit x` |
| `null`, `None`, `nil` | UndefinedIdentError, the program does not begin | `none` (lowercase keyword), or `false` |
| `s.length`, `xs.push(v)`, `s.split(",")` | TypeError ("a List has no field or method 'push'"): only dicts have attributes, and values have no methods | `length(s)`, `append(xs, v)`, `str_find`, `list_join`, or a loop |
| `a if c else b` | SyntaxError | `c ? a : b` |
| `lambda x: ...` or `x => x + 1` | SyntaxError | `proc(x) { return ... }` (inline anonymous `proc`) |
| `{1: "a"}` | SyntaxError (Invalid dict key) | `{"1": "a"}`, or a list |
| `{name: 1}` for the key that is in `name` | the key is the text `name` | `{[name]: 1}` |
| `a < b < c` | TypeError (a Bool ordered against a number) | `a < b and b < c` |
| `"%.2f" % x`, `x.toFixed(2)` | SyntaxError or TypeError | `f"{x:.2}"`; also `{n:02}`, `{n:x}`, `{s:<10}` |
| `a` and in the next line `+ b` | two statements: the second is `+b` alone | `a +` at the end of the line, or `(a` … `+ b)` |

## Default values of parameters

- `proc f(a, b := 10)`, with `:=`. After the first parameter with a value
  all need one, and a call leaves arguments out from the right.
- `f(1, c: 3)` leaves out one in the middle. It is `:`, not `=` or `:=`. Renaming a parameter
  breaks the callers that name it, also in other files; begin it with `_` when nobody should.
- `none` is an argument: `f(1, none)` gives `b` none, not 10. Where a caller
  may have none to pass on, write `b := b ?? 10` in the body.
- The value is worked out for each call, not once as in Python, and before
  the body: it sees earlier parameters, not later ones and not the body's
  variables.

## Generators

- A call of a proc with a `yield` in it runs nothing yet: `save_all(xs)` as a statement does
  nothing when there is a `yield` somewhere in `save_all`. `for` or `next()` runs it.
- One generator is for one loop. `alloc g := lines(p)` and two loops over `g` is a ValueError at the
  second: call `lines(p)` twice, or keep `[*lines(p)]`.
- `length(g)` does not count its values: it is an object. `length([*g])`.

## Builtin names

- **A proc or class named like a builtin takes its place**, in the file
  or proc that declares it and in the procs inside, also above the
  declaration. So `proc length(x) { return length(x) + 1 }` calls itself
  for ever; `call_builtin("length", [x])` calls the builtin. Files that
  import this one, and that it imports, keep the builtin.
- A *variable* named like a builtin does so from its declaration on: `alloc length := length(xs)`
  is fine, and a call `length(ys)` after it is a TypeError, since the variable is a number
  ([ADR 105](../adr/0105-a-variable-is-called-by-its-name.md)).
- `raise` and `panic` are no exception: a proc or a parameter with such a name is what is called.
- The name of a builtin is a value: `list.map(words, length)`. So `emit [floor]` is no error
  but prints `[<proc>]`.
- `except KeyError { }` is a SyntaxError: it would take every error and call
  it `KeyError`. One kind alone is `except err: KeyError { }`.
- `raise(err)` in an `except` block raises a new RuntimeError whose text has
  the old kind in front. `raise()` raises the same error again.

## Scope and closures

- No block scope. An `alloc` inside an `if` is visible after it, and
  a second `alloc` of the same name in a proc silently rebinds.
- At the top level, declaring a name twice is a SyntaxError, even in
  two separate loops, and also when one is an `alloc` and the other a
  `proc`, a `class` or an `import`. Declare once above both, or move the
  code into a proc.
- A nested proc may only use enclosing locals declared above it.
  Put all `alloc` state first, then the nested procs.
- Closures created in a loop at the **top level** all share one global;
  inside a proc each turn gets its own variable. Build closures inside
  a proc.
- Sibling nested procs cannot be mutually recursive. Lift one to the
  top level.

## Modules

- `m.value` is a snapshot taken at import. If the module reassigns
  `value` later, importers never see it. Export a getter proc, or keep
  state inside a list or dict and mutate it.
- Import paths are relative to the importing file, not to the current
  directory. Runtime file paths (`read_file`, `file_open`) are relative
  to the current directory.
- Calls through an unconditional, unreassigned, unshadowed top-level
  import alias (`m.helper(...)` with matching arity) compile to direct
  `CALL`/`TCALL` with no dict-lookup overhead. Reassigned, shadowed, or
  conditional aliases still go through dynamic dict lookup and
  `CALL_VALUE`.

## Numbers

- Ints are signed 64-bit. Overflow on `+`, `-`, `*`, unary `-`, `abs`,
  `//` (`INT64_MIN // -1`), and `pow` raises ValueError on all four
  back ends; `INT64_MIN % -1` is `0` everywhere. `<<` wraps silently
  everywhere. An Int literal of 2^63 or more (decimal, `0x`, `0o`, or
  `0b`) does not compile.
- `/` always gives a Float. Use `//` for Int division.
- `round(2.5)` is 2 (half to even).
- `int(" 12 ")` and `int("0x10")` raise ValueError: trim first, parse
  hex yourself (`0x10` works as a literal in source, not in `int()`).
- `"5" - 2` is a TypeError and `"5" + 2` is `"52"`: `+` with a string is always
  concatenation. The keys of a dict are strings, also those that were numbers:
  `for k in d { total += int(k) }`.

## Values and types

- `d["x"] ?? 0` is 0 when there is no such key, but only the last step may
  find nothing: `d["x"]["y"] ?? 0` raises KeyError when "x" is missing.
  Write `(d["x"] ?? {})["y"] ?? 0`. In 0.2.0 and before `??` replaced
  `none` only.
- Tell kinds apart with `type_of(v)` (0 none, 1 bool, 2 int, 3 float,
  4 string, 5 list or byte list, 6 dict, 7 proc). Old code uses
  `v[0:0] == ""` to spot strings and `x == false` to tell `false` from
  `[]`; `type_of` is clearer.
- `false`, `0`, `""`, `[]`, `{}` and `none` are all falsy. A function
  that returns `false` on failure and `[]` on "nothing found" needs
  `r == false`, not `not r`.
- `==` is structural and a byte list equals a list with the same
  numbers. The only way to tell them apart is to store 256 in one.
- Dict keys are always strings: `d[1]` and `d["1"]` are the same entry.
  `d[k]` uses the value of `k`; `d.k` is the literal key `"k"`.
- Remove a dict key in place with `dict_delete(d, k)` (preserves
  insertion order; raises FrozenWriteError on a frozen dict), and
  shrink a list or byte list in place with `list_pop(xs[, i])` or
  `list_truncate(xs, n)`.
- `freeze` is shallow: lists inside a frozen dict can still change.
- How long something takes and until when to wait is `clock_ms()`.
  `time_ms()` jumps when somebody sets the clock: a wait ends at once, or
  only hours later. `clock_ms()` can be near 0 when the computer has just
  started, so "long ago" is a large negative number and not 0.
- Lists and dicts are shared references: `alloc y := x` does not copy.
  `x[:]` (or `x[0:]`) copies a list.
- `for x in xs` sees items appended during the loop; `for k in d`
  snapshots keys via `dict_keys(d)` before the loop begins.

## Strings and bytes

- Strings index by code point; `length("héllo")` is 5. Once a string
  holds any non-ASCII character, `s[i]` walks there from the place that
  was looked up last, or from the start or the end if that is nearer.
  Going through a text in order costs a step per character; jumping
  about in a long one costs a walk each time. For such work convert once
  with `string_bytes(s)` and use the byte list.
- `chr(n)` accepts any Unicode scalar value `0..0x10FFFF` (excluding
  UTF-16 surrogates `0xD800..0xDFFF`) across all four back ends, and
  raises ValueError out of range. Embedded NUL bytes (`\0` / `chr(0)`)
  are preserved everywhere, including C builds.
- `s := s + piece` (or `s += piece`) in a loop costs what the piece
  costs in machine code and through C, but only in just that form: the
  sum goes back to the variable, and that is the only holder of the old
  text. In machine code `d.text := d.text + piece`, `xs[i] += piece` and a
  variable that a closure has captured are as quick; through C they are
  not. On the VM and wherever else it copies the text each time, which is
  quadratic: 100,000 one-character appends take 260 ms on
  the VM. Collect pieces with `append` and join them once with
  `list_join(parts, "")` (linear time; see
  [writing-programs.md](writing-programs.md#building-strings)), or fill
  a byte list and call `bytes_to_string` once. Use
  `str_find(s, sub[, start])` instead of slicing in a loop to search
  for substrings.
- `xs := xs + [v]` is the same: quick for an ordinary variable that is
  the list's only holder, in machine code and through C. Otherwise, and
  always on the VM and in JavaScript, it copies the whole list: 20,000
  of them take a second. `append(xs, v)` is quick everywhere; it changes
  the list for every holder, where `+` makes a new one for them.

## Files and I/O

- `read_file(path)` on a missing file raises FileError.NotFound (it
  does not return `false`). Catch it: between a `file_exists` and the
  `read_file` the file can go away.
- There is no `write_file`, and `read_file` takes only a path. Use
  `file_open(path, "wb")`, `file_write`, `file_close`; for binary data
  `file_open(path, "rb")` and `file_read(h)` give a byte list.
- `stdin_readline()` returns `false` at end of input, so loop with
  `loop true { alloc line := stdin_readline() if line == false { break } ... }`.
- `emit` adds a newline; `print` does not and takes only a string.

## Errors

- The caught error is a string `"Kind: message"`. Compare the prefix,
  never the message: wording differs between back ends.
- A name that nothing declares stops the program before it begins, but a
  wrong field, key or kind of value only fails when the line is reached. Run
  `bin/omg --check file.omg`, which finds many of these without running.
- A proc gives back only what `return` says, not its last value. `list.sort(xs)`, `str.trim(s)` and the like
  change nothing and give a new value. `list_repeat([], 3)` holds one list three times; write
  `[[] for _ in 0..3]`. `--check` names all three, and still ends with 0.

## Toolchain traps

- `omg --build` into a file that is still running fails with "Text file
  busy". Kill the old process first.
- Recursion depth differs: the VM is limited by memory, machine code
  manages about a million small frames, C-built programs about 800,000
  (fewer on macOS), JavaScript about 4,000. Keep tests
  under a few hundred levels deep.
- In machine-code and C builds, memory is reference counted: a value is
  freed when the last one that holds it lets go. Values that hold each
  other (a child that knows its parent) are freed too, but later, by a
  search. Runtime code must hold a count for every list, dict, closure and
  cell it still needs when it makes another.
- `scripts/build.sh` rewrites `bin/omg.exe` even when no source
  changed. Do not commit that noise: `git checkout bin/`.
- A change to `src/` that uses a feature added in the same change
  cannot be built by the checked-in `bin/omg`. See the bootstrap rule
  in [changing-omg.md](changing-omg.md#the-bootstrap-rule).
