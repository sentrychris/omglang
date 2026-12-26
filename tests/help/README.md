# Tests of the help

`tests/help.sh` builds and runs `help_test.omg`, which tests
[`tools/help/`](../../tools/help/README.md) and the window in
[`tools/apps/help/`](../../tools/apps/help/README.md) without a window on
a screen, as the [toolkit's tests](../ui/README.md) do.

- **The texts**: what is a heading, a list, a table or an example, and
  signs that only look like it; the same page as lines for a terminal.
- **Finding pages**, in seven pages that the test writes: by name, by
  title, by words, and which goes first.
- **The window**: links with the mouse and with Tab, back and forward to
  the same place in a page, searching while somebody types, copying a
  part of a page and a whole example.
- **Other languages**: pages in German, Arabic and Japanese that the test
  writes, a translation that is older than its English page, text from
  right to left with code in it, lines without blanks.
- **`F1`**: which page belongs to which program, where the program for it
  is looked for, and that a window which is not run as a program does
  nothing. The login and the lock screen are such windows.
- **Somebody who presses anything**, 1,200 times, in all sizes and both
  colours. Every fifth time the picture is compared with one that is
  drawn anew. For a longer hunt:

  ```sh
  bin/omg --build tests/help/help_test.omg help_test
  OMG_HELP=tools/help/pages OMG_FONTS=tools/draw/fonts ./help_test FOLDER --random SEED STEPS
  ```

- **Every real page** (`--all`), narrow and wide: nothing is cut off, and
  every link leads somewhere.

`check.omg` compares the real pages with the programs: every program of
the system has one, every option that a page speaks of is in the source of
its program, and the options that a program lists are in its page. And it
compares each translation with the English page that it was made from: the same
parts, links and examples in the same order, and names in quotes as they are on
the screen in that language. It reads and runs nothing.
