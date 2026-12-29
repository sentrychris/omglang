# omg-mount

Shows the files on a disk of Windows, Linux or a Mac. On many they can be changed as well, if you want that.

    admin omg-mount [OPTION]... DISK [DIRECTORY]
    admin omg-mount --write DISK [DIRECTORY]
    omg-mount --look DISK
    omg-mount --list DISK [DIRECTORY]
    omg-mount --get DISK PATH FILE

`DISK` is a partition, such as `/dev/sda3`, or a file with one in it. Without a directory the
files are in `/media`, under the name of the disk, and it says where. `admin umount` with the
directory ends it.

It reads NTFS, ext4, ext3, ext2, btrfs, XFS, APFS, HFS+, FAT and exFAT, also on LVM and on disks that
BitLocker, LUKS or a Mac have encrypted. For those it asks for the password or the recovery key, each time.
In the desktop, [Files](../programs/files.md) does all this with sticks and disks by itself.

- `--write`: files can be changed, on a disk with NTFS, also inside of BitLocker, and on one with ext4,
  ext3 or ext2, also on volumes of LVM. If its files are there already, to be read, they change over, as
  soon as no program uses them
- `--look`: only say what is on it, as JSON
- `--list`: only show what is in a directory there
- `--get`: copy one file from it
- `--owner UID:GID`: everything belongs to this user, and nobody else sees it
- `--with DISK`: another disk that has more of the same files, for btrfs on several disks (RAID). You
  only need it when they are in files, or when one is a stick and another is not. All others are found
- `--key FILE`: open a disk with BitLocker with the file that Windows has made for that
  (`.BEK`)
- `--input`: read the password from the input, without asking
- `--stay`: do not go on in the background, and say what goes wrong
- `--talk`: for other programs that ask in a window
- `--language CODE`: the language of what it says to such a program, such as `de`

When Windows was only asleep, its latest changes are not on the disk yet. It says so, and then
nothing can be changed there. Restart Windows once instead of shutting it down, or hold Shift while
you click Shut down. A disk that was pulled out while something was written to it has to be checked by
Windows first.

A disk of a Linux that was not shut down is finished with the first change, as Linux would do it. If that
cannot be done for sure, Linux has to check it first.

**Writing is new.** Windows and Linux have checked many disks that were changed like this, but all of
them were made for that. Have a copy of what is important. Before a disk is pulled out, `umount` has to have
ended without an error.

If a disk of a btrfs with RAID1, RAID10, RAID5 or RAID6 is missing, all files can still be read, as with
Linux. It says how many disks are there.

If a disk of a Mac has several volumes, each is a directory. Some can be encrypted and others not: with an
empty password you only see the others. The disk inside of a newer Mac (since about 2018) can only be read by
that Mac, and one that an older Mac started from while it was encrypted (FileVault, 2011 to 2017) cannot be read
here yet. Sticks and external disks can.

The backups on a disk of Time Machine are in its directory `Time Machine`, one for each time. Macs also keep
some older states of their own files. They are in `.snapshots`, which `ls` and the file manager only show when you
type its name, for example `/media/Macintosh HD/.snapshots`.

Names with more than 255 bytes, such as 86 Chinese characters, are too long for a directory here. They are cut,
and end with `~` and a number, as in `~5f56ca41.txt`. On the disk the files keep their whole names.

## Examples

    admin omg-mount /dev/sda3
    admin omg-mount --write /dev/sdb1
    admin omg-mount --list /dev/sda3 /Users
    admin omg-mount --get /dev/sda3 /Users/ada/letter.txt letter.txt
