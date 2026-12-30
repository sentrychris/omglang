# Checking and repairing a disk

`fsck` says whether everything on a disk of OMG OS is whole, and repairs what can be repaired. It checks the disk that the computer is running from while everybody goes on working. The reasons for how that is done are in [decision 59](../../../docs/adr/0059-checking-a-disk-in-use.md), and the format of the disk is in [OMGFS.md](../OMGFS.md).

```
$ admin fsck
Checking nvme0n1p7, which this computer is running from

A part of this file is damaged. Whoever reads it gets an error there:
    /home/ada/photos/lake.jpg  (4 KiB of 2,930)

These names lead to nothing any more. A repair removes them:
    /home/ada/notes/monday.txt

Nothing on the disk says what was in the damaged parts. Get those files from a backup or
delete them, and check the disk again. Files of the system itself come back when it is
repaired from a stick for installing OMG OS.

To repair the rest: admin fsck --mend
```

| | |
| --- | --- |
| `fsck` | the disk that this computer is running from |
| `fsck sdb1`, `fsck sdb` | another partition of OMG OS, or the one on that disk |
| `fsck disk.img` | the image of a disk, on Linux, macOS and Windows too: `omg tools/os/check/fsck.omg disk.img` |
| `-l`, `--list` | show which disks and partitions of this computer can be checked |
| `-q`, `--quick` | leave out what is in the files, which takes the longest |
| `-a`, `--all` | list everything that was found, not only the first 20 of each kind |
| `-m`, `--mend` | repair it, after a question; `-y`, `--yes` without one |

It ends with the numbers that `fsck` has on Linux: 0 when everything is whole, 1 when it was repaired, 2 when it was repaired and the computer starts again, 4 when something is damaged, 8 when it could not be done.

If another disk is encrypted, it asks for its password. When it is not given on a terminal, it is the first line of the input.

## Who says that a disk should be checked

When something damaged is met, the disk keeps a mark until `fsck` finds everything whole. The kernel says so in its messages at the start, and in `/proc/fs/omgfs`, which everybody may read:

```
sda3 check /
```

`refuses` in place of `check` means that nothing is written to this disk any more, because it does not take writes or because only an older state of it is whole. A disk without either has no line, so the file is usually empty.

The [desktop](../../desktop/shell/damage.omg) looks there every ten seconds and shows a message. Its button "Check" opens a terminal with `admin fsck`, for users of the group `admin`; others are told to ask one of them. "Later" is until the next login.

## What a repair does

- Names that lead to nothing are removed, and files that no name leads to get one in `/lost+found`.
- If a block with names or lists cannot be read, older copies of it are looked for on the disk. They are often still there, because nothing is written over as long as there is other room. What comes from one is listed, since it may be from before the last changes.
- Sizes, numbers of links and the room that is free are worked out from the files.
- When two files claim the same block, it stays with the one whose checksum fits.
- If even `/` is gone, a new one is made, and everything that was found is in `/lost+found`.

**What was in a damaged part of a file is lost**, and only a [backup](../../backup/README.md) has it. The part stays damaged, so that whoever reads it gets an error and not zeros.

Everything that was found is written to `/var/log/fsck.txt` on that disk. Until the repair is complete, what was on the disk before counts, also when the power fails.

## The disk that the computer is running from

To look at it does not disturb anybody. To repair it, no program may save anything meanwhile, and what programs know of their files may not be true any more. So the computer starts again afterwards, and `fsck` asks before.

If the computer does not start from it any more: start it from a [stick](../install/README.md) with OMG OS, and type `admin fsck --mend sda3` there, with the partition that `admin fsck --list` shows. Then "Repair the system on it" in the installer can put the system on it again. The installer itself refuses a disk with damaged files.

## The parts

| File | What it does |
| --- | --- |
| [`fsck.omg`](fsck.omg) | The command: which disk, what is said, and the way to repair the running system |
| [`rescue.omg`](rescue.omg) | Reads all that can still be read, works out what a whole filesystem with it is, and writes that |
| [`../omgfs.omg`](../omgfs.omg) | The format. Its `check` is what [`image.omg check`](../image.omg) uses |
| [`../kernel/held.omg`](../kernel/held.omg) | The state of a disk at one moment, as the file `/sys/block/sda/sda3/held`, while others go on writing |
| [`../kernel/remount.omg`](../kernel/remount.omg) | `mount -o remount,ro` and `rw`: takes a disk from those who write, and goes on from what is there afterwards |

## Tests

- [`tests/fixtures/os/omgfs-rescue.omg`](../../../tests/fixtures/os/omgfs-rescue.omg), in the suite `os`: disks that are damaged in nine ways at random, with checksums that are wrong and with ones that are right. Afterwards each has to be whole, with everything that was not damaged, and no file may have other contents without that being said. Then the kernel's own code reads the repaired disks, and has to find the same as `omgfs.omg`. For more than the usual 60 disks: `tests/os/files.sh DIRECTORY 10`.
- [`tests/os-check.sh`](../../../tests/os-check.sh): machines in QEMU whose disks are checked while others write, damaged, repaired, and started again.
- `tests/os-boot.sh`, part `cryptupdate`: the same for an encrypted disk.

No disk that broke by itself has been repaired by this yet: all of the damage was made.

## Left out

- Other filesystems: `fsck.fat` and `fsck.exfat` on Linux check sticks.
- Marking places on a disk as bad. A disk that says that it cannot read or write should be replaced.
- The installer does not use this by itself (K63).
