# 03 · Language tour

A whirlwind tour of OMG. If you've used Python or JS, most of it will feel
familiar — with a few quirks (declaration vs assignment, the `;;;omg` header,
keywords like `proc` and `facts`).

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
| None    | `none`; also produced when a `proc` falls off the end without `return`. `emit` of `none` prints a blank line. |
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

```omg
alloc x := 5     # introduces a new binding
x := 6           # reassigns the existing binding
x += 4           # compound assignment (now 10)
y := 7           # ERROR: y is not declared
```

Compound assignment (`+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `&=`, `|=`,
`^=`, `<<=`, `>>=`) works on variables, dict attributes (`d.count += 1`),
and indexed slots (`xs[i] += 1`), evaluating the target object and index
only once.

This catches typos. Without `alloc`, a misspelled name like `cont` instead
of `count` would either silently create a new binding or shadow the outer
one. With `:=` requiring prior declaration, the typo errors immediately:

```omg
alloc count := 0
cont := count + 1   # → UndefinedIdentError: cont
```

Use `alloc` once per name per scope. Re-declaring inside a loop body is fine
(each iteration is a fresh scope).

## Output

```omg
emit "hello"        # prints, with newline
emit 42 + 8         # 50
emit [1, 2, 3]      # [1, 2, 3]
```

`emit` is a statement, not a function. It always takes one expression.

## Control flow

```omg
if x > 0 {
    emit "positive"
} elif x < 0 {                     # `else if` also works; newlines before elif/else ok
    emit "negative"
} else {
    emit "zero"
}

loop x < 100 {
    x += 1
    if x % 2 == 0 { continue }     # back to the test
    if x == 51 { break }
}

for item in [1, 2, 3] {            # lists, byte lists, strings, or dict keys
    emit item
}

for i, item in ["a", "b"] {        # (index, item) on lists, byte lists, and strings
    emit f"{i}: {item}"
}

for k, v in {a: 1, b: 2} {         # (key, value) on dicts, in insertion order
    emit f"{k}={v}"
}

if not ready { emit "waiting" }
```

There's no `while`: `loop` is the while. Both `elif` and `else if` work,
and newlines are allowed before `elif`, `else`, and `except`. `for x in xs`
evaluates `xs` once; on a dict `for k in d` iterates its keys in insertion
order, `for k, v in d` yields `(key, value)` pairs, and `for i, v in xs`
yields `(index, item)` on lists, byte lists, and strings. `not` binds
looser than a comparison and tighter than `and`, so `not a == b and c`
is `(not (a == b)) and c`.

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
around as values, returned, and called via the result. Named nested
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
emit count_down(1000000)       # works
```

Three cases are ordinary calls instead, and do use a stack frame each:

- `return f(...)` inside a `try` block. The handler has to stay in place
  while `f` runs, otherwise an error raised by `f` would escape the
  `except` written around it.
- A call through a value: a nested proc (including one calling itself), a
  parameter, or anything held in a variable.
- Any tail call in a program transpiled to JavaScript, which has no
  tail-call elimination.

How deep ordinary recursion can go depends on how the program is run.
The interpreter (`omg foo.omg`) keeps its call stack on the heap and is
limited only by memory. A built executable uses the machine stack,
64 MiB of it on Linux and Windows: several hundred thousand frames
when built to machine code, about 15,000 when built through C (whose
frames are much larger), and under 2,000 through C on macOS, where the
main thread's stack is fixed at 8 MB. JavaScript uses the engine's.
Running out is not a crash anywhere: it raises
`RuntimeError: maximum recursion depth exceeded`, which `try` /
`except` can catch.

## Strings

```omg
alloc s := "hello"
emit length(s)             # 5
emit s[0]                  # h
emit s[:2]                 # he     (omitted start defaults to 0)
emit s[1:4]                # ell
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
emit length(s)             # 5 (not 6)
emit s[1]                  # é
```

Supported string escapes include `\n`, `\t`, `\r`, `\\`, `\"`, `\'`,
`\0`, `\xNN`, `\uNNNN`, and `\u{H...}` (e.g. `"\u{1F600}"`). Prefix a
string with `f` for interpolation (`f"{a} + {b} = {a + b}"`; use `{{`
and `}}` for literal braces). `chr(n)` accepts any Unicode scalar value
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
emit xs[-1]                # 3 (negative indices count from end)
emit xs[:2]                # [1, 2] (`xs[:]` copies the whole list)
emit xs + [4, 5]           # [1, 2, 3, 4, 5] (fresh list)
xs[0] := 99                # in-place mutation
emit xs                    # [99, 2, 3]
append(xs, 4)              # in-place push, amortized O(1)
emit list_pop(xs)          # 4 (in-place pop; optional index arg)
list_truncate(xs, 2)       # in-place shrink to at most 2 items
emit xs                    # [99, 2]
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
emit b[0] + 1              # 256: an element read is an ordinary Int
emit b[1:]                 # [0, 0, 16] (a byte list)
emit to_bytes([1, 2]) == [1, 2]    # true
emit to_bytes("hi")        # [104, 105]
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
emit dict_delete(d, "age") # true (removes in place, preserves order)
emit dict_keys(d)          # [name, email]
for k, v in d {
    emit f"{k}: {v}"
}
```

`d.x` and `d["x"]` are interchangeable; the key is always a string.
`dict_delete(d, k)` removes a key in place and returns `true` if it was
present or `false` if absent (`FrozenWriteError` on a frozen dict).

## Try / except

```omg
try {
    alloc result := 10 / 0
} except err {
    emit "caught: " + err   # caught: ZeroDivisionError: integer division or modulo by zero
}
```

`except` may appear on the same line as `}` or on the next line. `err`
is a string with the formatted error: `"<Kind>: <message>"`.

The error kinds you'll see: `RuntimeError`, `TypeError`, `ValueError`,
`IndexError`, `KeyError`, `ZeroDivisionError`, `AssertionError`,
`UndefinedIdentError`, `ModuleImportError`, `FrozenWriteError`.

**Uncaught** errors print a Python-style traceback to stderr — file,
line, and the chain of `proc` calls that led to the failure — before
the program exits non-zero. Catching with `try`/`except` suppresses the
traceback and binds just the formatted error message to `err`. See
[07-debugging.md → Reading a traceback](07-debugging.md#reading-a-traceback)
for examples.

## Errors

```omg
panic("something went wrong")         # → RuntimeError: something went wrong
raise("bad input")                    # functionally identical to panic
facts x > 0                           # like `assert x > 0` — fails as AssertionError
```

`panic` and `raise` produce the same `RuntimeError: ...` and are catchable
with try/except. `exit_with_error("msg")` prints to stderr verbatim (no kind
prefix) and exits 1; mostly used by `vm.omg`.

## Imports

```omg
import "./modules/math.omg" as math

emit math.is_prime(97)                # true
```

The imported file's top-level bindings become attributes of the alias.
Imports are resolved at compile time and inlined into the bytecode.
Calls through an unconditional, unreassigned, unshadowed top-level
import alias (`math.is_prime(97)`) compile directly to a direct call
with no dict-lookup overhead. Run `omg --check file.omg` to statically
check undefined names and static-module exports/arities without running.

## Built-in functions

The full list, grouped by area. Argument counts in parens.

**Strings & chars**
`length(x)`, `chr(i)` (any Unicode scalar value `0..0x10FFFF`, excluding
surrogates), `ascii(s)`, `str_find(s, sub)` or `str_find(s, sub, start)`
(code-point index, or `-1`), `string_bytes(s)` (a byte list),
`bytes_to_string(bytes)` (a byte list or a list of Ints 0..255)

**Numeric**
`int(x)`, `float(x)`, `floor(x)`, `ceil(x)`, `round(x)`, `abs(x)`, `pow(a,b)`,
`sqrt(x)`, `log(x)`, `sin(x)`, `cos(x)`, `tan(x)`

**Formatting**
`hex(i)`, `binary(i)` or `binary(i, width)`, `float_bits(s)`, `bits_to_float(i)`

**Collections**
`freeze(d)` (makes a dict immutable), `dict_keys(d)`, `has_key(d, k)`,
`dict_delete(d, k)` (in place, returns `true`/`false`),
`append(list, item)` (in place), `list_pop(list)` or
`list_pop(list, index)` (in place, list or byte list),
`list_truncate(list, n)` (in place, list or byte list),
`list_join(parts, sep)` (linear-time join of a list of strings),
`list_repeat(item, n)`,
`bytes_repeat(value, n)` (a byte list of `n` times `value`),
`to_bytes(x)` (a new byte list from a list, a string or a byte list),
`bytes_copy(src, from, dst, to, count)` (a run of bytes from one byte
list into another)

**File I/O**
`read_file(path)` (returns string),
`file_open(path, mode)` (returns int handle), `file_read(h)` (a string,
or a byte list from a binary handle),
`file_read(h, max)` (at most `max` bytes), `file_write(h, data)`,
`file_close(h)`,
`file_exists(p)`, `file_size(p)`, `file_mtime(p)` (ms since 1970),
`is_dir(p)`, `read_dir(p)` (sorted list of names),
`make_dir(p)` (mkdir -p), `chmod(p, mode)` (permission bits; on
Windows it only checks that the file exists)

**Errors**
`panic(msg)`, `raise(msg)`, `exit_with_error(msg)`

**Networking**
`tcp_listen(host, port)`, `tcp_accept(listener)`, `tcp_connect(host, port)`,
`tcp_read(h, max)` (a byte list; empty once the other side has closed),
`tcp_write(h, data)` and `tcp_write(h, data, offset)` (return the bytes
sent), `tcp_close(h)`, `tcp_peer(h)` (`"address:port"`),
`tcp_nonblocking(h, on)` (accept and read then return `false` rather
than wait), `tcp_poll(reads, writes, timeout_ms)` (waits for any of
several sockets; returns `[readable, writable]`).
[09-http-server.md](09-http-server.md) has the details, and a web
server built on them.

**A window**
`window_open(title, width, height)`, `window_draw(win, pixels, width)`
(one int per pixel, `red * 65536 + green * 256 + blue`, scaled to fit),
`window_poll(win)` (`false`, or `["key", name, held]`, `["move", x, y]`,
`["down", x, y, button]`, `["up", x, y, button]`, `["wheel", x, y, turn]`,
`["resize", w, h]`, `["close"]`), `window_title(win, title)`,
`window_cursor(win, shape)`, `clipboard_get(win)`,
`clipboard_set(win, text)`, `window_close(win)`. On Linux and Windows,
in programs run by `omg` or built to machine code.
[10-video.md](10-video.md) has the details, and a video player built
on them.

**Sound**
`audio_open(rate, channels)`, `audio_write(audio, samples, from)`
(16-bit ints; takes what there is room for, returns how many, never
waits), `audio_played(audio)` (moments heard so far: a clock),
`audio_pause(audio, on)`, `audio_close(audio)`. Where the window
works. [10-video.md](10-video.md#sound) has the details.

**Process control**
`interrupted()` (how many times the program has been asked to stop by
Ctrl-C or SIGTERM; from the first call on they are counted instead of
ending it),
`subprocess(argv_list)` (run a child, return its exit code; a program
that cannot be started raises a catchable `ValueError`),
`exit(code)`, `getpid()`, `executable_path()` (absolute path of the
native OMG executable running the program, or `false` when there is
none, as in the browser)

**Reflection**
`type_of(v)`: what kind of value `v` is, as an int: `0` none (what a proc
that returns nothing gives), `1` bool, `2` int, `3` float, `4` string,
`5` list (a byte list too), `6` dict, `7` proc. A number and not a
name, because the programs that need it (an interpreter looking at
every value it handles) ask millions of times a second.

`call_builtin(name, args_list)` — dispatches to another builtin. Used by
the OMG-in-OMG interpreter; rarely useful in user code.

## CLI args

```omg
;;;omg
emit "args: " + args
emit "first: " + args[0]   # the script path or binary
emit "count: " + length(args)
```

`args[0]` is your "argv[0]"; user-supplied args start at `args[1]`. What
exactly `args[0]` is depends on how you invoke the program:

| Invocation                              | `args[0]` is             |
| --------------------------------------- | ------------------------ |
| `rust/target/release/omg foo.omg a b`| `foo.omg` (user-typed)   |
| `bin/omg foo.omg a b`      | a `/tmp/.../a.omgb` tempfile |
| `./foo a b` (after `omg --build`)       | `./foo` (the binary)     |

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
alloc src := read_file("data.txt")
alloc lines := []
alloc start := 0
loop start < length(src) {
    alloc nl := str_find(src, "\n", start)
    if nl < 0 {
        append(lines, src[start:])
        break
    }
    append(lines, src[start:nl])
    start := nl + 1
}
```

### Sort a list (insertion sort, in-place)

```omg
proc sort(xs) {
    alloc i := 1
    loop i < length(xs) {
        alloc j := i
        loop j > 0 and xs[j] < xs[j - 1] {
            alloc t := xs[j]
            xs[j] := xs[j - 1]
            xs[j - 1] := t
            j -= 1
        }
        i += 1
    }
}
```

### Map (no built-in `map()` — write the loop)

```omg
proc map(f, xs) {
    alloc out := []
    for x in xs {
        append(out, f(x))
    }
    return out
}

emit map(proc(x) { return x * x }, [1, 2, 3])   # [1, 4, 9]
```

## Read next

- [04-pipeline.md](04-pipeline.md) — what happens between `.omg` and `./foo`
- [examples/](../examples/) — 19 working programs of varying size,
  from `hello_world.omg` to the spinning ASCII `donut.omg`
