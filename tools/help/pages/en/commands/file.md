# file

Says what is in a file, whatever it is called: it looks into it.

    file [OPTIONS] FILE...

- `-b`: without the name before it
- `-i`: as a mail or a web server would say it, such as `text/html; charset=utf-8`
- `--mime-type`: only the first half of that; `--mime-encoding` only the second
- `-L`: says what is behind a link; `-h` that it is one, as without it
- `-f LIST`: takes the names from a file
- `-F TEXT`: writes this behind the name instead of a colon
- `-n`: writes each line at once
- `-0`: a zero byte behind the name

## Examples

    file *
    file -b --mime-type picture

See also [strings](strings.md), [hex](hex.md).
