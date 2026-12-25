# Backups

A window that keeps older versions of your files on a USB stick or another
disk, and gets files back. It is in the list of programs on OMG OS, and runs
on Linux too.

- **Back up now** makes a new version of your home on the chosen disk. The
  first one takes as long as copying everything; after that only what is new
  is written. It can be stopped, and the stick may even be pulled out: the
  older versions stay as they are.
- **Whenever this disk is plugged in, back up without asking**: the desktop
  makes a version a few seconds later, and another one every hour while the
  disk stays in. It says when the first is made, and always when one could not
  be made. It knows the backup by a number in it, so a stranger's stick that is
  called the same does not get your files.
- **Get files back…** shows the folders of the last version. Another one can
  be chosen above them. The files go back to where they were or into a new
  folder. What is different now stays, unless you say otherwise.
- **Remove this version…** makes room. Old versions also go by themselves: of
  the last day all stay, of the last month one a day, and before that one a
  week.
- **Check…** reads everything and says what is damaged.

A backup of another user or another computer is in the list as well. Files can
be taken from it, but nothing is saved to it: after a computer was lost, that
is where its files are.

**Whoever has the disk can read the backup**, unless the disk is encrypted.
[USB sticks](../sticks/README.md) makes encrypted ones.

What is saved, what is left out and what a backup looks like is in the guide of
[`omg-backup`](../../backup/README.md), which does the work and can more: other
folders than your home, patterns to leave out, and the versions of one file.

| File | What it is |
| ---- | ---------- |
| `backup.omg` | The program |
| `window.omg` | What is in the window |

What the desktop does by itself is in
[`shell/backups.omg`](../../desktop/shell/backups.omg). It reads
`~/.config/omg-backup.json`, where the window writes which backups are meant.

Tests: `tests/run.sh backup` has a user with a mouse and keys, also one who
does anything in any order; `tests/run.sh os-sticks` makes a backup with the
window on OMG OS.
