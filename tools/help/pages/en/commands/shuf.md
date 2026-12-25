# shuf

Puts lines in an order by chance.

    shuf [OPTIONS] [FILE]
    shuf -e [OPTIONS] WORD...

- `-n COUNT`: only so many
- `-e`: the words of the command line
- `-i FIRST-LAST`: the numbers from one to the other
- `-r`: the same line may come again
- `-o FILE`: writes into this file, which may be the one it reads
- `-z`: lines end with a zero byte

## Examples

    shuf -n 1 names
    shuf -i 1-49 -n 6 | sort -n
