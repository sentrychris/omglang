# The word processor

Letters, reports and books: text with styles, lists, tables, pictures and pages. It opens and
saves `.docx` (Word since 2007) and `.odt` (LibreOffice), opens plain text, prints, and saves as PDF.

```sh
bin/omg --build tools/apps/writer/writer.omg omg-writer
./omg-writer letter.docx report.odt                                    # a window for each

bin/omg tools/apps/writer/convert.omg letter.docx letter.pdf           # without a window
bin/omg tools/apps/writer/convert.omg letter.docx letter.odt           # or .docx, .txt
```

What it does for its users is in its [help page](../../help/pages/en/programs/writer.md).

## Three rules

- **What cannot be kept is said before anything is saved.** The readers count what they do not
  understand (`lost`), a line over the page says so at once, and Save asks first and lists it. Nothing
  is taken from the file on the disk until then. Whoever teaches a reader to skip something new
  has to count it.
- **Macros are never run.** They are not even read, only counted, and no file that is written here
  has any. Nothing is fetched from the network, and links open only after a question.
- **A document may come from anybody.** Every number in a file has a range, every depth an end, and a
  file that is damaged is refused in words or opened, never half of either.

## How it works

A document is a value that never changes: an edit gives a new one that shares all blocks but the
changed ones ([decision 55](../../../docs/adr/0055-a-word-processor.md)). Undo, a draft that is written while
somebody types, and laying out only what is new all follow from that.

| | |
| --- | --- |
| `writer.omg` | the program: options, the window |
| `window.omg` | menus, tools, files, printing, what is asked before something is lost |
| `asks.omg` | the dialogs |
| `sheet.omg` | the widget with the pages: caret, selection, mouse, drawing |
| `desk.omg` | a document that somebody works on: caret, selection, clipboard, everything a key can do |
| `model.omg` | what a document is: blocks, runs, styles, lists, sections |
| `edits.omg`, `tables.omg`, `bring.omg`, `contents.omg` | changes: of text, of tables, blocks out of another document, the table of contents |
| `history.omg`, `drafts.omg` | undo; what is kept for a crash |
| `lines.omg` | a paragraph becomes lines |
| `flow.omg` | blocks become pages: columns, footnotes, tables over pages, text beside pictures |
| `places.omg` | from a place in the text to one on a page, and back |
| `paint.omg` | a page as one of [`tools/print`](../../print/README.md), for the screen, the printer and PDF alike |
| `fonts.omg`, `signs.omg` | which font stands in for one that is not here |
| `numerals.omg` | numbers of lists and pages: 1, a, iv, א |
| `docx.omg`, `to_docx.omg` | reads and writes `.docx` |
| `odt.omg`, `to_odt.omg` | reads and writes `.odt`, and reads `.fodt` |
| `files.omg`, `convert.omg` | what a file is; the same without a window |
| `letters.omg` | where every letter stands, for comparing with other programs |
| `begin.omg`, `texts.omg` | what a new document has; names of styles, lengths, and what can be lost, for people |

The zip file with its parts, and XML, are read by [`tools/lib/parts.omg`](../../lib/parts.omg) and
[`tools/lib/xml.omg`](../../lib/xml.omg), which the spreadsheet uses as well.

What a paragraph looks like in a column of some width is kept for as long as the paragraph is
there, and a page that begins with the same line as before is not made again. In a book of 258 pages
the first page is there after 60 ms, and a key takes 3 to 7 ms of work.

## Beside LibreOffice

The two formats leave much of the layout to the program, so LibreOffice is what it is
compared with: [`tests/writer/compare.py`](../../../tests/writer/README.md) looks where every word stands
in both. Over the documents that LibreOffice's own tests bring, which were made to be difficult (those
with text, measured on 2026-12-29 with 24.2.7):

| | `.odt` | `.docx` |
| --- | --- | --- |
| documents | 1,311 | 1,722 |
| as many pages | 1,247 (95 %) | 1,631 (95 %) |
| lines that begin with the same word | 83 % | 80 % |
| words within a point of where LibreOffice has them | 58 % | 46 % |
| of those that lose nothing, written here and laid out by LibreOffice: every word where it was | 458 of 568 | 240 of 298 (every second one tried) |

Of the four documents of [`tests/writer/`](../../../tests/writer/README.md), which are more like what people
write, 99 of 100 words are within a point in three and 93 in the fourth.

It differs on purpose in these:

- Changes that somebody has suggested are read as accepted, so what was deleted is not shown.
- Parts of a page with other margins use their own. LibreOffice takes those of the first.
- A note in `.docx` may begin with a tab. It is kept, as in Word.
- A style in `.odt` that says only what is above a paragraph takes what is below from the style it
  is based on, as the format says.
- Empty pages between two odd ones have a number, and are counted.

## Limits

- No checking of spelling, no comments, nothing that writes down who changed what.
- Drawings, charts and formulas are shown as an empty frame or not at all, and are lost when the
  document is saved. Of a box with text the text is left, behind its paragraph. The window says so before.
- `.doc` from before 2007 and documents with a password cannot be opened, and it says why.
- Pictures cannot be cropped in the window; what a document crops stays cropped.
- Fonts: Liberation, Carlito and Caladea are as wide as Times New Roman, Arial, Courier New, Calibri and
  Cambria. Any other font is shown with one of these and keeps its name in the file.
- It was compared with LibreOffice 24.2 only. No file that it has written was opened in Word yet.

Tests: `tests/run.sh writer` ([`tests/writer/`](../../../tests/writer/README.md)).
