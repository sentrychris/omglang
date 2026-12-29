# OMG Files

A file manager: folders, copying and moving, a bin, a search, and
opening files with the right program.

```sh
bin/omg --build tools/apps/files/files.omg omg-files
./omg-files ~/Documents
```

Without a folder it begins at home. It runs on Linux (X11), also
when it is built through C, and on Windows. On macOS it would need an X
server; that was never tried.

## Nothing is lost

- What is replaced goes to the bin, and so does what is thrown away.
  Only "Delete for good" and "Empty the bin" destroy something, and both
  ask first.
- Copying, moving, renaming, throwing away and making folders can be
  taken back with Ctrl+Z, fifty steps far, and done again with Ctrl+Y. A
  copy that is taken back goes to the bin, in case somebody has worked
  on it.
- A copy has its name only once it is whole, so a copy that was stopped
  or that found the disk full leaves nothing behind that looks like the
  file.
- When something has the name already, it asks: put the new one in its
  place, keep both, or skip it, for this one or for all. Two folders can
  become one.
- Moving to another disk is copying and deleting. The original goes only
  when all of it has been copied, and only what has not changed since.
- Closing the window stops what is going on: what has been copied or
  moved by then stays, and the file in hand is left alone. It is the
  same when the window ends in another way.
- A link is copied as a link that says the same, and what it leads to is
  never copied through it or deleted with it. Copies keep the times and
  the rights of the originals.

A second process does all of this (`apart.omg`), and the searching too.
A stick that is slow, or a disk that does not answer any more, makes the
panel at the bottom stand still, but not the window. When *Stop* has no
answer after five seconds, the window goes on without: the other process
cleans up as soon as the disk lets it.

The bin is the one of the other Linux desktops
(`~/.local/share/Trash`, and `.Trash-1000` on other disks for the user
with the number 1000), so each can bring back what another has thrown
away. On Windows it is a folder of our own in the same format, in
`%LOCALAPPDATA%\omg\Trash`, not the recycle bin of Windows. `OMG_TRASH`
names another folder.

## Sticks and disks

At the left are the disks that are mounted in `/media`, `/run/media`, `/mnt`
or `/Volumes`. On OMG OS a stick has "Eject" in its menu, and disks of the
computer with files of Windows, Linux or a Mac are there as well, such as "Windows
(512 GB)". A click on one, or Enter, asks for the password of somebody who may
change the system, and then its files can be read until that user logs out:
[`omg-mount`](../../os/foreign/README.md) shows them. If Windows is only asleep,
as after "Shut down", it says that the latest changes are missing. A disk that
Windows or Linux has encrypted asks for its recovery key or password as well,
each time: nobody stores it.

Files of Windows (NTFS) and Linux (ext4 and older) can be changed after "Allow changes..." in the menu of
such a place, or in the message about something that could not be written there.
It asks first, and for a disk of the computer it needs the password again. The
menu has this for disks that `omg-mount` could change (`can_allow` in
[`disks.omg`](disks.omg)). If it cannot be done, it says why, and the files stay
as they were, to be read.

## Keys

| Keys | |
| --- | --- |
| Enter, two clicks | go into a folder, open a file |
| Backspace, Alt+Up | the folder above |
| Alt+Left, Alt+Right, Alt+Home | back, forward, home |
| letters | to the next name that begins with them |
| Shift and the arrows, Ctrl+Space, Ctrl+A | choose several, all |
| Ctrl+C, Ctrl+X, Ctrl+V | copy, cut, paste |
| Delete, Shift+Delete | into the bin, delete for good |
| F2 | rename; the ending is left alone unless you go there |
| Ctrl+Shift+N | a new folder |
| Ctrl+Z, Ctrl+Y | take back, do again |
| Ctrl+F | search; the arrow down goes to what was found, Escape back |
| Ctrl+L | type a path; `~` is home |
| Ctrl+H | show hidden files, whose names begin with a dot |
| Alt+Enter | properties: how much is in it, who may read it, whether it may be run |
| F4 | a terminal in this folder |
| F5 | look again; it does so by itself, see below |

Copying puts the paths on the clipboard as text, one in each line, so
they can be pasted into a text or a terminal. Paths that another program
has copied can be pasted here.

## What other programs change

On OMG OS, and on Linux where [`omg-watch`](raw/watch.omg) lies beside this
program, what comes, goes or changes in the folder is shown at once, a file
that grows too:

```sh
bin/omg --build --raw tools/apps/files/raw/watch.omg omg-watch
```

The kernel tells it (inotify), and it tells the window. Elsewhere, and in
folders of other computers, the window looks every two seconds whether
something has come or gone; there a file that grows is not noticed before
F5.

## Dragging

Files can be dragged onto a folder, a place at the left, the bin and the
button for the folder above. What stands beside the pointer says what
will happen: they are moved, or copied when the folder is on another
disk. A folder opens when they are held over it for a second. Escape
stops it, and Ctrl+Z takes back what has happened. Out of the bin a file
comes back by being dragged to where it should be. With Ctrl held they
are copied, with Shift they are moved.

Files go to other programs and come from them in the same way: into the
text editor, which opens them, into the terminal, which types their
names, to another window of the file manager, or to the file manager of
another desktop. On Windows they stay inside the window.

## Searching

It looks for names in the folder that is shown and in all below it. All
words must be in the name, in any order, and capitals and accents do not matter.
With `*` or `?` in it, a word is the pattern of a whole name: `*.txt`.
"Search in the files too", in the View menu, finds texts by what is in
them.

## Folders of other computers

Those that are open below `/net` ([`tools/folders`](../../folders/README.md)) stand at the left,
and "Network folders..." in the menu Go opens the window that opens and closes them. They work
like any other folder, with one difference: the computer behind them may be slow or gone. So
what is in one is found out by a second process (`far.omg`), and the window never waits for it.
After five seconds without an answer it says so, and goes on trying. A file that is thrown away
goes to a bin in that folder, as on every other disk.

Cameras and phones on USB are at the left as soon as they are plugged in (`phones.omg`). A click,
or Enter, asks [`omg-folder`](../../folders/README.md) for a folder with their files, and says
meanwhile what has to be done, such as unlocking the phone. "Eject" in the menu closes it. The
places are looked for again whenever something is mounted or plugged in.

## What opens a file

1. The program that somebody has chosen for this kind of file: "Open
   with", "Another program...", "Always use it". The choice is kept in
   `~/.config/mimeapps.list`, which other desktops read as well.
2. The one that the system prefers (`mimeapps.list` in `/etc/xdg` and
   beside the programs' entries).
3. A program of ours that lies in the same folder as this one, or in
   `PATH`: `omg-edit`, `omg-pictures`, `omg-documents`, `omg-films`,
   `omg-browser`.
4. One whose entry in `/usr/share/applications` says that it can.
5. What the system does with it: `xdg-open`, or the Explorer on Windows.

The kind of a file is told by the ending of its name, and where that says
nothing by how it begins. A program is never run without a question.

## Archives

*Unpack here* in the menu of a file, or a double click on it when no program
wants its kind, unpacks zip, tar, and what is packed with gzip, bzip2, xz or
Zstandard, such as `.tar.gz`, `.tar.xz` and `.zst`. One thing comes out
as it is called, several come out in a folder with the name of the archive,
so that they do not lie about among other files. *Compress...* makes an
archive of what is chosen; its ending says which kind.

A second process does the work, so the window goes on and shows how far it
is. *Stop* leaves nothing behind, nothing that was there is replaced, and
Ctrl+Z puts the result into the bin. What an archive cannot do to the rest
of the disk is said in [`tools/unix`](../../unix/README.md#archives).

## Not there yet

Tabs, small pictures of what is in a file, and looking into archives
without unpacking them. A pipe or a device is left out of copies, and it
says so; when something with one in it is moved to
another disk, all of it stays where it was, beside the copy.

## Files

| File | |
| --- | --- |
| `files.omg` | the program: opens the window |
| `about.omg` | the properties: whose a file is, and who may do what with it |
| `manager.omg` | the window: places, menus, going about, what is done on which key |
| `listing.omg` | the table of files |
| `far.omg` | what is in a folder of another computer, by a second process |
| `watch.omg`, `raw/watch.omg` | hearing of changes in a folder, and the program that asks the kernel for them |
| `apart.omg` | jobs, searches and counting in a second process, and what the window does when that one stands still |
| `phones.omg` | cameras and phones on USB |
| `ask.omg` | the questions: a name, something in the way, which program |
| `jobs.omg` | copying, moving, throwing away and deleting, in small pieces, and taking them back |
| `archive.omg` | unpacking and compressing, by a second process |
| `bin.omg` | the bin |
| `search.omg` | the search |
| `kinds.omg` | kinds of files |
| `opener.omg` | which program opens what, and starting it |
| `sys.omg` | paths and what is at them |

All that touches files is in `jobs.omg` and `bin.omg`, which know
nothing of windows. The tests are in
[`tests/files/`](../../../tests/files/README.md).
