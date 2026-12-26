# tr

Replaces letters by others, or takes them away.

    tr [OPTIONS] SET [SET2]

It only reads standard input. In a set `a-z` is all from one to the other,
`[:upper:]` all capital letters, `\n` a new line.

- `-d`: removes those in the set
- `-s`: makes one of several that are the same
- `-c`: all but those in the set
- `-t`: cuts the first set to the length of the second
- `-C`: the same as `-c`

## Examples

    tr a-z A-Z < text
    tr -s ' ' '\n' < text | sort | uniq -c
    tr -d '\r' < from-windows.txt > text

Letters such as é are several bytes, which it does not put together: use
[sed](sed.md) with `y` for them.
