# The spreadsheet

Tables that work things out, on Linux, Windows and OMG OS. It opens and saves `.xlsx` (Excel since 2007),
`.ods` (LibreOffice) and `.csv`, prints, and saves as PDF.

```sh
bin/omg --build tools/apps/sheets/sheets.omg omg-sheets
./omg-sheets prices.xlsx                                 # one book in a window
./omg-sheets --to prices.csv prices.xlsx                 # without a window: .xlsx, .ods, .csv, .pdf
./omg-sheets --to report.pdf --sheet Costs prices.ods
```

What it does for its users is in its [help page](../../help/pages/en/programs/sheets.md). Formulas,
files and undo are in [`tools/sheet`](../../sheet/README.md), which knows of no window.

## Three rules

- **What a file cannot keep is said before anything is saved.** A line above the table names what was not
  understood in the file, and "Save" asks first and lists it. The file on the disk stays as it is until then.
- **Closing never asks, unless something would be lost.** What is not saved is written into a draft every few
  seconds, by a second process, and is there again the next time, also after a crash. Only where no draft can be
  written does the window ask.
- **A table may come from anybody.** Macros are never run, nothing is fetched, a formula in a `.csv` file stays a text,
  and a link opens only after a question that shows its address.

## How it works

`Desk` takes a window and builds everything in it, so tests have the whole program without a screen. Menus,
keys, buttons and dialogs all end in `desk.do("name of a command")`.

| | |
| --- | --- |
| `sheets.omg` | the program: options, the window, from one file to another |
| `desk.omg` | the window and how its parts work together |
| `commands.omg` | every command by its name, and the menus |
| `asks.omg` | the dialogs |
| `table.omg` | the widget with the cells: selecting, dragging, scrolling |
| `cells.omg` | how cells are drawn, on the screen (`screen.omg`) and on paper (`paper.omg`) alike |
| `axis.omg`, `heights.omg` | where a million rows are; how high those need to be that nobody has set |
| `entry.omg`, `refs.omg` | typing into a cell or the line above; what stands where in a formula that is not finished |
| `by_value.omg`, `icons.omg` | looks that depend on values: the list of them, making and changing one; the small pictures |
| `explain.omg` | what functions do, and what they want |
| `bars.omg`, `tabs.omg` | tools and finding; the names of the sheets |
| `papers.omg` | the file that is open, others that change it meanwhile, drafts |
| `printing.omg` | cells become pages of a PDF document |

- Only cells that are seen are drawn, and only what has changed is drawn again. The random user in the tests compares
  each picture with one that is drawn anew.
- Formulas are worked out 20 ms at a time (`calc.step`), so that keys never wait. The line at the bottom says how far it is.
- The table runs from left to right in Arabic and Hebrew too, unless the sheet says otherwise. Only what is around it is in
  the mirror.
- Files are asked for through `Desk.pick`, which tests replace: nobody who presses anything may get into real folders.

## Keyboard and screen reader

Everything can be reached without a mouse. `F6` goes from the table to the tools, the line for formulas and the sheets.
The table tells the screen reader the cell, what it shows, and its formula, note, link and merged neighbours
if it has them.

## Limits

- A book of 100,000 rows takes three to five seconds to open or save. After a moment a dialog says so, with "Stop"
  ([more](../../sheet/README.md#speed)).
- No charts, pictures, pivot tables, or rules for what can be typed. They are lost when a file that has them is saved,
  which is said before.
- Between two windows only values go, as text. Within one window looks and formulas go too.
- The names of functions are English in every language.
- A sheet that is protected with a password cannot be opened up here. One without can.
- Nobody has tried a file from here in Excel, and no native speaker has read the texts in the other 18 languages.

Tests: `tests/run.sh sheet` ([`tests/sheet/`](../../../tests/sheet/README.md)).
