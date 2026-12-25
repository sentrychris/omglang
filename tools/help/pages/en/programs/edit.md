# Text editor

For letters and notes, and for programs.

It never asks whether to save when you close the window: a text that is not saved
is there again the next time, with a dot before its name, also after a crash. The
file itself changes only when you save it with `Ctrl+S`.

## Keys

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: a new text, opens one, saves it
- `Ctrl+Shift+S`: saves it under another name
- `Ctrl+P`: [prints](print.md) it, saved or not
- `Ctrl+W`: closes this text; `Ctrl+Page Up`, `Ctrl+Page Down` go to the others
- `Ctrl+F`, `F3`: finds, and finds the next one; `Ctrl+H` replaces
- `Ctrl+G`: goes to a line
- `Tab`, `Shift+Tab`: moves the selected lines to the right, to the left
- `Ctrl+D`: the line once more; `Ctrl+Shift+K` deletes it
- `Alt+Up`, `Alt+Down`: moves the line
- `Ctrl++`, `Ctrl+-`: larger, smaller

## For programs

- `F5`: runs it; `Ctrl+F5` with words behind its name; `Shift+F5` stops it
- `F6`: builds it
- `F7`: checks it, and `F8` goes to the next mistake; saving checks it as well
- `Ctrl+Shift+I`: puts it in order
- `Ctrl+/`: makes the lines comments, or not
- `Ctrl+B`: to the other bracket

What you search for is a pattern: `.` is any letter, `[0-9]+` a number, and `\.` a
dot.

## Files from older computers

An older program may write another character set than UTF-8, such as Windows-1251. The
editor finds out which, shows it at the bottom, and saves the file in the same. If the
letters are wrong, choose "Characters" in the menu "File", and there the set in which
they are right.
