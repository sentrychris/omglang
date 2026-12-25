# 6. OMG OS runs on several cores under one kernel lock

2026-12-25. Accepted (K8 in the [backlog](../../BACKLOG.md)).

## Context

The kernel of OMG OS was written for one processor core. It switches tasks
at any moment while interrupts are on, so everything that several tasks or
an interrupt share is touched only with interrupts off, between
`hal_irq_save` and `hal_irq_restore`. On one core that is enough. On several
it is not, because interrupts off on one core stop nobody else.

Programs are what needs the cores: `omg` compiling, the browser, the window
server and its clients. Each program has memory of its own and one thread.
The kernel's own work is short, except for moving data.

## Decision

1. **One lock for the kernel, and it goes with the interrupt flag.** A core
   that runs kernel code with interrupts off has the lock. `hal_irq_save`
   takes it when it turns interrupts off, `hal_irq_restore` gives it back. So
   every place that was right on one core is right on several, unchanged.
2. **Programs, and the parts of the kernel that run with interrupts on, run at
   the same time on all cores.** Locks that a task may sleep with (files,
   disk, network) stay as they are.
3. **One list of tasks for all cores.** A core that is free takes the next one
   that is ready. Whoever wakes a task also wakes an idle core for it.
4. **Device interrupts and the clock stay on the first core.** It passes the
   tick on to the cores that are busy.
5. **Nothing is taken away from the kernel's address space, or made read-only,
   once the other cores run**, and a program's memory is changed only by the
   core that runs the program. So no core can hold an outdated translation,
   and cores never wait for each other to forget one. Files in the memory of
   programs are the exception: when such a page is taken away or made
   read-only, the core that does it waits until the others have forgotten it
   (`core_forget`). With threads that will be needed for all memory.
6. **Four places have interrupts off and not the lock**, and say so: the way
   into and out of a system call, a core that starts, the interrupts that
   nothing can hold back (NMI, double fault, machine check), and short work
   with registers that no other task may touch in between (`hal_stay`: 2 KiB
   at a time for an encrypted disk).
   The way out needs no lock because whoever sends a signal to a program that
   runs also interrupts its core.

`cpus=1` on the kernel's command line leaves the other cores off.

## What was measured

Four programs at once, in milliseconds, QEMU 8.2 without hardware
virtualisation, 4 cores, 2026-12-25. Runs differ by up to 30%.

| Each program | 1 core | 4 cores, first version | 4 cores now |
| ------------ | ------ | ---------------------- | ----------- |
| computes | 1800 | 570 | 670 |
| reads files that are in memory | 280 | 3450 | 250 |
| makes small system calls | 1690 | 1700 | 650 |
| takes new memory | 900 | 940 | 440 |
| starts programs | 350 | 260 | 280 |
| passes bytes through a pipe | 1080 | 2170 | 1600 |

What made the difference: a core that wants a lock whose owner is running looks
again for up to 50 microseconds before it goes to sleep. An idle core does the
same before it stops, so waking it needs no interrupt. The memory of a new page is
cleared outside the kernel lock. The way out of a system call does not take it.

## Why not something else

- **A lock for each thing**, from the start. It lets more of the kernel run at
  the same time, but every one of about 170 places would have to be thought
  through again, for deadlocks too. The other way round, `lscpu` shows how long
  the one lock is waited for, and what the numbers show can be split off.
- **A list of tasks for each core.** Better with dozens of cores and thousands
  of tasks. How the one list works now is in [decision 25](0025-who-runs-next.md).
- **One core for the kernel, the others for programs only.** Every system call
  would have to be sent to another core and waited for.

## Consequences

- Four programs that only read files or pass bytes to each other are not faster
  on four cores, and with pipes slower than on one: nearly all of their work is
  the kernel's. Pipes, files and the network are the first candidates for locks
  of their own.
- With interrupts off, a core can now have to wait, and long work with
  interrupts off costs all cores. `__cli` and `__sti` are no longer used directly
  outside the few procs that know about the lock.
- The interrupt entry that the compiler makes knows nothing of the lock. The
  kernel replaces it with its own when it starts, by a jump over the first bytes.
- Tests start machines with 1, 2, 3, 4 and 16 cores. Rare orders of events were
  looked for with a kernel that switches tasks and waits at random after giving
  the lock back; that found three errors that ordinary runs had not.
- Not tried on a real machine, whose cores see each other's writes later than
  those of an emulator do.
