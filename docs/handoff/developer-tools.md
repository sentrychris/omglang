# Handoff: the language server, the debugger and the code editor

State of 2026-12-29. The code is `tools/lsp` (`omg-lsp`) and `tools/debugger` (`omg-debug`,
and `omg-trace` in raw mode). What they can do, how they work and what they cannot is in
[`tools/lsp/README.md`](../../tools/lsp/README.md) and
[`tools/debugger/README.md`](../../tools/debugger/README.md). Both are programs of OMG OS.
The editor that uses them is `tools/apps/code` ([README](../../tools/apps/code/README.md)).

## What there is

- `omg-lsp`: problems while typing, completion, hover, definitions, uses, renaming, repairs,
  colours, formatting. It reads broken text with a parser of its own (`tree.omg`) that has the
  compiler's grammar and its words for errors, and asks the compiler's own code for wrong kinds
  of values.
- `omg-debug`: breakpoints with conditions, steps, values and expressions, changing variables,
  errors before the calls that led to them are gone, attaching to a program that runs. As a command and,
  with `--dap`, for editors ([ADR 65](../adr/0065-a-debugger-of-our-own.md)). It has two engines
  ([ADR 92](../adr/0092-the-debugger-on-every-system.md)): machine code on Linux and OMG OS on x86-64, and the
  bytecode interpreter on every system (`--vm`).
- `vscode/`: the extension for VS Code. It carries `omg-lsp`, compiled to JavaScript, and starts
  `omg-debug` ([ADR 91](../adr/0091-one-language-server.md)). Nothing about the language is in it but
  the colours.
- `omg-code` (G66): the text editor with a project, both of the above, `git`, terminals and `omg-pkg`
  around it. Whole since 2026-12-29; nobody has worked with it for days yet.
- Suites: `lsp`, `debugger`, `code`, and `os-develop` for both on OMG OS in QEMU.

## Rules that others rely on

- **A new rule of the compiler is one for the language server.** What stops the parser goes into
  `tree.omg`, what comes later (names, counts of arguments) into `analysis.omg`. The suite `lsp`
  compares both on thousands of broken programs and fails until they agree. Run it with a few
  seeds after a change of `src/compiler.omg`; one run finds only the common differences.
- `omg --build --steps` promises that every variable is in its place in memory at every line, with
  its kind, and that nothing about it is taken for certain. A back end that keeps a variable in a
  register, or leaves a test out because it knows the answer, has to ask for `--steps` first.
  Otherwise the debugger shows old values, or a changed variable changes nothing.
- The other engine works with the interpreter's own variables, through `vm_state`, `vm_watch` and
  `vm_run_for` in `src/vm.omg`. It works out lines and variables from bytecode as `mg_debug` in
  `src/backends/native-x64.omg` does for machine code (`tools/debugger/code.omg`): who changes one changes both.
  A builtin that waits, or that shows a program its connections or signals, belongs into `WATCHED` in `guest.omg`.
- A proc that ends with a call has its way back only in a register for a moment. `settle` in `raw/trace.omg` knows the
  instructions of `mg_tcall` in `src/backends/native-x64.omg` and leads a program out of them: who changes one changes both.
  The suite `debugger` stops at every instruction of such calls and notices.
- The debugger finds some places of the runtime by their names as symbols (`tables.omg`) and knows
  the layout of lists, dicts and objects (`values.omg`). The suites `debugger` and `gdb` notice
  most changes.
- The protocol's places count UTF-16 units. In `tools/lsp` all places are bytes until `rpc.omg`
  and `render.omg` turn them round.

- What is said about a builtin or a keyword is in `tools/lsp/words.omg`, by hand, and nowhere else.
- All waiting and writing of `omg-lsp` goes through `tools/lsp/pipes.omg`. A `tcp_poll` or `tcp_read`
  anywhere else works as a program and hangs in the extension. `npm test` in `vscode/` runs the suite
  against the one in the extension.

## Traps

- `omg-lsp` and `omg-debug` look for `std/` beside `omg`, which they find beside themselves or in
  `PATH`. Without it every `import "std/..."` is an error.
- Only root can take hold of a program that somebody else has started, on OMG OS as on Ubuntu
  (`ptrace_scope` 1). A program that `omg-debug` starts itself is no trouble.
- A proc that ends with a call leaves its frame to the other one, and the way back moves on the
  stack. Whatever the debugger keeps about a frame has to follow (`lift_from` in `session.omg`).
  `programs.omg` makes such calls at random: run `random_test` over some hundred programs after a
  change of the steps.
- A program that ran before the debugger came must run on without it, at any moment: whatever the
  debugger writes into it, `raw/trace.omg` has to know how to undo.
- In a container that allows no ptrace the suite `debugger` says so and tests only the interpreter's engine.
- A step that differs between the engines: `random_test` with `--vm` and without says at which stop. Where they
  differ the interpreter was right more often than not.
- A suite that a shell starts in the background has SIGINT ignored, and bash 3.2 on a Mac cannot put it back. What tests
  Ctrl+C has to pass with both.
- Windows refuses to end a process that is just ending ("Access is denied"). For the debugger that is no mistake.
- Wine can fail at once with "double free" when the environment is large. `env -i HOME=... PATH=... wine` helps.

## What nobody has tried

- The extension on Windows and macOS, and by somebody who writes programs with it for days. It was
  tried in VS Code 1.151 on Linux, by a script (`npm run try` in `vscode/`).
- `omg-lsp` in Vim and Helix: their settings in its README come from their manuals. Neovim 0.9.5
  (`tests/lsp/neovim.sh`) and Emacs 29.3 were tried.
- `omg-debug` in another editor than VS Code and OMG Code.
- The interpreter's engine by hand on Windows or a Mac, and with Ctrl+C in a Windows console. Its tests ran on GitHub's
  machines with Windows, Linux on ARM and macOS on Intel, and in Wine 9. CI runs the suite `debugger` on all of them.
- `omg-debug` with one program out of a file that holds several (`omg --build --many`).
- The debugger on real hardware; its tests ran on Linux 6.x in a virtual machine and on OMG OS in
  QEMU.

## What comes next

- Calls of procs in expressions, and putting a new text or list into a variable, with machine code, as the
  interpreter's engine has it. Both need the program to run a little on behalf of the debugger.
- Machine code on other systems: ARM and macOS need another `omg-trace`; Windows has its own interface for
  debuggers. That would be a third engine (`engine.omg` lists what one has to have).
- `omg --check` follows values through the whole program (`src/flow.omg`); the language server
  asks `src/types.omg` only, one file and what it imports.
