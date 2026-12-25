# diff

Shows in which lines two files differ, or two folders with all that is in
them. What it writes can be handed to [patch](patch.md).

    diff [OPTIONS] OLD NEW

It ends with 0 when they are the same, with 1 when they differ and with 2
when something went wrong.

- `-u`: with three lines around each change, `-` before old and `+` before new
  ones; `-U N` with N lines
- `-c`: the same in an older form; `-C N` with N lines
- `-y`: both beside each other; `-W WIDTH` says how wide,
  `--suppress-common-lines` shows only what differs, and `--left-column` what
  is the same only once
- `-e`: as commands for [ed](ed.md)
- `-n`: in the form of RCS
- `-q`: only says that they differ
- `-s`: also says when they are the same
- `-r`: also the folders in the folders
- `-N`: takes a file that is missing for an empty one; `-P` only one that is
  missing in the first folder
- `-x PATTERN`: passes over files with such a name; `-X FILE` reads the patterns
  from a file
- `-S FILE`: begins with this file in a folder
- `-i`: capital and small letters are the same
- `-w`: blanks do not count at all
- `-b`: it does not matter how many blanks there are
- `-Z`: blanks at the end of a line do not count
- `-E`: tabs and blanks are the same
- `-B`: empty lines do not count
- `-I EXPRESSION`: nor do lines that this fits
- `--strip-trailing-cr`: nor does the way in which Windows ends lines
- `-p`: says which function of a program a change is in
- `-F EXPRESSION`: says the last line before it that this fits
- `-L LABEL`: writes this in place of a file's name
- `-a`: takes everything for text
- `-t`: writes blanks for tabs
- `-T`: puts a tab before each line, so that tabs in it line up
- `-d`: looks longer for the smallest difference

## Examples

    diff -u letter-old.txt letter.txt
    diff -ru program-1.0 program-1.1 > changes.patch

See also [cmp](cmp.md), [comm](comm.md), [patch](patch.md).
