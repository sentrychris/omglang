# touch

Gives files the time of now, as if they had just been read and changed, and
makes those that are not there, empty.

    touch [OPTIONS] FILE...

- `-c`: makes no files
- `-d DATE`: another time, in the words of [date](date.md)
- `-t STAMP`: another time, as `202612251400.30`
- `-r FILE`: the time of this file
- `-a`: only when it was read
- `-m`: only when it was changed
- `-h`: the times of a link, not of what it leads to

## Examples

    touch notes.txt
    touch -d yesterday notes.txt
