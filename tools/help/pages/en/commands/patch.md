# patch

Makes the changes in files that [diff](diff.md) or git has written down.

    patch [OPTIONS] < CHANGES
    patch [OPTIONS] FILE CHANGES

A change that does not fit any more, because the file is another one, goes
into a file that ends with `.rej`, and the file as it was stays as `.orig`.

- `-p COUNT`: takes so many folders off the names in the changes; `-p1` for what
  git writes
- `-i FILE`: reads the changes from this file
- `-R`: takes the changes back
- `--dry-run`: only says what would happen
- `-d FOLDER`: goes there first
- `-b`: keeps each file as it was; `-z ENDING` with this ending
- `--no-backup-if-mismatch`: keeps none of them, also when something did not fit
- `-N`: passes over changes that have been made already
- `-F LINES`: how many lines around a change may differ, 2 without it
- `-l`: blanks do not count there
- `-o FILE`: writes the new file here, and leaves the old one
- `-r FILE`: where what does not fit goes
- `-E`: removes files that have become empty
- `-f`: asks nothing, and takes the changes as they are; `-t` asks nothing, and
  takes them back when they have been made already
- `--binary`: leaves the ends of lines as they are
- `-s`: says less
- `-u`, `-c`, `-n`: says which kind of difference it is. It is seen without them
- `-Y`: taken for the sake of scripts, and without effect

## Examples

    patch -p1 --dry-run < changes.patch
    patch -p1 < changes.patch
