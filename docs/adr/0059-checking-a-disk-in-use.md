# 59. The disk of a running system is checked from a state that is held, and repaired by a program

2026-12-29. Accepted; built.

## Context

The kernel says at the start when something on its disk was damaged, and that the disk should be
checked. Until now that took another computer: `image.omg check` reads a disk that nobody writes to.
People have one computer. And a disk that is damaged could not be repaired at all, only read as far
as it went and installed anew.

OMGFS 3 ([decision 24](0024-filesystem.md)) never writes over anything that the last state on the disk
leads to. So a state that is a minute old is still there completely, if only nobody uses its blocks
again. Other systems need a snapshot for that, or let nobody write.

## Decision

**The kernel holds a state still, and does not check anything itself.** Root opens
`/sys/block/sda/sda3/held` and reads the partition as it was at that moment. The blocks of that state are
not used again until the file is closed, and what takes turns on the disk is kept in memory. Everybody
goes on working. When room or memory gets scarce the held state ends, and the reader gets an error:
the files of the others come first.

**A program without knowledge of the kernel looks for damage and repairs it.** `fsck`
([guide](../../tools/os/check/README.md)) is the same program for the running disk, for another one and
for an image on Linux, macOS or Windows. It can be tried on thousands of damaged disks in seconds, which a
kernel cannot, and a mistake in it does not stop a computer.

**It takes every item by itself.** A checker that goes down from the root loses everything below the
first block that cannot be read. This one collects all items that are left, looks for lost ones in older
blocks, which are often still there, and works out what a whole filesystem with them is. Then it writes
all lists anew into free room, and one block at the end makes them count. If the power fails before that,
the old state counts.

**What is lost is said, and never made up.** Contents whose checksum is wrong stay damaged after a
repair, so that programs get an error for them. A block of which nobody knows what was in it is made one
that counts as damaged, and does not become zeros. What comes from an older block is listed.

**For a repair of the running disk nobody may write, and then the computer starts again.** `mount -o
remount,ro,force` takes the disk from all programs; the program writes to the partition itself, which the
kernel allows only then; and the computer starts again, because what programs and the kernel have in
memory does not fit any more. It asks before that.

**Nothing repairs by itself.** Not at the start, where nobody could answer, and not without a question.

## Why not something else

- **Checking at the start**, before anything uses the disk, as `fsck` on other systems. That makes a
  computer with a large disk wait, and is not needed: a power cut leaves OMGFS whole.
- **Repairing in the kernel.** The code for it is as large as all of OMGFS in the kernel, would hardly ever
  run, and would run then with the disk of a person.
- **Repairing while others write.** What is wrong with the lists cannot be put right beside programs that
  change them.
- **Leaving out `force`**, as Linux does, where `remount,ro` fails while a file is open for writing. Then a
  person would have to find and end every such program, the desktop among them.

## Consequences

- While somebody checks, deleted files give no room back, and up to 4 KiB of memory for each 128 MiB of disk
  that others change.
- A repair needs room on the disk for all lists again. If there is not enough, it says so and changes nothing.
- An image of 500 GiB with 100,000 small files took 4 seconds and 170 MB of memory. On a real disk nobody has
  measured it, and all damage so far was made on purpose.
