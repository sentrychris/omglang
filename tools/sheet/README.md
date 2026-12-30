# Books of sheets

What a spreadsheet does without its window: cells, formulas, formats of numbers, changes with a way
back, and files of Excel and LibreOffice. The window is [`tools/apps/sheets`](../apps/sheets/README.md).

```omg
;;;omg
import "tools/sheet/files.omg" as files

alloc w := files.open("prices.xlsx")
alloc id := w.first()
w.enter(id, 9, 1, "=SUM(B1:B9)")          # row 10, column B, as somebody types it
w.run()                                   # work out what has changed
emit w.shown(id, 9, 1)                    # as the cell shows it: "1,234.50"
emit w.value(id, 9, 1)                    # 1234.5
w.undo()
emit files.lost(w, "ods")                 # what such a file could not keep: sentences for people
files.save(w, "prices.ods", "ods")
```

Rows and columns are counted from 0 in the program. Each file begins with a few lines about how it is
used.

| | |
| --- | --- |
| `book.omg` | a `Work`: what people do with a book, step by step, with undo |
| `grid.omg` | where the cells are: columns in pieces of 128 rows |
| `values.omg` | what a cell can hold, and how one kind becomes another |
| `formula.omg` | formulas as trees: read, written, moved |
| `calc.omg` | works out what has changed, a few milliseconds at a time if wanted |
| `functions.omg`, `functions/`, `range.omg` | the functions, and what they do with areas |
| `format.omg`, `typed.omg` | numbers and dates as a format shows them, and as people type them |
| `looks.omg` | fonts, colours, lines, places of cells |
| `rules.omg` | looks that depend on values: which rules hold for a cell, colours on a scale, bars, small pictures |
| `moving.omg`, `clip.omg`, `sorting.omg` | rows and columns that come and go; copying and filling; sorting, filters, finding |
| `running.omg` | what stands above and below printed pages |
| `files.omg` | one door for all kinds of files |
| `xlsx.omg`, `xlsx_out.omg`, `xlsx_rules.omg` | Excel since 2007 |
| `ods.omg`, `ods_out.omg`, `ods_formats.omg`, `ods_rules.omg` | LibreOffice, also as a single piece of XML (`.fods`) |
| `csv.omg` | plain text, with a guess at what stands between the columns and which letters it uses |
| `loading.omg`, `strange.omg` | formulas with the values that a file has; what in it is not known here |

## Rules

- **What is not known is counted, and named before it is lost.** A reader that skips something calls
  `strange.add(w, "charts")`; `strange.omg` has the sentence. A program asks `files.lost(w, kind)` before it saves.
- **Nothing in a file is run, and nothing is fetched.** Macros are counted. Values that come from other
  files stay as they were. Formulas in a `.csv` file stay texts.
- **Values of a file are believed until something changes.** They are what the other program showed. A
  formula with a function that is not known keeps its text and its value, and says so when it is saved.
- **Every change is one step** (`Work.step`), and undo puts back what was there before. Code that writes cells
  past it breaks undo.
- A formula keeps other cells as distances, so all cells of a column that was filled down share one tree.

## Formulas

497 names: what Excel has for sums, statistics, dates, texts, loans, finding and engineering, and some that only
LibreOffice knows. Formulas that give more than one value fill the cells beside them, as in today's Excel.
`LAMBDA` and `LET`, and functions that ask the network or a database (`WEBSERVICE`, `CUBEVALUE`), are not there.

Where Excel and LibreOffice differ, we do what Excel does, unless a file of LibreOffice says otherwise about itself
(`COUNTIF` with regular expressions, or whether `"a"="A"`). [`tests/sheet/ours.txt`](../../tests/sheet/ours.txt) lists every
answer that is not the one of LibreOffice, and why.

## Looks that depend on values

A sheet has a list of rules (`w.about_sheet(id).rules`), the first of them counts most. Each has its areas, a look, and what it
asks for: a value, a text, a date, blanks, errors, the largest or smallest, what lies above or below the average, values
that are there twice, or a formula; or it gives a colour on a scale, a bar or one of 22 sets of small pictures.

```omg
import "tools/sheet/rules.omg" as rules

alloc s := rules.Shown(w)                  # for as long as cells are shown
s.begin()                                  # before each picture: has anything changed?
emit s.look(id, row, col, w.look_id(id, row, col))   # the number of the look in w.book.looks
```

Rules are worked out only for cells that are shown. What needs a whole area (largest, average, twice, the ends of a scale) is
worked out once and kept until a value changes. Rules move, shrink and are copied with their cells, and are
part of each step that can be undone.

320 books made at random, with rules of all kinds, had the same colours here and in LibreOffice in all 198,412 cells
that were compared ([how, and what was left out because it differs](../../tests/sheet/README.md#looks-that-depend-on-values)).

## Beside LibreOffice

LibreOffice 24.2 is what it was compared with, on the documents of its own tests, which were made to be difficult.
They are not ours and not in this repository. Measured on 2026-12-29:

| | |
| --- | --- |
| files that open | 276 of 280 `.xlsx` and 490 of 491 `.ods`; the others are damaged or have a password |
| sheets that LibreOffice shows cell by cell as before, after 758 of these files were read and written here | as `.ods` 1,051 of 1,126, as `.xlsx` 1,051 of 1,127 |
| cells that differ | 2,232 and 2,209 of 397,000 |
| formulas in its 477 tests of functions, worked out anew here, that come to the same | 38,877 of 46,702 |
| formulas of ours in the suite, with its answers | 1,010, of which 102 differ on purpose |

Most cells that differ are in tables that LibreOffice fills anew when it opens a file (pivot tables, dates of now,
chance), in one book that rounds as shown, and dates in a format of another language: a format here has no language
of its own.

Of the formulas that come to something else, 5,337 show the text of another formula, which has blanks in other places.
Many of the other 2,488 follow Excel where it differs (`PRICE` shortly before the end, `FLOOR` of numbers below zero), or
LibreOffice is less exact (`BESSELK`, some units); not each one was looked at.

## Speed

`bin/omg` on Linux x86-64, one processor of a shared computer, 100,000 rows with two numbers and a formula each:

| | |
| --- | --- |
| fill the formula down | 0.14 s |
| work all of them out | 0.20 s |
| after one number has changed, with a sum over all rows | 0.10 s |
| sort by a column | 0.6 s |
| the first cells to be seen, with three rules for 100,000 cells (largest, twice, average) | 0.05 s |
| open `.xlsx`, `.ods`, `.csv` | 2.6 s, 3.9 s, 0.2 s |
| save them | 4.1 s, 5.3 s, 0.8 s |

## Limits

- Not kept in files: pictures, charts, pivot tables, rules for what can be typed, macros. Each is named before saving.
- A sheet that has something in all 16,384 columns of its last lines is slow: filling or deleting such rows takes up to
  ten seconds, and a click up to a second.
- `.xls` from before 2007 and files with a password are refused with a sentence.
- Dates before 1900 are numbers below zero, as in LibreOffice. The 29th of February 1900, which Excel has
  and the calendar has not, does not exist: in January and February 1900 days are one off beside Excel.
- Nobody has opened a file from here in Excel yet. LibreOffice and Python (openpyxl) read them.

Tests: `tests/run.sh sheet` ([`tests/sheet/`](../../tests/sheet/README.md)).
