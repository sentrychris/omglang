# base64, base32

Writes any file with nothing but letters, digits and two signs, so that it
gets through a mail or a form, and turns that back into the file.

    base64 [OPTIONS] [FILE]

`base32` is longer, but has no small letters and nothing that is easily
mistaken for another sign.

- `-d`: turns it back
- `-i`: with `-d`, passes over signs that do not belong there
- `-w COLUMNS`: the length of the lines, 76 without it, and 0 for one long line

## Examples

    base64 picture.png > picture.txt
    base64 -d picture.txt > picture.png

See also [uuencode](uuencode.md).
