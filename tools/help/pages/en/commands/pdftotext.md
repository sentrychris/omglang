# pdftotext

Writes the text of a PDF document.

    pdftotext [OPTIONS] FILE [TEXT]

Without `TEXT` it goes to a file beside the document: `paper.pdf` becomes
`paper.txt`. With `-` it goes to standard output, and a `FILE` that is `-` is
read from standard input.

    pdftotext paper.pdf - | grep -i whale

- `-layout`: columns and tables stand as they do on the page
- `-raw`: in the order of the document; that is how it is without `-layout`, too
- `-f PAGE`, `-l PAGE`: the first page and the last one
- `-x X`, `-y Y`, `-W WIDTH`, `-H HEIGHT`: only what is in this part of each page
- `-r DPI`: how many of these there are in an inch; 72 without it
- `-cropbox`: only what is shown of a page, not what lies beside it on its paper
- `-nopgbrk`: no sign for the end of a page between the pages
- `-eol KIND`: ends lines as `unix`, `dos` or `mac` do
- `-enc UTF-8`: the only kind of letters it writes; [iconv](iconv.md) makes others of it
- `-upw PASSWORD`, `-opw PASSWORD`: opens a locked document
- `-q`: does not say what could not be read

A page that is a photo of a page has no text in it, only a picture. [ocr](ocr.md) reads
those.

It ends with 1 when it cannot read the document, and with 2 when it cannot
write. A password on the command line can be seen by others who use the
computer at the same time.

[pdfinfo](pdfinfo.md) says what is known about a document,
[pdftoppm](pdftoppm.md) makes pictures of its pages.
