# ln, link

Gives a file one more name, or with `-s` makes a link: a name that leads to a
file or a folder somewhere else.

    ln -s [OPTIONS] WHAT [NAME]
    ln [OPTIONS] FILE [NAME]
    ln [OPTIONS] WHAT... FOLDER
    link FILE NAME

What a link leads to is kept as you write it. Without a `/` at its beginning
it is looked up from the folder that the link is in. When the file is gone,
the link leads nowhere.

Without `-s` both names are the file itself, and none of them is the first: it
is there until the last name is removed. That works only on one disk, and not
for folders. `link` does only this, without options.

- `-s`: a link that leads there
- `-r`: with `-s`, writes the shortest way from the link to it, so that both can be
  moved together
- `-f`: replaces what is there under that name
- `-i`: asks before that
- `-n`: replaces a link to a folder, and does not put the new one into that
  folder
- `-L`: when the file is a link itself, gives the name to what it leads to
- `-P`: gives it to the link, as without it
- `-T`: the last word is the name of the link in any case
- `-t FOLDER`: where to, said first
- `-v`: says what it makes

## Examples

    ln -s /media/stick/Music Music
    ln report.txt report-of-may.txt

See also [readlink](readlink.md), [cp](cp.md), [unlink](unlink.md).
