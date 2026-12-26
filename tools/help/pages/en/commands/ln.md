# ln

Makes a link: a second name that leads to a file or a folder somewhere else.

    ln -s [OPTIONS] WHAT [NAME]
    ln -s [OPTIONS] WHAT... FOLDER

What the link leads to is kept as you write it. Without a `/` at its
beginning it is looked up from the folder that the link is in. When the
file is gone, the link leads nowhere.

- `-s`: such a link; without it there would be a second name of the file
  itself, which this command cannot make yet
- `-f`: replaces what is there under that name
- `-n`: replaces a link to a folder, and does not put the new one into that
  folder
- `-T`: the last word is the name of the link in any case
- `-t FOLDER`: where to, said first
- `-v`: says what it makes

## Examples

    ln -s /media/stick/Music Music

See also [readlink](readlink.md).
