# 29. OMG OS beside another system: three partitions of its own

Accepted, December 2026. Adds to how [decision 9](0009-an-installed-disk.md)
and [decision 12](0012-updates-that-can-be-undone.md) lay out a disk.

## Context

Until now OMG OS took a whole disk. Most people have one disk, with Windows
or Linux on it, and nobody gives that up to try something. So it has to live
in the space that the other system leaves free. A mistake there costs somebody
their files, and we cannot try it on real computers.

A disk with UEFI has one partition for all systems to start from (ESP), and
each puts its files into a directory there. The firmware keeps a list of what
it can start in variables of its own.

## Decision

**OMG OS writes only into its own partitions, and adds those to the table.**
It gets three, one behind the other, in the largest piece of free space: the
slots, its own FAT32 for UEFI, and the files. That is the layout of a whole
disk, moved. Updates, encryption, repairs and the choosers work as they do
there, and only have to know where it begins.

**Not even the ESP of the others is touched.** But Microsoft says that two of
them on one disk "shouldn't be created" and are "not supported in Windows".
So our partition for UEFI does not say that it is one: the first two partitions
have types that only we know. Windows leaves partitions of unknown types alone
and does not show them as drives. The firmware does not mind. An entry names a
partition by its GUID and a file on it, and UEFI reads FAT from any partition.

**The firmware gets an entry**, first in the order, and nothing else there
changes. The kernel can now call the firmware while the system runs, which it
could not before: with page tables of its own for that, and so that a fault in
the firmware's code stops only that call. It offers the variables as files in
`/sys/firmware/efi/efivars`, as Linux does, and lets root write to the four
kinds that are about starting.

**Our chooser asks which system**, for five seconds, when the entry says so.
It starts another one by asking the firmware to do that once (`BootNext`) and
starting the computer again.

**The table is changed at the very end**, one sector at a time, and the copy
that counts comes last. At any moment there is a whole table that has all the
partitions of the others.

## Why not something else

- **Our file in the ESP of the others.** It is the custom, and what every
  Linux does. But then we write into a file system that Windows needs in
  order to start, with our own code for FAT, on disks that we have never
  seen. Theirs is often only 100 MB, too, and nearly full.
- **Making a partition of Windows smaller.** That means changing NTFS.
  Windows can do it, and knows what it is doing.
- **Starting the other system from our chooser**, as GRUB does. BitLocker
  measures what ran before Windows, and would ask for its recovery key.
- **A disk that is divided for a BIOS.** It has four places for partitions, and
  one start code that the other system owns. Computers that were made for
  Windows 8 and later have a GPT.
- **Leaving the order to the setup of the firmware.** Many people never find
  it, and OMG OS would be installed and not start.

## Consequences

- 96 MiB of that space are not for files, or 292 MiB with sectors of 4096 bytes.
- Whoever has two disks can still give OMG OS one of them. It gets an entry
  in the firmware too, which some computers need for a disk that is built in.
- A firmware that looks at the type of the partition although it need not will
  not start OMG OS. The other system then starts as before.
- The two new types, and that the three partitions have numbers that follow each
  other, are in `install/table.omg` and `kernel/mount.omg`. Disks out there
  keep them.
- Secure Boot still has to be off.
- Nobody has tried it on a real computer. The installer and the
  [guide](../../tools/os/install/README.md#beside-another-system) say so, and
  ask for a backup first, until somebody has.
