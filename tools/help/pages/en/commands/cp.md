# cp

Copies files, and with `-r` folders with all that is in them.

    cp [OPTIONS] FILE COPY
    cp [OPTIONS] FILE... FOLDER

A file that is there already is replaced without a question, unless you ask
for one with `-i`.

- `-r`: folders too
- `-a`: folders too, with links as links, and rights, times and owners as they
  are: for a copy of everything
- `-p`: keeps rights, times and, for root, owners
- `-P`: copies links as links
- `-L`: copies what links lead to
- `-i`: asks before it replaces something
- `-n`: replaces nothing
- `-f`: removes a file that cannot be written to, and makes a new one
- `-T`: the last name is that of the copy, also when there is a folder of that
  name
- `-t FOLDER`: where to, said first
- `-v`: says what it copies
- `-R`: the same as `-r`

## Examples

    cp letter.txt letter-old.txt
    cp -r Pictures /media/stick

See also [mv](mv.md), [install](install.md), [tar](tar.md).
