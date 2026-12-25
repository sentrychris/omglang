# uniq

Makes one line of several that are the same and follow each other. Sort them
first, when they are not together.

    uniq [OPTIONS] [FILE [FILE2]]

- `-c`: says how many there were
- `-d`: only lines that were there more than once, each once; `-D` all of them
- `-u`: only lines that were there once
- `-i`: capital and small letters are the same
- `-f FIELDS`: passes over so many fields at the beginning
- `-s SIGNS`: passes over so many letters
- `-w SIGNS`: compares only so many
- `--group`: leaves all, with an empty line between those that differ
- `--all-repeated=WAY`: as `-D`, with empty lines: `prepend` or `separate`
- `-z`: lines end with a zero byte

## Examples

    sort words | uniq -c | sort -rn | head

See also [sort](sort.md) with `-u`.
