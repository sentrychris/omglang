# grep

Shows the lines that a pattern fits.

    grep [OPTIONS] PATTERN [FILE]...

It ends with 0 when it has found something, with 1 when it has not and with
2 when something went wrong. In a pattern `.` is any letter, `*` as many as
there are of what is before it, `[abc]` one of these, `^` the beginning and
`$` the end of a line. Put it in quotes, because of the shell.

- `-i`: capital and small letters are the same
- `-v`: the lines that it does not fit
- `-w`: only whole words
- `-x`: only whole lines
- `-F`: the pattern is a text: a dot is a dot
- `-E`: `+`, `?`, `|`, `{ }` and `( )` need no `\` before them
- `-e PATTERN`: one of several patterns, or one that begins with `-`
- `-f FILE`: the patterns are in a file, one in each line
- `-r`: looks through folders
- `--include=PATTERN`: with `-r`, only files with such names;
  `--exclude=PATTERN` without them, `--exclude-dir=PATTERN` without such folders
- `-n`: numbers the lines
- `-c`: only how many lines they are
- `-l`: only the names of files that have it; `-L` of those that have not
- `-o`: only the part that fits
- `-m N`: stops after N lines of a file
- `-A N`, `-B N`, `-C N`: also N lines after, before, or on both sides
- `-H`: always with the name of the file; `-h` never
- `-b`: where in the file it is, in bytes
- `-q`: says nothing, for scripts
- `-s`: does not complain of files that it cannot read
- `-a`: takes everything for text
- `-R`: as `-r`, and through links as well
- `-G`: a pattern as it is without `-E`

## Examples

    grep -n 'TODO' *.omg
    grep -rl --include='*.txt' invoice Documents
    ps -e | grep -w term

See also [find](find.md) for names of files, [sed](sed.md), [awk](awk.md).
