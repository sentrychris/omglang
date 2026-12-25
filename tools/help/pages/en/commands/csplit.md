# csplit

Cuts a text into several files, at lines that you describe.

    csplit [OPTIONS] FILE PLACE...

The parts are called `xx00`, `xx01` and so on, and it says how long each one
is. A place is one of these:

- `12`: before line 12
- `/EXPRESSION/`: before the next line that it fits; `/EXPRESSION/+2` two lines
  after that
- `%EXPRESSION%`: the same, but what is before it is thrown away
- `{3}`: what stands before this, three times more
- `{*}`: as often as it goes

These are the options:

- `-f BEGINNING`: how the names begin, instead of `xx`
- `-n DIGITS`: how many digits the numbers have, 2 without it
- `-b FORMAT`: the numbers in the way of [printf](printf.md), such as `%03d.txt`
- `-z`: leaves out parts that are empty
- `-k`: keeps the parts when something goes wrong
- `-s`: does not say how long they are
- `--suppress-matched`: leaves out the lines at which it cuts
- `-q`: the same as `-s`

## Examples

A file for each chapter of a book:

    csplit -z -f chapter book.txt '/^Chapter/' '{*}'

See also [split](split.md).
