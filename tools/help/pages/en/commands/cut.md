# cut

Takes parts out of every line.

    cut -f LIST [OPTIONS] [FILE]...
    cut -c LIST [OPTIONS] [FILE]...

A list is `3`, `2,5`, `2-4`, `3-` (from there on) or `-3` (up to there).

- `-f LIST`: these fields, with a tab between them
- `-d SIGN`: another sign that separates the fields
- `-s`: leaves out lines without this sign
- `-c LIST`: these characters
- `-b LIST`: these bytes
- `--complement`: everything but these
- `--output-delimiter=TEXT`: what to write between them
- `-z`: lines end with a zero byte
- `-n`: without effect: with `-b` a letter can be cut in two

## Examples

    cut -d : -f 1,7 /etc/passwd
    cut -c -40 text

See also [awk](awk.md) for fields with any number of blanks between them,
[paste](paste.md) for the other way.
