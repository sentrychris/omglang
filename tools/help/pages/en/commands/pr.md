# pr

Divides a text into pages for a printer, with the date, a title and a number
at the top of each, or puts several texts beside each other.

    pr [OPTIONS] [FILE]...

- `+FIRST:LAST`: only these pages
- `-COLUMNS`: so many columns; `-a` fills them row by row
- `-m`: all files beside each other
- `-l LINES`: how long a page is, 66 lines without it
- `-w WIDTH`: how wide, 72 letters, when there are columns; `-W WIDTH` always
- `-h TEXT`: this title, instead of the name of the file
- `-D FORMAT`: the date in this form, see [date](date.md)
- `-t`: no titles; `-T` nor signs that begin a page
- `-n`: numbers the lines; `-N NUMBER` begins with this one
- `-d`: an empty line after each
- `-o MARGIN`: moves everything in
- `-s`: a tab between columns, and does not cut lines; `-S` with a text
- `-J`: puts whole lines beside each other
- `-e`, `-i`: takes tabs for blanks, or writes them for blanks
- `-f`, `-F`: a sign that begins a new page, and not empty lines
- `-c`, `-v`: shows signs that cannot be seen
- `-r`: does not complain about files that cannot be read

## Examples

    pr -2 -h Names names | less
