# nl

Numbers the lines of a text, in more ways than `cat -n`.

    nl [OPTIONS] [FILE]...

- `-b STYLE`: which lines get a number: `a` all, `t` those with something in
  them, as without it, `n` none, and `pEXPRESSION` those that it fits
- `-h STYLE`, `-f STYLE`: the same for lines at the head and the foot of a page
- `-v FIRST`: begins with this number
- `-i STEP`: goes on in such steps
- `-w WIDTH`: how wide the numbers are, 6 without it
- `-n FORM`: `ln` at the left, `rn` at the right, `rz` with zeros
- `-s TEXT`: what stands between the number and the line
- `-l LINES`: counts so many empty lines as one
- `-p`: goes on counting on the next page
- `-d SIGNS`: which two signs begin a part of a page, `\:` without it
