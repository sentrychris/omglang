# kill

Sends a signal to programs, by their numbers. Without another word that is
TERM, which asks a program to end.

    kill [-SIGNAL] NUMBER...
    kill -l [NUMBER]

A program that does not listen any more is ended by KILL, but then it cannot
save anything.

- `-SIGNAL`: which one, by its name or its number: `-KILL`, `-9`, `-HUP`
- `-s SIGNAL`: the same
- `-l`: lists them, or says what the signal with this number is called

A number with a minus before it means a whole group of programs: `kill -- -712`.
At the shell `%1` stands for the first job.

## Examples

    kill 4711
    kill -STOP 4711     # stands still
    kill -CONT 4711     # goes on

See also [killall](killall.md) for names, [ps](ps.md) for numbers, and
[sh](sh.md) about jobs. On the desktop the program System monitor does it.
