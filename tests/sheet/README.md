# Tests of the spreadsheet

`tests/sheet.sh` builds and runs four programs at once, which test [`tools/sheet/`](../../tools/sheet/README.md) and
[`tools/apps/sheets/`](../../tools/apps/sheets/README.md) without a window and without other programs. The formulas run on the VM and as JavaScript, too. Then it runs
`omg-sheets` as a command, from one kind of file to another, and opens its window where there is a display.

| | |
| --- | --- |
| `sheet_test.omg` | 1,010 formulas with the answers of LibreOffice (`expected.txt`), distributions and Bessel functions with those of mpmath (`chances.txt`), formats of numbers and dates |
| `book_test.omg` | what people do with a book: typing, looks, copying, moving, sorting, finding; many random steps, after each of which everything can be undone and is as it was |
| `files_test.omg` | books that are written and read again, files as other programs write them, what is lost and named, damaged files |
| `window_test.omg` | every entry of every menu, typing, pointing at cells, dialogs, saving, drafts, printing, and somebody who presses anything |

`user.omg` is the user of the window: keys, clicks on what has a name, and pictures. No test opens a real dialog for
files or knows the way into a folder that is not its own.

For a longer hunt:

```sh
bin/omg tests/sheet/book_test.omg --random SEED STEPS
bin/omg tests/sheet/files_test.omg FOLDER --random SEED BOOKS        # books there and back, .xlsx and .ods
bin/omg tests/sheet/files_test.omg FOLDER --damage SEED FILES
bin/omg --build tests/sheet/window_test.omg window_test
OMG_FONTS=tools/draw/fonts OMG_LANGUAGE=ar ./window_test FOLDER --random SEED STEPS
```

## Answers

- `formulas.txt` has the formulas, `data.txt` the cells that they use. `python3 tests/sheet/compare.py` lets LibreOffice
  work them out and writes `expected.txt`. It needs `soffice` and `openpyxl`.
- `ours.txt` lists the formulas that are to come to something else than LibreOffice says, each with the reason.
- `python3 tests/sheet/chances.py` writes `chances.txt` with 40 digits. It needs `mpmath`.

## Other people's files

LibreOffice's source has about 1,500 books in `sc/qa`, and [the guide](../../tools/sheet/README.md#beside-libreoffice)
says how many are read, and what LibreOffice shows after they were here. These files are not ours: do not put them
into the repository. To compare, let `omg-sheets --to` write a file anew, turn both into `.csv` with
`soffice --headless --convert-to csv`, and look at the difference.
