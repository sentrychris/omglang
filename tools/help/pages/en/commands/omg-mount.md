# omg-mount

Shows the files on a disk of Windows or Linux. They can only be read.

    admin omg-mount [OPTION]... DISK [DIRECTORY]
    omg-mount --look DISK
    omg-mount --list DISK [DIRECTORY]
    omg-mount --get DISK PATH FILE

`DISK` is a partition, such as `/dev/sda3`, or a file with one in it. Without a directory the
files are in `/media`, under the name of the disk, and it says where. `admin umount` with the
directory ends it.

It reads NTFS, ext4, ext3, ext2, btrfs, FAT and exFAT, also on LVM and on disks that BitLocker or
LUKS have encrypted. For those it asks for the password or the recovery key, each time.
In the desktop, [Files](../programs/files.md) does all this with sticks and disks by itself.

- `--look`: only say what is on it, as JSON
- `--list`: only show what is in a directory there
- `--get`: copy one file from it
- `--owner UID:GID`: everything belongs to this user, and nobody else sees it
- `--key FILE`: open a disk with BitLocker with the file that Windows has made for that
  (`.BEK`)
- `--input`: read the password from the input, without asking
- `--stay`: do not go on in the background, and say what goes wrong
- `--talk`: for other programs that ask in a window
- `--language CODE`: the language of what it says to such a program, such as `de`

When Windows was only asleep, its latest changes are not on the disk yet. It says so.

## Examples

    admin omg-mount /dev/sda3
    admin omg-mount --list /dev/sda3 /Users
    admin omg-mount --get /dev/sda3 /Users/ada/letter.txt letter.txt
