# The word processor

Letters, reports and books: text with styles, lists, tables, pictures and pages, and with comments
and suggested changes for those who write together. It opens and saves `.docx` (Word since 2007) and `.odt` (LibreOffice), opens plain text, prints, and saves as PDF.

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
  is taken from the file on the disk until then. An element that a reader has never heard of is
  counted as something that this program does not know, and so is a part of the file that nobody has
  read. The few that are left out without a word stand in lists (`OF_LETTERS`, `OF_PARAGRAPHS`,
  `OF_CONTROLS`, `PARTS`): hints for checking spelling, for web pages and for the typography of East
  Asia, the paper tray, and what follows from something else.
- **Macros are never run.** They are not even read, only counted, and no file that is written here
  has any. Nothing is fetched from the network, and links open only after a question.
- **A document may come from anybody.** Every number in a file has a range, every depth an end, and a
  file that is damaged is refused in words or opened, never half of either. Two megabytes can hold
  gigabytes of nothing: parts that nobody knows are not unpacked, all pictures together may have
  512 MB (`keep` in [parts.omg](../../lib/parts.omg)), and what is larger is named as lost.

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
| `review.omg` | what somebody suggests to change, accepting and refusing it, and comments |
| `remarks.omg`, `people.omg` | the list of both beside the pages; a colour for everybody in it |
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

## Comments and suggested changes

A suggestion is a mark on what is there, not a list of steps: letters, the end of a paragraph or a row
of a table are `added` or `gone`, with who and when. The text as it would be and the text as it was are both in
the document, and it can go on changing around a suggestion. That is also how the two formats see it, Word more
than LibreOffice: `.docx` marks what is there, `.odt` keeps a list of changes beside the text, which
`odt.omg` turns into marks and `to_odt.omg` back into a list.

- What something looks like is changed at once. Such suggestions of other programs are read as
  accepted, and counted as lost.
- Letters that somebody has added and takes away again are gone, as nobody else needs to know about them.
- Suggestions are always seen. A document may say that they are hidden. Then somebody could send
  one without knowing what is still in it.
- What is copied, found, counted, or saved as plain text is the text as it would be, and so is the paper, when
  the user wants that (`review.settled(doc, true)`).
- Comments belong to letters: `notes` in their looks has the numbers, `doc.comments` what is said. When
  the last of the letters is deleted, the comment goes with it, and comes back with undo.

Two things have no place in a file, and the window says so before it saves: in `.docx` comments
in a header or a footer, and in `.odt` the end of a paragraph in front of a table that is to be taken away.
`.odt` has no place for who has added a row of a table either; there it is whoever has added the
letters in it.

## Beside LibreOffice

The two formats leave much of the layout to the program, so LibreOffice is what it is
compared with: [`tests/writer/compare.py`](../../../tests/writer/README.md) looks where every word stands
in both. Over the documents that LibreOffice's own tests bring, which were made to be difficult (those
with text, measured on 2026-12-29 with 24.2.7):

| | `.odt` | `.docx` |
| --- | --- | --- |
| documents | 1,314 | 1,724 |
| as many pages | 1,242 (95 %) | 1,633 (95 %) |
| lines that begin with the same word | 83 % | 80 % |
| words within a point of where LibreOffice has them | 58 % | 47 % |
| of those that lose nothing, written here and laid out by LibreOffice: every word where it was | 264 of 328 | 258 of 324 (every second one tried) |

Of the four documents of [`tests/writer/`](../../../tests/writer/README.md), which are more like what people
write, 99 of 100 words are within a point in three and 93 in the fourth.

It differs on purpose in these:

- Suggestions that a document hides are shown. LibreOffice leaves them out, and so do its pages.
- Parts of a page with other margins use their own. LibreOffice takes those of the first.
- A note in `.docx` may begin with a tab. It is kept, as in Word.
- A style in `.odt` that says only what is above a paragraph takes what is below from the style it
  is based on, as the format says.
- Empty pages between two odd ones have a number, and are counted.

## Limits

- No checking of spelling. Suggestions are about letters, paragraphs and rows of tables, not about how
  something looks, nor about columns of a table or moved text (that is taken away here and added there).
- Drawings, charts and formulas are shown as an empty frame or not at all, and are lost when the
  document is saved. Of a box with text the text is left, behind its paragraph. The window says so before.
- `.doc` from before 2007 and documents with a password cannot be opened, and it says why.
- Pictures cannot be cropped in the window; what a document crops stays cropped.
- Fonts: Liberation, Carlito and Caladea are as wide as Times New Roman, Arial, Courier New, Calibri and
  Cambria. Any other font is shown with one of these and keeps its name in the file.
- It was compared with LibreOffice 24.2 only. No file that it has written was opened in Word yet.

Tests: `tests/run.sh writer` ([`tests/writer/`](../../../tests/writer/README.md)).
