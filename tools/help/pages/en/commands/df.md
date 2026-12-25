# df

Says how much room is left on the disks.

    df [OPTIONS] [FILE]...

With a file it is only about the disk that this one is on.

- `-h`: in K, M and G of 1,024; `-H` of 1,000
- `-k`: in 1,024 bytes, as without it
- `-B UNIT`: in this unit, such as `1M`
- `-T`: also says how the disks are formatted
- `-t TYPE`: only those that are formatted so
- `-x TYPE`: not those
- `-a`: also what has no disk behind it, such as `/proc`
- `-l`: only disks of this machine
- `-i`: how many files there are, and how many more there can be
- `-P`: in the form of POSIX
- `--total`: a last line with the sum
- `--output=FIELDS`: only these columns, such as `source,avail,pcent`
- `-v`: without effect

See also [du](du.md) for what takes the room, and the program Disk space on the
desktop.
