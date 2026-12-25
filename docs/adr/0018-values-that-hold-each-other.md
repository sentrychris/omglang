# 18. Values that hold each other are looked for now and then

2026-12-25. Accepted.

## Context

Machine code and C count references. That frees a value at once, without
a pause, and is much of why programs are fast. But a parent and a child
that know each other keep a count of 1 each when nobody else knows them,
and were never freed. A window's button that knows its window, a method
kept in a field, two closures that share a variable: each click could
leave some memory behind. That does not matter in a compiler. It does in
a server or a desktop, which are meant to run for months.

## Decision

The counts stay. In addition, the runtime now and then looks for values
that only hold each other, and frees them. A program does nothing for it
and cannot see it, except in how much memory it needs.

**How.** Lists, dicts, closures and cells are "nodes". From the count of
each node the search takes away what other nodes hold; what is left is
held from outside, by a variable or by something half done. All that can
be reached from there stays, and the rest is freed. So the search needs
no list of the places in a program that hold values, only that every one
of them has its count. If a count ever turns out to be too small, the
search puts all of them back and is not done again in that program.

**Where.** Only where the program is about to make a list, a dict or a
cell. There no part of the runtime is in the middle of changing one.

**When.** When as much memory for nodes was asked for as is in use, and
at least 2 MiB. After a search that found little, there must also have
been ten times as much time as the next one will take.

Few nodes can hold much memory: the buttons of a window hold its picture.
So there is also a search when the blocks above 1024 bytes (4096 through C) that are in use
have grown by 8 MiB and to the double, or to 8 times as much, by at most
1 GiB, after a search that freed less than an eighth of them.

## What it costs

Linux, machine code, best of nine runs, the version before in brackets:

| | |
| --- | --- |
| 2,000,000 dicts with a list in each, all kept | 389 ms (352) |
| then 5,000,000 small lists, all kept | 244 ms (241) |
| `omg` building itself | the same |
| 200,000 pairs of parent and child, dropped | 7 MB of memory (100 MB) |

A search takes 60 to 70 ns for each node, nearly all of it waiting for
memory, and the program stands still. With 10,000 values in use the
longest wait was 4 ms, with 100,000 it was 28 ms. A program that keeps a
million and drops pairs as fast as it can waits half a second once, when
it has used 1 GiB. Through C it is much the same.

## Why not something else

- **Weak references** (as in Swift) leave it to the person who writes the
  program, who learns of it when memory has run out.
- **Remembering each value whose count went down but not to 0**, and
  looking only from those (PHP), means more work at every copy of a value.
  What is done here is close to what Python does.
- **A garbage collector instead of counts** would have to know all places
  that hold values, on the stack and in registers, in both back ends, and
  would give up that memory comes back at once.

## Consequences

- Every place that holds a node must have a count for it, even for a
  moment, when a list, dict or cell is made in the meantime.
  `tests/cycles.sh` runs the language's tests with a search at every 7th
  chance and stops at the first count that is too small; `tests/sanitize.sh`
  does the same through C under the memory checkers.
- A new kind of value that can hold others has to be a node, in
  `x64/core.omg` and in `omg_rt.h`.
- Through C, what an expression was working with when an error was caught
  still stays in memory: its count is too large, not too small.
- In JavaScript the engine does all this.
