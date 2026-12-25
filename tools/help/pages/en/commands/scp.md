# scp

Copies files to another computer, from it, or between two others.

    scp [OPTIONS] FROM... TO

A file on another computer is written `USER@COMPUTER:FILE`, or `scp://USER@COMPUTER:PORT/FILE`.
It counts from your home directory there, and may have `*` and `?` in it.

- `-r`: directories with all that is in them
- `-p`: keeps the times and rights
- `-P PORT`: the port, if it is not 22
- `-i FILE`: with this key
- `-J COMPUTER`: by way of another computer
- `-l KBIT`: at most so many kilobits a second
- `-F FILE`, `-o WORD=VALUE`, `-c CIPHERS`: as with [ssh](ssh.md)
- `-B`: asks nothing, for programs that run by themselves
- `-q`: does not show how far it is; `-v`: tells what it does

`-3`, `-T`, `-C`, `-A`, `-S`, `-D`, `-s`, `-4` and `-6` are taken and change nothing. The older way
of copying (`-O`) is not there.

## Examples

    scp letter.txt ada@kitchen:
    scp -r ada@kitchen:photos/2026 .
    scp 'ada@kitchen:*.txt' texts/
