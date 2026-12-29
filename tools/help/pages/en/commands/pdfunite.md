# pdfunite

Makes one PDF document out of several.

    pdfunite [-upw PASSWORD] FILE... NEW

`pdfunite letter.pdf plan.pdf all.pdf` writes the pages of both into
`all.pdf`, in this order. A document that is already there under this name is
replaced.

Links, notes, forms, layers and files that are attached come along, and the
table of contents has the entries of all. Title, author and password are
those of the first document. A signature does not come along: it holds only
for the document that was signed.

- `-upw PASSWORD`, `-opw PASSWORD`: opens locked documents

It refuses a document whose author does not allow its pages to be copied,
unless it is opened with the password of the author. It ends with 1 when it
cannot read a document, and with 2 when it cannot write.

[pdfseparate](pdfseparate.md) takes a document apart. In the window of
[Documents](../programs/documents.md) pages can be moved, turned and removed
as well.
