# The terminal's tests

`tests/term.sh` builds and runs `term_test.omg`, which tests
[`tools/apps/term/`](../../tools/apps/term/README.md) without a window.

- **What it understands.** `tmux.json` has 75 mixes of text and commands
  with what tmux 3.4 shows for each: every row, its colours, and where the
  caret is. The terminal must show the same, and the same again when it is
  given one byte at a time. Beside that there are tests by hand for what
  tmux does not show: answers, titles, modes, broken UTF-8, commands that
  are no commands, and lines that are broken anew for another width.
- **What it sends** for keys, the mouse and pasted text.
- **How it looks.** `pictures.txt` has the checksums of three pictures
  with all looks, both backgrounds and two scales. After a change that is
  meant to be seen, look at the pictures, which the test program saves in
  the folder it is given, and put the new numbers there.
- **The whole window** with programs that only pretend, and on Linux with
  real ones. The shell reads its size as its first command. The window
  collects its exit code even when the tab closes first. When another
  program lent the terminal, that program gets the exit code. The tests
  also change the size, paste 100 kB at once and save a file in `tools/nano.omg`.
- **Somebody who does anything**, with a program that writes anything,
  2,000 times. Every fifth time the picture that was drawn piece by piece
  is compared with one drawn at once. For a longer hunt:

  ```sh
  bin/omg --build tests/term/term_test.omg term_test
  OMG_FONTS=tools/draw/fonts ./term_test FOLDER --random SEED STEPS
  ```

  Where omg builds through C, the suite builds without optimisation and
  passes `--quick`, which makes that 300 times.
- **The program itself**, on a display, where Xvfb is installed.

## More from tmux

`tmux.py` makes such mixes at random and shows where the terminal and tmux
differ. It needs tmux and Python, which the suite does not.

```sh
python3 tests/term/tmux.py ./term_test SEED 100
```

Two to five in a hundred differ, for these reasons, in which the terminal
does what xterm does:

- tmux keeps the caret behind the last column when a part of the row is
  erased or the caret goes up or down; xterm forgets that the row was full.
- A backspace in the first column goes to the end of the row before, if
  that one goes on here.
- Half of a wide letter that is written over, or falls off at the edge.
- Rows that come in at the bottom have the background that is set now,
  except where they come from a letter that goes on below.
