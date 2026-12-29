# Tests of the word processor

`tests/writer.sh` builds and runs four programs, which test
[`tools/apps/writer/`](../../tools/apps/writer/README.md) without a window and without other programs.

| | |
| --- | --- |
| `model_test.omg` | changes of a document: text, tables, lists and their numbers, undo; many random ones, after each of which nothing may be wrong with the document (`checks.omg`) and undo has to lead back |
| `desk_test.omg` | keys and mouse in the text, the clipboard, moving around in tables, notes and headers, a random user |
| `files_test.omg` | `.docx` and `.odt`, see below |
| `window_test.omg` | every entry of every menu, dialogs, saving, what is asked before something is lost, drafts after a crash, from right to left, and people who press anything |

For a longer hunt:

```sh
bin/omg --build tests/writer/files_test.omg files_test
OMG_FONTS=tools/draw/fonts ./files_test FOLDER --damage SEED COUNT
bin/omg --build tests/writer/window_test.omg window_test
OMG_FONTS=tools/draw/fonts OMG_LANGUAGES=tools/lang/data ./window_test FOLDER --random SEED COUNT
```

## Documents

`files/` has documents that [`make_files.py`](make_files.py) has written by hand, so that nothing in the
repository belongs to somebody else: a report in `.docx`, a letter in `.odt`, what LibreOffice made of
each in the other format, and two with one of everything that this program cannot keep.
`expected/` says where LibreOffice 24.2 puts every word of them. `files_test.omg` then asks

- whether every word is on the same page, and how many are within a point of where LibreOffice has it:
  at least 985 of a thousand, and 920 in `letter.docx`, whose footnote begins with a tab that LibreOffice
  leaves out;
- whether everything stands where it was after it was written as `.docx` and `.odt` and read again,
  and whether writing it twice gives the same file;
- whether exactly what cannot be kept is named, and no macro is in what is written;
- whether damaged files are refused in words, or can be shown and saved. Bytes are changed, and in
  the XML elements are removed, repeated and moved, and numbers become nonsense.

To make the files anew one needs LibreOffice and `pdfminer.six`:

```sh
python3 tests/writer/make_files.py
```

## Any document beside LibreOffice

```sh
bin/omg --build tools/apps/writer/convert.omg convert
python3 tests/writer/compare.py -v10 ./convert FILE.docx FILE.odt...
bin/omg tests/writer/same.omg docx FILE...           # is it the same after writing and reading?
```

The first lays each document out twice, here and in LibreOffice, and compares where every word is.
A large collection comes with the source packages of LibreOffice (`sw/qa`). Its files are not ours: do not
put them into the repository.
