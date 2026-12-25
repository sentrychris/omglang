# omg-update

Puts a new OMG OS beside the one that is running, and takes it back if it does
not work.

    omg-update
    omg-update --check FILE
    admin omg-update [OPTION]... FILE

Without a file it shows the two systems on the disk, and which of them starts by
itself. With one it checks who has signed the file, copies the system in it and
reads everything back. Your files and settings stay as they are, and you can go on
working meanwhile.

The new system is tried at the next start. If it does not come up, or its services
do not run, the one before it comes back by itself.

- `--check`: only say what is in the file, and who has signed it
- `--back`: start the other system next time
- `--works`: keep the system that is running, without waiting for its proof
- `--key FILE`: also trust this key, as well as those in `/etc/update-keys` and
  `/usr/lib/update-keys`
- `--older`: also install a system that is older than this one
- `--wait SECONDS`: how long a new system has to prove itself. 300 without this

It needs a system that is [installed](omg-install.md) on a disk: a stick or an image
has no room for a second one. To choose by hand which of the two starts, hold the
space bar while the computer starts.

There is no place yet that updates come from by themselves.

## Examples

    omg-update --check new.update
    admin omg-update new.update
    admin omg-update --back
