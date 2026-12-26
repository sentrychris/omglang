# scp

Copies files to another computer or from it, over [ssh](ssh.md).

    scp [OPTIONS] SOURCE... TARGET

A source or the target is a file here, or `[USER@]HOST:FILE` there. A name there that does
not start with `/` counts from the home directory, and may have `*` and `?` in it.

- `-r`: folders with all that is in them
- `-p`: keeps the times and permissions
- `-P PORT`: another port than 22
- `-i KEYFILE`: with this key
- `-J HOST`: on the way over this computer
- `-l KBIT`: no faster than so many kilobits in a second
- `-B`: asks for nothing, for scripts
- `-F FILE`, `-o WORD=VALUE`: settings, as with [ssh](ssh.md)
- `-c CIPHERS`: only these ways to encrypt
- `-q`: does not show how far it is; `-v`: says what happens

## Examples

    scp letter.txt ada@kitchen:
    scp -r ada@kitchen:photos .

A file name with `:` in it needs `./` in front.
