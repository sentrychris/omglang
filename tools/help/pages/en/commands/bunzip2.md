# bunzip2, bzcat

Unpacks files that were packed with bzip2 (`.bz2`). The packed file is
removed when the other one is complete.

    bunzip2 [OPTIONS] [FILE]...

`bzcat` writes what is in them to the terminal or into a pipe, and changes
nothing.

- `-c`: writes to standard output, as `bzcat` does
- `-k`: keeps the packed file
- `-f`: replaces a file that is there already
- `-t`: only looks whether the packed file is sound
- `-q`: says less
- `-v`: says more

OMG OS packs with [gzip](gzip.md) and [zip](zip.md). A `.tar.bz2` is unpacked in
one go by [tar](tar.md).
