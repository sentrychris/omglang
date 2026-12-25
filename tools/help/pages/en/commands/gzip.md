# gzip, gunzip, zcat

`gzip` packs files, each into one that ends with `.gz`, and `gunzip` unpacks
them. The first file is removed when the other one is complete.

    gzip [OPTIONS] [FILE]...
    gunzip [OPTIONS] [FILE]...

`zcat` writes what is in packed files to standard output, and changes
nothing.

- `-d`: unpacks, as `gunzip` does
- `-c`: writes to standard output, as `zcat` does
- `-k`: keeps the first file
- `-r`: all files in the folders
- `-1` and `-9`: fast, or small; `-6` without it
- `-l`: says how much it has saved
- `-t`: only looks whether a packed file is sound
- `-f`: replaces a file that is there already
- `-n`: does not keep the name and the time of the file in it
- `-N`: gives it back the name and the time it had
- `-S ENDING`: another ending than `.gz`
- `-q`: says less
- `-v`: says how well it has packed

For a folder use [tar](tar.md) with `-z`, or [zip](zip.md).
