# cat

Writes files to standard output, one after the other. Without a name, or
for `-`, it takes what comes from standard input.

    cat [OPTIONS] [FILE]...

- `-n`: numbers the lines
- `-b`: numbers only the lines that have something in them
- `-s`: makes one empty line of several
- `-E`: shows a `$` at the end of each line
- `-T`: shows tabs as `^I`
- `-v`: shows other signs that cannot be seen
- `-A`: all three of these
- `-e`: `-v` and `-E`; `-t`: `-v` and `-T`
- `-u`: without effect, as nothing is kept back anyway

## Examples

    cat one two > both
    cat -A strange.txt

For a long text use [less](less.md). To write it backwards there is
[tac](tac.md), for numbers of every kind [nl](nl.md).
