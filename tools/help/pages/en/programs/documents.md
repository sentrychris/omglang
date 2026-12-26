# Documents

Shows PDF files: books, forms, slides, everything that is made to look the
same everywhere.

- `Page Down`, `Page Up` or the wheel: further, back; `Ctrl+Page Down` a whole page
- `Ctrl+Home`, `Ctrl+End`: the first page, the last one
- `Ctrl+G`: to a page, by its number
- `Ctrl++`, `Ctrl+-` or the wheel with `Ctrl`: larger, smaller
- `Ctrl+1`: the whole page; `Ctrl+2`: as wide as the window; `Ctrl+0`: as on paper
- `Ctrl+R`: turns the pages. The file stays as it is
- `F9`: the table of contents and small pictures of all pages, at the side
- `Ctrl+F`: finds words; `F3` the next place, `Shift+F3` the one before
- `Ctrl+C`: copies the words that you have marked with the mouse
- `Alt+Left`: back to where you were before you followed a link
- `F5`: a presentation, one page after the other on the whole screen; `Escape` ends it
- `Ctrl+P`: prints it, see [Print](print.md)
- `Ctrl+S`: saves what you have filled in; `Ctrl+Shift+S` saves a copy

Every document opens at the page where you left it. When its file changes,
the window shows the new one.

A locked document asks for its password. The window does not keep it.

## Forms

Where you can fill something in, the page is light blue. Click there, or go
from field to field with `Tab`. `Space` ticks a box, `Enter` ends a line.
`Ctrl+Z` takes back what you did last.

Nothing is in the file until you save it. The window asks before it closes
with something that is not saved. You can also print a form without saving it.

Sums are not worked out: fill them in yourself. A button that sends a form
over the internet does nothing here. Save the form and send the file.

If somebody has signed the document, the window asks before the first change,
because the signature may no longer count after it. Some authors do not allow
their forms to be filled in; the window says so.

## Safe to open

A document may come from anybody. Nothing in it is ever run, and one that is
damaged or made to do harm cannot take the window down with it. A link to
the web opens only after a question that shows its address.

## What it cannot do yet

It writes no notes, and cannot sign.

In a terminal, [pdftotext](../commands/pdftotext.md) writes the text of a
document, [pdfinfo](../commands/pdfinfo.md) says what is known about it, and
[pdftoppm](../commands/pdftoppm.md) makes pictures of its pages.
