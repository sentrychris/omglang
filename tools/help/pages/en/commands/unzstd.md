# unzstd, zstdcat

Unpacks files that were packed with Zstandard (`.zst`). The packed file stays.

    unzstd [OPTIONS] [FILE]...

`zstdcat` writes what is in them to standard output, and changes nothing.

- `-c`: writes to standard output, as `zstdcat` does
- `-o FILE`: what the unpacked file is to be called
- `--rm`: removes the packed file; `-k` keeps it, as without it
- `-f`: replaces a file that is there already
- `-t`: only looks whether the packed file is sound
- `-q`: says less
- `-v`: says more

A `.tar.zst` is unpacked in one go by [tar](tar.md).
