# The text editor's tests

`tests/edit.sh` builds and runs `edit_test.omg`, which tests
[`tools/apps/edit/`](../../tools/apps/edit/README.md) without a window,
as the [toolkit's tests](../ui/README.md) do.

- The parts one by one: the colours of each language, files with every
  kind of line ends and coding (which must come back with the same
  bytes), the line commands with their undo, brackets, searching, and
  the places that messages of `omg` name.
- The whole editor, with keys and buttons: opening, saving and closing;
  files that other programs change or delete; a crash, after which a
  second editor finds the texts of the first one; finding and replacing;
  and programs that it runs, stops, checks and formats with the `omg`
  that is tested.
- Somebody who presses anything, 1,500 times. Every tenth time the
  colours, the rows and the picture that the editor has kept are compared
  with ones made anew. In the end, undoing everything must give the text
  from the start, and doing it again the one from the end. For a longer
  hunt:

  ```sh
  bin/omg --build tests/edit/edit_test.omg edit_test
  OMG_FONTS=tools/draw/fonts ./edit_test FOLDER bin/omg --random SEED STEPS
  ```

  Where omg builds through C, the suite builds without optimisation and
  passes `--quick`, which makes that 200 times.

- The program itself, on a display (Windows, or Linux with Xvfb): it
  opens a file, and writes down that it did.
