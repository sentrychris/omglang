# split

Cuts a file into pieces.

    split [OPTIONS] [FILE [BEGINNING]]

They are called `xaa`, `xab` and so on, or begin as you say. [cat](cat.md) puts
them together again.

- `-l LINES`: so many lines each, 1,000 without anything
- `-b SIZE`: so many bytes each, such as `100M`
- `-C SIZE`: whole lines, but at most so many bytes
- `-n PIECES`: so many pieces of the same size
- `-d`: numbers in the names, `-x` in base 16
- `-a LENGTH`: how many letters or digits, 2 without it
- `--additional-suffix=TEXT`: puts this behind the names
- `-e`: with `-n`, makes no empty pieces
- `-t SIGN`: what ends a line
- `--filter=COMMAND`: gives each piece to a command, with its name in `$FILE`
- `--verbose`: says what it makes

## Examples

    split -b 100M film.mp4 film-
    cat film-* > film.mp4

See also [csplit](csplit.md).
