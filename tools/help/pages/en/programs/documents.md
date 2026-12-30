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
- `Ctrl+H`, `Ctrl+U`, `Ctrl+K`: marks the words that you have selected, underlines them, strikes them out
- `Ctrl+S`: saves what you have filled in or written; `Ctrl+Shift+S` saves a copy

Every document opens at the page where you left it. When its file changes,
the window shows the new one.

A locked document asks for its password. The window does not keep it.

## Forms

Where you can fill something in, the page is light blue. Click there, or go
from field to field with `Tab`. `Space` ticks a box, `Enter` ends a line.
`Ctrl+Z` takes back what you did last.

Nothing is in the file until you save it. The window asks before it closes
with something that is not saved. You can also print a form without saving it.

Numbers and days look the way the author wants them. Type them as you like:
the window says what is wrong when it cannot read one. Usual sums are worked
out while you type. When a form has others, the window says that you have to
fill them in yourself.

A button that sends a form over the internet does nothing here. Save the form
and send the file.

If somebody has signed the document, the window asks before the first change,
because the signature may no longer count after it. Some authors do not allow
their forms to be filled in; the window says so.

## Notes

Mark words with the mouse and press `Ctrl+H`. The button with the pen has more:
a sheet with a note, words that you write on the page, and drawing. It also
changes the colours. Click on a note to choose it, and press `Enter` to read
it or `Delete` to remove it.

A list of all notes is at the side. They are kept in the document when you save
it, so that others see them too.

## Scans

A scan is a picture of a page. The window reads the words in it a moment after you have come to
the page. Then you can mark and copy them, and the screen reader says them. When you search for
something, all pages are read, which takes one or two seconds for each.

"Make scanned pages searchable" in the menu Pages writes these words into the document,
where nobody sees them, so that other programs find them too. Save it to keep them.

Print is read, handwriting is not. Bad copies are read with mistakes: compare names and numbers
with the picture.

## Pages

`F9` shows small pictures of all pages, and the menu Pages has what can be done with
them. Choose one with a click, several with `Ctrl` or `Shift`, and turn, move or
remove them. You can also drag them to another place with the mouse, or press
`Alt+Up`, `Alt+Down` and `Delete`. `Ctrl+Z` takes it back.

"Insert another document..." puts all pages of another PDF file behind those that
you have chosen. "Save these pages as..." makes a document of its own out of them.

When you save, pages that you have removed are gone from the file, with everything
that was on them.

The pages of a document that somebody has signed have to stay as they are. You can
still save some of them as a document of their own, without the signature.

## Signing

"Sign..." in the menu File puts your signature into the document. Click where it
belongs, or press `Enter`. The first time you make your signature: a name and a
password. If an authority has given you one as a file (`.p12` or `.pfx`), take that.
Keep a copy of it, and the password: nobody can give them back to you.

When somebody has signed a document, a line over the page says who, and whether the
signature is right. Behind "Signatures..." you see when it was signed, what was
changed after that, and the document as it was then.

Anybody can write any name into a signature. Each signature has a number: ask
the person for it, by telephone for example, and compare the two. Then say that you
know this signature. Whether somebody has taken theirs back is not checked.

A service on the internet can confirm when you have signed, so that others need not
believe your clock. Tick "Have the time confirmed by a service" and write its
address below, as the authority names it. The service gets a number, and learns
nothing of the document.

Some documents say which fields have to stay as they are after a signature. The
window tells you before you sign, and nobody can change these fields here after
that.

## Safe to open

A document may come from anybody. Nothing in it is ever run, and one that is
damaged or made to do harm cannot take the window down with it. A link to
the web opens only after a question that shows its address.

## What it cannot do yet

It does not change what is on the pages. Keys on cards cannot be used for signing.

In a terminal, [pdftotext](../commands/pdftotext.md) writes the text of a document,
[pdfinfo](../commands/pdfinfo.md) says what is known about it, and
[pdftoppm](../commands/pdftoppm.md) makes pictures of its pages.
[pdfunite](../commands/pdfunite.md) joins documents, and
[pdfseparate](../commands/pdfseparate.md) takes one apart. [ocr](../commands/ocr.md) reads scans.
