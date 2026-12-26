# head

Shows the beginning of a text, ten lines without an option.

    head [OPTIONS] [FILE]...

- `-n LINES`: so many lines; `-n -5` is all but the last five; `-5` is short for
  `-n 5`
- `-c BYTES`: so many bytes
- `-q`: never writes the names of the files
- `-v`: always writes them
- `-z`: lines end with a zero byte

See also [tail](tail.md), [less](less.md).
