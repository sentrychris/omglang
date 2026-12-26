# 25. Who runs next, and memory for the kernel itself

2026-12-25. Accepted.

## Context

The kernel had 64 places for programs and threads. On every tick of the clock, every
change of tasks and every interrupt it went through all of them to see who was ready
and whose time had come, and the ready ones took turns in the order of their places. A
program that waited for a key got no preference over one that computes, and `nice` did
not exist. Whoever waited for a time was woken by the 100 Hz clock, so 1 ms became 10.

The kernel's own memory was one row of blocks. `kmalloc` looked at each from the first
one on. With 25,600 pieces in use, giving one back and taking another took 977,000
cycles. It was as large as it was made at the start.

A desktop with a few programs, each with some threads and pipes, runs into all of this.

## Decision

1. **1,024 places for tasks, and queues instead of looking at all.** Ready tasks are in
   one queue, and those that sleep until some time in two others, by tick and by cycle.
   Each is a binary heap, so the first is known at once, and putting one in or taking one
   out costs ten steps with a thousand tasks. More than 64 places are only given out
   while a sixteenth of the memory is free.
2. **Each task has a clock that runs while it runs, and whose clock is furthest behind is
   next.** The clock runs faster the nicer a task is, a quarter for each step, as on Linux.
   Who has slept is let in up to 10 ms behind the others, so a program that answers a key
   goes before one that computes, and cannot save up more than that. The running task is
   changed when it is 5 ms ahead of the next one, or 1 ms if that has just become ready.
3. **One queue for all cores.** All of it is under the kernel's one lock (decision 6)
   anyway. `sched_setaffinity` is kept to by passing over tasks that may not run here.
   Tasks that have to share a core because of it fall behind those that have one for
   themselves, so each core knows how far the clocks are there. Who wakes up is let in 10
   ms behind the clock of the cores that it may use, and those more than 100 ms behind all
   others are brought back to them together.
4. **Waits have an end in nanoseconds.** The processor's own timer (LAPIC) is set for
   the next one. Where that is needed for the ticks, on a computer without the old 8254
   timer and with one core, the end is the next tick.
5. **The heap has lists of free blocks by their length**, one for each length up to
   1 KiB and eight for every doubling above, with a bit for each list that is not
   empty. Every block knows the one before it. It grows by regions of pages, and gives
   back those that are empty.
6. **A mistake with the heap is said, not ignored.** A block that is given back twice or
   that somebody has written past the end of stays as it is, a line on COM1 says so, and
   the self-test and the boot tests fail.

## Why not something else

- **A queue for each core**, as Linux has. It pays when cores wait for the queue's lock.
  Here they wait for the kernel's, and a queue for each core needs balancing.
- **Fixed priorities with a list each.** Constant time, but somebody has to guess who is
  interactive, and a wrong guess starves others. With clocks nobody can starve.
- **A balanced tree instead of the binary heap.** The tree finds any task quickly, which
  is not needed: only the first is, and each task knows its place in the heap.
- **SLAB caches for the heap.** Faster by some, but each kind of thing has pages of its
  own then, which costs a small machine more than it gains.

## Consequences

- Giving back and taking a piece of memory costs 354 to 483 cycles, however many there
  are (measured with the same code as a Linux program).
- A pipe back and forth between two programs takes 63 microseconds in QEMU without KVM,
  as before, and 64 when 400 other tasks sleep.
- The desktop draws every 9.3 ms instead of 12.2, and 95 of 100 frames within 10 ms
  instead of 20 (a window server that draws all the time, in QEMU without KVM, main at
  `a8470d6f` against this branch). Most of that comes from 4.
- Whoever makes a task ready has to put it into the queue (`turn_ready`). Forgetting it
  means that it never runs again. The self-test compares the queues with the tasks.
- Programs that must run at a certain moment (`SCHED_FIFO`, `SCHED_RR`) are not in this
  queue. They have one of their own, which came later (`urgent.omg`), and have at most
  950 of 1,000 ms, so that the others can always do something.
- Two tasks cannot share a turn: a program with ten threads gets ten times as much as
  one with a single thread. Linux does the same without groups.
