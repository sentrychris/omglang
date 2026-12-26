# nohup

Starts a program that goes on when the terminal is closed.

    nohup COMMAND [ARGUMENT]...

What it writes to the terminal goes into the file `nohup.out` in this folder
instead, or in your home folder when you may not write here. Put `&` behind
it to go on working at once.

When you log out it ends, as all of your programs do. For something that has to go on
then there is `at now`: see [at](at.md).

## Examples

    nohup build.sh &

See also [sh](sh.md) about jobs, and [service](service.md) for what always has to
run.
