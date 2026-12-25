# pgrep, pkill

`pgrep` says the numbers of programs whose names a pattern fits, and `pkill`
ends them, or sends them another signal.

    pgrep [OPTIONS] PATTERN
    pkill [-SIGNAL] [OPTIONS] PATTERN

- `-x`: the whole name, and not a part of it
- `-f`: looks at the whole command with all its words
- `-i`: capital and small letters are the same
- `-u USERS`: only those of these users
- `-P NUMBERS`: only those that these programs have started
- `-g GROUPS`: only those in these groups
- `-n`: only the newest; `-o` the oldest
- `-v`: all but these
- `-c`: only how many there are
- `-l`: with `pgrep`, the names too; `-a` the whole commands
- `-d TEXT`: with `pgrep`, writes this between the numbers

## Examples

    pgrep -l sh
    pkill -f 'sleep 600'

See also [kill](kill.md), [killall](killall.md), [ps](ps.md).
