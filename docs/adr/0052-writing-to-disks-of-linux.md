# 52. Disks with ext4 can be changed, and its own journal keeps them whole

Accepted, December 2026. It goes on from [decision 48](0048-writing-to-disks-of-windows.md), which
is about disks of Windows.

## Context

Nearly every Linux is installed on ext4, and so are many USB disks that only see Linux. OMG OS reads
them. Unlike NTFS, all of ext4 is described, its journal as well, and Linux has a program, `e2fsck`,
that says what is wrong with a disk. So here we can do better than "check it if the power fails".

## Decision

**As with Windows, nobody gets it without asking.** `omg-mount --write` and "Allow changes..." do
it, by the same program without rights. The type of such a mount is `fuse.omg-ext`.

**What says where files are goes through the journal.** Changes are made in memory first. Many
are written together: to the journal, a mark behind them, then to their places. If the power
fails, Linux finds all of such a group or nothing of it, as after a crash of its own, and so do we.
What is in a file is written at once, to places that nobody else has. A block that was given back
is used again only when it is on the disk that it was given back.

**After a crash we do what Linux does.** With the first change what is in the journal gets to its
place, and files that were being removed go away, whoever had begun that. If the journal has
something in it that cannot be known for sure, the disk is only read until Linux has seen it.

**A change that cannot be finished is taken back.** When the disk is full or makes no sense in the
middle of it, what was changed in memory is as before. After something that makes no sense there
are no more changes.

**Without a journal (ext2)** the disk is marked as not in order while something is written, as
Linux does it, and only Linux can check it when the power has failed right then.

**Owners and rights are kept.** Mounted by root as they are, what somebody makes belongs to them, as
on Linux. When all of a disk is shown as one user's own, as with a stick, what is new belongs to
whom its directory belongs: the numbers of users mean something else on another computer.

## Why not something else

- **In the kernel.** [Decision 30](0030-filesystems-as-programs.md) holds for writing as well. A
  large file is written with about 400 MB/s through the kernel of Linux, where the same computer
  has 1200 without us, and no mistake here can harm more than that disk.
- **ext4 as OMG OS' own filesystem.** That has its own needs ([decision 9](0009-an-installed-disk.md)),
  among them checksums of contents.
- **The code of others.** Linux and e2fsprogs are GPL. Nothing was taken from them; they were used to
  look at the same disks.

## Consequences

- `tests/foreign/ext4_test.omg` makes changes at random, on disks of many kinds, and `e2fsck` has to find
  nothing. It also lets the power fail at any moment, with writes that arrive in part and out of order.
- Not changed there: disks with quotas, with clusters of blocks (`bigalloc`), or with a protection against
  two computers at once; files and directories that Linux has encrypted; directories without
  a difference between large and small letters.
- Lists of rights (ACL) stay, but what is new gets none, and the mode of a file that has one cannot be
  changed. Where a directory hands one on, only the owner may do something with what is new. Labels of
  SELinux are not given to what is new either, so Fedora needs `restorecon` for it.
