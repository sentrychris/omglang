# omg-install

Installs OMG OS on a disk of this computer. **It erases everything that is on
that disk**, or only uses the free space on it, and asks before it writes.

    admin omg-install [OPTION]...

It shows the disks and asks which one, what the computer is called, where it is, and
whether the files are to be encrypted. On the desktop the program Install OMG OS does
the same with a window. The guide [Installing](../guides/install.md) goes through it.

- `--list`: only show the disks
- `--beside`: only use free space, and leave everything else on the disk as it is. The
  computer has to start with UEFI
- `--repair`: makes a disk start again that has OMG OS on it. What is in `/home` and
  `/etc` stays, and so does the system that was there. The computer starts OMG OS first
  again, as after installing
- `--name NAME`: what the computer is called
- `--zone ZONE`: where it is, such as `Europe/Berlin`
- `--password FILE`: encrypt the files, with the first line of this file for a
  password
- `--keyboard NAME`: the keyboard that the login screen begins with, such as `de`. The
  password of the disk is typed on it when the computer starts. Without this it is the one
  that the login screen has here
- `--plain`: do not encrypt them
- `--image FILE`: write a file with a disk in it, for a virtual machine, instead of a
  disk; with `--size SIZE`, such as `4G`, that large
- `--from IMAGE`: install the system that is in this file, not the one that is running

- `--language CODE`: the language of the new system, such as `de`

What is answered with an option is not asked. The last question, before anything is written, is
always asked.

See also [omg-disk](omg-disk.md) for the passwords of an encrypted disk, and
[omg-update](omg-update.md).
