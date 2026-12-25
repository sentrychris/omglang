# 28. A backup is a directory of ZIP files that any computer can read

Accepted, December 2026.

## Context

OMG OS had no way to keep a second copy of anything but copying it by
hand. A backup is needed on the worst day: the computer is gone, the
stick is ten years old, and perhaps nobody has OMG OS any more. It must
also be made often, so it has to be quick, and small.

## Decision

**One program, `omg-backup`, and a format of our own made of formats that
everybody has** ([`tools/backup`](../../tools/backup/README.md)). Files are
cut into pieces of 1 MiB, each piece is called like its SHA-256, and pieces
lie in ZIP files. A version is a list of files, in JSON, with the names of
their pieces.

**Every backup carries what reads it**: `recover.py`, 90 lines that need
only Python 3, and a page of text that explains the rest. The tests use that
program as the judge of ours.

**An ordinary user makes it, without root**, of their own files. The system
itself is not in it: it can be installed again.

**It works on FAT32 and exFAT**, as sticks have it. So there are no links in
it, no file above 64 MiB, and permissions are in the lists.

**What is there is never changed.** New files get their names when they are on
the disk, and a version is written last. Whatever goes wrong while a new
version is made, the older ones cannot suffer. Removing versions is the only
thing that removes anything, and writes what is still needed before it does.

**Old versions go by themselves**, the closer together the older they are.

**The desktop makes one by itself only on the stick that the user has
ticked.** It is known by a random number in the backup and not by its name, or
anybody could take all files along by plugging in a stick of the same name.

**It is not encrypted.** A stick can be, as a whole (decision 23), and that is
where the password is asked for already. A second way of encrypting would
need its own passwords, its own review and its own mistakes.

## Other ways

- **A copy of the folder for each version, with hard links** for what is the
  same (as Time Machine once did, or `rsync --link-dest`): anybody can read it
  without a program, but FAT32 and exFAT have no links.
- **The format of restic or borg**: good ones, and there are programs for them.
  Both encrypt always, so whoever has only the stick and Python gets nothing
  out, and following them exactly is more work than all of this.
- **One ZIP or tar file for each version**: simple, and each takes as much room
  as all the files.
- **Cutting files where their content says so**, so that a byte more at the
  beginning does not make all pieces new. It reads every byte once more, in
  a language that needs 25 ns for that. Most large files are photos and films,
  which never change. It can be added later without a new format: a piece has
  any length up to 1 MiB.

## What follows

- A version costs a look at every file, and reading those that changed.
  Whoever changes a file and sets its time back is not noticed, unless the
  system says when anything about it changed, as OMG OS and Linux do.
- A stick that dies takes all versions with it. For anything that matters
  there should be two.
- Version 1 of the format must stay readable for ever. `format` in
  `backup.json` and in each version is there for the day when there is a 2.
