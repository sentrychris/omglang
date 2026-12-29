# lp

Prints files, or what comes from other programs.

    lp [OPTIONS] [FILE]...

Without a file it prints what it reads: `ls -l | lp`. It takes texts, pictures (PNG,
JPEG, GIF, WebP) and PDF files. It says a number for the print job and does not wait until
the paper is out.

- `-d PRINTER`: on this printer, by its name or its address
- `-n NUMBER`: so many copies
- `-P PAGES`: only these pages, such as `1-3,5`
- `-t TITLE`: what the print job is called
- `-s`: does not say the number
- `-c`: without effect
- `-o media=SIZE`: the paper, such as `A5`, `Letter` or `100x150mm`
- `-o sides=two-sided-long-edge`: on both sides, turned like a book;
  `two-sided-short-edge` like a calendar, `one-sided` on one side
- `-o landscape`: the paper on its side
- `-o print-quality=5`: the best; `3` is a draft, `4` normal
- `-o print-color-mode=monochrome`: without colour
- `-o print-scaling=fill`: a picture or a page of a PDF file fills the paper; `fit`
  makes it as large as the printer can, `none` leaves it its own size
- `-o cpi=12`: so many letters on an inch
- `-o lpi=8`: so many lines on an inch
- `-o prettyprint`: with the name and the number on each page

A PDF file with a password is printed from the window of [Documents](../programs/documents.md).

[lpstat](lpstat.md) shows what waits, [cancel](cancel.md) takes it back and
[printers](printers.md) says which printers there are. In windows there is
[Print...](../programs/print.md).
