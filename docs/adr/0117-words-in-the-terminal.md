# 117. `omg --doc` says what something does

2026-12-29. Accepted.

## Context

What a builtin takes stands in a table of the manual, what a proc of the library takes in `docs/std`, and an
editor shows both. Whoever writes in a plain editor, over SSH or without a network had to open a file of the library and look
for the comment. Go has `go doc`, Python `help()`, Perl `perldoc`, Ruby `ri`. The words were all there: the comments in
`std/`, whose examples are run by the tests, and the texts of the language server for builtins, keywords and operators.

## Decision

**`omg --doc NAME` says in the terminal what NAME is.** A name is a builtin, a keyword or an operator (`length`, `for`, `??`), a
module of the library (`list`), something in one (`list.sort_on`, `cli.Program`), or a file and what is in it (`shapes.omg area`).
In the interactive mode `help NAME` and `? NAME` say the same.

**A word that is none of these is looked for**, in all names first and then in what is said of them: `omg --doc shuffle` finds
`random.shuffle`. If only one thing has just this name, it is shown at once. What the compiler would say of a name from another
language (`substring`, `json.load`) is said here too. The exit code is 1 when nothing was found, and the message goes to the
error output.

**There is one text for each thing.** Modules are read from their files, with the reader that makes `docs/std`
(`src/doc.omg`), so modules of one's own work as well, and what is shown is what this version of the library does. The words for builtins
moved from the language server to `src/words.omg`, and it takes them from there.

**It costs nothing when nobody asks.** An `import` in a proc runs its file at the start of the program all the same (decision
108), and making these tables took 0.2 ms of each start of `omg`. So they are what procs give, made when they are called.

## What was left out

- Pages as in `man`, colours, a pager: `omg --doc list | less` does it.
- An index that is built beforehand. Reading all files of the library takes 40 ms, and only a search needs it.
- Words from the manual and the rules of the language. They are on pages, which are for reading.

## Consequences

`omg` is 0.36 MB larger (4%). A change in `src/words.omg` needs `bin/` built again, which changes of the language server's texts did
not before.
