# fsck

Checks whether everything on a disk of OMG OS is whole, and repairs what can be repaired.

    admin fsck [-q] [-a]
    admin fsck -m | -y
    fsck [-q] [-a] [-m | -y] DISK
    admin fsck -l

Without `DISK` it is the disk that this computer is running from. That can be checked at any time,
while you go on working. `DISK` is another one, as in `sdb1`, or a file with the image of a disk.
If that one is encrypted, its password is asked for.

- `-q`, `--quick`: leave out what is in the files. That takes seconds, and the rest about as long as
  reading everything on the disk
- `-a`, `--all`: list everything that was found, and not only the first 20 of each kind
- `-m`, `--mend`: repair it, after a question
- `-y`, `--yes`: repair it without a question
- `-n`, `--check`: only look, which it does anyway
- `-l`, `--list`: show which disks and partitions of this computer can be checked

## What can be repaired

Names, lists of files and what is known about free space. Files without a name get one in
`/lost+found`. If a part of these lists cannot be read, older copies are looked for on the disk.
Everything that was found is written to `/var/log/fsck.txt` on the disk that was repaired.

**What is in a file cannot be repaired.** A damaged part stays damaged, and programs that read it get
an error, never something else. Get such a file [from a backup](omg-backup.md) or delete it,
and check the disk again: then the system does not say any more that it should be checked.

While the disk with the system is repaired no program can save anything, and afterwards the computer
starts again. So save your work first. Another disk must not be in use: `admin umount` it.

Only disks of OMG OS are checked, not sticks for other computers.

## When the computer does not start any more

Start it from a stick with OMG OS. `admin fsck --list` shows which partitions it can check. With the
one of the installed OMG OS, as in `sda3`, type `admin fsck --mend sda3`. Then
[repair the system](omg-install.md) on that disk.

## Its number at the end

- `0`: everything is whole
- `1`: something was repaired
- `2`: the same, and the computer starts again
- `4`: something is damaged
- `8`: it could not be done

## Examples

    admin fsck
    admin fsck --mend
    admin fsck -y sdb1

See also [mount](mount.md), [dmesg](dmesg.md).
