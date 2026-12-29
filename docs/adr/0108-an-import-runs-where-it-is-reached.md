# 108. A file runs where an import of it is first reached

2026-12-29. Accepted; built.

## Context

The code of a file was put into the program once, where the text has its first import. When that stood in an `if`, `match` or `try` and
the program did not get there, the file had not run, and the imports further down did not run it: of its names
only the procs were there.

    if verbose { import "std/log" as log }
    import "settings.omg" as settings      # imports std/log itself: UndefinedIdentError

So a line in one file could break another one. The same happened in a block that the compiler puts in twice, because
`finally` and `defer` have a way out with an error and one without: the import was in one of them.

`if false { import "nothing" }` was no error, while a name that nothing declares is one there
([95](0095-a-name-that-nothing-declares.md)).

## Decision

**A file runs where an import of it is first reached while the program runs**, once. All imports that come later get what
is there.

- An import in a proc or in a loop counts as reached before the statement that has the proc or the loop, as before. New: that is the
  statement in the block, not the one at the top level around it. `if windows { proc f() { import "win.omg" as w } }` runs win.omg
  only when `windows` is true.
- **A file that ended with an error has not run.** The next import of it runs it from its beginning. What it had imported
  itself by then has run, and does not again.
- **An import that is never compiled is looked at too**: a file that is not there, that cannot be read as a program, or has a name
  that nothing declares is an error. It does not run, and is not in the program.

## How

Nothing changes for a file whose first import stands at the top level: its code is there in one place, and nothing is asked.

The code of any other file is kept while the program is compiled, and put in at each import that may be the first to be reached,
behind a test of a variable: has it run? The compiler knows in which blocks a file has run for certain, so a second import in the same block
or one inside of it has no code. The procs of the file are there once. Files that it imports are looked at anew at each place,
so a file never stands twice behind one import.

## Why not something else

- *Each file's top level as a proc that is called.* Its variables are the program's own, which machine code
  keeps in fixed places and reads without a search. In a proc all of them would have to be stored in another way, in every back end.
- *Run it at the top of the program, whatever stands around the import.* That is what `omg --build --many` does
  ([72](0072-several-programs-in-one-file.md)). But people write `if` around an import so that it does not run, and `try` to catch what goes wrong in it.
- *Refuse imports in blocks.* Then a program for two systems has to import the files of both.
- *A file that failed fails again at once, with the same error* (JavaScript). Trying again can help, as when a file reads
  settings that somebody has just written; Python does it so.

## Consequences

- The top level of a file that is imported in several branches is in the program several times. It is small as a
  rule: a proc is one instruction there.
- With `--many` the difference that decision 72 names stays.
- In the REPL each line is a program of its own, so an import runs the file again, as before.
