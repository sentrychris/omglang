# nohup

Starts a program that goes on when the terminal is closed.

    nohup COMMAND [ARGUMENT]...

What it writes to the terminal goes into the file `nohup.out` in this folder
instead, or in your home folder when you may not write here. Put `&` behind
it to go on working at once.

## Examples

    nohup build.sh &

See also [sh](sh.md) about jobs, and [service](service.md) for what always has to
run.
