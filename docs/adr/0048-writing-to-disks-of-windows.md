# 48. Disks of Windows can be changed, when somebody asks for it

Accepted, December 2026. It changes a point of [decision 30](0030-filesystems-as-programs.md),
which left writing out. [Decision 52](0052-writing-to-disks-of-linux.md) is about disks of Linux.

## Context

Half of the sticks and nearly all large USB disks that people have come with NTFS, and so does the
Windows beside OMG OS. Until now they could only be read. Microsoft has never described NTFS
completely, and a mistake costs somebody their files. Two things make it possible all the same: the
reader is here and was compared with others, and GitHub has machines with Windows, whose `chkdsk`
says about any disk what is wrong with it.

## Decision

**It is the same program.** `omg-mount --write` answers the kernel for these files as it does for
those that are only read, without rights and as nobody. It has the disk once more, open for
writing, and nothing else. The kernel lets only the program that looks after a volume write to the
partition below it.

**Nobody gets it without asking.** Sticks and disks are shown to be read, as before. In the file
manager "Allow changes..." says what it means and asks. The menu has it only for disks where it
makes sense: the type of such a mount is `fuse.omg-ntfs`. For a disk of the computer it needs the
password of somebody who may change the system.

**When there is a doubt, it is not changed.** Not while Windows is asleep, whose memory of the disk
would be older than the disk; not when the disk is marked as "to be checked"; not when something
does not fit together. Then the files are shown to be read, with a sentence that says why.

**Inside of BitLocker it is the same.** Most new computers with Windows have encrypted disks. What is
written there is encrypted as Windows does it, sector by sector, and only when Windows has finished
encrypting all of the disk and the three lists of its keys say the same. Where those are, nothing is
ever written: NTFS has to know these places as in use, or nothing can be changed. The key is asked
for again, because nobody has kept it.

**The mark comes first.** Before the first change the disk is marked as "to be checked", and the
mark goes when everything is written: a second after the last change, ten seconds after the first
at the latest, and at `umount`. If the power fails in between, Windows checks the disk by itself.
There is no journal of ours. That of Windows is emptied, since what it says is older, and the list
of changes that searches and backups read is begun anew, which tells them to look at everything.

**A file is written as a whole.** What describes it is changed in memory and then written anew, so
there is one way to do that and not one for each kind of change.

## Why not something else

- **The code of others.** ntfs-3g is GPL, and in C. Nothing was taken from it, nor from Linux; it
  was only used to look at the same disks.
- **By default**, as in Linux. No disk that somebody works with has been changed by this yet. When
  many have been, this can be decided again.
- **A journal that Windows understands.** Its format is not described, and a wrong one is worse
  than none. The price is a check by Windows after a power cut.

## Consequences

- `umount` waits until the program has written everything (`FUSE_SYNCFS`), and so do ejecting,
  logging out and switching off.
- CI runs `chkdsk` on Windows, on disks that were changed at random, with and without BitLocker. Our own check
  (`tests/foreign/ntfs_check.omg`) runs everywhere, but it knows only what we know of NTFS.
- Not possible there: making links, other owners, changing files that Windows has encrypted, packed
  (`compact /exe`) or left in the cloud, and names that Windows does not take.
