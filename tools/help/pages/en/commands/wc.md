# wc

Counts lines, words and bytes.

    wc [OPTIONS] [FILE]...

- `-l`: only lines
- `-w`: only words
- `-c`: only bytes
- `-m`: letters, where é is one
- `-L`: how long the longest line is
- `--total=WHEN`: the line with the sum: `always`, `never`, `only`, or `auto` for
  several files
- `--files0-from=FILE`: takes the names from a file, with zero bytes between

## Examples

    ls | wc -l
