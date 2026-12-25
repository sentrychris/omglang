# Disks of Windows and Linux

In the desktop, a USB stick with files of Windows (NTFS) or Linux (ext4, ext3, ext2) shows them by itself, in the file manager and in `/media`, to who is logged in and nobody else. "Eject" lets go of it, and logging out does, too. The disks of the computer itself are in the file manager as well, and ask for the password of somebody who may change the system. For all others, and without the desktop, there is a command:

`omg-mount` shows the files on such a disk in a directory. They can only be read. It is an ordinary program: the kernel passes on what others ask of the files, and `omg-mount` answers.

It has never seen a disk that Windows itself made, nor a real one. The Linux disks were made by the real Linux, the NTFS disks by ntfs-3g.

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

DISK can be a file with a partition in it. It runs on Linux too, with FUSE.

## What it reads

| | |
| - | - |
| **ext4, ext3, ext2** | Blocks of 1 to 64 KiB, lists of blocks and extents, small files inside of their inodes, clusters of blocks (`bigalloc`), more than 2^32 blocks. Checksums are checked where the disk has them |
| **A Linux that was not shut down** | What the journal says has to be done is done in memory. The disk stays as it is |
| **NTFS** | Clusters of 512 bytes to 2 MiB, sectors of 512 to 4096, files in many pieces, compressed files, files with holes, several names of one file, symbolic links, junctions, and the links of Linux in Windows (WSL) |
| **A Windows that is only asleep** | That is what "Shut down" does since Windows 8. The files are shown, with a note, because the latest changes are only in the memory that Windows has saved |

A file whose contents it cannot get gives an error, never zeros or something wrong:

| What | Error |
| ---- | ----- |
| A disk with BitLocker, a file that Windows or Linux has encrypted | `EACCES`: it is encrypted |
| Files that Windows keeps in the cloud, or that were moved to an archive | `ENOMEDIUM`: they are not here |
| Files that Windows has packed for itself (`compact /exe`), that a server has deduplicated, or that some other program looks after; a directory with more than a million names | `EOPNOTSUPP` |
| Damage, and a name in a directory of Windows that is older than the file it leads to | `EIO` |

Absolute links on a disk of Windows lead to the same disk, wherever it is mounted, and those to other drives lead nowhere. Large and small letters are different in names, as they are on Linux. Attributes, streams beside the contents, and who may read what on a disk of Windows are not shown. set-user-ID bits are left out.

## How it works

| File | What it does |
| ---- | ------------ |
| [`mount.omg`](mount.omg) | The command |
| [`serve.omg`](serve.omg) | Answers the kernel, in the protocol that Linux has for this: FUSE, version 7. The other side in OMG OS is [`kernel/fuse.omg`](../kernel/fuse.omg) |
| [`ext4.omg`](ext4.omg), [`journal.omg`](journal.omg) | Reads ext4 and the older two, and their journal |
| [`ntfs.omg`](ntfs.omg), [`lznt1.omg`](lznt1.omg) | Reads NTFS, and what it compresses |
| [`disk.omg`](disk.omg) | Reads pieces of a disk, never beyond its end, and keeps the last ones. Numbers and checksums |

Why it is a program and not a part of the kernel is [decision 30](../../../docs/adr/0030-filesystems-as-programs.md).

A disk can have been made to do harm. So the part of `omg-mount` that looks at what is on it has no rights. It is a process of its own that runs as nobody, and has the disk, open for reading, `/dev/fuse`, and two pipes. The part that runs as root opens the disk but reads nothing of it. `--look`, `--list` and `--get` do the same when root starts them.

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

`tests/run.sh foreign`. It reads seven small disks and compares every name, time, owner and content with what the real system says; reads them again after random changes, which may only give errors, and soon; asks nonsense; and mounts them in the real Linux where it can. [`tests/foreign/make.sh`](../../../tests/foreign/make.sh) makes the disks. For more random changes: `OMG_FOREIGN_TIMES=20000 OMG_FOREIGN_SEED=7 tests/run.sh foreign`.

The part `foreign` of `tests/os-boot.sh` does it on OMG OS: the same seven disks have to show the same files, and one more is on a stick that is pulled out. `tests/os-sticks.sh` has one in a stick beside others, in the whole system with its desktop. [`ufuse.omg`](../../../tests/fixtures/os/ufuse.omg) is a small filesystem with nothing behind it. It has to print the same on Linux and on OMG OS, and then hangs, dies, gives wrong answers and gives random ones. More of those, on OMG OS: `ufuse mad SEED ROUNDS`.

## Not there yet

- Writing. Windows and Linux both have programs to read other disks, so files can go the other way on a stick with exFAT.
- BitLocker, and Linux disks in LVM. A Linux disk in LUKS has to be a stick: [`omg-sticks`](../sticks/README.md) asks for its password.
- btrfs, XFS, and APFS of Macs.
