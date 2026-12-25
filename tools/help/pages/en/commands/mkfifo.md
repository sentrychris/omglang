# mkfifo

Makes a pipe that has a name, through which two programs can talk.

    mkfifo [-m MODE] NAME...

What one program writes into it, the other one reads, and nothing of it is
kept on the disk. Each waits until the other one is there. [rm](rm.md) removes
the name.

- `-m MODE`: who may use it, as in [chmod](chmod.md)

## Examples

    mkfifo pipe
    grep error < pipe &
    build.sh > pipe

See also [sh](sh.md) about pipes that need no name.
