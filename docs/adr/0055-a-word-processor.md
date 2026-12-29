# 55. A word processor: a document is a value, and what cannot be kept is said before it is lost

2026-12-29. Accepted.

## Context

People get `.docx` and `.odt` files and have to answer with one. OMG OS could not open them. The two
formats fill thousands of pages, and no program but the ones they come from knows all of it. They also
leave to the program how a page is laid out: where a line ends, what counts between two
paragraphs, what goes onto the next page. And such files come from anybody.

## Decision

**One model for both formats** (`tools/apps/writer/model.omg`), of our own, with what the window can show
and change. `.docx` and `.odt` are read into it and written out of it. It keeps the names of fonts and
styles, and rules in which the two differ (is the room between two paragraphs the larger one or both
together?) are settings of the document.

**What the model has no place for is counted while reading**, and the window names it: at
once over the page, and again before the file is written. The old file stays as it is until the user
says "Save all the same" or saves a copy.

**A document is a value.** An edit gives a new document that has all blocks in common with the old
one but the changed ones. Every block has a number, and the same number means the same block. So undo
keeps only differences, a draft can be written while somebody goes on typing, and what was
laid out for a block holds until that block changes.

**LibreOffice is the judge of the layout.** Where a format does not say, we do what it does, found out by
laying out the same document in both and comparing where every word stands. None of its code is used.

**Macros are neither run nor kept.** They are counted by their names in the file, like
everything else that is lost.

## Why not something else

- *Keeping unknown parts of a file and writing them back*: then a comment would point to a place that
  has moved, and a chart to a table that is gone. Files that are half understood break in the other
  program, where nobody looks for the reason here.
- *ODF as the model itself*: `.odt` would lose less, but every edit would have to find its way through
  styles made for files, and `.docx` would still have to be turned into it.
- *Changing the document in place, with a list of steps for undo*: every step needs its opposite, and one
  mistake there destroys what somebody has written. Here undo puts back what was there before.
- *Laying out with the browser*: it knows no pages, footnotes or headers, and measures lines in whole
  pixels.

## Consequences

- A document that uses much of Word comes back poorer. That is said, but not prevented.
- With fonts of the same widths lines mostly end where they do in LibreOffice; with others they do not.
  The numbers are in [the README](../../tools/apps/writer/README.md#beside-libreoffice).
- Fonts as wide as Calibri and Cambria (Carlito, Caladea) had to be added, 3 MB.
- Files that it writes were read by LibreOffice and by python-docx, not by Word: nobody here has it.
- Checking of spelling needs a place in the model first.
- Added the same day (G70): **comments and suggested changes are marks on what is there**, on letters, the ends of
  paragraphs and rows of tables, with who and when. A list of changes beside the text, as `.odt` has it,
  would need its places moved with every edit. So accepting is taking a mark away or taking the letters
  away, in any order, and undo knows nothing about it. What something looks like is not
  suggested: such suggestions of others are followed when the file is read, and counted as lost.
