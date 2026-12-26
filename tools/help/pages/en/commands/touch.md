# touch

Gives files the time of now, as if they had just been changed, and makes
those that are not there, empty.

    touch [OPTIONS] FILE...

- `-c`: makes no files
- `-d DATE`: another time, in the words of [date](date.md)
- `-t STAMP`: another time, as `202612251400.30`
- `-r FILE`: the time of this file
- `-m`: only when it was changed, as without it: OMG cannot say yet when a file
  was read

## Examples

    touch notes.txt
    touch -d yesterday notes.txt
