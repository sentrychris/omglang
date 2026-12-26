# pdfinfo

Says what is known about a PDF document: title, author, dates, how many
pages, how large they are, and whether it is locked.

    pdfinfo [OPTIONS] FILE

- `-f PAGE`, `-l PAGE`: the size of each page from the first to the last one, not only of page 1
- `-box`: also the frames of the pages: paper, what is shown, and those for printers
- `-isodates`: dates as `2026-03-01T10:15:00+01`; `-rawdates` as they stand in the file
- `-custom`: everything the document says about itself, also what is not usual
- `-meta`: the same in the form of XMP, if it has that
- `-url`: the addresses that its links lead to
- `-dests`: the places in it that have a name
- `-enc UTF-8`: the only kind of letters it writes
- `-upw PASSWORD`, `-opw PASSWORD`: opens a locked document

`JavaScript: yes` means that programs came with the document. OMG OS never
runs them.

It ends with 1 when it cannot read the document.
