# column

Puts a list into columns that fill the screen, or makes a table of lines
with fields.

    column [OPTIONS] [FILE]...

- `-c WIDTH`: how wide everything may become
- `-x`: fills the rows first, and not the columns
- `-L`: keeps empty lines
- `-t`: makes a table, with columns that line up
- `-s SIGNS`: what separates the fields, instead of blanks
- `-o TEXT`: what to write between the columns, two blanks without it
- `-l COLUMNS`: at most so many; the last one takes the rest of the line
- `-N NAMES`: names for the columns, with a comma between them
- `-d`: does not write these names
- `-R COLUMNS`: these columns line up at the right
- `-H COLUMNS`: these columns are left out
- `-O COLUMNS`: the order of the columns
- `-J`: writes the table as JSON
- `-n NAME`: the name of the table in JSON

## Examples

    column -t -s : /etc/passwd
    ls | column

See also [paste](paste.md), [pr](pr.md).
