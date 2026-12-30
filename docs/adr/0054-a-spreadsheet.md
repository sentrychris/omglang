# 54. A spreadsheet: an engine without a window, Excel's rules, and what cannot be kept is said before it is lost

2026-12-29. Accepted.

## Context

Tables with formulas are, beside texts, what people send one another most. They come as `.xlsx`, `.ods` and `.csv`, and
OMG OS could open none of them. A wrong number in a table is worse than a program that fails: nobody notices it. And
such files come from anybody.

## Decision

**The engine knows of no window** (`tools/sheet`). It has cells, formulas, changes with a way back, and files. The window
(`tools/apps/sheets`), the command and tests all use the same one.

**Excel's rules hold where Excel and LibreOffice differ**, because most files were made for them. A file of
LibreOffice that asks for its own rules gets them. LibreOffice is what we compare with, since it can be run here; every
answer that differs on purpose stands in a list with its reason (`tests/sheet/ours.txt`).

**Values that a file has are shown as they are** until something changes that they need. So a table looks as it did for the
person who sent it, also where a function is not known here.

**Formulas are trees with distances instead of names of cells**, and a column that was filled down shares one. All
formulas stand in one list, each behind those it needs, and a pass through it works out only what has changed. The
order repairs itself when a formula meets another one that is not done yet.

**What the engine has no place for is counted while reading** and named twice: when the file is opened, and before it is
written. As with the word processor ([55](0055-a-word-processor.md)), the old file stays until the user has said so.

**A formula cannot reach outside.** Macros are not run, functions that fetch something do not exist, values from other files
stay as they were, and a formula in a `.csv` file is a text. A link opens after a question.

**Closing asks nothing where a draft can be kept.** The book that is not saved is there again the next time.

## Why not something else

- *A value that never changes, as in the word processor*: a sheet has a hundred thousand cells, and a key that is typed
  changes thousands of them when they are worked out. Cells are changed in place, and each step keeps what was there.
- *Working out only what hangs on a changed cell, along a graph of all needs*: `SUM(A:A)` needs a million cells. Pieces of
  128 rows with the number of the pass in which they changed answer the same question with far less memory.
- *Keeping unknown parts of a file and writing them back*: a chart would point to rows that have moved. See
  [55](0055-a-word-processor.md).
- *Names of functions in the user's language*, as Excel has them: then every guide and every answer on the internet has
  to be translated by the reader. Their explanations are in the user's language instead.

## Consequences

- Charts, pictures, pivot tables and rules for what can be typed are lost when a book is saved. That is said, but not
  prevented.
- 497 functions are ours to keep right. A mistake in one of them is a wrong number in somebody's table, so a new one needs
  answers from another program or from mathematics.
- Files that it writes were read by LibreOffice and openpyxl, not by Excel: nobody here has it.
- Changes to cells have to go through `book.Work`, or undo and the working out miss them.
