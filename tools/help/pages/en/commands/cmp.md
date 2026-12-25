# cmp

Compares two files byte by byte, and says where the first difference is.

    cmp [OPTIONS] FILE [FILE2 [SKIP [SKIP2]]]

It says nothing and ends with 0 when they are the same, and with 1 when
they differ.

- `-l`: lists every difference: where it is and both bytes, in octal
- `-b`: shows the bytes as signs as well
- `-s`: says nothing at all
- `-n BYTES`: compares only so many
- `-i SKIP:SKIP2`: passes over so many bytes at the beginning of each

For texts [diff](diff.md) says more.
