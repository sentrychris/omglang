# USB sticks

`omg-sticks` opens encrypted USB sticks, changes their passwords, lets go of them so that they can be pulled out, and makes new ones. In the desktop the [window for USB sticks](../../apps/sticks/README.md) does the same with the mouse, and the file manager has "Eject".

It has been tried in QEMU only, never with a real stick. What it makes was checked with `fsck.fat`, `fsck.exfat`, mtools and `cryptsetup` on Linux.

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
| `omg-sticks open sdc1` | Asks for the password and opens it. Its files are in `/media` then. Files of Linux (ext4, btrfs, XFS), Windows (NTFS) or a Mac (APFS, HFS+) in it can only be read at first (the file manager can allow more for those of Windows): [`omg-mount`](../foreign/README.md) shows them. So can a stick that Windows has encrypted (BitLocker To Go), which has a recovery key as well, or Linux in another way than we do |
| `omg-sticks password sdc1` | Asks for the password that it has and for another one, which it has from then on. It does not matter whether it is open |
| `omg-sticks password sdc1 --only` | No other password opens it any more than the one that is typed. There can be others when the stick was pulled out while its password was changed, or from Linux; `password` says so |
| `omg-sticks eject sdb` | Writes everything and unmounts all of the stick. Not while a program uses its files: it waits three seconds for one that only looks |
| `omg-sticks format sdb --name PHOTOS` | Erases it and makes one partition, after `erase sdb` has been typed |
| `omg-sticks format sdb --as exfat` | The same with exFAT, or with `--as fat32`. Without that a stick above 32 GB gets exFAT and a smaller one FAT32 |
| `omg-sticks format sdb --encrypt` | The same, encrypted with a password |
| `omg-sticks close` | Ejects every encrypted stick that is open, also while a program uses its files: the program gets errors from then on. The login service does that when somebody logs out |

It only touches disks that can be pulled out, and never the one that the system runs from. When a stick is pulled out before the last answer and another one gets its name, nothing is written to the other one.

## What a new stick looks like

The first sector has a partition table of the old kind (MBR) with one partition, from sector 2048 on, a multiple of 1 MiB long. It is written last: a stick that was pulled out in the middle is empty, and not half of something.

Without a password that is one of two:

| | FAT32 (type `0C`) | exFAT (type `07`) |
| - | --------------- | ----------------- |
| For whom | Everything reads it | Windows, macOS, Linux since 2020, and most devices that take cards above 32 GB |
| Largest file | 4 GB | The whole stick |
| Clusters | 512 bytes to 32 KiB, by Microsoft's table | 4, 32 or 128 KiB, as Windows takes them |
| Its name | Capitals | As it was typed |

The smallest stick has 40 MB. With a password it is LUKS2 (type `83`) as on an [encrypted disk](../crypt/README.md), with either of them inside, and the smallest has 56 MB. On sticks and disks with sectors of 4096 bytes the smallest cluster has as many, and the smallest stick 264 MB, or 280 MB with a password. On Linux the desktop asks for its password, or `cryptsetup open /dev/sdb1 name` does.

**Erasing does not remove the old files**, only what says where they are. Somebody with the right tools can find them, unless the stick was encrypted before.

**A password that somebody else knows is not made harmless by changing it.** What it opened is written over, but the memory in a stick may put that somewhere else and keep the old piece, where somebody with the right tools finds it. Then only erasing the stick with a new password helps: that draws a new key.

## The parts

| File | What it does |
| ---- | ------------ |
| `sticks.omg` | The command, and what it needs of the computer |
| `work.omg` | What can be done with sticks. It gets the computer as an argument, so tests can pretend one |
| `exfat.omg` | An empty exFAT. FAT32 is made by [`fat32.omg`](../install/fat32.omg) of the installer |
| `talk.omg` | `omg-sticks --talk`, for the window: requests and answers as lines of JSON. The login service adds `--for UID:GID`, whose the files of a Linux or Windows are. `allow` lets programs change files of Windows |

[Decision 23](../../../docs/adr/0023-usb-sticks.md) says why nobody needs a password for this, and what follows from it.

Tests: `tests/run.sh sticks`, and `tests/run.sh os-sticks` in a whole machine.

## What is missing

- Erasing the files as well.
