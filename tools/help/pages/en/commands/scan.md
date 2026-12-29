# scan

Scans pages with a scanner on this network or on USB.

    scan [OPTIONS] [FILE]

The name of the file says what it will be: a `.pdf` with all pages, or pictures that end in
`.jpg` or `.png`. Several pictures get numbers. Without a name it is `Scan 2026-12-26.pdf`
in this folder.

If there is paper in the feeder, all of it is scanned. Otherwise it is what lies on the glass.

- `-d SCANNER`: with this scanner, by its name or its address
- `-s glass`: from the glass; `feeder` from the feeder, `both` from there, on both sides
- `-g`: in gray
- `-r DPI`: so many dots to an inch. 300 is usual, 150 makes a small file and 600 is for
  photographs
- `-p PAPER`: how large the page is: `a4`, `letter`, `legal`, `a5`, `a6`, `photo`, `card`,
  `a3`, or in mm like `100x150`; `all` is all that the scanner can do
- `-t DEGREES`: turns the pages to the right, by `90`, `180` or `270`
- `-w`: reads the words on the pages and saves them in the PDF, so that they can be searched. Pages that
  are not upright are turned, unless there is `-t`
- `-m`: more than one page from the glass. It asks before each of them
- `-f`: overwrites files that are there already. Without it they stay, and pictures whose
  numbers are taken get a name like `letter 2-1.jpg`
- `-q`: says nothing but errors
- `-c`: copies: the pages are printed. They are only saved if there is a `FILE` too
- `-P PRINTER`: copies on this printer, and not on the usual one
- `-n COPIES`: so many copies

A scanner that wants a password asks for it on the terminal each time.

`Ctrl+C` stops the scanner. If something goes wrong, the pages before that are saved.
If they cannot be saved, for example because the disk is full, it says where they are.

## Examples

    scan letter.pdf
    scan -c -n 3
    scan -c -s both -P office contract.pdf

[ocr](ocr.md) reads pages that were scanned before. [scanners](scanners.md) says which scanners there are. There is a [window](../programs/scan.md)
too, where you see the pages before you save them.
