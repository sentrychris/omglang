# 110. The search for values that hold each other goes in small steps

2026-12-30. Accepted. Builds on [18](0018-values-that-hold-each-other.md).

## Context

A search of everything stops the program until it is done. A service with
300,000 sessions that know their users stood still for 0.3 to 0.5 s, one
with 1,200,000 for a second. Through C, where every search was one of
everything, it was up to 1.2 s, eight times in as many seconds. And because
such a search is dear it came late: the program had 544 MB where the same one
without circles had 179.

## Decision

The search of everything is cut into steps of about a millisecond. The program
goes on in between, and nothing in it has to know: no flag at a store, no note
at a count that goes down, no word more in a value.

**What makes that possible.** Two facts:

1. What nobody can reach stays as it is. The program cannot change it, and
   cannot get at it again. So whatever the steps read there was right, however
   long ago it was. What they read of other values may be wrong by now.
2. Whether a set of values is held only by itself can be told at once,
   and for certain, from their counts: each must be exactly as large as the
   number of times that the values of the set hold it. That is the test
   which the search of the young has made since decision 18.

So the steps only make a *guess*, which has all in it that was garbage when they
began, and perhaps something else. Each set of the guess is tested by itself, in one go,
right before it is freed. A mistake in the steps can leave garbage behind. It cannot
free what is in use: only the test decides that.

**The steps.**

1. *Count.* For each value in the old pages there is a number beside the page,
   while the search lasts (4 bytes). Its own count is added to it, and 1 is taken
   away for each time that another one holds it.
2. *Follow.* Where something is left, the value is held from outside. All that can
   be reached from there is marked.
3. *Groups.* What has no mark is the guess. From each of its values, all that can be reached
   is read, up to 1,000 values, tested as one set and freed. Nearly all garbage
   goes here: a session with its user, a window with its buttons.
4. *Rings.* For what is larger, Tarjan's algorithm takes the guess apart into rings
   (strongly connected sets), those first that no other holds, and each is
   tested. The values of a ring that passes are held for a moment, emptied one after
   the other, and let go, all with the counts of any other program: so
   this too is done in pieces.
5. *Tidy up.* Pages that are full stay old. Of those with room, the free
   places are put aside, and a page is young again when they are used.

**What makes a step safe.** A step is done where a search was always done: where the program
is about to make a list, a dict, a closure or a cell, and `rt_cycles_due` is set. No proc of the runtime
is in the middle of changing one there, and every place that holds a value has a count
for it, also the stack of a coroutine that stands still.
Between two steps a value of the guess can be freed (its number then says so), and
its place can be used again (it has no number then, and is not in the guess).

**Coroutines.** An object often holds a generator that knows the object: `self.tokens := self.scan()`. So the steps
and the test also see what the stack of a coroutine that stands still holds: exactly what would be given back if
nobody held the coroutine any more, and read by the same procs. What runs, or stands on more than 64 KB of
stack, is not looked into: what it holds has counts that no value explains, and stays. The search of the young
does not look into any. The stacks count as memory for the limits below.

**The young ones** are still searched in one go, but there are never many: only the
pages that were taken into use since the last two searches. A list or dict of more
than 1,000 items counts as old wherever it is, so one large table does not make each
of these searches long.

**When.** The search of everything begins when the old pages have grown to twice
what was in use after the last one, or the memory to a limit. When the last one found little,
it waits until ten times as much time has passed as a search takes, but not beyond
4 times as much as was in use (8 before: a service that was filled quickly then kept that much
for good). A step is done for every page that is taken into use, and does so
much that the search is over before the memory has grown by another quarter.

**Through C** it is the same. Instead of pages there is one table of the
addresses of all values: first the old ones, with holes in it, then the young ones. So C
gets the search of the young too, which it did not have. After each step the runtime
asks for a block of 2 KB and gives it back: the C library of Linux otherwise
saves up the work of a million small blocks, and does it in one go of 0.5 s.

The interpreter runs on the runtime of machine code, and JavaScript has its own.

## What it brings and costs

`bin/omg benchmarks/pauses.omg --against OTHER --ways x64,c`, Linux x86-64, the best of two:

| | time | | longest pause | | most memory | |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| *machine code* | before | now | before | now | before | now |
| 300,000 sessions, no circles | 2.5 s | 2.7 s | 5 ms | 6 ms | 179 MB | 181 MB |
| 300,000 sessions in circles | 2.5 s | 3.8 s | 355 ms | 7 ms | 544 MB | 344 MB |
| 1,200,000 sessions in circles | 5.3 s | 5.8 s | 907 ms | 22 ms | 1,470 MB | 1,563 MB |
| 10,000 sessions in circles | 1.8 s | 2.1 s | 15 ms | 4 ms | 32 MB | 24 MB |
| a tree that only grows | 0.34 s | 0.46 s | 26 ms | 2 ms | 291 MB | 299 MB |
| chains of 100,000 | 0.8 s | 1.7 s | 56 ms | 5 ms | 171 MB | 88 MB |
| *through C* | | | | | | |
| 300,000 sessions, no circles | 3.7 s | 4.2 s | 5 ms | 5 ms | 307 MB | 308 MB |
| 300,000 sessions in circles | 8.4 s | 7.7 s | 858 ms | 7 ms | 983 MB | 670 MB |
| 1,200,000 sessions in circles | 12.3 s | 12.4 s | 2,042 ms | 27 ms | 3,244 MB | 2,324 MB |
| 10,000 sessions in circles | 3.6 s | 6.4 s | 24 ms | 3 ms | 23 MB | 34 MB |
| a tree that only grows | 0.50 s | 0.58 s | 115 ms | 1 ms | 566 MB | 567 MB |
| chains of 100,000 | 1.1 s | 3.7 s | 247 ms | 11 ms | 353 MB | 196 MB |

The times of one run differ from those of another by up to a third on this machine, the pauses and the memory do not.

`benchmarks/run.omg`: the same but for `trees` (6 percent slower, through C 8), `json` (2)
and `omg` building itself (1.5). Where nearly all that a program does is to leave circles behind,
as in these, it needs up to 1.5 times as long, through C up to 1.8 times, and in most sizes less memory. Rings
of more than 1,000 values cost most, 2 to 3 times as much as before: Tarjan's algorithm and four more passes go over them.

30,000 objects with 1,000 bytes that each hold a coroutine which knows them, one after the other: 7 MB
instead of 195, through C 12 instead of 396.

## Why not something else

- **Remember each value whose count went down but not to 0** and look from there
  (Bacon and Rajan; PHP). The search is short when little has changed. But
  every such drop has to write a note, 40 percent of all drops in the browser,
  and what is reachable from one note can still be everything.
- **A mark at every store while a search goes on**, as in Go. A test at
  each store into a list, a dict or a variable that a closure has, in every back end
  and in each builtin that changes a list; one that is forgotten frees what is in use.
- **A second thread, or a copy of the process** that searches. Not on every
  system, not with one processor, and the counts would have to be safe for it.
- **Only more searches of everything**: less memory, more pauses.

## Consequences

- One ring is tested in one go. If a program lets go of a single ring of a million
  values, a tree whose nodes know their parents, it waits for that test: 58 ms, and through C 90.
- The same holds for a large structure without circles: letting go of it
  frees all of it at once, as ever. And a dict that outgrows its table is copied
  in one go: with 1,200,000 keys that takes the 20 ms in the table above.
- While a search goes on, it needs 4 bytes for each old value, and about 30 for each
  of a guess that is larger than a group.
- The rule of decision 18 stays: every place that holds a value has a
  count for it when a list, dict, closure or cell is made. `tests/memory.sh` does a step
  at every single place where one can be, looks at all values after it, and
  checks that a test of the groups that says yes to all is noticed.

## Known fault

Large blocks that only a circle holds can stay longer than before when a program does little else. The case
"held only by what holds itself" of `tests/process/segments_test.omg` (60 pieces of shared memory with 20 MB each,
fewer than 12 may be left) fails on the interpreter in 8 of 12 runs with this change, and in none of 12 without it. Built
programs passed. The likely reason, not verified: `omg --vm` has the whole compiler and interpreter in memory, a search has to
look at all of it, and a loop that makes few values gives it too few steps to come to an end.
`rt_step_owed()` could count the bytes of large blocks as well.
