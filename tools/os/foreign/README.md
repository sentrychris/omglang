# Disks of Windows and Linux

In the desktop, a USB stick with files of Windows (NTFS) or Linux (ext4, ext3, ext2, btrfs) shows them by itself, in the file manager and in `/media`, to who is logged in and nobody else. "Eject" lets go of it, and logging out does, too. The disks of the computer itself are in the file manager as well, and ask for the password of somebody who may change the system. If Windows (BitLocker) or Linux (LUKS) has encrypted a disk, the desktop asks for its recovery key or password, each time, and does not store it. For all others, and without the desktop, there is a command:

`omg-mount` shows the files on such a disk in a directory. They can only be read. It is an ordinary program: the kernel passes on what others ask of the files, and `omg-mount` answers.

**It has never seen a real disk, nor all of the disk of a computer with Windows or Linux on it.** What it was tried with is [at the end](#what-it-was-tried-with).

```
$ admin omg-mount /dev/sda3 /mnt
Windows is only asleep, and has not written everything to the disk. To see its latest changes
here, restart it once instead of shutting it down, or hold Shift while you click Shut down.
$ ls /mnt/Users
```

| Command | What it does |
| ------- | ------------ |
| `omg-mount DISK DIR` | Shows the files of a partition, like `/dev/sda3`, in a directory. Only for root. `umount DIR` or `umount /dev/sda3` ends it |
| `omg-mount DISK` | The same in `/media`, under the name of the disk, on OMG OS. It says where |
| `omg-mount --look DISK` | Says what is on it, as JSON: the kind, its name, its size, and what somebody should know about it |
| `omg-mount --list DISK [DIR]` | Lists a directory without mounting anything |
| `omg-mount --get DISK PATH FILE` | Copies one file from it |

| Option | What it does |
| ------ | ------------ |
| `--owner UID:GID` | Everything belongs to this user, who may read all of it, and nobody else sees it. Without it the files belong to the same numbers as on the other system, or to root on a disk of Windows |
| `--stay` | Does not go on in the background, and says what goes wrong |
| `--key FILE` | Opens a disk with BitLocker with the file that Windows has made for that (`.BEK`) |
| `--input` | Reads the password or the recovery key from the input, one line, without asking |
| `--talk` | For programs that ask in a window: a line of JSON says what is needed, and a line is the answer. When that was wrong it says so, and asks again |
| `--language CODE` | The language of what it says to such a program, such as `de`. On a terminal it speaks English |

What opens an encrypted disk is never an argument, because everybody can read those. The exit code is 2 when it does not open the disk, and 1 for all else.

DISK can be a file with a partition in it. It runs on Linux too, with FUSE.

## What it reads

| | |
| - | - |
| **ext4, ext3, ext2** | Blocks of 1 to 64 KiB, lists of blocks and extents, small files inside of their inodes, clusters of blocks (`bigalloc`), more than 2^32 blocks. Checksums are checked where the disk has them |
| **A Linux that was not shut down** | What the journal says has to be done is done in memory. The disk stays as it is |
| **btrfs** | All subvolumes and snapshots, as directories below the topmost one. (Fedora has `/` in `root` and `/home` in `home`, openSUSE and Ubuntu in `@` and `@home`.) Files packed with zlib, LZO or Zstandard, all four kinds of checksums, which are always checked. What is there twice is read from the other place when one is damaged or cannot be read |
| **LVM** | Volumes that lie on this disk, in one or many pieces. If only one has files, they are shown, otherwise each is a directory. A note names those that it cannot read |
| **NTFS** | Clusters of 512 bytes to 2 MiB, sectors of 512 to 4096, files in many pieces, compressed files, files with holes, several names of one file, symbolic links, junctions, and the links of Linux in Windows (WSL) |
| **A Windows that is only asleep** | That is what "Shut down" does since Windows 8. The files are shown, with a note, because the latest changes are only in the memory that Windows has saved |
| **FAT, exFAT** | FAT12, FAT16, FAT32 and exFAT inside of something else. The kernel has its own for ordinary ones, which can write |
| **BitLocker** | Disks and sticks (To Go) of Windows 7 to 11, with AES-XTS and AES-CBC, with or without the diffuser. The recovery key, a password or a file with the key opens them. So does nothing at all as long as Windows has not locked the disk yet, which it does when somebody signs in with a Microsoft account |
| **LUKS** | LUKS1 and LUKS2 with AES in XTS or CBC, passwords with Argon2 or PBKDF2, and LVM or a filesystem inside |

A file whose contents it cannot get gives an error, never zeros or something wrong:

| What | Error |
| ---- | ----- |
| A file that Windows or Linux has encrypted by itself | `EACCES`: it is encrypted |
| Files that Windows keeps in the cloud, or that were moved to an archive | `ENOMEDIUM`: they are not here |
| Files that Windows has packed for itself (`compact /exe`), that a server has deduplicated, or that some other program looks after; a directory with more than a million names; files of a btrfs that are on another disk of it | `EOPNOTSUPP` |
| Damage, and a name in a directory of Windows that is older than the file it leads to | `EIO` |

Absolute links on a disk of Windows lead to the same disk, wherever it is mounted, and those to other drives lead nowhere. Large and small letters are different in names, as they are on Linux. Attributes, streams beside the contents, and who may read what on a disk of Windows are not shown. set-user-ID bits are left out.

## How it works

| File | What it does |
| ---- | ------------ |
| [`mount.omg`](mount.omg) | The command |
| [`serve.omg`](serve.omg) | Answers the kernel, in the protocol that Linux has for this: FUSE, version 7. The other side in OMG OS is [`kernel/fuse.omg`](../kernel/fuse.omg) |
| [`ext4.omg`](ext4.omg), [`journal.omg`](journal.omg) | Reads ext4 and the older two, and their journal |
| [`btrfs.omg`](btrfs.omg) | Reads btrfs |
| [`ntfs.omg`](ntfs.omg), [`lznt1.omg`](lznt1.omg) | Reads NTFS, and what it compresses |
| [`fat.omg`](fat.omg) | Reads FAT and exFAT |
| [`bitlocker.omg`](bitlocker.omg), [`luks.omg`](luks.omg), [`lvm.omg`](lvm.omg) | Make a disk out of what is inside of one |
| [`open.omg`](open.omg) | Finds out what is on a disk, and what is in that, and asks for a key |
| [`disk.omg`](disk.omg) | Reads pieces of a disk, never beyond its end, and keeps the last ones. Numbers and checksums |

Why it is a program and not a part of the kernel is [decision 30](../../../docs/adr/0030-filesystems-as-programs.md).

A disk can have been made to do harm. So the part of `omg-mount` that looks at what is on it has no rights. It is a process of its own that runs as nobody, and has the disk, open for reading, `/dev/fuse`, and two pipes. The part that runs as root opens the disk but reads nothing of it. `--look`, `--list` and `--get` do the same when root starts them.

What opens an encrypted disk goes from the terminal or the window through the part that runs as root to the one without rights, over a pipe. That one works out the key of the disk and has it in its memory until the disk is let go. It is written nowhere, and is in no argument, no log and nothing below `/proc`. Whoever guesses has to pay for each try what Windows or Linux wanted: about a second with BitLocker, and with LUKS as long as the disk says. Ubuntu wants 1 GiB of memory for each password. That takes about half a minute here, and 2 GiB.

**A filesystem** is an object like this, for whoever wants to add one:

| | |
| - | - |
| `root` | The number of the topmost directory |
| `kind`, `label`, `size`, `free`, `notes` | What it is, its name, bytes, and sentences for a person |
| `info(nr)` | `{kind, mode, uid, gid, links, size, blocks, atime, mtime, ctime}` of a file, times in ns since 1970. `kind` is `file`, `dir`, `link` or `other`; the last also has `type`, the bits of a pipe, a socket or a device, and `rdev` |
| `list(nr)` | The names in a directory: `[name, number, kind]` |
| `look(nr, name)` | The number of what has this name there, or `none` |
| `read(nr, at, n)` | Bytes of a file, fewer at its end |
| `target(nr)` | Where a link leads, as bytes |

Every error is a `panic` whose text begins with `damaged:`, `encrypted:`, `not supported:` or `not here:`. Nothing is believed that the disk says: each number is checked before it is used, no loop is as long as a number on the disk says without a limit, and a directory or a list that would fill the memory is refused.

## Tests

`tests/run.sh foreign`. It reads fourteen small disks and compares every name, time, owner and content with what the real system says; reads them again after random changes, which may only give errors, and soon; asks nonsense; and mounts them in the real Linux where it can. BitLocker and LUKS are put around some of them by [`lock.omg`](../../../tests/foreign/lock.omg) and [`linux.omg`](../../../tests/foreign/linux.omg), and what stands in front of an encrypted disk, in LVM and in the trees of btrfs is changed at random as well, with checksums that are right for it. [`tests/foreign/make.sh`](../../../tests/foreign/make.sh) makes the disks. For more random changes: `OMG_FOREIGN_TIMES=20000 OMG_FOREIGN_SEED=7 tests/run.sh foreign`.

The part `foreign` of `tests/os-boot.sh` does it on OMG OS: eight of the disks have to show the same files, and so do three that are encrypted. One more is on a stick that is pulled out. `tests/os-sticks.sh` has some in the whole system with its desktop: on sticks beside others, and with BitLocker on a stick and on a disk of the computer. [`ufuse.omg`](../../../tests/fixtures/os/ufuse.omg) is a small filesystem with nothing behind it. It has to print the same on Linux and on OMG OS, and then hangs, dies, gives wrong answers and gives random ones. More of those, on OMG OS: `ufuse mad SEED ROUNDS`.

## What it was tried with

By hand, beside the tests above. "The same" is every name, time and content.

- **NTFS**: 7 small disks that Windows itself has made, from the test data of [dfVFS](https://github.com/log2timeline/dfvfs) and [libbde](https://github.com/libyal/libbde): the same as with ntfs-3g.
- **BitLocker**: 21 disks that Windows 10 and 11 have encrypted, from the tests of cryptsetup. Whoever published them has wiped the files, but says what has to come out: 19 of them give that, byte for byte, with every key, password and file that there is. Windows had not finished encrypting the other two, and they are refused. And a stick (To Go) of Windows 7 with files on it, from dfVFS.
- **LUKS**: 9 kinds of disks that cryptsetup 2.7 has made, one of them with the settings that Ubuntu uses. LUKS1 and LVM from dfVFS.
- **btrfs**: 8 kinds of disks that Linux 6.18 and btrfs-progs 6.6 have made, with 1,248 names each: the same as with Linux. Two disks with everything on both (RAID1): each of them alone.

None of these came from a computer that somebody works with.

## Not there yet

- Writing. Windows and Linux both have programs to read other disks, so files can go the other way on a stick with exFAT.
- BitLocker with a key that only the chip of the computer has (TPM), without a recovery key.
- LUKS with other ciphers than AES, with a file for a key, or with its header on another disk. LVM with volumes on several disks, thin ones, snapshots and RAID.
- btrfs with files spread over several disks (RAID0, 10, 5, 6). After a crash, what programs had saved in the last half minute (the tree that Linux calls the log) is missing, and it says so.
- XFS, and APFS of Macs.
