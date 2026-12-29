# 32. Machine code for 64-bit ARM, by the same back end

2026-12-26. Accepted.

## Context

On x86-64 a clone of the repository runs programs, builds them and rebuilds
itself with nothing installed. On every other computer there was only the way
through C: a compiler has to be there, a program takes seconds to build and not
a tenth of one, and `omg foo.omg` interprets. The programs in
`benchmarks/runtime` take 20 to 500 times as long that way (measured on x86-64).
Many of those computers are 64-bit ARM: the Raspberry Pi, handhelds, servers,
and the Macs.

`native-x64.omg` is 12,000 lines. A good half of it decides what to write
(guesses about kinds, the careful version, loops, texts, rows of tests), and
all of that is as true on ARM.

## Decision

ARM is not a second back end. The one there is keeps thinking in the
registers, flags and addressing of x86-64, and at the lowest level, the
procs `x_mov_rr`, `x_alu_mi`, `x_jcc` and so on, `arm64.omg` writes
instructions of ARM in their place.

- Sixteen registers of ARM stand for the sixteen of x86-64, three more are for
  in between. ARM has 31, so an address with an offset or a number of
  64 bits always has a place to be made in. Since 2026-12-29 five others are used
  as well: one for where global data is, one for the lower part of a frame, three
  for variables of loops.
- The stack of the program is x20, not `sp`.
- The return address goes on the stack at the start of what is called. A frame
  is what it is on x86-64, and with it `try`, tracebacks, the profiler and the
  search for values that hold each other.
- What the flags mean is tracked while code is written, and a question that ARM
  cannot answer stops the build. A wrong answer would be a wrong program.
- The runtime (`src/runtime/x64/`) is the same source. Numbers of system calls
  are translated, places in structs are constants with a value for each.
- Sines, logarithms and powers, instructions of x86-64, are procs in OMG
  (`elementary.omg`).

`omg --build --target linux-arm64` works on every system, as the others do. The
`omg` for ARM is not checked in: any other writes it in two seconds, and
8 MB more in each commit of `bin/` would be there for everyone who clones.

## Why this way

- **One place for each idea.** A new fast path for texts works on both the day
  it is written. The other way, a back end of its own for ARM, would be 6,000
  lines or more that have to be kept in step with these, by hand.
- **Not through an intermediate code.** Rewriting the back end to write
  instructions of neither processor, and two translators below, is what one
  would do from nothing. Here it means to change every line of what works, and
  the x86-64 code would get worse before it got better.
- **The price** is code that is not what one would write for ARM: an operation
  on memory is a load, the operation and a store; two registers where ARM would
  let three. The pairs that come up most (pushes, frames, a move before an
  operation, two loads side by side) are put together again.
- **LLVM or a C compiler** would write better code, and be the thing that has to
  be installed.

## What follows

- `omg` built for ARM builds itself for ARM, and the bytes are those that
  x86-64 writes for it. The tests check that.
- An `x_*` proc without a counterpart cannot go unnoticed: whoever writes bytes
  another way stops the build.
- macOS is next: the instructions are there, the file format, its signature and
  the calls of the system are not.
- A kernel for ARM is still written through C (`--emit-c --raw`).

## Tested

In an emulator (qemu 8.2) on x86-64, and by CI on ARM machines. The functions of
`elementary.omg` against exact values: 200,000 each for ln and the angles,
900,000 for powers. ln is always the nearest double; sine, cosine and tangent
are at most 0.531 of the last digit off, powers 0.510 (0.5 is the best there can
be; x87 instructions, with which x86-64 does it: 0.501 and 0.727).
