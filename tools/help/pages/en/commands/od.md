# od

Shows the bytes of a file as numbers, in any form.

    od [OPTIONS] [FILE]...

- `-t TYPE`: the form: `x1` bytes in base 16, `d4` numbers of four bytes, `u`
  without a sign, `o` octal, `f8` with a point, `c` letters, `a` names of signs;
  with a `z` behind it also the letters at the side. Several are possible
- `-A BASE`: how the place at the beginning of a line is written: `x`, `d`, `o`
  or `n` for not at all
- `-j SKIP`: passes over so many bytes
- `-N COUNT`: shows only so many
- `-w WIDTH`: so many in a line
- `-v`: also lines that are like the one before, which is a `*` without it
- `-S LENGTH`: only texts that are at least so long
- `--endian=ORDER`: `big` or `little`, for numbers of several bytes
- `-a`, `-b`, `-c`, `-d`, `-f`, `-h`, `-i`, `-l`, `-o`, `-s`, `-x`: short for a
  `-t` that is often needed

## Examples

    od -A x -t x1z picture.png | head

See also [hex](hex.md).
