# xargs

Reads words, and starts a command with them: for commands that want names on
their command line.

    COMMAND | xargs [OPTIONS] [COMMAND2 [ARGUMENT]...]

- `-0`: the words end with a zero byte, as `find -print0` writes them: the only
  way that is right for every name
- `-n COUNT`: at most so many words for each run
- `-I NAME`: one run for each line, which is put where this name stands
- `-P COUNT`: so many runs at the same time, 0 for as many as there are
- `-r`: does not run it when there are no words
- `-L LINES`: the words of so many lines for each run
- `-d SIGN`: what separates the words
- `-a FILE`: reads this file
- `-E END`: stops at this word
- `-t`: shows each command
- `-p`: asks before each
- `-o`: the command can read the terminal
- `-s SIZE`: how long a command may be
- `-x`: stops when one would be longer

## Examples

    find . -name '*.tmp' -print0 | xargs -0 rm
    ls *.zip | xargs -I @ unzip -d unpacked @

See also [find](find.md) with `-exec`.
