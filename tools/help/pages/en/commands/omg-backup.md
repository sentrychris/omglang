# omg-backup

Keeps older versions of your files on a stick or another disk, and gets them back.

    omg-backup save WHERE [FOLDER]...
    omg-backup list WHERE [PATH]
    omg-backup restore WHERE [PATH]...
    omg-backup check WHERE
    omg-backup forget WHERE NUMBER...

`WHERE` is a directory on that disk which only this program uses, such as
`/media/STICK/backup`. The first time it makes it. The program [Backups](../programs/backup.md)
does the same with a window.

`save` makes a new version. Every version is complete, but only what is new in it takes room.
Without a folder it saves the same as the last time, or your home. Old versions go by
themselves: all of the last day stay, of the last month one a day, and before that one a week.

- `--without PATTERN`: not what is called like that, as in `'*.iso'`. With a `/` in it that is
  one place, as in `Downloads/old`
- `--keep-all`: do not forget old versions

`list` shows the versions, the versions that a file has there, or what is in a folder.

`restore` gives back these files and folders, or everything, from the last version that has them.

- `--version NUMBER`: as they were in this version
- `--to DIRECTORY`: put them there, and not where they were
- `--replace`: also in place of files that are different now

`check` reads everything and says what is damaged. `forget` removes versions.

**Whoever has the disk can read the backup.** Put it on an encrypted stick, which
[omg-sticks](omg-sticks.md) makes. On any other computer with Python 3, the program `recover.py` in the backup gets the
files out.

## Examples

    omg-backup save /media/STICK/backup
    omg-backup list /media/STICK/backup
    omg-backup restore /media/STICK/backup ~/letters/bank.txt
    omg-backup restore /media/STICK/backup --version 3 --to old ~/letters
