# The OMG language, exactly

A reference for agents who must write correct OMG on the first try.
Everything here was checked by running it with `bin/omg` (the VM) and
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
- Indentation does not matter. Braces delimit blocks.
- Keywords (cannot be names): `alloc emit if elif else loop for in
  break continue proc return try except facts import as not and or
  true false`.

## Values

| Kind | Literals and notes | `type_of` |
| ---- | ------------------ | --------- |
| none | No literal. The value of a proc that ends without `return`. Prints as nothing. | 0 |
| Bool | `true`, `false` | 1 |
| Int | `42`, `-7`, `0b1010`. Signed 64-bit. No hex or octal literals. A literal of 2^63 or more is a SyntaxError | 2 |
| Float | `1.5`, `1e3`, `2.5e-10`. IEEE double. Needs a digit after `.` | 3 |
| String | `"double quotes only"`, may span lines. UTF-8, indexed by code point. Immutable | 4 |
| List | `[1, "a", [2]]`, trailing comma allowed. Shared by reference | 5 |
| Byte list | No literal: `bytes_repeat(0, n)`, `to_bytes(x)`. A list that holds only Ints 0..255, one byte each | 5 |
| Dict | `{name: 1, "two words": 2}`. Keys are identifiers or string literals, always strings at run time. Insertion ordered. Shared by reference | 6 |
| Frozen dict | `freeze(d)`: read only, shallowly | 6 |
| Proc | A top-level or nested `proc`, or a closure | 7 |

String escapes: `\n \t \r \\ \" \' \0`. Any other backslash stays as
written (`"\d"` is two characters). There is no `\x` or `\u`: build
other characters with `bytes_to_string([...])`.

How values print with `emit`: strings without quotes, also inside
lists (`[1, a, [2], {k: v}]`); floats always with a `.` (`2.0`,
`1e+20`, `0.30000000000000004`); none as nothing.

## Statements

```omg
alloc x := 1            # declare a name (and give it a value)
x := x + 1              # assign to a name that exists
alloc xs := [0, 0]
xs[0] := 5              # store into a list, byte list or dict
alloc d := {}
d.key := 5              # same as d["key"] := 5
emit x                  # print the value and a newline

proc add(a, b) {        # fixed number of parameters, no defaults
    return a + b        # `return` needs a value: `return false`, not `return`
}
add(1, 2)               # an expression statement must be a call chain
                        # starting with a name: f(x), m.helper(x), xs[0](x)

if x < 2 {
    emit "small"
} elif x == 2 {         # `} elif` and `} else` on the closing brace's line
    emit "two"
} else {
    emit "big"
}

alloc i := 0
loop i < 3 {            # the only conditional loop (no while)
    i := i + 1
}
loop true {             # endless loop
    break
}
for item in xs {        # a list, byte list or string (its characters)
    if item == 0 {
        continue
    }
    emit item
}

try {
    emit d.missing
} except err {          # err is a string "Kind: message"
    emit err
}
try { emit d.missing } except { }   # the name may be left out

facts x > 0             # assertion: AssertionError when false
# import "lib/util.omg" as util     # path relative to this file
```

Rules:

- `alloc` of a name already declared at the top level of the same file
  is a SyntaxError. Inside a proc, `alloc` again just rebinds.
- `:=` to a name that was never declared raises UndefinedIdentError
  when it runs.
- `return` outside a proc is a SyntaxError.
- A call to a top-level proc with the wrong number of arguments is a
  SyntaxError at compile time. Through a value (a closure, a module
  member) it is a TypeError at run time.
- A call to a name that is never defined compiles, and raises
  UndefinedIdentError only when reached.
- `for` over a dict fails (it indexes by number). Walk
  `dict_keys(d)` instead.

## Expressions and precedence

Lowest to highest. Binary operators are left associative.

| Level | Operators |
| ----- | --------- |
| 1 | `or` |
| 2 | `and` |
| 3 | `not` (prefix, logical) |
| 4 | `== != < <= > >=` |
| 5 | `\|` |
| 6 | `^` |
| 7 | `&` |
| 8 | `<< >>` |
| 9 | `+ -` |
| 10 | `* / // %` |
| 11 | unary `- + ~` |
| 12 | postfix: call `f(x)`, index `x[i]`, slice `x[a:b]`, attribute `x.name` |

So `not a == b` is `not (a == b)`, `1 << 2 + 1` is `8`, and
`5 & 3 | 8 ^ 1` is `(5 & 3) | (8 ^ 1)`. Parentheses work as usual.

Comparisons do not chain: `1 < 2 < 3` is `(1 < 2) < 3`, which orders a
Bool against an Int and raises TypeError.

### Arithmetic

- `+`: if either side is a string, both are turned into text and
  joined (`"a" + 1` is `a1`, `"x" + [1]` is `x[1]`). Two lists (or byte
  lists) are joined into a new one. Otherwise numeric.
- `- * // %` and the bit operators coerce their operands to numbers:
  `"5" - 2` is `3`, `true + 1` is `2`, `"a" * 3` is a TypeError. There
  is no string or list repetition; use `list_repeat`.
- `/` always gives a Float (`10 / 5` is `2.0`). `//` and `%` floor
  (`-7 // 2` is `-4`, `-7 % 3` is `2`, the sign follows the divisor).
  On Floats they give Floats (`7.5 // 2` is `3.0`).
- Division or modulo by zero, Int or Float, raises ZeroDivisionError.
- Int `+ - *` that overflows 64 bits raises ValueError on the VM and
  in machine code; C and JavaScript output do not check. `<<` wraps silently (`1 << 63` is the most negative
  Int). `>>` is arithmetic. `~` is bitwise NOT.
- Int mixed with Float gives Float.

### Logic and comparison

- `and`, `or` short-circuit and always give a Bool (`0 or ""` is
  `false`, not `""`). `not x` is a Bool.
- Falsy: `false`, `0`, `0.0`, `""`, `[]`, `{}`, none. All else is
  truthy.
- `==` and `!=` compare structure: `[1, 2] == [1, 2]`,
  `{a: 1} == {a: 1}`, `1 == 1.0` are true. `1 == true`, `3 == "3"` and
  `[] == false` are false. A byte list equals a plain list with the
  same numbers.
- `< <= > >=` work on two numbers or two strings (byte order). Anything
  else is TypeError.

### Indexing and slicing

- Lists, byte lists and strings: `x[i]`, negative counts from the end.
  Out of range raises IndexError.
- Slices `x[a:b]` and `x[a:]`. The start is required (`x[0:3]`, not
  `x[:3]`); there is no step. Slices clamp to the length and always
  copy. `x[0:0]` is an empty value of the same kind.
- Strings cannot be assigned into (`s[0] := "z"` is a TypeError).
- Dicts: `d["k"]` and `d.k` are the same. A missing key raises
  KeyError; test with `has_key(d, "k")`. A non-string index is turned
  into text: `d[1]` is `d["1"]`. Keys cannot be removed.

## Procs, scope and closures

- Two levels of scope only: globals (the file's top level) and one
  flat scope per call. There is no block scope: an `alloc` inside an
  `if` or `loop` is visible in the rest of the proc.
- A proc reads and assigns globals with plain names and `:=`.
- Procs can be passed around as values (`alloc f := add`,
  `[add, sub]`, `{run: run}`), and so can a string that names a
  proc: `alloc g := "add"  g(1, 2)` works. Builtins cannot be used as
  values (`alloc f := length` raises UndefinedIdentError); wrap one in
  a proc.
- There are no anonymous procs or lambdas. Declare a nested `proc` and
  use its name.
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
- `return f(x)` to a top-level proc outside a `try` is a real tail call
  in the VM, machine code and C (unbounded depth); not in JavaScript.

The object pattern used across the repository: state in locals,
methods as nested procs, a frozen dict of them returned.

```omg
proc make_stack() {
    alloc items := []
    proc push(v) { append(items, v) }
    proc pop() {
        alloc v := items[length(items) - 1]
        items := items[0:length(items) - 1]
        return v
    }
    proc size() { return length(items) }
    return freeze({push: push, pop: pop, size: size})
}

alloc s := make_stack()
s.push(1)
s.push(2)
emit s.pop()      # 2
emit s.size()     # 1
```

## Modules

```omg
import "geometry/shapes.omg" as shapes
emit shapes.area(3)
```

- The path is relative to the importing file, and is resolved at
  compile time: the module's code is inlined into the program. A module
  body runs once however many times it is imported.
- The alias is a frozen dict built at the import site: each top-level
  proc as a name string (callable), each top-level `alloc` as a
  **snapshot of its value at import time**. A module global that is
  later reassigned is not seen through `m.value`; export a getter proc,
  or keep state in a list or dict and change it in place.
- Inside the module, its names are renamed `__mod_N__name`; that is
  what you see when you print the alias.
- Calls through an alias are slower than direct calls (a dict lookup
  and a call by value).

## Errors

- `panic(msg)` and `raise(msg)` raise a RuntimeError with that text.
- `try`/`except e` catches everything. `e` is a string:
  `"Kind: message"`. Compare the kind with
  `e[0:length("KeyError")] == "KeyError"`, never the message.
- Kinds: RuntimeError, SyntaxError, TypeError, ValueError, IndexError,
  KeyError, ZeroDivisionError, AssertionError, UndefinedIdentError,
  FrozenWriteError, ModuleImportError.
- Uncaught, an error prints a Python-style traceback on stderr and the
  program exits with status 1. `exit(n)` exits with `n`;
  `exit_with_error(msg)` prints `msg` to stderr and exits 1 (cannot be
  caught).
- `break`, `continue` and `return` inside `try` work.

## Globals every program has

- `args`: list of strings. `args[0]` is the script (or executable)
  path; the user's arguments start at `args[1]`.
- `module_file`: path of the running source file (empty in JavaScript
  output).
- `current_dir`: directory `omg` was started from.

## Builtins

Always available, no import. Calls to them compile to one `BUILTIN`
instruction. The authoritative list is `cc_builtins` in
`src/compiler.omg`. A user proc with a builtin's name does **not**
override it (see [pitfalls.md](pitfalls.md)).

### Text and conversion

| Call | Result |
| ---- | ------ |
| `length(x)` | length of a string (code points), list, byte list, or entries of a dict |
| `chr(n)` | one-character string for byte `n`. Keep to 0..255: above that the VM, machine code and C wrap (`chr(300)` is `,`) and JavaScript gives code point 300 |
| `ascii(c)` | code point of a one-character string (`ascii("é")` is 233) |
| `string_bytes(s)` | UTF-8 bytes of `s` as a byte list |
| `bytes_to_string(b)` | string from a byte list or list of bytes (UTF-8 not validated) |
| `int(x)` | Int from a Float (truncates), Bool, or a decimal string. `int("0x10")` and `int(" 12 ")` are TypeError |
| `float(x)` | Float from an Int or a numeric string |
| `hex(n)` | lowercase hex, no prefix; `hex(-255)` is `-ff` |
| `binary(n)` / `binary(n, w)` | binary digits; with `w`, the low `w` two's-complement bits, zero padded |
| `float_bits(s)` / `bits_to_float(i)` | a float literal's IEEE bits as an Int, and back |
| `type_of(v)` | 0 none, 1 bool, 2 int, 3 float, 4 string, 5 list or byte list, 6 dict, 7 proc |

### Numbers

| Call | Result |
| ---- | ------ |
| `abs(x)` | keeps Int or Float |
| `floor(x)`, `ceil(x)`, `round(x)` | Int. `round` is half to even: `round(2.5)` is 2 |
| `sqrt(x)`, `log(x)`, `sin(x)`, `cos(x)`, `tan(x)` | Float (natural log, radians) |
| `pow(a, b)` | Int when both are Ints and `b >= 0`, else Float |

### Lists, byte lists and dicts

| Call | Result |
| ---- | ------ |
| `append(xs, v)` | adds to the end in place (list or byte list) |
| `list_repeat(v, n)` | new list of `n` copies of `v` |
| `bytes_repeat(v, n)` | new byte list of `n` copies of `v` (0..255) |
| `to_bytes(x)` | new byte list from a list of 0..255, a string's UTF-8, or a byte list. `to_bytes([])` is an empty one |
| `bytes_copy(src, from, dst, to, count)` | copy bytes between byte lists (may overlap, never grows `dst`, no negative indexes) |
| `dict_keys(d)` | list of keys in insertion order |
| `has_key(d, k)` | Bool; `false` if `d` is not a dict |
| `freeze(d)` | read-only dict (writes raise FrozenWriteError); shallow |

A byte list behaves like a list (index, slice, `for`, `length`,
`append`, `+`, printing) but storing anything other than an Int 0..255
raises (ValueError or TypeError; nothing wraps). Reading gives an Int.
`bytes + bytes` is a byte list; mixing with a plain list gives a plain
list; `[] + b` turns one into a plain list.

### Files

| Call | Result |
| ---- | ------ |
| `read_file(path)` | whole text file as a string. A missing file raises ModuleImportError |
| `file_open(path, mode)` | handle; modes `r rb w wb a ab`. Failure raises ValueError |
| `file_read(h)` / `file_read(h, max)` | rest of the file, or at most `max` bytes: a string, or a byte list in binary mode |
| `file_write(h, data)` | a string, or in binary mode a byte list or list of bytes |
| `file_seek(h, pos)`, `file_tell(h)`, `file_close(h)` | |
| `file_exists(p)`, `is_dir(p)` | Bool |
| `file_size(p)`, `file_mtime(p)` | bytes; ms since 1970. Missing path raises ValueError |
| `read_dir(p)` | sorted entry names, no `.` or `..` |
| `make_dir(p)` | like `mkdir -p` |
| `chmod(p, mode)` | permission bits as an Int (`493` is `0o755`); Windows only checks the file exists |

There is no `write_file`: open, write, close.

### Console and process

| Call | Result |
| ---- | ------ |
| `print(s)` | write a string with no newline (string only) |
| `stdin_readline()` | a line without its newline, or `false` at end of input |
| `stdin_read()`, `stdin_read_bytes()` | all of stdin as a string or a byte list |
| `stdin_set_raw(on)`, `stdin_read_key()` | terminal raw mode; a key as a string or `false` (does not wait) |
| `time_ms()`, `sleep_ms(n)` | |
| `subprocess([cmd, args...])` | runs a program, returns its exit code; cannot start: ValueError |
| `fork()` | Unix fork; ValueError on Windows |
| `pty_spawn(argv)`, `pty_read(fd)`, `pty_write(fd, s)`, `pty_resize(fd, rows, cols)`, `pty_close(fd)` | pseudo-terminals (Unix only, not in JS) |
| `exit(code)`, `exit_with_error(msg)`, `getpid()` | |
| `executable_path()` | path of the running native executable, `false` where there is none |
| `interrupted()` | count of Ctrl-C / SIGTERM since the first call (which takes them over) |
| `random_bytes(n)` | `n` unpredictable bytes from the system, as a byte list |
| `call_builtin(name, args)` | call a builtin by name with a list of up to 5 arguments |

### Network, window, sound

`tcp_listen(host, port)`, `tcp_accept(l)`, `tcp_connect(host, port)`,
`tcp_read(h, max)` (byte list, empty at end), `tcp_write(h, data
[, offset])` (bytes sent), `tcp_close(h)`, `tcp_peer(h)`,
`tcp_nonblocking(h, on)`, `tcp_poll(reads, writes, ms)` →
`[readable, writable]`. Not available in JavaScript output. Details:
[`docs/09-http-server.md`](../09-http-server.md#the-builtins-underneath).

`window_open(title, w, h)`, `window_draw(win, pixels, width)` (one Int
`0xRRGGBB` per pixel, plain list), `window_poll(win)`,
`window_title`, `window_cursor`, `window_close`, `clipboard_get(win)`,
`clipboard_set(win, text)`; `audio_open(rate, channels)`,
`audio_write(a, samples, from)`, `audio_played`, `audio_pause`,
`audio_close`. Linux (X11, PulseAudio protocol) and Windows, on the VM
or built to machine code; programs built through C raise ValueError. Details: [`docs/10-video.md`](../10-video.md).

### Not builtins but special

`panic(msg)` and `raise(msg)` compile to a RAISE instruction. They
cannot be used as values either.

## What OMG does not have

Do not write these; they do not parse or do not exist:

`while` (use `loop`), `else if` (use `elif`), `!` (use `not`), `**`
(use `pow`), `+=` and other compound assignment, `;`, single-quoted
strings, string interpolation or formatting, `x[:n]` (write `x[0:n]`),
slice steps, hex literals (`0xff` lexes as `0` then the name `xff`),
`none`/`null`/`nil` literals, default or variadic parameters, bare
`return`, lambdas, classes, methods on strings or lists (`s.upper()`,
`xs.push()`), `del` or key removal, `switch`/`match`, tuples, sets,
integer-keyed dict literals (`{1: 2}`), a trailing comma in a call.
