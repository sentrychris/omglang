# nice, renice

Lets programs give way to others when the computer is busy, from the start or
while they run.

    nice [-n N] COMMAND [ARGUMENT]...
    renice N [-p] NUMBER...
    renice N -g GROUP...
    renice N -u USER...

`N` goes from 19, which only gets what the others leave, to -20, before
everything else. A program has 0 when nobody says anything. Only root may go
below what a program has. `nice` without a command says what the shell has.

- `-n N`: for `nice` how much to add; without it that is 10
- `--relative N`: for `renice` adds `N` to what the program has, and does not set
  it to that
- `-p`: programs, by their numbers from [ps](ps.md)
- `-g`: groups of programs, such as all of a pipe
- `-u`: all programs of a user

## Examples

    nice make -j 4
    nice -n 19 tar -czf backup.tar.gz Pictures
    renice 10 1234
    ps -e -o pid,ni,comm

See also [top](top.md), [kill](kill.md), [timeout](timeout.md).
