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
  with `--dap`, for editors ([ADR 65](../adr/0065-a-debugger-of-our-own.md)).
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
- The debugger finds some places of the runtime by their names as symbols (`tables.omg`) and knows
  the layout of lists, dicts and objects (`values.omg`). The suites `debugger` and `gdb` notice
  most changes.
- The protocol's places count UTF-16 units. In `tools/lsp` all places are bytes until `rpc.omg`
  and `render.omg` turn them round.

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
- In a container that allows no ptrace the suite `debugger` says so and skips nearly everything.

## What nobody has tried

- Either of them in a real editor other than our own tests: no Neovim, Emacs or VS Code has been
  connected. The settings in the READMEs were written from the documentation of those editors.
- `omg-debug` with one program out of a file that holds several (`omg --build --many`).
- The debugger on real hardware; its tests ran on Linux 6.x in a virtual machine and on OMG OS in
  QEMU.

## What comes next

- Calls of procs in expressions of the debugger, and putting a new text or list into a variable.
  Both need the program to run a little on behalf of the debugger.
- Other systems: ARM and macOS need another `omg-trace`; Windows has its own interface for
  debuggers. A debugger on the bytecode interpreter would work everywhere, more slowly.
- `omg --check` follows values through the whole program (`src/flow.omg`); the language server
  asks `src/types.omg` only, one file and what it imports.
