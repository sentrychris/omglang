# Installing

How OMG OS comes from a stick or an image onto a disk of the computer.

OMG OS can take a whole disk, and **everything on it is lost** then. Or it uses the free space of
a disk with Windows or Linux and leaves the rest as it is. Both have been tried in virtual
machines only and never on a real computer: use one whose disk may be lost, or
[make a copy](files.md) of all files first.

1. Start the computer from the stick or the image.
2. Open "Install OMG OS" in the launcher, or type `admin omg-install` in the
   terminal.
3. Choose the disk. Those that cannot be used say why. If it has enough free space,
   choose whether everything on it is to be kept.
4. Give the computer a name, and say where it is.
5. Say whether your files are to be encrypted. Then nobody can read them who takes
   the disk away, and the computer asks for a password each time it starts. **If
   you forget it, the files are lost.** This cannot be changed later.
6. The last question shows once more which disk it is, what is lost and what stays, and says
   which words you have to type. Nothing is written before that.

It then writes, reads everything back and compares. Take the stick out and start
again. The new system asks who uses it.

The disk needs room for the system twice, because an
[update](../commands/omg-update.md) goes beside the one that is running, and about
150 MB more. Computers with a BIOS and with UEFI can start it, but not while Secure Boot is on: that is
switched off in the setup of the computer.

## Beside Windows or Linux

The computer has to start with UEFI, and the disk has to have 1 GB or more that belongs to no
partition. Before that:

- **Copy your files** somewhere else. A mistake in the table of a disk makes all of it unreadable
- **Make room**: in Windows the program for managing disks can shrink a partition. Leave what
  becomes free as it is
- **Have the recovery key ready** if Windows encrypts its disk (BitLocker). It may ask for it
  afterwards
- **Switch Windows off completely**: hold Shift while you click on the button for it. Otherwise it only
  sleeps, and its files are still open

When the computer starts, OMG OS shows the other systems for five seconds, and a number starts
one. The desktop can restart into them, too, where it is switched off.
[omg-start](../commands/omg-start.md) changes the order.

## An installed system does not start any more

Start from the stick, open "Install OMG OS", choose the disk and "Repair the system on it…". It puts
the system of the stick beside the one on the disk. Everything in `/home` and `/etc` stays. A
newer version on a stick gets onto the disk in the same way.

If the window says instead that its files are damaged, it cannot be repaired, and "Go on" erases the
disk. Does it still start? Then make a [backup](../programs/backup.md) there first, on another stick: it
says which files could not be saved. After that, install OMG OS again and get your files back from
the backup.

[omg-install](../commands/omg-install.md) has what it can do in the terminal.
