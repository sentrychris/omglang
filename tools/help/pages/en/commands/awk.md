# awk

Goes through a text line by line, takes each one apart into fields, and
does what a small program says.

    awk [OPTIONS] 'PROGRAM' [FILE]...
    awk [OPTIONS] -f PROGRAMFILE [FILE]...

A program is a list of `PATTERN { ACTION }`. The action is done for each
line that the pattern fits; without a pattern for every line, and without
an action the line is printed. `$1`, `$2` and so on are the fields, `$0`
the whole line, `NF` how many fields it has and `NR` its number. What
stands behind `BEGIN` comes before the first line, and behind `END` after
the last.

- `-F SIGN`: what separates the fields, instead of blanks
- `-v NAME=VALUE`: gives a variable a value before it starts
- `-f FILE`: reads the program from a file
- `-e PROGRAM`: another part of the program
- `--sandbox`: starts no programs and writes no files
- `-S`, `--sandbox`: the program starts nothing and writes no files
- `-b`, `-c`, `-O`, `-P`, `-r`: taken for the sake of scripts, and without
  effect

The language is that of POSIX, with most of what GNU's awk adds, such as
`gensub`, `strftime` and `asort`.

## Examples

The names of all users, and the sum of the second column:

    awk -F : '{ print $1 }' /etc/passwd
    awk '{ sum += $2 } END { print sum }' numbers

Lines longer than 80 letters, with their numbers:

    awk 'length > 80 { print NR ": " $0 }' text

See also [sed](sed.md), [cut](cut.md), [grep](grep.md).
