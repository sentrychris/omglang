# vi, ex and view

The editor of every Unix system, for the terminal: `vi`, the same with commands
line by line as `ex`, and `view` for looking only. It does what people know from
vim, where that is more than POSIX asks for. The three programs are in
[`tools/unix`](../unix/README.md); how they are used is in the help:
[vi](../help/pages/en/commands/vi.md), [ex](../help/pages/en/commands/ex.md),
[view](../help/pages/en/commands/view.md).

```sh
bin/omg --build tools/unix/vi.omg vi && ./vi README.md
```

| | |
| --- | --- |
| [`main.omg`](main.omg) | the programs: options, settings at the start, the loop, questions |
| [`state.omg`](state.omg) | the one record that all parts share, and the settings |
| [`text.omg`](text.omg) | the text: lines, changes, undo, marks |
| [`chars.omg`](chars.omg) | characters in a line: UTF-8, tabs, letters of two cells |
| [`normal.omg`](normal.omg) | the commands that are keys, and selections |
| [`moves.omg`](moves.omg), [`objects.omg`](objects.omg) | where `w`, `}`, `/` and `%` go; what `iw`, `ap` and `i(` are |
| [`changes.omg`](changes.omg), [`registers.omg`](registers.omg) | what an operator does with a piece of text, and where deleted text goes |
| [`insert.omg`](insert.omg) | typing |
| [`ex.omg`](ex.omg) | the commands behind the colon; [`swap.omg`](swap.omg) is `:s`, [`sorted.omg`](sorted.omg) `:sort`, [`options.omg`](options.omg) `:set` |
| [`expr.omg`](expr.omg) | expressions to look for, in the way of vim |
| [`keys.omg`](keys.omg), [`term.omg`](term.omg) | where keys come from: the terminal, a macro, a mapping |
| [`screen.omg`](screen.omg), [`view.omg`](view.omg), [`prompt.omg`](prompt.omg) | drawing, which part is shown, and the line at the bottom |
| [`files.omg`](files.omg), [`opened.omg`](opened.omg) | reading and saving; which file is open |
| [`copies.omg`](copies.omg) | the copy of what is not saved |
| [`programs.omg`](programs.omg) | `:!`, `!` and `:r !` |

## How it works

A line is a byte list, so a file that is saved again has the bytes that it had,
also where they are no text. The lines are in two heaps with a gap between them, at
the place of the last change. Every change goes through three calls in `text.omg`,
which note what was there before: that is all that `u` needs.

`normal.omg` reads a command from keys, and `ex.omg` one from a line. Both change
the text with the same calls. Whatever cannot be done raises a text with `stop()`,
and the loop in `main.omg` shows it. The screen is made anew after each command as a
list of rows, and those that have changed are sent.

A few seconds after a change the whole text is copied to `~/.local/state/omg/vi`.
The copy goes away when the text is saved, or when it is given up. Whoever opens a
file is told when there is such a copy, and also when another vi has changes of
that file that are not saved.

A file that is saved is written over and not replaced, so it keeps its owner, its
rights and its other names. Before that vi looks whether there is room for it, and
makes the copy, if it has none of the last change: there is a whole text somewhere at any
time. `ex -s` makes no copies.

## Different from vim, on purpose

- No windows, tabs, buffers beyond the last file, colours for languages, scripts,
  folds, spelling, or `g-` and `g+`. A command that is not there says so.
- `:%!COMMAND` leaves the text alone when there is no such program. vim puts the
  message of the shell in its place.
- `A` with a selection of signs or lines types behind it.
- `:g/TEXT/a\` takes the lines behind it, as POSIX has it.
- With `nostartofline` the column stays where vim forgets it.
- What `ex -s` complains about goes to the error output, and it ends with 1.
- `~/.exrc` is the only file of settings; `~/.vimrc` is not read, as it is
  mostly in the language of vim.

## Tests

`tests/run.sh vi`: a table of keys and one of commands, both compared with vim 9.1, and
sessions on a terminal of its own, which run on OMG OS as well (`tests/run.sh os-unix`).
`tests/vi/compare.py` types random commands into vim and into this one, and prints
where the texts are not the same. Of 16,000 moves, operators, short commands and
pieces of typing, each on a text of its own, 3 are different. With selections and `.`
it is 1 in 250: most of them are `.` after `p` with a selection, which puts in nothing in vim.

A file of 57 MB with a million lines opens in 0.2 seconds (vim: 0.1), a search through all of
it takes 1.2 (0.3), and `:%s` with a change in every line 4.2 (0.7), on the machine
where it was written. vi takes about twice as much memory as vim there.
