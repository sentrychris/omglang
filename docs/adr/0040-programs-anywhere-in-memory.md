# 40. A program is somewhere else in memory each time

2026-12-26. Accepted.

## Context

Programs in OMG cannot read or write outside of their values. Their runtime can:
it is raw mode, more than 10,000 lines of it, and it reads what comes from networks and
files. A mistake there is what an attacker looks for, and what comes next is
always the same: jump to a place in the program that does something useful. In
every program that `omg` wrote for Linux and Windows those places were known,
because the program was always at 0x400000 or 0x140000000. The browser, the web
server and the SSH server are such programs.

Other languages have built their programs so that the system can put them
anywhere for ten years (PIE, ASLR). It has a price where code holds addresses.

## Decision

Executables for Linux are ET_DYN and count from 0, and those for Windows say
that they may be moved, above 4 GB as well. The system chooses the place each
time a program starts (Windows: each time it is loaded anew).

It costs nothing here, not one instruction. The code named all it refers to by
the distance from itself since the first version, because `omg foo.omg` puts a
program wherever there is room, and the tables in the data hold distances too.
So there is nothing to correct when a program is loaded, and no table that says
what: Windows wants one before it moves a program, so there is one with nothing
in it.

`omg foo.omg` puts the program within 2 GB of the runtime. That was easy to find
at the bottom of memory. Now it looks above the runtime first, in the room the
system leaves for the stack, and then on both sides further and further away.

A kernel image keeps its place, and so does generated C, where the C compiler
decides.

## What this does not do

It makes a mistake harder to use, not impossible: who can read memory finds the
program. macOS does this for every program, and OMG OS did already for those
that ask for it.

## Consequences

- No address may get into the output of the back end, only distances. A new
  table in the data that needs the address of something has to be filled in by
  the program itself when it starts.
- An address in a report is worth nothing without the place of the program. gdb
  and perf know it. gdb starts programs at the same place each time.
