# Files and folders

What you make is in your home folder, and the program Files shows it.

Everybody has one: `/home/ada` belongs to Ada, and nobody else can look into it.
In the terminal `~` stands for it. New texts, pictures of the screen and what you
unpack are there too.

- **Find something**: `Ctrl+F` in [Files](../programs/files.md) looks for names in the
  folder that is open and in all below it. "Search in the files too" in the menu
  View looks for texts by what is in them.
- **Get something back**: what you throw away is in the bin, at the left in
  Files, until you empty it. Drag it out, or choose "Put back where it was" with
  the right button. `Ctrl+Z` takes
  back the last thing that you did.
- **Choose another program** for a kind of file: right button, "Open with",
  "Another program", and "Always use it".
- **Unpack an archive** (`.zip`, `.tar.gz` and others): two clicks on it, or
  "Unpack here". "Compress" makes one.
- **Make room**: [Disk space](../programs/space.md) shows what takes most of it. What is
  in the bin takes room until the bin is emptied.

## Sticks

A USB stick is there a moment after it was plugged in: Files shows it at the
left, and its files are in `/media`. Before you pull it out, click
on its name there with the right button and choose "Eject": a message says when everything is
written.

Sticks and memory cards have FAT32 or exFAT, which are read and written. Files of Windows (NTFS) and
Linux (ext4, btrfs, XFS) can only be read. Those of Windows can be changed after a click on "Allow
changes..." in the same menu as "Eject". If a stick is encrypted, the desktop asks for its password.

[USB sticks](../programs/sticks.md) erases a stick and encrypts it.

## Cameras and phones

Plug it in with a USB cable, and choose "Show its files" in the message that comes up, or
its name at the left in Files. A phone has to be unlocked, and it asks what the cable is
for: choose the transfer of files, whatever your phone calls it. Copy your pictures from
there into your own folder, like any other files.

The pictures of most cameras and phones are in the folder `DCIM`. Phones also take files,
most cameras do not. If you have copied something to a phone, choose "Eject" in the menu of
its name before you pull it out.

There is no bin on these devices: Files asks before it deletes something there for good.

## Backups

A disk can break, and a computer can be stolen. [Backups](../programs/backup.md) keeps older versions of
your files on a stick, also by itself whenever the stick is plugged in, and gets single files back.

## Hidden files

Names that begin with a dot are left out. Programs keep their settings in them,
most of them in `~/.config`. `Ctrl+H` shows them.

## In the terminal

[ls](../commands/ls.md) shows what is in a folder, [cp](../commands/cp.md) copies, [mv](../commands/mv.md) moves and renames,
[find](../commands/find.md) looks for files and [grep](../commands/grep.md) for words in them. [rm](../commands/rm.md) deletes
at once: it does not know the bin.
