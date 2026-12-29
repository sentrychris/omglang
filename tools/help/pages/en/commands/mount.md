# mount, umount

Puts what is on a disk into a directory, and takes it out again.

    mount
    admin mount [-r] [-t TYPE] [-o OPTIONS] DEVICE DIRECTORY
    admin mount -o remount,ro[,force] DIRECTORY
    admin mount -o remount,rw DIRECTORY
    admin umount [-f | -l] DIRECTORY

`mount` alone shows what is where now. The desktop does this for sticks by itself, and
[omg-sticks](omg-sticks.md) ejects them. For disks of Windows, Linux and Macs there is
[omg-mount](omg-mount.md).

- `-r`: nobody can write to it
- `-t TYPE`, `-o OPTIONS`: for programs that look after a filesystem. The system sees by itself
  what is on a disk. `OPTIONS` are words with commas between them: `ro`, `rw`, `nosuid`, `nodev`,
  `noexec`
- `-o remount,ro`: nobody can write any more to what is mounted there already. That fails while a
  program has a file open for writing, unless with `force`: then the program gets errors
- `-o remount,rw`: and now they can again
- `-f`, `-l`: `umount` also takes away what is in use. Programs with a file open there get
  errors from then on

Before a stick is pulled out, `umount` has to have ended without an error: then everything is
written.

## Examples

    mount
    admin mount -r /dev/sdb1 /mnt
    admin umount /mnt
