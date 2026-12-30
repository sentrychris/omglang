# OMG Code

An editor for programs in OMG and the projects that they belong to, for OMG OS and Linux on
x86-64. It is the [text editor](../edit/README.md) with a project around it, and three programs
beside it that do the thinking: the [language server](../../lsp/README.md), the
[debugger](../../debugger/README.md) and [git](../../unix/README.md).

```sh
omg --build tools/apps/code/code.omg omg-code
omg-code                       # what was open the last time
omg-code FOLDER FILE:12        # a project, and a file at a line
```

It looks for `omg`, `omg-lsp`, `omg-debug` (with `omg-trace`), `omg-pkg` and `git` beside itself
and in `PATH`. On OMG OS all of them are in `/bin`. What is missing takes only its own part
away, and the window says so.

How to use it, with all keys, is in [its page of the help](../../help/pages/en/programs/code.md).

## What each file is for

| | |
| --- | --- |
| `code.omg` | starts the program: the words behind its name, the window |
| `studio.omg` | the window: menus, tool bar, the pages at the side and below, and what connects the parts |
| `page.omg` | the text of a program with what is known about it: colours, lines below what is wrong, breakpoints, what git says |
| `talk.omg` | a program at the other end of two pipes that speaks in messages with their length in front |
| `server.omg` | the language server, as the editor sees it |
| `helping.omg`, `floats.omg` | suggestions, parameters, words about a name, and the small windows for them |
| `problems.omg` | the list of what is wrong |
| `debugger.omg`, `looking.omg` | the debugger, as the editor sees it; the page with variables, calls and breakpoints |
| `git.omg`, `committing.omg` | what git says, and the page for commits, branches and history |
| `project.omg`, `folders.omg` | which folder a project is, its files; the tree of them |
| `everywhere.omg`, `searching.omg` | searching in all files, in a second process; the page for it |
| `runner.omg`, `terminals.omg` | programs that do something while the window goes on; terminals |
| `picker.omg`, `tree.omg`, `signs.omg` | a dialog to go somewhere by some letters; rows in rows; icons |

## Rules

- Nothing may stop the window: whatever takes time is another process, and its answers come through
  a pipe that `studio.omg` looks at. An answer to a question that nobody asks any more is
  thrown away: the text may have changed since.
- No text of a user is lost. Closing asks nothing; what is not saved is kept, as in the text editor. Changes
  in files that are not open (renaming, replacing everywhere) are written at once.
- Places in a text are bytes here and UTF-16 units in both protocols; `server.omg` turns them round.
- Undoing what has changed since the last commit asks first, because nothing brings it back.
- Opening a folder starts nothing that the folder names. A repository can name programs in its
  settings (filters, hooks, a monitor, what shows a difference); what the editor asks `git` by
  itself goes through `Git.ask`, which switches them off. Only what somebody does on purpose, such
  as a commit, goes with the folder's settings (`Git.run_with`).
- A text is written beside its file and takes its place when it is whole (`std/files.save`). What the
  language server wants changed goes in only if the text is still the one that it was asked about.

## What it does not do

On purpose: several carets at once, folding, two texts side by side, extensions. Not yet: the
debugger on ARM, Windows and macOS, and so the editor there; merging a conflict with buttons
(its marks are in the text, and "It is settled" takes the file into the commit). What the
compiler and the language server say about a mistake is English in every language.

Tests: `tests/run.sh code` ([how](../../../tests/code/README.md)).
