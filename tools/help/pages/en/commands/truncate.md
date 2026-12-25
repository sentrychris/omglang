# truncate

Cuts files to a length, or makes them longer with zeros that take no room on
the disk.

    truncate -s SIZE FILE...
    truncate -r OTHER FILE...

**What is cut off is gone.** A file that is not there is made.

- `-s SIZE`: the new length in bytes, or with `K`, `M`, `G` behind it. `+` in front
  adds so much, `-` takes it away; `<` means at most, `>` at least, `/` and `%`
  round down and up to a multiple
- `-r FILE`: as long as this file; `-s +10` with it adds to that
- `-c`: makes no files
- `-o`: `-s` counts blocks of the disk, not bytes

## Examples

    truncate -s 0 log.txt
    truncate -s 1G disk.img
    truncate -s '%4K' picture.raw

See also [dd](dd.md), [split](split.md), [head](head.md).
