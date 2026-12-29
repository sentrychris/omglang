# OMG Disk space

Shows what takes room on a disk, the largest first, and helps to get rid
of it.

```sh
bin/omg --build tools/apps/space/space.omg omg-space
./omg-space                             # your own folder
./omg-space /srv                        # this one, and then yours
```

On the [desktop](../../desktop/README.md) it opens by itself when
the user presses "Make room" in the message that the disk is nearly full.

- **Look at** chooses your folder, the whole computer, or another disk
  such as a stick. Beside it is how full that disk is.
- **The table** has what is in a folder, with all that is in the folders
  below: how much room it takes, which part of the whole that is, and how
  many files it has. Enter or two clicks go into a folder, Backspace or
  the button with the arrow go out again. Of the files that lie in the
  folder itself the 20 largest have a row each, all others share one.
- **Show in Files** opens the [file manager](../files/README.md) there,
  when it is installed.
- **Move to the bin** (Delete) asks first. In the bin a thing still takes
  the same room, but can be taken back, with the file manager.
- **Empty the bin** makes the room free, and nothing comes back after
  that. The button says how much it is.
- **F5** counts again.

A second process counts, so the window goes on answering when a disk is
slow, or does not answer at all, and it shows what is known until then. On
Linux it took 1.6 seconds for 198,000 files that the system had read before
(December 2026, a shared cloud machine, beside other work).

## What is counted

The room that files take on the disk, as `du` tells it, and not how long
they are: a file of one letter takes 4 kB on most disks, and one with
holes takes less than its length. A file with two names counts once. What
a link leads to does not count, and neither does another disk that is
mounted in a folder. Folders that you may not look at are not in the
sum; the line at the bottom says how many there are.

## Files

| File | |
| ---- | - |
| [`space.omg`](space.omg) | the places to look at, and the start |
| [`pages.omg`](pages.omg) | the window |
| [`measure.omg`](measure.omg) | counting |

The bin is that of the file manager, [`bin.omg`](../files/bin.omg), and so
is deleting, [`jobs.omg`](../files/jobs.omg).

## Limits

- What changes on the disk while the window is open is seen after F5.
- It does not know which files a program needs. Whoever may delete the
  files of the system can move them to the bin here as well.
- Files that have been deleted while a program still has them open take
  room, and nobody can see them here.

Tests: `tests/run.sh space`.
