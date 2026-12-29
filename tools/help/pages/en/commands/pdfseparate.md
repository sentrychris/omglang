# pdfseparate

Makes a PDF document of each page of one.

    pdfseparate [OPTIONS] FILE NAME

`NAME` has `%d` where the number of the page is to stand:
`pdfseparate book.pdf page-%d.pdf` makes `page-1.pdf`, `page-2.pdf` and so on.
With `%03d` the numbers have at least three digits. A document that is
already there under such a name is replaced.

- `-f PAGE`, `-l PAGE`: the first page and the last one
- `-upw PASSWORD`, `-opw PASSWORD`: opens a locked document

It refuses a document whose author does not allow its pages to be copied,
unless it is opened with the password of the author. It ends with 1 when it
cannot read the document, and with 2 when it cannot write.

[pdfunite](pdfunite.md) puts documents together.
