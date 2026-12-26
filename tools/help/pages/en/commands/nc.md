# nc

Carries what is typed to another machine and shows what it answers, or waits for
somebody who calls.

    nc [OPTIONS] HOST PORT
    nc -l [OPTIONS] [ADDRESS] PORT

It takes standard input and output, so files go through it too. Nothing is
encrypted: over other people's networks use something else.

- `-l`: waits for a caller; `-k` with it: and for the next one after that
- `-z`: only tries whether somebody is there; with several ports, or `20-30`
- `-v`: says what happens
- `-w SECONDS`: gives up when nothing happens for so long
- `-q SECONDS`: hangs up so long after the end of the input
- `-C`: ends lines as many servers want it, with CR and LF
- `-d`: does not read the input
- `-n`: only addresses and no names
- `-4`, `-6`: only that kind of address
- `-p PORT`: with `-l`, another way to say the port
- `-U SOCKET`: a socket that is a file, inside this machine
- `-u`: packets (UDP) and no connection
- `-N`: says that nothing more comes at the end of the input
- `-t`: without effect
- `-h`: a short help

## Examples

Is a port open?

    nc -zv example.com 443

A file from one machine to the other: first here, where it is to arrive, then there.

    nc -l 7000 > photo.jpg
    nc -q 1 192.168.1.20 7000 < photo.jpg

The [firewall](firewall.md) turns callers away until a rule lets them in.
