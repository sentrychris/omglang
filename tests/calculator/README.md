# Tests of the calculator

`tests/calculator.sh` builds and runs `calculator_test.omg`, which tests
[`tools/apps/calculator/`](../../tools/apps/calculator/README.md) without
a window, as the [toolkit's tests](../ui/README.md) do.

- **Answers of Python** ([`answers.txt`](answers.txt), more than 1,500
  sums). 700 are made at random and written with as few brackets as the
  rules allow, so they also test which sign comes first. They have to
  come out as exactly the same fraction. More than 450 are functions, compared with
  [mpmath](https://mpmath.org) to 43 digits. [`answers.py`](answers.py)
  writes the file; run it again only to add to it:

  ```sh
  pip install mpmath
  python3 tests/calculator/answers.py > tests/calculator/answers.txt
  ```

- **How sums are read**, and what is said about those that cannot be:
  some 150 by hand, and 10,000 made of random pieces. Whatever is typed,
  there is a number or a sentence, never an error of OMG. What is shown
  as exact has to be the same number when it is typed again.
- **The window**, with the keys and the mouse of a user: every key on the
  screen, in windows of several sizes, earlier sums, the clipboard, other
  bases, and what is remembered until the next time.
- **Somebody who presses anything**, 1,500 times. Every fifth time the
  window is compared with one that is drawn anew. For a longer hunt:

  ```sh
  bin/omg --build tests/calculator/calculator_test.omg calculator_test
  OMG_FONTS=tools/draw/fonts ./calculator_test FOLDER --random SEED STEPS
  ```

- **The program itself**: sums as arguments, and on a display (Windows,
  or Linux with Xvfb) that it opens its window and goes on running.
