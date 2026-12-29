# 92. The debugger on every system: there the interpreter runs the program

2026-12-29. Accepted.

## Context

`omg-debug` holds machine code with ptrace ([ADR 65](0065-a-debugger-of-our-own.md)). That is there on Linux and
OMG OS on x86-64 only. Whoever writes OMG on Windows, on a Mac or on Linux on ARM had `emit` and gdb. Each of these
systems has calls of its own to hold a program, and macOS wants a signature for it. Three more debuggers of machine code
would be a year's work and three times as much to keep right.

## Decision

**A second engine behind the same debugger.** `engine.omg` has what both share: files, the rules for where a step ends,
breakpoints, expressions. `session.omg` is the engine for machine code, `interpreter.omg` the one for the bytecode
interpreter (`src/vm.omg`). The command and the adapter for editors do not ask which one they have.

**Where machine code can be held, that stays the default**, and `--vm` asks for the interpreter. Everywhere else the
interpreter runs every program.

**The program runs in a second process**, which is `omg-debug` once more. There the interpreter and all questions
about values are (`guest.omg`), since an expression over real values needs no copy of them. The two talk through a
connection on 127.0.0.1, which every system has. The first message has to hold a secret of 128 bits from a file that only the
user can read; whoever else connects is sent away.

**The interpreter knows nothing of breakpoints.** It has one more instruction, `VM_LOOK`, which is in no file. The
debugger puts it where the program has to be looked at, with the one that belongs there inside it. So what is not
looked at runs as fast as ever: a million turns with a call in each take 1.7 s in `omg --vm`, and as long with the debugger.
A condition that is worked out a million times adds 3 s. (With ptrace each time costs 0.3 ms, which would be
five minutes.)

**A program is not to notice.** Builtins that wait (`sleep_ms`, `tcp_poll`, reading stdin, waiting for a process) and those
for signals are done by the debugger's side, so that a program can be stopped while it waits, and does not find the
connection among its own.

**Steps end at the same places.** The lines come from the bytecode by the rules that the compiler for machine code has.
One set of tests runs with both engines, and programs made at random have to be at the same places with the
same values.

**Here expressions can do more**: call procs and methods of the program, and give a variable any value. A call
ends after ten seconds.

## Why not something else

- **Debug calls of Windows and Mach ports of macOS.** The better debugger on those systems, some day: it shows the real
  program with its speed and its threads. Nothing here is in the way of a third engine.
- **The interpreter in the same process as the debugger.** Saves the connection. But the program would share stdin and
  stdout with the debugger, `exit` would end both, and one that loops for ever could be stopped only by the interpreter's leave.
- **A test before each instruction** whether there is a breakpoint. Costs every user of `omg --vm` something, always.
- **A pipe or a shared file instead of a connection.** Pipes that a child inherits are not there on Windows for any
  number, and a program can close or read them by accident.
- **Translating the program with calls to the debugger in it.** Then the lines, the errors and the tracebacks are
  those of another program.

## Consequences

- Programs in raw mode cannot run there, and the debugger says so. Neither can a program that runs already be taken hold of.
- A program is some hundred times slower than as machine code. For a mistake that shows only at full speed, or in
  the machine code itself, it is the wrong tool.
- A new builtin that waits, or that shows a program its own connections, belongs into `WATCHED` in `guest.omg`.
- Whoever changes how the interpreter calls procs or handles errors changes `vm_state` and `vm_meet_error` with it.
- Comparing both engines found three mistakes in the old one: calls missing under an error, a program lost after a
  call at the end of a proc, and `step` that passed over a proc after an error.
