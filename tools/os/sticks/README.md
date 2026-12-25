# USB sticks

`omg-sticks` opens encrypted USB sticks, lets go of them so that they can be pulled out, and makes new ones. In the desktop the [window for USB sticks](../../apps/sticks/README.md) does the same with the mouse, and the file manager has "Eject".

It has been tried in QEMU only, never with a real stick. What it makes was checked with `fsck.fat`, mtools and `cryptsetup` on Linux.

```
$ admin omg-sticks
sdb  8 GB, SanDisk Ultra
  sdb1, 8 GB: FAT32 (PHOTOS), in /media/PHOTOS
sdc  2 GB, Flash
  sdc1, 2 GB: encrypted. To open it: omg-sticks open sdc1
```

| Command | What it does |
| ------- | ------------ |
| `omg-sticks` | Says which sticks there are and what is on them |
| `omg-sticks open sdc1` | Asks for the password and opens it. Its files are in `/media` then |
| `omg-sticks eject sdb` | Writes everything and unmounts all of the stick. Not while a program uses its files |
| `omg-sticks format sdb --name PHOTOS` | Erases it and makes one partition with FAT32, after `erase sdb` has been typed |
| `omg-sticks format sdb --encrypt` | The same, encrypted with a password |
| `omg-sticks close` | Ejects every encrypted stick that is open, also while a program uses its files: the program gets errors from then on. The login service does that when somebody logs out |

It only touches disks that can be pulled out, and never the one that the system runs from. When a stick is pulled out before the last answer and another one gets its name, nothing is written to the other one.

## What a new stick looks like

The first sector has a partition table of the old kind (MBR) with one partition, from sector 2048 on, a multiple of 1 MiB long. It is written last: a stick that was pulled out in the middle is empty, and not half of something.

Without a password that is FAT32 (type `0C`) as Windows and `mkfs.fat` make it, with clusters of 512 bytes to 32 KiB, as Microsoft's table has it. The smallest stick has 40 MB. With a password it is LUKS2 (type `83`) as on an [encrypted disk](../crypt/README.md), with FAT32 inside, and the smallest has 56 MB. On Linux the desktop asks for its password, or `cryptsetup open /dev/sdb1 name` does.

**Erasing does not remove the old files**, only what says where they are. Somebody with the right tools can find them, unless the stick was encrypted before.

## The parts

| File | What it does |
| ---- | ------------ |
| `sticks.omg` | The command, and what it needs of the computer |
| `work.omg` | What can be done with sticks. It gets the computer as an argument, so tests can pretend one |
| `talk.omg` | `omg-sticks --talk`, for the window: requests and answers as lines of JSON |

[Decision 23](../../../docs/adr/0023-usb-sticks.md) says why nobody needs a password for this, and what follows from it.

Tests: `tests/run.sh sticks`, and `tests/run.sh os-sticks` in a whole machine.

## What is missing

- Making a stick with exFAT. One that has it can be read and written, and files above
  4 GB fit on it.
- Another password for a stick that has one. `cryptsetup luksChangeKey` on Linux does that.
- Erasing the files as well.
