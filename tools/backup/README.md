# Backups

`omg-backup` keeps older versions of your files on a USB stick or another disk. Every version is complete, and only what is new in it takes room. In the desktop there is a [window](../apps/backup/README.md) for it, which can also make a backup whenever the stick is plugged in.

It runs on OMG OS and Linux, and should on macOS. With sticks it was tried in QEMU only, never with a real one.

```
$ omg-backup save /media/STICK/backup
Version 1: 601 files, 15 MB. It takes 5.1 MB.
$ omg-backup save /media/STICK/backup
Version 2: 601 files, 15 MB. It takes 1.4 kB.
$ omg-backup restore /media/STICK/backup ~/letters/bank.txt
From version 1, of 2026-12-24 18:30, the last one that has it.
1 file is back, 2.1 kB.
```

| Command | What it does |
| ------- | ------------ |
| `omg-backup save WHERE [FOLDER...]` | Makes a new version of these folders. Without a folder it takes what it took the last time, and leaves out what it left out then. The first time that is your home |
| `... --without '*.iso'` | Leaves out what is called like that. With a `/` it is one place in the folder: `--without Downloads/old` |
| `... --keep-all` | Does not forget old versions |
| `omg-backup list WHERE` | The versions |
| `omg-backup list WHERE PATH` | The versions that a file has there, or what is in a folder |
| `omg-backup restore WHERE [PATH...]` | Gives back these files and folders, or everything, from the last version that has them |
| `... --version 3` | From this version |
| `... --to DIRECTORY` | Puts them there and not where they were. Two that have the same name get their whole paths there |
| `... --replace` | Also in place of files that are different now. Without it they stay, and it says which |
| `omg-backup check WHERE` | Reads everything and says what is damaged |
| `omg-backup forget WHERE 3 4` | Removes these versions and what only they needed |

After each `save`, old versions are forgotten: all of the last day stay, of the last 30 days one a day, and of the time before one a week. The newest always stays, and versions of other folders are counted by themselves.

The first version takes its time: about 30 MB of photos in a second on a Xeon with 2.1 GHz, and less of what can be made smaller. After that only what is new is read.

Left out are `.cache`, the bin, folders with a [`CACHEDIR.TAG`](https://bford.info/cachedir/), pipes and sockets, and what is on another disk.

**Whoever has the stick can read the backup.** It is not encrypted. Put it on an encrypted stick, which [`omg-sticks`](../os/sticks/README.md) makes.

**Restore a backup as root only if you trust who had it.** The files get the owners and permissions that the backup says.

## When something goes wrong

- **The stick is pulled out, the power goes or the disk is full** while a version is written: that version does not exist, and all older ones are as they were. Pieces that were finished are used the next time, or go if the disk is full.
- **A file changes while it is read:** it is read again, up to three times. A program that writes to it all the time wins; then the version may have a mixture of old and new, `save` names the file, and the next version reads it again. The files of a database that is running are such a case.
- **A part of the backup is damaged:** `restore` never gives back a file that is not what was saved, and names those it cannot. After `check` or `restore` has found damage, the next `save` writes the damaged pieces again, if your files still have them. As long as something is missing, no ZIP file goes that cannot be read, since it may be in there.
- **Two of them run at the same time:** only one can save. While somebody gets files out of a backup, no version is removed from it.
- **`restore` is cut off:** every file is there as a whole or not at all. Start it again; it goes on with what is missing.

## Without this program

Every backup has `recover.py`, which gets the files out on any computer with Python 3, and `READ-ME.txt`, which explains the rest:

```sh
python3 recover.py SOMEWHERE [VERSION]
```

## What it looks like

```
backup.json                 {"format": 1, "name": ..., "made": ..., "id": ...}
pieces/00000001.zip         pieces of files, up to 1 MiB each
versions/00000001.json      one version, in one line, and the SHA-256 of that line
damaged.json                pieces that were found damaged, if there are any
```

The `id` is a random number: two sticks can have the same name, but not the same backup.

A file is cut into pieces of 1 MiB. Each piece is an entry of a ZIP file and is called like the SHA-256 of what is in it, so a piece that is there already is not written again. A ZIP file is closed at 64 MiB or 8192 pieces, so FAT32 can hold it. Its comment has the SHA-256 of its list of entries.

A version names its folders, and for each the pieces that make up its list of files. The list has one line of JSON for each file, in the order of a walk through the folders:

| Key | What it is |
| --- | ---------- |
| `path` | In the folder. If the name is not UTF-8, `path_raw` has its bytes in hex |
| `kind` | `file`, `dir`, `link`, or `missing` for one that could not be read, with `why` |
| `mode`, `owner`, `time` | Permissions, `[user, group]`, and the last change in ms since 1970 |
| `size`, `parts` | Of a file: its pieces, in order |
| `lists` | Instead of `parts`, of a file with more than 1000: pieces that have the names of its parts, one in each line |
| `changed` | When anything about it last changed. If this, `time` and `size` are the same the next time, the file is not read |
| `again` | It has to be read again all the same, as it changed when it was read or shortly before |
| `to` | Where a link leads |

The list is cut after a path whose CRC-32 ends in nine zero bits, about every 512 files. So one new file changes one piece of it, and not all behind it.

Nothing that is there is ever changed. Pieces go into a new file, which gets its name when it is on the disk; the version is written when all of its pieces are there. Only `forget` removes anything: it writes ZIP files anew of which less than half is needed, and drops the old ones after that.

## The parts

| File | What it does |
| ---- | ------------ |
| `backup.omg` | The command |
| `store.omg` | Pieces and versions on the disk |
| `save.omg`, `restore.omg` | Making a version, giving files back, checking |
| `keep.omg` | Which versions can go, and who may do what at the same time |
| `work.omg` | One version from the beginning to the end, and what is on the disks that are plugged in |
| `talk.omg` | `omg-backup --talk`, for the window: requests and answers as lines of JSON |
| `words.omg` | `READ-ME.txt` and `recover.py` |

[Decision 28](../../docs/adr/0028-backups.md) says why it is made like this.

Tests: `tests/run.sh backup`, and `tests/run.sh os-backup` in a whole machine.

## What is missing

- Extended attributes, hard links as such (each becomes a file of its own), and holes in files.
- A backup on another computer over the network.
- One new byte at the beginning of a large file makes all of its pieces new.
