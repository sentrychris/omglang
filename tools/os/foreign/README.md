# Disks of Windows, Linux and Macs

In the desktop, a USB stick with files of Windows (NTFS), Linux (ext4, ext3, ext2, btrfs, XFS) or a Mac (APFS, HFS+) shows them by itself, in the file manager and in `/media`, to who is logged in and nobody else. "Eject" lets go of it, and logging out does, too. The disks of the computer itself are in the file manager as well, and ask for the password of somebody who may change the system. If Windows (BitLocker), Linux (LUKS) or a Mac has encrypted a disk, the desktop asks for its recovery key or password, each time, and does not store it. For all others, and without the desktop, there is a command:

`omg-mount` shows the files on such a disk in a directory. They can only be read, but with NTFS and ext4 they can be changed when somebody asks for that ([below](#changing-files)). It is an ordinary program: the kernel passes on what others ask of the files, and `omg-mount` answers.

**It has never seen the disk of a person.** The only computer whose whole disk it has read is one of GitHub's Macs. What it was tried with is [at the end](#what-it-was-tried-with).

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
| `omg-mount --write DISK [DIR]` | Lets programs change the files, too, if that is possible. Otherwise it says why not. If they are there already to be read, they change over, once no program uses them |
| `omg-mount --look DISK` | Says what is on it, as JSON: the kind, its name, its size, and what somebody should know about it |
| `omg-mount --list DISK [DIR]` | Lists a directory without mounting anything |
| `omg-mount --get DISK PATH FILE` | Copies one file from it |

| Option | What it does |
| ------ | ------------ |
| `--owner UID:GID` | Everything belongs to this user, who may read all of it, and nobody else sees it. Without it the files belong to the same numbers as on the other system, or to root on a disk of Windows |
| `--with DISK` | Another disk with more of the same files, for a btrfs on several disks. It can be there several times. Without it `omg-mount` looks for them itself, beside a disk of the computer among the others in the computer, and beside a stick among other sticks |
| `--stay` | Does not go on in the background, and says what goes wrong |
| `--key FILE` | Opens a disk with BitLocker with the file that Windows has made for that (`.BEK`) |
| `--input` | Reads the password or the recovery key from the input, one line, without asking |
| `--talk` | For programs that ask in a window: a line of JSON says what is needed, and a line is the answer. When that was wrong it says so, and asks again |
| `--language CODE` | The language of what it says to such a program, such as `de`. On a terminal it speaks English |

Names on disks of Windows and Macs can be longer than the 255 bytes that Linux and OMG OS have for one: 86 Chinese or Japanese characters are enough. In the directory such a name is cut, and `~`, a number and its ending follow, as in `長い…名~5f56ca41.txt`. The file can be used with that name like any other, and on its disk it keeps the whole one, which `--list` shows.

What opens an encrypted disk is never an argument, because everybody can read those. The exit code is 2 when it does not open the disk, 3 when it is needed and nobody can be asked, and 1 for all else.

DISK can be a file with a partition in it. It runs on Linux too, with FUSE.

## What it reads

| | |
| - | - |
| **ext4, ext3, ext2** | Blocks of 1 to 64 KiB, lists of blocks and extents, small files inside of their inodes, clusters of blocks (`bigalloc`), more than 2^32 blocks. Checksums are checked where the disk has them |
| **A Linux that was not shut down** | What the journal says has to be done is done in memory. The disk stays as it is |
| **btrfs** | All subvolumes and snapshots, as directories below the topmost one. (Fedora has `/` in `root` and `/home` in `home`, openSUSE and Ubuntu in `@` and `@home`.) Files packed with zlib, LZO or Zstandard, all four kinds of checksums, which are always checked. What is there twice is read from the other place when one is damaged or cannot be read. After a crash, what programs had saved since the last whole change is only in trees that Linux calls the log, and is put in its place in memory. If that log cannot be used, a note says what is missing |
| **btrfs on several disks** | One after the other, RAID0, RAID1 with two, three and four copies, RAID10, RAID5 and RAID6, also mixed. As with Linux, one disk can be missing with RAID1, 10 and 5, and two with RAID6: what was on them is made from the others. Of one that was not there while the others were changed only that is taken whose checksum is right |
| **XFS** | What Red Hat's Linux and its relatives take when they are installed. Both kinds that Linux still knows: with checksums (since 2014), which are always checked, and the older one without. Blocks of 512 bytes to 64 KiB, holes, shared pieces. What the log says has to be done after a crash is done in memory, as with ext4 |
| **APFS** | What Macs have since 2017, inside of them and on sticks and disks that Disk Utility has made. Each volume of the disk is a directory, unless there is only one. Those that macOS has only for itself, to start and to repair, are left out. Holes, shared pieces, several names of one file, links, and the files that macOS has compressed (zlib, LZVN, LZFSE), as most of its own are. The checksums of all that says where something is are always checked; the files have none. After a crash there is nothing to repair: the newest state that is whole counts, as on a Mac |
| **APFS that is encrypted** | A volume that a Mac has encrypted on a stick or an external disk, or with FileVault on a built-in one without a chip for that. The password of any of its users opens it, or its recovery key. If others on the disk are not encrypted, an empty password shows those alone |
| **Older states of an APFS** | macOS keeps some of the last day (snapshots), and the backups of Time Machine since 2020 are nothing else. On a disk of Time Machine they are in the directory `Time Machine`, one for each backup, named after its time. On others they are in `/.snapshots`, which no list shows, because whoever copies all of a disk does not want its files thirty times: `ls /media/NAME/.snapshots`. A note says so |
| **HFS+** | What Macs had from 1998 until 2017, and what is still on many of their older disks, on most of Time Machine's from before 2020, and in disk images. "Mac OS Extended", with and without a journal, with large and small letters the same or not. What the journal says has to be done after a crash is done in memory. Files with several names, also directories with several, as Time Machine makes them, and what macOS has compressed. There are no checksums on such a disk: damage is only seen when something makes no sense |
| **What Macs encrypted before APFS** | FileVault 2 and Core Storage, of 2011 to 2017: sticks, external disks and those of Time Machine. The password opens them. Of a disk that the Mac itself starts from, what opens it is on another partition ("Recovery HD"), and that is not supported |
| **LVM** | Volumes that lie on this disk, in one or many pieces. If only one has files, they are shown, otherwise each is a directory. A note names those that it cannot read |
| **NTFS** | Clusters of 512 bytes to 2 MiB, sectors of 512 to 4096, files in many pieces, compressed files, also in the way in which Windows packs its own programs ("Compact OS", `compact /exe`: XPRESS and LZX), files with holes, several names of one file, symbolic links, junctions, and the links of Linux in Windows (WSL) |
| **A Windows that is only asleep** | That is what "Shut down" does since Windows 8. The files are shown, with a note, because the latest changes are only in the memory that Windows has saved |
| **FAT, exFAT** | FAT12, FAT16, FAT32 and exFAT inside of something else. The kernel has its own for ordinary ones, which can write |
| **BitLocker** | Disks and sticks (To Go) of Windows 7 to 11, with AES-XTS and AES-CBC, with or without the diffuser. The recovery key, a password or a file with the key opens them. So does nothing at all as long as Windows has not locked the disk yet, which it does when somebody signs in with a Microsoft account |
| **LUKS** | LUKS1 and LUKS2 with AES in XTS or CBC, passwords with Argon2 or PBKDF2, and LVM or a filesystem inside |

A file whose contents it cannot get gives an error, never zeros or something wrong:

| What | Error |
| ---- | ----- |
| A file that Windows or Linux has encrypted by itself | `EACCES`: it is encrypted |
| Files that Windows or macOS keeps in the cloud, or that were moved to an archive; files of an XFS that are on its second disk ("realtime") | `ENOMEDIUM`: they are not here |
| Files that a server has deduplicated, whose contents Windows 8.1 has left in an image (WIMBoot), or that some other program looks after; a directory with more than a million names; files of a btrfs that are on a disk of it that is not here; files that macOS has compressed with something that Apple has not described (LZBITMAP) | `EOPNOTSUPP` |
| Damage, and a name in a directory of Windows that is older than the file it leads to | `EIO` |

Absolute links on a disk of Windows lead to the same disk, wherever it is mounted, and those to other drives lead nowhere. Large and small letters are different in names, as they are on Linux. Names on an HFS+ have accents as characters of their own, and here they are put on their letters. A name that has a `/` on the Mac has a `:` here, as in the Mac's own terminal. Attributes, streams beside the contents, and who may read what on a disk of Windows are not shown. set-user-ID bits are left out.

## Changing files

In the file manager, "Allow changes..." in the menu of a stick or disk with NTFS, ext4, ext3 or ext2 does it, after a question, and `omg-mount --write` without the desktop. Why nobody gets it without asking is [decision 48](../../../docs/adr/0048-writing-to-disks-of-windows.md).

**It is new. Windows and Linux found nothing wrong with the disks that were changed like this, but all of them were made for that. Nobody has tried it with a disk that somebody works with.**

Files and directories can be made, written, made longer and shorter, renamed, moved and removed, and get other times. If something on the disk is damaged, or it has a switch against writing, it is only read. A disk that the system itself has mounted, or has made something of (LVM, RAID), is refused.

### On disks of Windows

It works with NTFS, also when BitLocker has encrypted it. Then the recovery key or the password is asked for again. Files can also be marked so that nobody writes to them. A disk is only read when

- Windows is asleep on it, or it was pulled out while something was written to it. Windows has to look at it first;
- BitLocker has not finished encrypting all of it, or is taking that back.

While something is being changed the disk is marked as "to be checked". That goes away one second after the last change, or after ten seconds with changes all the time, and at `umount`, which waits for it. So if the power fails, Windows checks the disk the next time that it sees it, and until then nothing can be changed here either.

What cannot be done there: links, other owners and permissions (what is made gets those of its directory, as in Windows), names with any of `\ : * ? " < > |` or a dot or a space at the end, and changing files that Windows has encrypted by itself or left in the cloud. Compressed files are written without compressing what is new, and one that Windows has packed as its own programs is unpacked first, as Windows does it. Large and small letters are different, but two names that differ only in them cannot be in one directory. When the list of all files (`$MFT`) is in very many pieces, the disk can be "full" for new files before it is.

### On disks of Linux

It works with ext4, ext3 and ext2, whatever their settings, but not with quotas, with clusters of blocks (`bigalloc`) or with a protection against two computers at once (`mmp`). There are links, several names of one file, owners and permissions as well. With `--owner`, and so in the desktop, everything is shown as one user's own. What is new then belongs on the disk to whom its directory belongs, and only what the owner of a file may do with it can be changed.

The journal of the disk is used as Linux does it ([decision 52](../../../docs/adr/0052-writing-to-disks-of-linux.md)). So if the power fails, a disk is in order the next time, here and on Linux: what is missing is at most what was written in the last second, or ten seconds with changes all the time, and nothing that a program has made sure of (`fsync`). If a Linux was not shut down, its journal is finished here with the first change. When that cannot be done for sure, and always with ext2, which has no journal, Linux has to check the disk first.

It also works on volumes of LVM, as installers of Linux make them, also inside of a LUKS that the kernel knows. When several have files they are changed all at once, and something can only be copied from one to another, not renamed. What LVM has written about its volumes is never changed. A volume is only read when there is a snapshot of it, when several computers use the group or another one owns it (`system_id`), or when the list has something in it that is not known here.

What cannot be done there: pipes, sockets and devices, changing the mode of a file with a list of rights (ACL), and changing anything in directories that Linux has encrypted, or in which large and small letters are the same. What is new gets no ACL and no label of SELinux.

## How it works

| File | What it does |
| ---- | ------------ |
| [`mount.omg`](mount.omg) | The command |
| [`serve.omg`](serve.omg) | Answers the kernel, in the protocol that Linux has for this: FUSE, version 7. The other side in OMG OS is [`kernel/fuse.omg`](../kernel/fuse.omg) |
| [`long_names.omg`](../../lib/long_names.omg) | Names of more than 255 bytes, which Windows and Macs allow and kernels do not |
| [`ext4.omg`](ext4.omg), [`journal.omg`](journal.omg) | Reads ext4 and the older two, and their journal |
| [`btrfs.omg`](btrfs.omg), [`btrfs_log.omg`](btrfs_log.omg), [`parity.omg`](parity.omg) | Reads btrfs, what is only in its log, and what was on a disk of a RAID5 or RAID6 that is gone |
| [`others.omg`](others.omg) | Which disks of the computer may have the rest of a btrfs |
| [`apfs.omg`](apfs.omg), [`apfs_packed.omg`](apfs_packed.omg), [`apfs_keys.omg`](apfs_keys.omg) | Reads APFS, what macOS has compressed there (with [`lzfse.omg`](../../lib/lzfse.omg)), and the keys of encrypted volumes |
| [`older.omg`](older.omg) | Shows older states of a volume as directories |
| [`hfs.omg`](hfs.omg), [`hfs_log.omg`](hfs_log.omg) | Reads HFS+, and what is only in its journal |
| [`xfs.omg`](xfs.omg), [`xfs_log.omg`](xfs_log.omg) | Reads XFS, and what is only in its log |
| [`ntfs.omg`](ntfs.omg), [`lznt1.omg`](lznt1.omg) | Reads NTFS, and what it compresses (with [`lzx.omg`](../../lib/lzx.omg) for what Windows packs as its own programs) |
| [`change.omg`](change.omg) | Answers the kernel for files that can be changed, and says when all has to be on the disk |
| [`ntfs_write.omg`](ntfs_write.omg) | Changes NTFS. The rules that keep a disk whole are at its top |
| [`ntfs_bits.omg`](ntfs_bits.omg), [`ntfs_tree.omg`](ntfs_tree.omg), [`ntfs_rights.omg`](ntfs_rights.omg) | Which clusters are free, the sorted names of directories, and who may do what with a new file |
| [`ext4_write.omg`](ext4_write.omg) | Changes ext4 and the older two. What it stands on: [`ext4_space.omg`](ext4_space.omg) (what is in use, and how changes get to the disk), [`ext4_files.omg`](ext4_files.omg), [`ext4_dirs.omg`](ext4_dirs.omg), [`ext4_log.omg`](ext4_log.omg) (the journal), [`ext4_hash.omg`](ext4_hash.omg) (how names in large directories are sorted) |
| [`fat.omg`](fat.omg) | Reads FAT and exFAT |
| [`bitlocker.omg`](bitlocker.omg), [`luks.omg`](luks.omg), [`corestorage.omg`](corestorage.omg), [`lvm.omg`](lvm.omg) | Make a disk out of what is inside of one. The first and the last can also write |
| [`plist.omg`](plist.omg) | The lists in which macOS keeps what it knows about such a disk |
| [`open.omg`](open.omg) | Finds out what is on a disk, and what is in that, and asks for a key |
| [`disk.omg`](disk.omg) | Reads pieces of a disk, never beyond its end, and keeps the last ones. Numbers and checksums |

Why it is a program and not a part of the kernel is [decision 30](../../../docs/adr/0030-filesystems-as-programs.md).

A disk can have been made to do harm. So the part of `omg-mount` that looks at what is on it has no rights. It is a process of its own that runs as nobody, and has the disk, open for reading, `/dev/fuse`, and two pipes. With `--write` it has the disk open for writing as well, and nothing else: OMG OS lets it write only inside of this volume. The part that runs as root opens the disk but reads nothing of it. `--look`, `--list` and `--get` do the same when root starts them.

A btrfs on several disks says which one it is, and how many there are. Then the part that runs as root asks one more process without rights about each of the others, which has only that one, and starts the first again with all that belong to it. Anybody can write on a stick that it belongs to a disk of the computer. So a stick is never put together with one of those: the files on it would be shown to whoever has the stick. Whoever may name disks can do that with `--with`.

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

Every error is a `panic` whose text begins with `damaged:`, `encrypted:`, `not supported:` or `not here:`. Nothing is believed that the disk says: each number is checked before it is used, no loop is as long as a number on the disk says without a limit, no tree is gone through whose nodes lead to one that was there already, and a directory or a list that would fill the memory is refused. Where the disk has a checksum of what it says, that is compared, also inside of packed files.

## Tests

`tests/run.sh foreign`. It reads 27 small disks and four btrfs on several and compares every name, time, owner and content with what the real system says; reads them again after random changes, which may only give errors, and soon; asks nonsense; and mounts them in the real Linux where it can. BitLocker, LUKS and Core Storage are put around some of them by [`lock.omg`](../../../tests/foreign/lock.omg), [`linux.omg`](../../../tests/foreign/linux.omg) and [`core.omg`](../../../tests/foreign/core.omg), and what stands in front of an encrypted disk, in LVM, in the trees of btrfs and APFS, and in the inodes, directories and log of XFS is changed at random as well, with checksums that are right for it. [`tests/foreign/make.sh`](../../../tests/foreign/make.sh) makes the disks on Linux, [`mac.sh`](../../../tests/foreign/mac.sh) those of Macs on a Mac, and [`mac_time.sh`](../../../tests/foreign/mac_time.sh) lets Time Machine make backups. For more random changes: `OMG_FOREIGN_TIMES=20000 OMG_FOREIGN_SEED=7 tests/run.sh foreign`.

Nine more were made to do harm by [`harm_apfs.py`](../../../tests/foreign/harm_apfs.py) and [`harm_hfs.py`](../../../tests/foreign/harm_hfs.py): trees that lead to themselves, sizes that would fill the memory, names with orders for a terminal. Each has to give an error at once. Such disks have sums that are right, so random changes do not find what they do.

The part `foreign` of `tests/os-boot.sh` does it on OMG OS: eleven of the disks have to show the same files, and so do three that are encrypted. One more is on a stick that is pulled out. `tests/os-sticks.sh` has some in the whole system with its desktop: on sticks beside others, and with BitLocker on a stick and on a disk of the computer. [`ufuse.omg`](../../../tests/fixtures/os/ufuse.omg) is a small filesystem with nothing behind it. It has to print the same on Linux and on OMG OS, and then hangs, dies, gives wrong answers and gives random ones. More of those, on OMG OS: `ufuse mad SEED ROUNDS`.

What writes to NTFS is tested by [`ntfs_test.omg`](../../../tests/foreign/ntfs_test.omg): it makes random changes and compares all files with what they should be, then [`ntfs_check.omg`](../../../tests/foreign/ntfs_check.omg) looks at every record, index and cluster. Damaged disks are changed as well, which may only give errors. Through the kernel, random calls have to give the same as on an ordinary disk, on Linux and on OMG OS. On GitHub [`windows.ps1`](../../../tests/foreign/windows.ps1) does this on Windows, with disks that Windows has made, and with some that it has encrypted with BitLocker: `chkdsk` has to find nothing, and Windows has to see the same files. By hand: `ntfs_test random IMAGE SEED COUNT`. What `chkdsk` has corrected is in `System Volume Information\Chkdsk` on the disk, in more words than on the screen.

For ext4 there is [`ext4_test.omg`](../../../tests/foreign/ext4_test.omg), which does the same (both use [`changes.omg`](../../../tests/foreign/changes.omg)) and asks Linux' `e2fsck`. `ext4_test crash IMAGE SEED COUNT TIMES` lets the power fail: of what was written since the disk was last told to keep all, only some arrives, in pieces of 512 bytes. Then the disk has to be as it was after one group of changes or after the next, for Linux and for us, and what was sure has to be there. Half of these failures are right before the disk is told to keep all, when the most is on its way: a write that comes too early was not found without that.

`tests/os-sticks.sh` changes a stick from the desktop and ejects it, changes a disk before somebody logs out, and once more right before the machine is switched off.

## What it was tried with

By hand, beside the tests above. "The same" is every name, time and content.

- **NTFS**: 7 small disks that Windows itself has made, from the test data of [dfVFS](https://github.com/log2timeline/dfvfs) and [libbde](https://github.com/libyal/libbde): the same as with ntfs-3g. Files that Windows packs as its own programs: Windows Server 2025 and Windows 11 (on ARM) packed about 4,400 files of their `System32` each, in all four ways, and one of 4.5 GB, and all had the same contents. Such files were among others on 36 disks that got 300 random changes each and 8 more with BitLocker; `chkdsk` of both found nothing wrong.
- **BitLocker**: 21 disks that Windows 10 and 11 have encrypted, from the tests of cryptsetup. Whoever published them has wiped the files, but says what has to come out: 19 of them give that, byte for byte, with every key, password and file that there is. Windows had not finished encrypting the other two, and they are refused. And a stick (To Go) of Windows 7 with files on it, from dfVFS. Written to: disks that Windows 11 (on ARM) and Windows Server 2025 have encrypted on GitHub, in each of the four ways that they know, 16 times 300 random changes on either. `chkdsk` found nothing wrong, and Windows had the same files.
- **LUKS**: 9 kinds of disks that cryptsetup 2.7 has made, one of them with the settings that Ubuntu uses. LUKS1 and LVM from dfVFS.
- **ext4, ext3, ext2**, written to: 64 disks of 16 kinds with 1000 random changes each, looked at by `e2fsck` 1.47 after every 50; 48 disks for which the power failed 50 to 60 times each; directories with 30,000 names and with 66,000 directories, a file in 3000 pieces and one with something 2 TB from its beginning. Linux 6.17 in a virtual machine read 30 of our disks, 20 of them after a power failure, changed them, and we changed them again: the same each time.
- **btrfs**: 8 kinds of disks that Linux 6.18 and btrfs-progs 6.6 have made, with 1,248 names each: the same as with Linux. 128 disks as a crash leaves them, in the middle of up to 1,200 random changes by programs that save now and then, with and without subvolumes, packed files and checksums: each has the files that Linux finds when it mounts it. 21 of them had nothing in the log. On several disks: 28 sets of two to six with RAID0, RAID1 (two and three copies), RAID10, RAID5 and RAID6, half of them after a crash. They were read 101 times, with all disks or without as many as can be missing, and had the same files as with Linux. So had one that `btrfs balance` and `btrfs replace` had moved from one disk to three, with several kinds of RAID at the same time, and two with a disk that had missed some changes.
- **XFS**: 6 kinds with checksums, made by Linux 6.18 and xfsprogs 6.6, with blocks of 1 to 64 KiB and up to 5,421 files, and 4 without, made by Ubuntu's Linux 6.17 in a virtual machine: the same as with Linux. About 65 disks after a crash in the middle of random work, some with a log whose last part was not written, one that had gone round, shared pieces, holes that were made later and many attributes: each has the files that Linux finds after it has repaired the disk.
- **APFS**: the disk that macOS 15 itself runs from, on one of GitHub's Macs with a processor of Intel: 26,051 files of its sealed system and of its data, read while it was in use, were the same as macOS shows, with their contents (up to 30 MB of each) and with what Apple has packed with its own methods. 10 disks that macOS made for this, and 10 more on which it did up to 900 random things, copied 18 times in the middle of that: the same as macOS showed after a crash. One with three volumes, one of them encrypted, and one from dfVFS that is encrypted.
- **HFS+**: 11 disks that macOS made, and 24 copies of four of them in the middle of random work: the same as macOS showed when it had repaired them with the journal. 6 more that Linux 6.17 has written, with up to 6,692 names. The order of 51,912 names in directories of 5 disks is as we compare them.
- **Core Storage** (FileVault 2 before APFS): one disk that a Mac has encrypted in 2016, from dfVFS, opens with its password. All others were made by our own `core.omg`, after what [libfvde](https://github.com/libyal/libfvde) has written down about the format: macOS 15 cannot make them any more.
- **Older states**: the one that macOS 15 itself runs from, and one that Time Machine keeps on the disk of the Mac: 13,289 files in them were the same as macOS shows in the same state, while newer ones were beside them.
- **Time Machine**: one disk with two backups that macOS 15 has made of a few files on one of GitHub's Macs. Every name, time and content in both is as macOS shows it, without what Spotlight keeps there: it writes to its files where they are, also in the backups.

None of these came from a computer that somebody works with.

## Not there yet

- Writing to btrfs and XFS, and to anything in a LUKS that the kernel does not know. Files can go the other way on a stick with exFAT.
- BitLocker with a key that only the chip of the computer has (TPM), without a recovery key. The chip gives it only to the Windows that it was made for.
- LUKS with other ciphers than AES, with a file for a key, or with its header on another disk. LVM with volumes on several disks, thin ones, snapshots and RAID.
- btrfs on several disks when each is encrypted by itself in a way that the kernel does not know, or when it was grown from a disk that must not change ("seed"). To see that two sticks belong together, both have to be there before the first is opened; else that one shows what it has alone, until it is opened again.
- XFS with its log or its files on a second disk. On one that was made with `mkfs.xfs -n version=ci` large and small letters are the same for Linux, but here names are only found as they are written.
- Writing to APFS. A Fusion drive, whose files are on two disks. Backups that Time Machine has made on another computer or a NAS: those are in a disk image there (`.sparsebundle`).
- The built-in disk of a Mac with a T2 chip or with a processor of Apple: the chip encrypts it with a key that never leaves it. No other computer can read that.
- Writing to HFS+. Core Storage on a disk that a Mac starts from when that is encrypted (FileVault 2), on two disks (Fusion), or with several volumes. The HFS that Macs had until 1998.
