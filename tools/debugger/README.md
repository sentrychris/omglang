# The debugger: omg-debug

Runs a program written in OMG and stops where you say, to show what is in its
variables. It is itself written in OMG and uses no gdb.

```sh
bin/omg tools/debugger/debug.omg hello.omg          # from this repository
bin/omg --build tools/debugger/debug.omg omg-debug  # or as a program
bin/omg --build --raw tools/debugger/raw/trace.omg omg-trace   # Linux on x86-64: beside it, or it is built each time
omg-debug hello.omg
```

On OMG OS both are there.

## Two engines

On Linux and OMG OS on x86-64 the program runs as machine code, held by the system's own calls for
debuggers. Everywhere else (Windows, macOS, Linux on ARM) the bytecode interpreter runs it, and `--vm` asks for
that here, too ([ADR 92](../../docs/adr/0092-the-debugger-on-every-system.md)). Commands, stops and answers are the same.
What is not:

| | machine code | the interpreter (`--vm`) |
| --- | --- | --- |
| Program | `.omg`, or built with `omg --build --steps` | `.omg`, or from `omg --compile` (`.omgb`). Not in raw mode |
| Speed: a million turns of a loop with a call | 14 ms | 1.7 s, as with `omg --vm` |
| A condition, each time that it is worked out | 0.3 ms | 0.003 ms |
| Calling procs and methods of the program in expressions | no | yes, for ten seconds at most |
| A new text, list or dict for a variable | no | yes |
| Taking hold of a program that runs (`--pid`, `attach`) | yes | no |
| Faults such as SIGSEGV | it stops there | only those that the program sends itself |

The speed was measured on Linux in a virtual machine with 4 processors.

With the interpreter the program lives in a process that also talks with the debugger. It does not find
that connection, and `executable_path()` says `omg`, as when `omg --vm` runs it.

Its tests ran on Linux on x86-64 and ARM, on Windows and on a Mac with an Intel processor (GitHub's machines), and on
programs built through C on Linux. Nobody has used it by hand on Windows or a Mac.

## What it can do

`help` lists the commands, [its help page](../help/pages/en/commands/omg-debug.md) explains
them. In short: `break 12`, `break total if n > 3`, `log 12 n is {n}`, `next`, `step`, `out`,
`go`, `until 20`, `where`, `up`, `vars`, and any expression by itself. `x := 5` changes a
variable. It stops at an error that nothing catches, before the calls that led to it are gone.

Expressions are OMG: operators, slices, f-strings, comprehensions, `is`, fields and
items, and those builtins that only look. With machine code they cannot

- call a proc or a method of the program, or make an object of its classes
- put a new text, list or dict into a variable: only a number, `true`, `false`, `none`,
  or something that the program has already

In a generator (a proc with a `yield`) `where` goes on with who asked for the value. `step` goes from a
`for` into the generator and from its `yield` back to the `for`; `next` and `out` at a `yield` do the same. A
task that waits hands nothing out: `next` stops in the same task again, however many others have run
meanwhile, and `where` ends with who runs the tasks. In the block of a generator only those
parameters can be looked at that it uses.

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
| `vm` | `true`: the interpreter runs the program. `omg-debug --dap --vm` does that with every one |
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
debug.omg   the command: options, a line to type in     begin.omg   building the program, choosing the engine
talk.omg    commands of a person, and the answers       dap.omg     the same for an editor
engine.omg  what both engines share: files, where a step ends, breakpoints, expressions
express.omg expressions                                 values.omg  how values are shown
source.omg  which statement a line belongs to, what a `try` catches

machine code                                            the interpreter
session.omg   steps, errors, frames                     interpreter.omg  the debugger's side of it
tables.omg    the debug information (ELF, DWARF)        code.omg         the same, worked out from bytecode
machine.omg   registers, memory, going on               wire.omg         what the two processes say to each other
raw/trace.omg omg-trace, which holds the program        guest.omg        the program's side: steps, errors, frames
values.omg    `Memory`: values in its memory            objects.omg      its values, which are real ones there
```

### Machine code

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

### The interpreter

**The program** runs in `omg-debug` once more, started with a hidden option and the name of a file that says where to
connect and with which secret. The file is gone as soon as both have met.

**Stopping.** In the interpreter's code there is `VM_LOOK` where something may have to be done, with the
instruction that belongs there in it (`vm_watch` in `src/vm.omg`). The debugger's side is asked first there: is
it a breakpoint, does the condition hold, does the step end? Every few milliseconds the interpreter comes back by itself, to
see whether the debugger has said something.

**Waiting.** What would wait for ever (`sleep_ms`, `tcp_poll`, `tcp_read`, `process_wait`, reading stdin) waits for the
debugger as well, so that a program can be stopped there. Signals that the program asks for with `signals_seen` or
`interrupted` are told to it by the debugger's side, except Ctrl+C, which is for the debugger.

**Values** stay where they are. An expression is worked out over there; small values come over, large ones get a number
for as long as the program stands.

### Both

**Where a step ends** is the beginning of a statement, as `tools/lsp/tree.omg` sees it, not of
a line. The compiler's line table marks what is no beginning: code for rare cases
behind a proc, a `return` that goes on after a `finally`. A statement over several lines counts
as one. Declarations of procs and classes are passed over.

## Changing it

- The layout of values (`values.omg`) and the names of the runtime's variables
  (`session.omg`: `rt_throw_whole`, `rt_try_top`, `rt_try_base`, `rt_again`,
  `rt_trail_of`) follow `src/runtime/x64/core.omg` and its neighbours. Who changes
  those changes these; `tests/run.sh debugger` notices.
- What an engine has to have is listed at the top of `engine.omg`. `debug.omg`, `talk.omg` and `dap.omg` do not ask which
  one they talk to.
- A new builtin that waits, or that shows a program its connections, signals or own path, goes into `WATCHED` in `guest.omg`.
- `code.omg` has to say the same about lines and variables as `mg_debug` in `src/backends/native-x64.omg`. The
  programs at random notice.
- A new builtin that only looks at its arguments can go into `BUILTINS` in `express.omg`.
- `--steps` promises that a variable is read from its place each time. An optimisation that
  is made for every program has to be off there.
- To debug the debugger or the compiler:
  `omg-debug --output bin/omg-d src/omg.omg --compile foo.omg /tmp/x`. The program has to
  lie in `bin/`, where it finds `std/`. Take `bin/omg-d` away afterwards.
