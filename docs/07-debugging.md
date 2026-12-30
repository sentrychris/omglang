# 07 · Debugging

When OMG isn't doing what you expect. Diagnostic tools first, common
problems second.

## Tools at each stage

| Stage         | How to peek                                          |
| ------------- | ---------------------------------------------------- |
| Source        | `cat foo.omg`                                        |
| Static check  | `omg --check foo.omg`                                |
| Tokens / AST  | (no dump tool yet — read the parser if needed)       |
| Bytecode      | `omg --disasm foo.omgb` (or `foo.omg`)               |
| The same program another way | `omg foo.omg` against `omg --build foo.omg`, `--target c`, `--emit-js` |
| C source      | `omg --emit-c foo.omg foo.c`                         |
| JS source     | `omg --emit-js foo.omg foo.js`                       |
| Line by line | F5 in VS Code, or `omg-debug foo.omg`                |
| Native binary | `omg --build --debug`, then gdb or perf; strace      |
| Where the time goes | `omg --profile foo.omg`                        |
| What never ran | `omg --cover foo.omg`, `omg --test --cover`         |

The most useful tool is the second-last idea in that table turned into
a habit: **run the program another way**. There are four ways to run
any OMG program, they share one compiler, and they are required to
agree. If two of them disagree, the bug is in one of the back ends or
runtimes and you already know which side to look at. If they all agree
with each other and not with you, the bug is in the program or in the
compiler.

### Static checking

Before running a program, run the static checker:

```sh
omg --check foo.omg
omg --check .               # all programs in this folder and those in it
```

`--check` lexes, parses, and analyzes the entry file and every imported
module without executing anything. It finds what a compile finds (syntax
errors and names that nothing declares) and wrong argument counts of
procs in modules.

Then it looks at the kinds of values, and reports a line that cannot be
right:

```
File "shop.omg", line 12: argument 2 of add() must be Int, not String
File "shop.omg", line 15: `-` does not work for List and Int
File "shop.omg", line 21: Basket has no field or method 'totl' (did you mean 'total'?)
```

It follows every value through the whole program, from the line that makes
it through calls, fields, lists and dicts to the lines that use it, in all
files together. Types need not be written for that. In this program, two
lines are reported:

<!-- omg: wrong -->
```omg
class Basket {
    proc init() { self.items := [] }
    proc add(name, price) { append(self.items, {name: name, price: price}) }
}
proc total(basket) {
    alloc sum := 0
    for item in basket.items { sum += item.prize }     # nothing puts 'prize' into this dict
    return sum
}
alloc b := Basket()
b.add("tea", 3)
b.add("milk")                                          # add() takes 2 arguments, not 1
emit total(b)
```

What it says is worth reading: the line fails each time it runs (or it puts
something into a `[Int]` that is no Int, which nothing tests later). It says
nothing about a line that can be right for one of the values that get there,
about a field that only some of the objects have, about what comes from files
and other programs, and about a proc that this program never calls. To have a
proc looked at that nothing calls yet, write [types](03-language-tour.md#types-where-you-want-them)
for its parameters. In a file that is imported, a line behind a test may be
meant for other programs, so less is said there.

A proc that promises a result (`proc place_of(x, all): Int`) has to come to a `return` whatever
happens. When it can get to its end, as when a loop has found nothing, that is reported too:

```
File "shop.omg", line 30: the result of place_of() must be Int, but it can end without a return
```

`--check` knows that `loop true` without a `break` has no end, and which procs only raise an error. Where
you know better, write what you know at the end: `raise("ValueError", "no such unit")`. After a
`match` without `else` whose cases all return it says nothing.

It also names the lines that use something which will go away, and what to write
in its place. That is no mistake: the program works, and `--check` ends with 0.

```
File "shop.omg", line 9: list.min_val: Outdated since 0.4.0: use list.min(xs).
```

Nor is a line that does nothing, but then the program does something else than it seems to:

```
File "shop.omg", line 3: a value alone does nothing: 'return' gives it back, 'emit' shows it
File "shop.omg", line 7: total is not called here: 'total()' does it
File "shop.omg", line 12: list.sort changes nothing, it gives a new list: 'names := list.sort(names)'
```

It also finds a list whose rows are all the same list. `list_repeat(row, 3)` puts `row` in three times and
makes no copies, so `board[0][0] := 1` changes them all. `[[0, 0, 0] for _ in 0..3]` makes three.

A syntax error comes with its line, the column (`12:18` is line 12,
column 18, counted in characters) and often a hint. Errors further down
are shown as well, so that one run is enough to mend several. When a `}`
is missing, look at the second marker: it points at the `{` that was
left open, judging by how the lines are indented.

### Going through a program line by line

`omg-debug` runs a program and stops where you say
([tools/debugger](../tools/debugger/README.md)). It is there on OMG OS; elsewhere
build it once:

```sh
omg --build tools/debugger/debug.omg omg-debug
omg --build --raw tools/debugger/raw/trace.omg omg-trace     # Linux on x86-64 only: beside it, or in PATH
```

```
$ omg-debug shop.omg
<top-level>, shop.omg:15
=>    15  alloc b := Basket()
(omg-debug) break total
1: shop.omg:9
(omg-debug) go
Breakpoint 1: total, shop.omg:10
=>    10      alloc sum := 0
(omg-debug) basket.items
[{name: "tea", price: 3}]
(omg-debug) next 2
=>    12      return sum
(omg-debug) sum
3
```

`next`, `step`, `out` and `go` go on, `vars` and `where` show the variables and the
calls, and an expression by itself shows its value. When nothing catches an error, it stops
where that happens, with all variables still there. `help` lists the rest, and so does its
[help page](../tools/help/pages/en/commands/omg-debug.md).

In VS Code, with [the extension](../vscode/README.md#debugging), it is F9 for a breakpoint and
F5 to start. The extension looks for `omg-debug` beside `omg`; in this repository it finds the
source, and nothing has to be built. Other editors use the same through `omg-debug --dap`.

On Linux on x86-64 and on OMG OS the program runs as machine code. On Windows, macOS and Linux
on ARM the bytecode interpreter runs it, with the same commands and the same stops; it is slower then,
some hundred times where it only computes. `--vm` asks for that anywhere, and is worth it for a condition
that is worked out very often, for calling a proc of the program while it stands
(`basket.total()`), and for giving a variable a new list or text.

### Disassembling bytecode

```sh
omg --compile foo.omg foo.omgb
omg --disasm foo.omgb
# Or feed a .omg directly — disasm runs the compiler in-process:
omg --disasm foo.omg
```

You'll get the function table at the top, then the linear instruction stream:

```
# functions
FUNC __mod_1__add (a, b) @ 89
FUNC __mod_1__multiply (a, b) @ 101
# code
0000  PushInt(7)
0001  StoreLocal("x")
0002  Load("x")
...
```

Each line is `<pc>  <opname>(<args>)`. If your program is misbehaving,
disasm is usually the first place to look.

### Looking at a machine-code executable

Every executable for Linux and macOS has the names of its procs in it: `gdb -p`
(`lldb -p` on macOS) shows who called whom in a program that hangs, `perf report` or
Instruments where the time goes, and `nm foo` lists them. Your procs are `omg:add` there, those of the
runtime `rt_add`. That is about 90 KB for `omg` itself, with its 2,300 procs;
`strip foo` takes it away again.

`omg --build --debug` (or `-g`) puts debug information into an
executable for Linux, macOS and Windows: which code belongs
to which line, where the variables are, how to find the way back from any
instruction, and for Windows the names of the procs too. The code is the same as without, and nothing of
it is loaded when the program runs; the file is larger by about a third
for a small program.

```sh
omg --build --debug foo.omg foo
gdb -x scripts/gdb-omg.py ./foo   # lines, variables, calls
perf record -g ./foo              # then: perf report
objdump -dl foo | less            # the machine code, with lines
strace ./foo                      # every system call the program makes
```

In gdb, name a proc or a line and go on from there:

```
(gdb) break add
(gdb) run
Breakpoint 1, add (a=1, b=10) at foo.omg:18
18          alloc sum := a + b
(gdb) bt
#0  add (a=1, b=10) at foo.omg:18
#1  0x0000000000401abf in walk (n=5) at foo.omg:34
#2  0x0000000000400a5e in <top-level> () at foo.omg:40
#3  0x0000000000400108 in _start ()
(gdb) print names
$1 = ["Ada", 3, 2.5, true, none, [1, [2]]]
```

`next`, `step`, `finish`, `up`, `info locals` and `info args` work as in
a C program. A method is `break 'Dog.speak'`. The rest of what to know:

- [`scripts/gdb-omg.py`](../scripts/gdb-omg.py) is what shows values as
  in the source. Without it gdb shows their parts, `{kind = Int, int = 1}`,
  and `print names.list->items[2]` looks into them.
- A variable of the top level that no proc uses belongs to `<top-level>`:
  from inside a proc, go `up` to there before `print` finds it.
- gdb reads expressions as C, on the parts: write `total.int == 3` in a
  condition, not `total == 3`. Assigning to a variable is not safe:
  nothing counts the reference, and a loop may have a copy in a register.
- `return f(x)` replaces the frame of the proc that says it, so that proc
  is missing from the calls.
- The runtime's procs have names (`rt_add`) and no lines. perf shows
  yours as `omg:add`.
- A global of an imported module has its plain name if no other has it.
- On another computer, or for ARM in the emulator:
  `qemu-aarch64 -g 1234 ./foo` waits for `gdb-multiarch ./foo` with
  `target remote :1234`, and then it is `continue` in place of `run`.
- On Windows it is the same with a gdb that has Python in it, which the
  toolchains of MinGW-w64 bring along (WinLibs, MSYS2). Visual Studio and
  WinDbg do not read this kind of debug information. It has been tried with
  gdb for Windows on programs in Wine, not on Windows itself.
- `step` at `a + b` goes to the next line and not into the runtime, whose
  procs have names and no lines.
- `omg --build --steps` is `--debug` for going from line to line: every
  variable is in its place at every line, and says `(not set)` as long as it
  has no value. A debugger can give it another one, also when the program
  itself never does. For that the code keeps nothing in registers and takes
  nothing for certain; it is 1 to 3.5 times as slow. With `--debug` alone it is
  the code that would run without, so a variable can have an old value or none
  in it there.
- On macOS the debugger is lldb, which comes with Apple's command line tools
  (`xcode-select --install`), and what shows values as in the source is
  [`scripts/lldb_omg.py`](../scripts/lldb_omg.py). The words are a little different,
  and lldb works like this on Linux too:

  ```
  $ lldb -O "command script import scripts/lldb_omg.py" foo
  (lldb) breakpoint set -s foo -n add
  (lldb) run
      frame #0: 0x0000000100001bbb foo`add(a=1, b=10) at foo.omg:18
  -> 18           alloc sum := a + b
  (lldb) bt
  (lldb) frame variable
  (lldb) target variable names
  ```

  `-s foo` keeps lldb from stopping in the libraries of macOS as well, many of
  which have procs with short names like `add`. A method is `Dog.speak`.
- `--target c` has its own way: [below](#inspecting-generated-c).

`strace` is the quick one. An executable built by `omg` makes its
system calls itself, so the trace is exactly what the runtime did:
which file it tried to open, what it wrote, how it exited.

The code is laid out with the entry code first, then the program's
procs, then the runtime procs it uses. In practice, when a built
program misbehaves and the interpreted one does not, it is often quicker
to shrink the program (see [Crashes](#crashes-segfaults-asserts)) than to
read disassembly.

### Inspecting generated C

The C route gives you something readable for the same bytecode:

```sh
omg --emit-c foo.omg /tmp/foo.c     # a .omgb works as input too
less /tmp/foo.c
```

The runtime header is at the top (a few thousand lines) — skip past
it. Each generated proc starts with:

```c
static Value omg_pN(Value *captured, int cap_count, int argc,
                    Value omg_a0, Value omg_a1, ...) {
```

Each bytecode instruction is a small block — usually a `{ ... }` scope
that pops, computes, and pushes. There are no per-instruction comments in
the generated C, so to map a C line back to a bytecode op, run `--disasm`
in parallel and match patterns by hand. A program built with
`--target c` has symbols, so `gdb`, `valgrind` and `perf` all work on
it in the usual way.

## Common errors and what they mean

### Reading a traceback

Every uncaught runtime error prints a Python-style traceback to stderr:

```
Traceback (most recent call last):
  File "/abs/path/main.omg", line 17, column 6, in <top-level>
    emit outer()
         ^^^^^
  File "/abs/path/main.omg", line 13, column 25, in outer
    return "result: " + middle([])
                        ^^^^^^
  File "/abs/path/main.omg", line 8, column 18, in middle
    alloc got := inner(xs, 5)
                 ^^^^^
  File "/abs/path/main.omg", line 4, column 14, in inner
    return xs[at] * 2
             ^
IndexError: index 5 out of range for length 0
```

Frames are listed most-recent-call-*last* (Python convention). The
final `File ... in <fn>` line is the call site where the error fired;
the lines above it are the chain that led there. Names show the
**bare** source name — `__mod_N__` module-mangling is stripped for
display.

`omg foo.omg`, `omg --vm` and `omg --test` show the line of the source under
each place, as it is in the file at that moment (a line of more than 160 bytes
is cut). Where there is no such file any more, only the places are shown.

Of more than 40 calls the traceback shows the 20 outermost and the 20 innermost,
with `... 963 more calls ...` between them. That is what recursion without an end
looks like.

A program that was built, a `.omgb` and generated C and JavaScript name
their files from the folder of the program's own: `main.omg`,
`../lib/shapes.omg`, `std/json.omg`. So they do not tell others where they
were made, and are the same bytes whoever builds them. They show no source either.
`omg --build --debug`
keeps whole paths, by which gdb finds the files.

A few quirks:
- **Tail calls** (`return foo(...)`) reuse the caller's frame slot, so
  TCO chains collapse to a single frame with the innermost callee's
  name. Match this against Python's missing trampoline frames if you
  expected to see all of them.
- **Caught exceptions** print no traceback — only the final, uncaught
  one does. The trace itself goes to stderr, so `... 2>/dev/null`
  hides it while preserving any `emit` output.
- **Errors that go on** show where they began, also when they came through
  `finally`, past an `except` for other kinds or were raised again with
  `raise()`. `raise(err)` makes a new error, whose trace begins there.
- **`traceback()`** in an `except` block gives the same places as a text, from the proc
  with the `try` on, for a log or a message.
- **REPL chunks** show `File "<repl>", line N, column M` — `<repl>` is a
  placeholder because the chunk wasn't read from disk.
- **Empty source map** (hand-built bytecode) falls back to a bare
  `Kind: message` line with no `File ...` prefix.

### What was probably meant

Errors that a typing mistake or a habit from another language leads to end with
what was probably meant:

```
UndefinedIdentError: totel (did you mean 'total'?)
UndefinedIdentError: result (a new variable is made with alloc result := ...)
UndefinedIdentError: json (missing: import "std/json.omg" as json)
KeyError: Basket has no field or method 'totl' (did you mean 'total'?)
TypeError: a List has no field or method 'push' (it is written append(xs, value))
```

It is a guess: a name that differs only in capitals and `_`, or by one letter or
two that have changed places. For names that nothing declares it is said before the
program begins. For fields, methods and keys only an error that nobody catches has it, from machine
code and the interpreter; C and JavaScript give the error without it.

### `UndefinedIdentError: foo`

There are two of these.

Before the program begins, like a syntax error, with the line and a mark under the name:
nothing declares `foo` anywhere it could be seen from.

```
UndefinedIdentError: totel (did you mean 'total'?) on line 12 in /tmp/shop.omg
  12:10 |     emit totel
        |          ^^^^^
```

- A typo in the name
- `foo := value` (assignment) instead of `alloc foo := value` (declaration)
- A missing `import`, or `module.foo` where the module has no `foo`

All such names of the program and its modules are shown at once, also those in lines that
would never run. To ask whether a module has a name, because the program is to run with
an older version of it too, write `str.newer ?? older`.

While the program runs, with a traceback: `foo` is declared, but has no value yet. It is
read above its `alloc`, or the `alloc` is in an `if` that was not taken.

### `SyntaxError: 'foo' is used in a nested proc before the enclosing proc declares it`

A nested proc captures the variables that exist where it is written.
`foo` is declared by the enclosing proc, but further down, so the
closure could never see it. Move the `alloc foo` (or the sibling
`proc foo`) above the nested proc.

### `RuntimeError: maximum recursion depth exceeded`

The program ran out of native stack. It is catchable. Machine code has a
64 MiB stack, good for several hundred thousand nested calls; the VM
(`omg --vm`) keeps its frames on the heap and has no such limit. To go
deeper, turn the recursion into a loop or a tail call (`return
f(...)` replaces the frame instead of adding one).

### `builtin 'foo' ...` errors, or `UndefinedIdentError: foo`, for a builtin you just added

One of the places a builtin has to be registered was missed: the
compiler's allowlist (`cc_builtins` in `compiler.omg`), the runtime's
`rt_bi_init` table, or one of the back ends. Which symptom you get
depends on which. [05-extending.md](05-extending.md) lists all of
them under "Adding a new builtin".

### `KeyError: Key 'foo' not found`

You did `dict["foo"]` (or `dict.foo`) on a dict that doesn't have that key. For an
object it is `KeyError: Shape has no field or method 'foo'`.

When it is all right that the key is missing, say what to take then:
`dict["foo"] ?? 0`. Only the last step may be missing.

If this happens during *code generation* (`omg --build` or `--emit-c`
errors out with this), it usually means the back end doesn't recognize
an instruction or builtin in the bytecode. Run `--disasm` to see what's
there.

### `TypeError: a String and an Int have no order`

`<`/`<=`/`>`/`>=` only work on numbers (any of int/float) and on string-vs-string.
Comparing a string with a number, or any other type combination, errors.

### `TypeError: an Int has no length and nothing to go through`

`length(5)`, or `for x in 5`. A range is written `for i in 0..5`.

### `ZeroDivisionError`

Self-explanatory. Catchable with try/except if you'd rather handle than crash.

### `IndexError: index N out of range for length L`

List/string index past the end (or negative beyond `-len`).

### `AssertionError: assertion failed`

A `facts` statement evaluated to false.

### Errors from `omg --build` itself

A message starting `native-x64:` means the back end met bytecode it
could not translate. For your own programs that is a bug in the back
end; report it with the program. For the runtime's source
(`src/runtime/x64/`) it usually means raw-mode rules were broken: a
list, a `try`, an unknown `__name`, or a proc with 500 or more locals.

With `--target c`, if `cc` emits a warning it's almost always a false
positive, and `-w` suppresses them. If `cc` actually *errors*, that's
a bug in `native-c.omg` or `omg_rt.h` — the generated C should always
compile cleanly. To get cc's stderr:

```sh
omg --emit-c foo.omg /tmp/foo.c
cc -O2 /tmp/foo.c -o /tmp/foo -lm   # no -w; see all warnings
```

## Output mismatches

> "It runs, but the built program prints something different."

### First: confirm it's actually different

```sh
omg --build foo.omg /tmp/foo
diff <(omg foo.omg 2>&1) <(/tmp/foo 2>&1)
```

Both must produce identical output for any program. Add the third
opinion to see which side is wrong:

```sh
omg --build foo.omg /tmp/foo_c --target c && /tmp/foo_c
omg --emit-js foo.omg /tmp/foo.js && node /tmp/foo.js
```

### Likely causes

- **A real difference between runtimes.** Each runtime implements the
  builtins separately. Reduce the program to the one call that
  differs; that is the bug report, and the line to add to
  `tests/conformance/`.
- **Float formatting**: all runtimes print the same text for the same
  number: the fewest digits that read back exactly. `pow`, `log` and the
  trigonometric functions can differ in the last digit between the
  machine-code runtime (x87), a C library and a JavaScript engine.
- **Path resolution**: relative paths get joined with `current_dir`. If
  the program runs from a different cwd in one path vs the other, paths
  resolve differently. See [06-runtime.md#file-io-and-path-resolution](06-runtime.md#file-io-and-path-resolution).
- **`args[0]`**: under `omg foo.omg` it is the absolute path of
  `foo.omg`; in a built executable it is the path the executable was
  started with.

## Crashes (segfaults, asserts)

A segfault in a built program is a bug in a back end or its runtime,
never in your program: OMG code cannot touch memory directly.

### Reproduce minimally

Cut the program down until the crash disappears, then add back the
smallest piece that reintroduces it. Run each step interpreted too
(`omg --vm foo.omg`), and with `--target c` if you have a C compiler: a
crash that happens only one way points at that back end.

### In the machine-code runtime

Most crashes there come from reference counts:

- a value used after its last count was given back (use-after-free),
- a count given back twice,
- a runtime proc that kept an argument without taking a count.

gdb on a program built with `--debug` says which runtime proc it died
in and which line of the program led there. `strace` shows whether that
was in the middle of a system call or between two. For a bug in a runtime proc, the fastest probe is
often a temporary `os_die("got here")` in the raw-mode source and a
rebuild, which takes a fraction of a second.

### In a C build

The same mistakes have C names:

- Missing `omg_inc` after pushing an existing value (use-after-free)
- Forgetting `omg_dec` on a popped-and-discarded value (slow leak, then OOM)
- Using `=` instead of `omg_assign` for STORE (leaks the previous occupant)

Run under valgrind:

```sh
omg --build foo.omg foo --target c
valgrind --error-exitcode=1 ./foo
```

## What never ran

`omg --cover` runs a program as `omg` does and says which of its statements never ran. With `omg --test --cover`
that is about all tests together, so it shows what none of them looks at:

```sh
omg --cover foo.omg [args...]
omg --test --cover [path...]
```

```
  ran  statements  file
  60%         3/5  main.omg
                   never ran: 7-8
  83%       10/12  parts/area.omg
                   never ran: 3:33, 11
  76%       13/17  all 2 files
```

- `7-8` are lines of which no statement ran, with what stands between them. `3:33` is the statement at column 33 of line
  3, where another statement did run: in `if shape.kind == "circle" { return 1 }` the `return`.
- Declarations are not counted, and neither is what can never run, as in `if false { ... }`.
- The standard library is left out (`--std` takes it in), and so are packages of others and, with `--test`, the
  test files.
- `--at-least 80` makes `omg` fail when less than 80 percent ran, for scripts.
- `--lcov FILE` writes the lines in the format of lcov, which editors (Coverage Gutters in VS Code) and services such as
  Codecov read.

The report of `--cover` goes to standard error, and the exit code is the program's. It works on the interpreter
(`omg --vm --cover`) too. A high number says that lines ran, not that somebody checked what they did.

## Performance

### Measuring

`omg --profile` runs a program as `omg` does and says where the time
went, when it is over or stopped with Ctrl-C. It works on Linux and
Windows on x86-64, and needs no other program:

```sh
omg --profile foo.omg [args...]
```

```
0.217 s of the processor in 0.224 s, 885 samples

   self  with calls  proc
  61.3%       61.3%  shortest  (foo.omg:14)
  30.5%       38.1%  load  (foo.omg:3)

   self  line
  40.2%  foo.omg:19  if dist[k] < best and not done[k] {
  ...

   time  in the runtime, for
   9.6%  has_key
   7.6%  read_file
```

- **self** is the time in a proc's own code and in the runtime for it:
  `append`, `has_key`, comparing texts, giving memory back. **with calls**
  adds the procs of your program that it called.
- A proc that ends in `return other(...)` hands over to it, so `other`
  counts as called by the caller of the first.
- The third table takes the runtime's part of that and says for what.
- Only time of the processor counts, not what the program waited for a
  file, a network or a `sleep_ms`. A program that does very little at a
  time between two waits is hard to place; what cannot be placed is given
  as a sum at the top.
- The program is asked every millisecond, at first four times as often.
  In a run of a tenth of a second the figures are good to a few percent
  of the whole, in a longer one to less.
- A line of the source can stand for the one next to it: the processor
  is asked between two instructions and works on several at a time.

The report goes to standard error, and the exit code is the program's.
`omg --profile --stacks out.txt foo.omg` also writes every stack of
calls with its time in microseconds, one in a line, which
[speedscope](https://www.speedscope.app) and `flamegraph.pl` turn into a
picture.

For how long a finished program takes, build it and use `time ./foo` or
`perf stat ./foo`. Compare two versions by the best of several runs.

Where the time goes in a built program:

- Calls into the runtime: string building, dictionaries (attribute
  access included), slices, indexing anything but a list by a number
- Reference count updates
- `emit` (formatting and a system call per line; don't `emit` in hot loops)

Integer arithmetic, shifts, comparisons, local variables, reading and
writing the elements of a list of numbers, and calls between your own
procs are compiled in line and are cheap.

### Common perf wins

| Pattern                    | Better                                  |
| -------------------------- | --------------------------------------- |
| Lots of `emit` in a loop   | collect lines in a list, `list_join(lines, "\n")`, emit once |
| Deep recursion             | rewrite as `loop` if the call isn't tail-recursive |
| Tail-recursive function    | already optimized — make sure the recursive call is the last thing in the function |
| A dict used as an array    | use a list: a dict looks each key up |

### The toolchain no longer rebuilds to the same bytes

```
$ tests/rebuild.sh
  ✗ a second rebuild is byte-identical
```

`omg` building its own source did not reproduce itself. Something in
the chain compiler → back end → runtime now behaves differently when
built by itself than when built by its predecessor. To find it:

```sh
scripts/build.sh && cp bin/omg /tmp/omg-a
scripts/build.sh && cmp bin/omg /tmp/omg-a
```

If they differ, compare the two compilers on one input, which narrows
it to the compiler or to the back end:

```sh
/tmp/omg-a --compile src/compiler.omg /tmp/a.omgb
bin/omg    --compile src/compiler.omg /tmp/b.omgb
cmp /tmp/a.omgb /tmp/b.omgb && echo "the compiler is fine: look at the back end"
```

A frequent cause is anything that depends on the order of a dict's
keys, or on an address.

### `bin/omg` is broken and cannot rebuild itself

`bin/` is checked in, so the previous toolchain is one command away:

```sh
git checkout HEAD -- bin/
scripts/build.sh
```

`build.sh` only replaces `bin/omg` after both stages of the build have
succeeded, so this is rarely needed.

## When to ask

- Output mismatch between two ways of running, with a small repro: file an issue.
- `cc` warning that looks legit: file an issue.
- Anything that says `VmInvariant`: definitely a bug, file an issue.
- "How do I do X in OMG": [03-language-tour.md](03-language-tour.md) first;
  if you can't find it there, check the [examples/](../examples/) directory.

## See also

- [05-extending.md](05-extending.md) — when the bug is "missing feature"
- [06-runtime.md](06-runtime.md) — when the bug is in a runtime
