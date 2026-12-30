# 126. `omg --check` names lines that do nothing

2026-12-30. Accepted.

## Context

Three mistakes of newcomers run without an error, and the program does something else than it seems to:

    proc area(w, h) { alloc a := w * h  a }        # forgets `return`: the caller gets none
    list.sort(names)                               # gives a new list, which nobody takes
    alloc board := list_repeat(list_repeat(0, 3), 3)
    board[0][0] := 1                               # changes all three rows

The first is right in Ruby and Rust, the second in Python and JavaScript (`names.sort()`), the third is the best known trap of
Python (`[[0] * 3] * 3`). Go does not compile a value that nobody uses, Rust warns (`must_use`), linters for Python and
JavaScript have a rule for each.

## Decision

**`omg --check` says it, and so do editors**, with what to write instead:

    File "shop.omg", line 3: a value alone does nothing: 'return' gives it back, 'emit' shows it
    File "shop.omg", line 7: total is not called here: 'total()' does it
    File "shop.omg", line 9: list.sort changes nothing, it gives a new list: 'names := list.sort(names)'

**The exit code stays 0**, as for what will go away. What `--check` ends with 1 for is a line that fails when it runs, and
that promise is worth more (`docs/production.md` counts it): these lines work.

**Only what is certain is said.** 2,805 programs of this repository were looked through while the rules were made, and each
one that spoke up wrongly was narrowed:

- A value can be there for the error that it raises: `try { xs[7] } except ...`, `test.raises(proc() { xs[7] }, ...)`.
  Nothing is said inside a `try` or in what a proc called `raises` gets.
- Of the library only procs that do nothing but give a result are listed (`GIVES` in `src/idle.omg`), and not `list.map`, whose proc may
  show something. A test compares the list with the modules.
- `list_repeat([], n)` is the usual way to make a list whose items are put in later (22 times in this repository). It is
  named only where a *part* of a row is changed (`x[i][j] := ...`, `append(x[i], ...)`) and no whole row is ever put in.

## Why not something else

- *An error before the program runs*, as in Go. A program of today that has such a line would stop working, for a
  mistake that does no harm if the line was only forgotten there.
- *Giving back the last value of a proc.* It would make the first mistake right and every proc that ends with a call
  give something that nobody meant.
- *Saying it each time a program is run.* What a program shows is its own; `omg` adds a line only where nothing at all would
  be shown otherwise (a `main` that nobody calls).
- *Marks at procs* (`must_use`), so that modules of others can have it too. Possible later: `src/doc.omg` reads the comments
  already.

## Consequences

A new proc of the library whose name reads as if it changed something (as `random.shuffle` does) belongs into `GIVES`.
