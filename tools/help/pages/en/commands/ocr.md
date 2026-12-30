# ocr

Reads the text in scans, photos and PDF documents whose pages are only pictures.

    ocr [OPTIONS] FILE...
    ocr -L

    ocr letter.jpg
    ocr -o letter.pdf page1.jpg page2.jpg
    ocr -o new.pdf scan.pdf

The text goes to standard output, unless `-o` names a file for it. When that ends in `.pdf`, it
is a PDF document that looks like the pictures and in which the words can be searched, copied and
read aloud. A document that is a PDF already stays as it is, and its words are added.

- `-o FILE`: writes to this file
- `-f`: overwrites it when it is there already. It stays as it was when something could not be read, or the disk is full
- `-l LANGUAGE`: the text is in this language, for example `de`. Otherwise it finds that out itself
- `-L`: lists the languages that it knows
- `-p PAGES`: only these pages of a document, for example `1,3-5`, or `4-` for all from the fourth
- `-P PASSWORD`: opens a locked document
- `-a`: reads all pages, also those that have words already
- `-u`: every page is upright. Otherwise pages that lie on their side or on their head are turned
- `-w`: writes where each word is, as JSON
- `-q`: says nothing but errors

A `FILE` that is `-` is read from standard input. Nothing is sent over the internet.

It reads print and not handwriting. There are few mistakes in clean print, and many in a bad copy
or a photo with little light. Compare names and numbers with the paper. Japanese and Chinese are
only read from left to right.

It ends with 1 when something could not be read, and with 2 when the options are wrong.

[scan](scan.md) has the option `-w` for pages that come from a scanner, and
[pdftotext](pdftotext.md) writes the text of documents that have some.
