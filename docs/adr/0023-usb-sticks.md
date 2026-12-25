# 23. Whoever is logged in may open, eject and erase USB sticks

Accepted, December 2026. Adds to [decision 10](0010-users-and-logging-in.md)
and [decision 15](0015-encrypted-disks.md).

## Context

The kernel puts the files of a stick into `/media` by itself, and the login
service gives them to whoever is logged in. Everything else needed root and
a terminal: opening an encrypted stick, taking one out, and making a new
one, which OMG OS could not do at all.

## Decision

**One program does it, `/bin/omg-sticks`, as root**
([`tools/os/sticks`](../../tools/os/sticks/README.md)). It touches only
disks that can be pulled out, and never the one that the system runs from.
The window and the file manager ask it, in lines of JSON, as the
installer's window asks `omg-install`.

**It needs no password.** The login service starts it for whoever is logged
in, and not only for those who may change the system. They have the stick in
their hand and can delete every file on it anyway, and no other system asks
here. The service runs this one program and passes nothing on from who asks
but what goes into the pipe.

**A new stick has one partition**, in a table of the old kind (MBR), because
everything else can read that, up to 2 TiB. **It gets FAT32 up to 32 GB and
exFAT above**, which is what such sticks are sold with, unless the user
chooses otherwise: FAT32 can be read by everything, exFAT holds files above
4 GB.

**An encrypted one is LUKS2 with the same inside**, made in the same way as an
encrypted disk. Linux opens it too. Windows and macOS do not, and the window
says so before it erases anything.

**The desktop offers to open an encrypted stick, once.** The login service
looks at each stick that turns up and writes to `/run/login/sticks` which
partitions wait for a password. Who closes the message, or ejects the stick,
is not asked again until it is plugged in anew. It is a message with a
button and not a window that takes the keyboard, because somebody may be
typing.

**Logging out closes them**, also when a program still uses a file there.
Whoever comes next has not said the password. What programs have written is
on the stick then, and whatever they try after that fails, as if the stick
had been pulled out. For that `umount2` takes `MNT_FORCE`, and `umount` has
`-f`. "Eject" does not use it: there the user can close the program.

**A program that wrote to a stick and closes it makes the kernel look at
it again**, as if it had just been plugged in. So a stick that was formatted
is in `/media` without being pulled out, whoever formatted it.

## Consequences

- A program that runs as a user can erase the sticks of that user without
  asking. It could delete their files before, too.
- Whoever holds a stick with files that other people of this computer have
  put on it can read them. FAT knows no owners.
- The key of an open stick is in the kernel, as with encrypted disks, and is
  overwritten when the stick is ejected or pulled out.
- Erasing overwrites the beginning and the end of a stick and the tables of
  its file system, not the files. What was on it can be found with the right
  tools, unless it was encrypted.
