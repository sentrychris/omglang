# 38. A guest from a stick: all in memory, and nothing else is written to

Accepted, December 2026.

## Context

OMG OS has run in virtual machines only. Whether its drivers get on with real computers can
only be found out there, by people whose computers have Windows and their files on them. They
will do it once, for an evening, if it cannot cost them anything. We have to learn as much as
possible from that, most of all when it fails: then there is no log, because nearly no
computer has a serial port, and often no picture either.

The image for a disk could be written to a stick, but then the system runs from that stick,
with files that change while it runs, and treats the computer's disks as its own.

## Decision

**A system from a stick is a guest.** The loader reads the whole disk of the system into memory
and says so to the kernel. A guest writes to that disk in memory and to the one volume that
its loader was read from. Everything else is refused, whoever asks: disks, other sticks, the
registers of what drives them, the firmware's variables, the clock. One proc in the kernel
decides (`guest_may_write`), where all disks pass, and the drivers ask it again. There is no
option that turns this off.

**The stick is an ordinary one**, with FAT32 and a few files, which can be put there by copying
them. Windows can read what the system writes on it.

**The report begins before the system does.** The loader writes down what the firmware says
while the firmware can still write files. It asks what to do, and offers less after a try that
failed, because it can see from the report how that ended.

**The log survives a crash in memory.** The kernel keeps a copy with a checksum at a place that
the loader chose, and starts the computer again when it stops or stands still. Memory usually
keeps what it has during that. The next time the loader finds it and writes it to the stick.
The same lines are on the screen until the desktop is there, for a photograph.

## Why not something else

- **Running from the stick** instead of from memory. It needs less memory, but every mistake in
  our USB driver, the first thing that may fail, would take the system with it.
- **Leaving the computer's disks out** (no drivers for them). Then we would not learn whether
  these drivers work, which is much of what we want to know. They are read, and never written.
- **The firmware's variables for the log**, as Linux does it (pstore). That is a write to the
  computer, and there have been ones that did not start any more with their store full.
- **Sending the report over the network.** It would need a network that works, and people
  should be able to read first what they give away.

## Consequences

- The system needs about 1 GiB of memory, and what somebody saves outside the stick is gone.
- What a guest finds out cannot be a benchmark of the disk drivers' writes. These have still
  been tried in virtual machines only.
- A program with all rights could still harm the computer through the registers of other
  devices: the firmware's methods for battery and lid need them. None of ours does.
- Log and report must not say whose computer it is. Whoever adds a line to either has to think
  of that.
