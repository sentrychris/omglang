# du

Says how much room folders take on the disk, with all that is in them.

    du [OPTIONS] [FILE]...

- `-h`: in K, M and G of 1,024; `--si` of 1,000
- `-s`: only the sum of each that was named
- `-d LEVELS`: only folders so deep, but with everything below them counted
- `-a`: also says it for each file
- `-c`: the sum of all at the end
- `-b`: how long the files are, not what room they take on the disk
- `-k`, `-m`: in 1,024 bytes, or in 1,048,576
- `-B UNIT`: in this unit
- `-S`: does not count the folders in a folder
- `-t SIZE`: only what is at least so large; with `-` before it, at most
- `-x`: stays on the same disk
- `-L`: follows links; `-D` only those that were named
- `-l`: counts a file with two names twice
- `-X FILE`: leaves out names that fit the patterns in a file;
  `--exclude=PATTERN` those that fit this one
- `--inodes`: counts files, not bytes
- `--time`: also when something in it was changed last, in the form that
  `--time-style=STYLE` says
- `--files0-from=FILE`: takes the names from a file, with zero bytes between
- `-0`: ends lines with a zero byte
- `-H`: follows links that are named here, `-L` all of them, `-P` none

## Examples

    du -sh Pictures
    du -h -d 1 | sort -h

See also [df](df.md), and the program Disk space on the desktop.
