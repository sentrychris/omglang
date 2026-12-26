# Tests of the library for PDF documents

`tests/pdf.sh` builds and runs `pdf_test.omg`, which tests
[`tools/pdf/`](../../tools/pdf/README.md). The commands `pdftotext`,
`pdfinfo` and `pdftoppm` are tested with the other commands, against what
[Poppler](https://poppler.freedesktop.org/) prints
(`tests/unix/pdf.sh`).

- **Pages** are drawn and compared with the pictures in `expected/`, which
  Poppler has made. Letters and edges never have quite the same pixels in
  two programs, so blocks of four by four pixels are compared. How many
  of a page may be off is written in the test, and why. Pictures that
  were packed without loss have to be right to the last bit, whatever
  Poppler makes of them.
- **Text, links, chapters, names of pages, passwords**: what is written in
  the documents.
- **Forms**: every kind of field is filled in, saved, read again and compared,
  as values, text and pixels; taken back and done again; cleared. Objects are
  written behind documents of every sort: packed, locked in four ways, damaged.
- **Broken documents**, which the test writes itself (`made.omg`): tables
  that are wrong, lengths that lie, trees and forms that hold themselves,
  a thousand million forms in one another.
- **Damage**: documents with bytes changed, cut out and doubled, from
  fixed seeds. None may stop the program or take long. For more of them:
  `./pdf_test --damage SEED COUNT`.

## Where the documents come from

All of them were made for these tests; none was taken from somewhere else.

| In `files/` | Made by |
| ----------- | ------- |
| `pictures`, `colors`, `letters`, `paths`, `frames`, `locked-*`, `packed` | `make_files.py`, with [reportlab](https://www.reportlab.com/), Pillow, fontTools, jbig2enc, libtiff and [qpdf](https://qpdf.sourceforge.io/) |
| `paper` | Chromium, which printed `paper.html` |
| `letter` | LibreOffice, from `letter.html` |

The password of the locked ones is `open`. The only fonts are those that
come with OMG and two that `make_files.py` draws itself.

The pictures in `expected/` were made with Poppler 24.02:
`pdftoppm -r 72 -png -cropbox FILE NAME`. To look at what OMG makes of the
same pages: `./pdf_test --compare FOLDER`.

During the work on the library it was also compared with Poppler and
Chrome on 1,602 documents of the test collections of pdf.js, pdfminer,
pikepdf, pypdf, qpdf and PDFBox. They are not in this repository, because
nobody can say of each whose it is.
