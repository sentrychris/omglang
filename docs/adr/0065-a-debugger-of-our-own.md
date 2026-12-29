# 65. A debugger of our own, for programs that are built for it

2026-12-29. Accepted.

## Context

OMG OS shall be a place to write programs. A program in OMG could be debugged only
with gdb: with a script in Python for its values, on Linux, by somebody who knows that
`total` is `total.int` there. OMG OS has neither. The code of `omg --build --debug` is the code that
runs without it, which is right for perf, and hides things from somebody who wants to look: a variable
that lives in a register shows an old value.

## Decision

**A debugger in OMG, `tools/debugger`,** as a command and for editors through the Debug Adapter
Protocol. Both use the same class, so what the command's tests find is repaired for both.

**It debugs machine code**, which it reads through the DWARF tables that the back end writes for
gdb anyway. The program is the real one: with its speed, its processes, its window.

**The program is built for it**: `omg --build --steps` uses the careful version of each proc
alone, which the back end has for every program, and takes nothing for certain. Every variable is
in its place at every line and can be changed there. That costs up to 3.5 times the speed, and
nobody has to know which version of a line runs.

**A second small program holds the first one.** `omg-trace` is raw-mode OMG, 9 KB, and does what
ptrace offers, and nothing else. All thinking is in the debugger.

**A step is made of breakpoints**, at the statements of the proc, never of single instructions.

**Expressions are read by the language server's reader and worked out by the debugger**
in the program's memory. The program does nothing for them.

## Why not something else

- **The bytecode interpreter with a hook.** Works on every system and needs no ptrace. But it is
  much slower (reading a film 250 times), has another runtime underneath, and somebody who looks for a mistake in the
  desktop or the compiler wants the real one. It stays possible beside this, for systems
  without x86-64, behind the same commands.
- **gdb on OMG OS.** Runs there one day, perhaps. It would still show `rt_` procs, and an editor
  would need gdb and Python to come with the system.
- **A builtin for ptrace.** Six back ends would get something that one program uses.
- **Debug the fast code.** Then a value is sometimes "optimised away", which is what people
  complain about most in debuggers for C.
- **Call procs of the program for an expression.** Useful, and dangerous: a condition that
  changes something. Left out for now, and said so when somebody tries.

## Consequences

- The layout of values and some names of the runtime are known in one more place. The tests
  notice when they change.
- An optimisation has to be off with `--steps`, if it keeps a variable from being read or written
  where it is.
- Only Linux and OMG OS on x86-64. Windows and macOS have other calls to hold a program, and
  macOS wants a signature for it.
