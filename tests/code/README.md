# Tests of the code editor

`tests/run.sh code` builds the editor, the programs that it talks to, and `code_test.omg`, which
uses the editor without a window: with keys, clicks and menus, as `user.omg` plays them. What
answers is the real language server, the real debugger and the real `git` of this repository.

```sh
code_test FOLDER PROGRAMS WHAT...     # FOLDER has to be empty: what is open is remembered there
code_test FOLDER PROGRAMS random SEED STEPS
```

| | |
| --- | --- |
| `parts` | trees, patterns, and what git and searches say, each by itself |
| `words` | problems, suggestions, names, repairs, uses, renaming |
| `shelves` | files, folders, searching and replacing in all of them, texts that come back |
| `runs` | building, running, terminals |
| `steps` | breakpoints, steps, variables, errors that nothing catches |
| `commits` | commits, branches, what has changed, who wrote a line |
| `losses` | what has been lost once and may not be again: names that are patterns, files of another branch, typing while an answer is on its way; and folders that name programs to start |
| `looks` | small windows, large letters, dark, from right to left |
| `random` | somebody who presses, clicks and types at random: nothing may fail, no text may be lost, and what the language server and the editor think the text is has to be the same |

Another seed is another user: `OMG_TEST_SEED=7 tests/run.sh code`. After a change of the editor
run a few with 3000 steps.

All parts also passed inside OMG OS in QEMU on 2026-12-29, by hand: the disk of `tests/os-develop` with
`omg-code`, `omg-pkg`, the fonts and `code_test` on it. No suite does that yet.
