# 44. Touchpads on I2C belong to a program, which asks them

Accepted, December 2026.

## Context

The touchpad of a newer notebook is neither a PS/2 mouse nor on USB. It is on I2C, a bus on
the board, and three things are needed to hear it: the procs in the firmware's tables that say
where it is and switch it on, a driver for the controller of the bus, and the protocol on it
(HID over I2C), whose messages every touchpad describes in a small language of its own. Then
somebody has to decide what fingers mean. In Linux the first three are in the kernel, and the
last is a library that every desktop carries (libinput).

The tables are run by a program here, `omg-power` ([tools/power](../../tools/power/README.md)),
and the kernel, in raw mode, checks no memory.

## Decision

**One program does it**: `omg-touchpad` in [tools/touchpad](../../tools/touchpad/README.md),
from the registers of the controller to the click. It runs as root and reaches the registers
through `/dev/mem`. What a touchpad says about itself is read with checked memory.

**`omg-power` finds them.** It has the tables open already, and two interpreters that write to
the same registers would get into each other's way. Root asks it at `/run/power`
(`{"do": "touchpads"}`) and gets the bus, the address and the times of the signals.

**The kernel takes a mouse from a program.** What root writes to `/dev/input/event1` goes the
same way as what a real mouse says: to the desktop, and to whoever reads that file. A
program that ends lets go of the buttons it held.

**It asks, instead of being told.** Every 3 ms while a finger moves, 40 times a second
when nobody has touched it for two seconds. Interrupts of the board (GPIO) differ with every
chipset, and programs cannot wait for one.

**The gestures are few and fixed**: moving, tapping, dragging, scrolling, pressing.

**Each user's settings come from their window server**, over a socket, and last as long as that
is connected (added on 29 December 2026). The service does not read files of users as root, and
need not know who is at the screen: the last one who said something is.

## Why not something else

- **In the kernel**, as in Linux. It would have to run the tables, or be told by a program
  anyway, and would read descriptions that a device makes up without checking memory.
- **As `/dev/input/event2` with fingers**, as Linux has it, and gestures in the window server.
  Programs that want to see each finger could then. None here does. It can be added
  later without changing the rest.
- **The interrupt.** It would save the questions, about 40 a second at rest. It needs a driver
  for the pins of each chipset, and then a way to hand an interrupt to a program.

## Consequences

- An idle notebook wakes 40 times a second for this. How much of the battery that takes has
  not been measured.
- A touch does not wake a sleeping computer. A key, the lid and the power button do.
- Another controller, or a touchpad with a language of its own, is another file here and does
  not touch the kernel.
- It was written with imitated devices only, among them one that Linux's own drivers take for a
  touchpad of ELAN. The first real one, an ELAN1200, then worked at the first try, on
  27 December 2026. Those of other makers will show what these did not.
