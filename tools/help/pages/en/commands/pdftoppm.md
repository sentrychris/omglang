# pdftoppm

Makes pictures of the pages of a PDF document.

    pdftoppm [OPTIONS] FILE [NAME]

`pdftoppm -png talk.pdf slide` makes `slide-1.png`, `slide-2.png` and so on,
with as many digits as the last page needs. Without `NAME` the pictures go to
standard output.

- `-png`: PNG files. Without it they are PPM files, which are large and simple
- `-gray`: shades of grey; `-mono` only black and white, with dots for the greys
- `-r DPI`: so many pixels for an inch of paper; 150 without it
- `-scale-to PIXELS`: the longer side has so many
- `-scale-to-x PIXELS`, `-scale-to-y PIXELS`: so wide, so high; -1 for one of them keeps the shape
- `-f PAGE`, `-l PAGE`: the first page and the last one
- `-o`, `-e`: only odd pages, only even ones
- `-singlefile`: only one page, and no number in its name
- `-x X`, `-y Y`, `-W WIDTH`, `-H HEIGHT`: only this part of each picture; `-sz SIZE` as wide as high
- `-cropbox`: only what is shown of a page, not all of its paper
- `-sep SIGN`: this instead of the `-` before the number
- `-forcenum`: a number even for a document with one page, which is how it is anyway
- `-upw PASSWORD`, `-opw PASSWORD`: opens a locked document
- `-q`: does not say what could not be drawn

It ends with 1 when it cannot read the document, and with 2 when it cannot
write.
