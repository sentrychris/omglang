# unxz, xzcat

Unpacks files that were packed with xz (`.xz`). The packed file is removed
when the other one is complete.

    unxz [OPTIONS] [FILE]...

`xzcat` writes what is in them to standard output, and changes nothing.

- `-c`: writes to standard output, as `xzcat` does
- `-k`: keeps the packed file
- `-f`: replaces a file that is there already
- `-t`: only looks whether the packed file is sound
- `-q`: says less
- `-v`: says more

A `.tar.xz` is unpacked in one go by [tar](tar.md).
