# Tests of the library for PDF documents

`tests/pdf.sh` builds and runs `pdf_test.omg`, `bind_test.omg` and `sign_test.omg`,
which test [`tools/pdf/`](../../tools/pdf/README.md). The commands `pdftotext`,
`pdfinfo`, `pdftoppm`, `pdfunite` and `pdfseparate` are tested with the other commands,
against what [Poppler](https://poppler.freedesktop.org/) prints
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
- **Rules of forms** (`--rules` runs only these): numbers, days and sums, shown, typed
  in the ways of several countries, and taken back.
- **Notes** of every kind, on pages turned every way, written, read again and
  compared with the same pixels.
- **Pages** (`bind_test.omg`): turned, moved, removed, taken from several documents, once and
  twice. Everything that leads from one place to another has to lead there still: links, chapters,
  names of pages, fields and their sums, layers, paragraphs for screen readers. What was on a
  page that is gone must not be in the file, and no object may be there that nothing leads to.
  Random steps, each compared with a simple model, and damaged documents:
  `./bind_test --random SEED COUNT` and `--damage SEED COUNT` go on for longer.
- **Signatures** (`sign_test.omg`): files with keys that OpenSSL has made, documents
  that pyHanko has signed in eight ways, our own signatures in documents of every sort,
  which OpenSSL has to accept where it is at hand, and what was changed after
  signing, also when the author has locked some of the fields. `hour.omg` is a service that
  confirms the time, rightly and in all the wrong ways. Among that are documents that somebody has prepared to change them unseen
  later. Then bytes are changed at random: no signature may be right after it.
  `./sign_test --damage SEED COUNT` goes on for longer.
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

`signed/` has documents with signatures, and files with keys. `make_signed.py` made them, with
[pyHanko](https://github.com/MatthiasValvekens/pyHanko) and OpenSSL. The people and
authorities in them do not exist, and their keys are good for nothing else.

The password of the locked ones is `open`. The only fonts are those that
come with OMG and two that `make_files.py` draws itself.

The pictures in `expected/` were made with Poppler 24.02:
`pdftoppm -r 72 -png -cropbox FILE NAME`. To look at what OMG makes of the
same pages: `./pdf_test --compare FOLDER`.

During the work on the library it was also compared with Poppler and
Chrome on 1,602 documents of the test collections of pdf.js, pdfminer,
pikepdf, pypdf, qpdf and PDFBox. They are not in this repository, because
nobody can say of each whose it is.
