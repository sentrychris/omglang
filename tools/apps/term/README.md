# OMG Terminal

A window for programs that talk in letters: a shell, `nano.omg`, vim,
less, top.

```sh
bin/omg --build tools/apps/term/term.omg omg-term
./omg-term                      # your shell
./omg-term top -d 1             # another program
```

It runs on Linux (X11), also when it is built through C. On Windows an
OMG program cannot give another one a terminal yet. On macOS it would need
an X server; that was never tried.

The shell is the one that `SHELL` names. A tab closes when its shell
ends. One that was started for another program stays until you press
Enter, so that what the program said can be read, and so does one whose
program ended within a second. Closing a tab or the window ends what runs
in it, without asking.

## Keys

Every key goes to the program, except these:

| Keys | |
| --- | --- |
| Ctrl+Shift+C, Ctrl+Shift+V | copy what is selected, paste |
| Ctrl+Shift+A | select all of it |
| Ctrl+. | emoji and other signs, [by what they are called](../../typing/README.md#using-them) |
| Ctrl+Shift+M | select with the keys: the arrows, Home, End and Page Up move a mark, with Shift or after Space they select, Enter copies, Escape ends |
| Ctrl+Shift+F | find; Enter looks further up, Shift+Enter down |
| Shift+Page Up, Page Down, Home, End | look back at what has scrolled away |
| Ctrl+Shift+T, Ctrl+Shift+W | another tab, close this one |
| Ctrl+Page Up, Ctrl+Page Down | the tab before, the next one |
| Ctrl++, Ctrl+-, Ctrl+0 | larger letters, smaller ones, as they were |
| Shift+F10 | the menu, which also has a dark or light background |

With the mouse, two clicks select a word or the name of a file, three a
line, and the middle button pastes what was selected last. The last
10,000 rows are kept.

Text that is selected can be dragged to other programs. A text that is
dropped here is typed, and files are typed as their names, with quotes
where the shell needs them.

Some programs use the mouse themselves. Hold Shift to select in spite of
that, or take the mouse from them with "Programs can use the mouse" in the
menu.

## What programs can count on

It says `TERM=xterm-256color` and does what xterm does, as far as that is
used: colours (16, 256 and, as `COLORTERM` says, all of them), bold, dim,
italic, underlined, struck out, the second screen, regions that scroll,
letters of two cells, marks on letters, mouse reports, pasted text that is
marked as such, titles, the shape of the caret, and pictures that are held
back until they are complete (mode 2026). Lines and blocks for frames are
drawn to the size of the cell, so that they always meet.

The terminal has its rows and columns set before the program starts.
When the window changes, lines that were too long are put together again
and broken anew. Only the second screen is not, because programs draw that
one again.

What a program must not do: read or write the clipboard, read back the
title of the window (which would let a file that is only shown type
something), or send anything through a text that is pasted. Commands in
such a text are taken out.

## How fast

On the machine where it was written, `cat` of 3 MB with 400,000 short
lines took one second, and 2 MB of ordinary text a third of that. A window
of 147 by 49 letters is drawn in 7 ms, one letter in 0.1 ms.

## Not there yet

Text from right to left, pictures (sixel), links to click, blinking
letters, several terminals side by side, and settings that are kept: the
size of the letters and the background are those of `OMG_SCALE` and
`OMG_THEME` each time. A new tab starts in the folder that the terminal
was started in. A tab whose shell has ended stays open while a program
that it left in the background still has the terminal.

## Files

| File | |
| --- | --- |
| `term.omg` | the program: opens the window |
| `terminal.omg` | the window: tabs, menu, search |
| `view.omg` | the widget that draws a terminal, with selecting and scrolling back |
| `screen.omg` | what a terminal shows, and what the commands of programs do to it |
| `keys.omg` | what a program is sent for keys, the mouse and pasted text |
| `boxes.omg` | lines, corners, blocks and braille |
| `colors.omg` | the 256 colours, for a dark and a light background |
| `program.omg` | a program with a terminal of its own |

How many cells a character takes is in [`tools/lib/width.omg`](../../lib/width.omg).
An emoji takes two, and one with a mark such as U+FE0F after it, whose
letter takes one, is drawn small. The two halves of a flag make one
picture. A family is one picture for each of its people, because programs
count the cells that way.

`screen.omg` and `view.omg` know nothing of programs, so another window
can show a terminal in itself:

```omg
alloc v := view.View(proc(text) { p.send(text) })
v.on_size := proc(rows, columns) { p.size(rows, columns) }
```

The tests are in [`tests/term/`](../../../tests/term/README.md).
