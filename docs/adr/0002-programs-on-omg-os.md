# 2. OMG OS runs the Linux executables that `omg` builds

2026-12-24. Accepted, not built yet (K1 and K2 in the
[backlog](../../BACKLOG.md)).

## Context

OMG OS has no programs. Its applications are procs in the kernel, and
scripts run on a second, much smaller interpreter inside the kernel that
knows whole numbers and strings but no lists, dicts, floats or classes.
Growing that interpreter would mean writing the language twice.

`omg --build` writes static ELF files for Linux. They contain
everything they need, use no libc, and reach the system only through the
system calls in `src/runtime/x64/linux.omg`.

## Decision

The kernel loads those files and answers the same system calls with the
same numbers and conventions. There is no OMG OS target in the compiler
to begin with. Calls that Linux does not have, for windows and sound,
come later and get their own decision.

## Why not something else

- **A target of its own** (`--target omgos`, with a third system layer
  beside `linux.omg` and `windows.omg`). Cleaner, and still possible
  later. But every program would have to be built again for the OS, and
  the runtime would have a third version to keep in step from the first
  day.
- **The bytecode VM in the kernel.** Programs would run hundreds of
  times slower and still in kernel mode.
- **Growing the small interpreter.** The language twice, for ever.

## Consequences

- A program can be tested on Linux and run unchanged on OMG OS, and the
  toolchain itself can move over the same way.
- The kernel follows Linux's conventions for the calls it answers, error
  numbers included. It is not meant to run other people's Linux
  programs, and does not claim to.
- The system calls to answer are a list that can be read from one file,
  and tests can check against real Linux.
- The interpreter in the kernel stays until this works, and then goes.
