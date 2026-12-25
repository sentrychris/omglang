# How OMG actually runs your script

A developer-oriented walk through what happens when you type
`omg foo.omg`. The high-level pitch is simple ("OMG is written in
OMG") but the moving parts are worth knowing if you're going to hack
on the compiler, the VM or the build.

> This page covers `omg foo.omg`, with no build step. `omg --build`
> turns the same bytecode into an executable;
> [04-pipeline.md](04-pipeline.md) follows a program down that path and
> through the VM. For a one-page map of every part, see
> [`toolchain.md`](toolchain.md).

## The cast

Four pieces of code are involved. All of them are OMG source, and all
of them are inside `bin/omg` as machine code:

| Piece            | Lives in                                   | Job |
| ---------------- | ------------------------------------------ | --- |
| **The driver**   | [`src/omg.omg`](../src/omg.omg)            | Reads the command line, calls the others |
| **The compiler** | [`src/compiler.omg`](../src/compiler.omg)  | Source text to bytecode |
| **The x86-64 back end** | [`src/backends/native-x64.omg`](../src/backends/native-x64.omg) | Bytecode to machine code |
| **The VM**       | [`src/vm.omg`](../src/vm.omg)              | Executes bytecode where machine code cannot be used, and with `--vm` |

The driver imports the others as modules (`import "compiler.omg" as
cc`, `import "vm.omg" as vm`). When `omg` was built, all of them were
compiled together into one executable, and unconditional top-level module
calls (`cc.compile_source(...)`, `vm.run()`) lower directly to `CALL`/`TCALL`
with no dict-lookup overhead.

## Run time: `omg foo.omg`

```text
   ┌─────────────────────────────┐
   │ 1. The driver reads         │
   │    foo.omg into a string.   │
   └──────────────┬──────────────┘
                  │
                  ▼
   ┌─────────────────────────────┐
   │ 2. cc.compile_parts(...)    │
   │    lexes, parses and        │
   │    generates code. Imports  │
   │    are read and compiled    │
   │    into the same program.   │
   │    The result is a list of  │
   │    instructions, a function │
   │    table and a source map,  │
   │    all in memory.           │
   └──────────────┬──────────────┘
                  │
                  ▼
   ┌─────────────────────────────┐
   │ 3. nx.generate_hosted(...)  │
   │    turns them into machine  │
   │    code that uses the       │
   │    runtime `omg` is itself  │
   │    running on.              │
   └──────────────┬──────────────┘
                  │
                  ▼
   ┌─────────────────────────────┐
   │ 4. The code is put into     │
   │    memory and the process   │
   │    starts over with it.     │
   │    From here on it is your  │
   │    program.                 │
   └─────────────────────────────┘
```

One process, no temporary files, nothing else started. The glue is
`run_omg_source` and `run_as_machine_code` in `omg.omg`.

`omg foo.omgb` skips step 2: the file is read and decoded, and step 3
follows.

### Starting over in the same process

An executable that `omg --build` writes has a copy of the runtime in it,
and compiling that copy is most of what a build of a small program costs:
about 100 ms. `omg foo.omg` needs no copy, because the process has a
runtime already, the one the compiler is running on. So the generated
code is only your program's, and its calls lead into the image of `omg`.
Three builtins of the x86-64 runtime do the part that generated code
cannot do for itself (they are reached through `call_builtin` and are not
part of the language; see "Another program" in
[`builtins.omg`](../src/runtime/x64/builtins.omg)):

- `native_image` says where every proc and global of the runtime is. The
  generator writes the table when it builds a program that asks for it,
  which is only `omg`;
- `native_place` finds memory within two gigabytes of the runtime, as far
  as one instruction can reach;
- `native_start` copies the code there, makes it executable and no longer
  writable, gives back the memory the compiler used, sets the stack to
  where it was when the process began, and jumps to the first
  instruction. The runtime's globals are initialised again, as in any
  program that starts.

So `args`, the working directory, standard input and the exit code are
your program's own, and `executable_path()` is `omg`.

The VM takes over when one of these steps is not possible: in an `omg`
that was built through C (macOS, ARM), in the browser, and on a system
that refuses memory for code. `omg --vm foo.omg` asks for it. The results
are the same; [known-issues.md](agents/known-issues.md) lists the few
differences.

### What the VM is

`vm.omg` is an ordinary interpreter: a loop that fetches an
instruction, switches on its opcode and updates an operand stack, an
environment stack and a call stack. Those stacks are OMG lists, so a
program's recursion depth is limited by memory, not by the machine
stack.

The VM does not implement the builtins. When your program calls
`length(xs)` or `read_file(p)`, the VM passes the call on with
`call_builtin(name, args)`, and the builtin that runs is the one in
the runtime `omg` itself was built with. Your interpreted program and
the toolchain share one set of builtins.

### Errors

The compiler stops at the first error and says its line. The driver runs
it inside a `try`, and hands the message to `src/diagnostics.omg`. That
reads the program again, with the place of every token, goes on after
each error at the next statement that starts at the left margin, and
prints every error it finds (up to ten) with its line and a marker:

```
SyntaxError: Unexpected token ')' on line 12 in /path/foo.omg
  12:18 | emit total(a, b) )
        |                  ^
```

The exit code is 1. A compile that goes well pays nothing for this. A
mistake in a name, such as a second `alloc` at the top level, is found
after parsing and only when nothing else is wrong, one at a time.

A runtime error that nothing catches prints a traceback with the files
and lines of *your* program, and the exit code is 1. Machine code finds
them in tables that the generator puts beside the program, the VM in the
source map of the bytecode.

## The other commands

| Command | What happens |
| ------- | ------------ |
| `omg <script.omg>`             | Compile to machine code in memory and run it. |
| `omg <script.omgb>`            | The same from bytecode. |
| `omg --vm <script>`            | Run either of them on the VM. |
| `omg --check <file.omg>`       | Static-check undefined names and static-module exports/arities without running. |
| `omg --compile <in> <out>`     | Compile, write the bytecode to a file. |
| `omg --disasm <file>`          | Compile if needed, print the instructions. |
| `omg --build <in> [<out>]`     | Compile, then hand the bytecode to a back end, which writes an executable. The VM is not involved. |
| `omg --emit-c`, `--emit-js`    | Compile, then write the back end's output as source. |
| `omg` (no args)                | The REPL: each complete chunk you type is compiled and appended to a VM that stays alive between chunks. |

## How fast is it?

`omg` is the compiler and the VM as machine code, and the compiler uses a
byte-list bytecode writer, dict-backed tables, and `O(F log F)` merge sort
(~11× faster than the earlier quadratic writer), so compiling even large
programs takes a fraction of a second:

| What | Time |
| ---- | ---- |
| `omg examples/hello_world.omg` (compile and run) | ~1 ms |
| `omg tools/db/omgdb.omg` (2,900 lines with its modules) | ~27 ms |
| `omg tools/browser/browser.omg` (the largest program here) | ~1.3 s, about half of it machine code |
| Compile `tools/test-all.omg` and the 14 tools it imports | ~40 ms |
| Compile `src/compiler.omg` (~4,600 lines) | ~60 ms |
| Compile `src/omg.omg` and everything it imports (the toolchain) | ~0.1 s |

The program itself then runs as fast as a built one. On the VM it is
slower by a factor that depends on the program: loops of whole numbers
show the biggest gap, 200 to 700 times.

## The compiler compiling itself

The compiler is an OMG program, so it can be given its own source:

```sh
omg --compile src/compiler.omg /tmp/a.omgb
```

Here the compiler runs as machine code. It can also be run
*interpreted*, by asking `omg` to run the driver from source and
passing it the same request:

```sh
omg --vm src/omg.omg --compile src/compiler.omg /tmp/b.omgb
cmp /tmp/a.omgb /tmp/b.omgb && echo byte-identical
```

Now the VM is interpreting the driver and the compiler (about thirty
seconds instead of a tenth of one), and the two outputs must be the
same file. One compiler, executed two different ways, by a back end
and by the VM, has to reach the same answer for a ~4,600-line input.
`tests/parity.sh` checks it on every run.

The bigger version of the same check is the build itself.
`scripts/build.sh` has `omg` build `src/omg.omg` into a new `omg`, and
that one build it again; a third round must produce the same bytes as
the second. See [02-architecture.md](02-architecture.md#the-fixed-point).

### Evolving the compiler

Because `omg` is built by the `omg` before it, the compiler's own
source may only use what the checked-in binary already understands.
New syntax or a new builtin goes in in two steps: first make the
compiler, the VM and the back ends accept it, rebuild, and commit the
new `bin/`; then start using it inside `src/`.
[05-extending.md](05-extending.md#the-bootstrap-rule) has the details.

## Where this came from

Until the machine-code back end existed, this page described a
different arrangement. A runtime written in Rust held a Rust VM and a
second, Rust-written compiler; the OMG compiler ran on that VM as
embedded bytecode, and the two compilers were required to produce
identical bytes for every input. That runtime is still in
[`rust/`](../rust/), frozen, and its README describes how it works and
how to rebuild OMG from it. Nothing on this page depends on it any
more.

## Things this design lets us do

**Test the compiler by running it.** Every `omg <script>` exercises
the compiler, and every rebuild of the toolchain has it compile
itself. The programs in `examples/`, `tools/` and `tests/conformance/`
form a corpus it is asked to produce bytecode for, and each of them
is then run every way there is.

**Check implementations against each other.** The VM, the
machine-code back end, the C back end and the JavaScript back end all
consume the same bytecode and enforce the same semantics: NUL-safe
UTF-8 strings (including length-tracked `OmgStr` in C), full Unicode
`chr`/`ascii`, checked 64-bit integer overflow, x64 `try`/`except`
managed-frame unwind cleanup, and the full builtin set (`list_pop`,
`list_truncate`, `dict_delete`, `str_find`, `list_join`, and the rest).
A bug in one of them shows up as a disagreement with the other three,
not as silent mis-execution.

## History of the implicit-return bug

Worth recording because it took the SSG to surface and would have
silently corrupted any program that called a void proc inside an
expression.

Before the fix, the compiler emitted a single `Ret` opcode at the end
of a `proc` body. The VM's `Ret` handler takes whatever happens to be
on top of the operand stack and treats it as the return value. For a
proc that called `return expr`, that's correct: the explicit `return`
already pushed the result.

For a proc with no explicit return, the implicit `Ret` instead popped
*whatever the caller left on the operand stack before the call*. Most
of the time this didn't matter, because most call sites push the
function's args then immediately consume the return value, so the stack
height is back to where it was. But this pattern broke it:

```omg
xs := xs + [void_proc()]
```

Bytecode for `xs + [void_proc()]`:

```
Load("xs")           ; stack: [xs]
Call("void_proc")    ; stack: [xs] (callee enters)
                     ;   inside the callee, with no explicit return,
                     ;   the implicit Ret pops xs and returns IT
                     ;   — leaving the operand stack empty
                     ; back in caller, expecting [xs, return_value]
BuildList(1)         ; pops one — there's nothing — VmInvariant
```

Fix: emit `PushNone + Ret` for the implicit-return path, so the
implicit `Ret` always pops a real value.

The bug had been latent for the entire life of the language — it just
didn't trigger because no example or tool happened to use a void proc
inside an expression. The SSG was the first program that did.

## Files to read if you're hacking on this

- [`src/omg.omg`](../src/omg.omg) — the driver: argument handling,
  `run_omg_source`, `run_as_machine_code`, the REPL, `--build`.
- [`src/compiler.omg`](../src/compiler.omg) — the compiler. Walk it
  top to bottom: lexer → parser → code generator → bytecode writer.
- [`src/vm.omg`](../src/vm.omg) — the VM: decoder, `step_inner`
  (the dispatch loop), error handling.
- [`src/bytecode.omg`](../src/bytecode.omg) — the `.omgb` format as
  the back ends read it.

If you change anything in `src/`, run `scripts/build.sh` and
`tests/run.sh` before committing.
