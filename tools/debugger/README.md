# The debugger: omg-debug

Runs a program written in OMG and stops where you say, to show what is in its
variables. It is itself written in OMG and uses no gdb.

```sh
bin/omg tools/debugger/debug.omg hello.omg          # from this repository
bin/omg --build tools/debugger/debug.omg omg-debug  # or as a program
bin/omg --build --raw tools/debugger/raw/trace.omg omg-trace   # beside it, or it is built each time
omg-debug hello.omg
```

On OMG OS both are there. It works on Linux and OMG OS on x86-64. Elsewhere
the ways of [docs/07-debugging.md](../../docs/07-debugging.md) remain.

## What it can do

`help` lists the commands, [its help page](../help/pages/en/commands/omg-debug.md) explains
them. In short: `break 12`, `break total if n > 3`, `log 12 n is {n}`, `next`, `step`, `out`,
`go`, `until 20`, `where`, `up`, `vars`, and any expression by itself. `x := 5` changes a
variable. It stops at an error that nothing catches, before the calls that led to it are gone.

Expressions are OMG: operators, slices, f-strings, comprehensions, `is`, fields and
items, and those builtins that only look. What they cannot do:

- call a proc or a method of the program, or make an object of its classes
- put a new text, list or dict into a variable: only a number, `true`, `false`, `none`,
  or something that the program has already
- run a program for macOS, ARM or Windows, or one on the bytecode interpreter

A program that it has started can start others: those run by themselves and are
not looked at.

## For an editor

`omg-debug --dap` speaks the
[Debug Adapter Protocol](https://microsoft.github.io/debug-adapter-protocol/) through
stdin and stdout. What an editor gives with `launch`:

| Name | What |
| ---- | ---- |
| `program` | the file, `.omg` or built with `omg --build --steps`. It has to be there |
| `args`, `cwd`, `env` | as usual. `none` (`null`) for a name in `env` takes it out |
| `stopOnEntry` | `true`: stand before the first line |
| `console` | `internalConsole`: what the program writes comes as `output` events. `integratedTerminal`, `externalTerminal`: it runs in a terminal of the editor |
| `library` | `true`: a step goes into the standard library, too |
| `output` | where the built program goes and stays, for one that looks for files beside itself |

With `attach` it is `program` and `processId`.

One request is our own: `omg/input` with `text` and, for the end of input, `end: true`
is what the program reads from stdin in `internalConsole`.

For Neovim with nvim-dap:

```lua
local dap = require("dap")
dap.adapters.omg = { type = "executable", command = "omg-debug", args = { "--dap" } }
dap.configurations.omg = {
  { type = "omg", request = "launch", name = "This file", program = "${file}", cwd = "${workspaceFolder}" },
}
```

This has not been tried in Neovim. In VS Code [the extension](../../vscode/README.md#debugging)
does all of it, tried in a real one by [a script](../../vscode/test/real/try.mjs); the tests
here are an editor of their own ([tests/debugger](../../tests/debugger/README.md)).

## How it works

```
debug.omg   the command: options, a line to type in
talk.omg    commands of a person, and the answers     dap.omg   the same for an editor
session.omg breakpoints, steps, errors, frames, variables
express.omg expressions          values.omg   values in the memory of the program
source.omg  which statement a line belongs to, what a `try` catches
tables.omg  the debug information in the program (ELF, DWARF)
machine.omg registers, memory, going on
raw/trace.omg  omg-trace: a small program in raw mode that holds the other one with ptrace
```

**The program.** `omg --build --steps` makes it: `--debug`, and every variable has its place
in memory at every line, with its kind
([ADR 65](../../docs/adr/0065-a-debugger-of-our-own.md)).

**omg-trace.** OMG has no name for ptrace, and what holds a program has to be its
parent or get leave from the system. So a program of 9 KB does that, and talks
with the debugger through a socket: records of five words, answers in the same order, news in
between. One question and answer take about 50 millionths of a second. When the debugger
dies, the program that it had started ends, and one that it had only taken hold of runs on:
omg-trace remembers what was there before a breakpoint, and puts it back. (Only `kill -9` of
omg-trace itself leaves them in it, and the program ends at the next one.)

**Steps.** Nothing goes one instruction at a time, which would make the program a
hundred thousand times slower. For `next` there is a breakpoint at the beginning of every
statement of the proc, and the address on the stack that it goes back to is replaced by one
where no program can be, so that its end is noticed. If the proc calls itself, the
breakpoints go away until that call is back. A proc that ends with a call (`return f(x)`) leaves
its frame to the other one, and with more or fewer arguments the address to go back to moves: so
it is looked for around where it was. `next` at such a `return` goes on to whoever called the
proc, as at any other, or to the first statement of the same proc if it goes round like a loop. For `step` they are also at the beginning of every
proc of the project. So a step over a call that computes for a minute takes that minute
and not more.

**Errors.** There is a breakpoint in the runtime where an error begins. Which `try` is open is
in the runtime's list; whether one of its handlers takes this kind of error says the source.
A step in which an error happens goes to where it is caught.

**Where a step ends** is the beginning of a statement, as `tools/lsp/tree.omg` sees it, not of
a line. The compiler's line table marks what is no beginning: code for rare cases
behind a proc, a `return` that goes on after a `finally`. A statement over several lines counts
as one. Declarations of procs and classes are passed over.

## Changing it

- The layout of values (`values.omg`) and the names of the runtime's variables
  (`session.omg`: `rt_throw_whole`, `rt_try_top`, `rt_try_base`, `rt_again`,
  `rt_trail_of`) follow `src/runtime/x64/core.omg` and its neighbours. Who changes
  those changes these; `tests/run.sh debugger` notices.
- A new builtin that only looks at its arguments can go into `BUILTINS` in `express.omg`.
- `--steps` promises that a variable is read from its place each time. An optimisation that
  is made for every program has to be off there.
- To debug the debugger or the compiler:
  `omg-debug --output bin/omg-d src/omg.omg --compile foo.omg /tmp/x`. The program has to
  lie in `bin/`, where it finds `std/`. Take `bin/omg-d` away afterwards.
