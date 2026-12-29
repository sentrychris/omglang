# 34. Sleep is standing still, and a program decides when

Accepted, December 2026.

## Context

A notebook whose lid is closed has to use little and be back at once. Computers offer
two ways. In S3 the firmware switches nearly everything off, and the kernel has to set
up every device again, the graphics card too. The other way is what Linux calls suspend
to idle: nothing is switched off, but nobody does anything.

When to sleep depends on the lid, the battery and the buttons. How to ask for those is
written in the tables of the firmware (ACPI), in a machine language of their own.

## Decision

**All programs stand still, and the processor waits.** The disks are written first. Then
every program stops on its way back to ring 3, so that nobody holds a lock of the kernel.
The screen is black, sound and the network card stop, and the timer is off. Whatever
wakes the computer finds everything as it was.

**Clocks that count from the start stand still**, so nobody's time runs out while the
computer sleeps. The time of day and `CLOCK_BOOTTIME` go on. Linux does the same.

**A program decides**, not the kernel. The service `omg-power` runs the tables' machine
language, knows what the lid and the battery say, and begins and ends the rest through
`/dev/acpi`. It is the only one that goes on running. When it ends or is stopped, so does
the rest: a computer never stays dark because of it.

**Other programs may ask for a moment before.** Whoever locks the screen says at
`/run/power` that it wants to be waited for, for two seconds at most.

**The lid counts when it moves.** A computer that is started with its lid closed, at a
desk with a screen, does not go to sleep.

## Why not something else

- **S3.** The kernel has no driver for any graphics card, only the picture that the
  firmware has set up. After S3 the screen would stay dark. New notebooks often have no
  S3 any more, only the other way.
- **The interpreter in the kernel**, as Linux and Windows have it. A mistake in the
  tables, or in some twenty kinds of instructions, would stop the computer. In a program
  it stops a service, and `/bin/init` starts it again.
- **Saving the memory to the disk** and switching off. It uses nothing at all, but takes
  long, and needs a place on an encrypted disk that the loader can read. It can come
  later, and would use the same way of having all programs stand still.

## Consequences

- A sleeping notebook uses more than one in S3. How much, nobody has measured: this has
  only run in QEMU, where a computer at rest uses 1% of a processor instead of 20%.
- Deeper states of the processor (`MWAIT`, `_CST`) would save most of the rest. They
  are there since [decision 58](0058-how-deeply-a-processor-sleeps.md), and no real
  processor has used them yet.
- Whoever keeps a value of the TSC over a longer time has to use the clock that stands
  still (`cycles_awake` in `timing.omg`).
- Nothing may draw while the computer rests, and what a key or the network says wakes
  only the service, which decides whether that is a reason to go on.
