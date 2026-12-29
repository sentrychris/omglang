# OMG Code

For programs in OMG and the projects they belong to: it says what is wrong while you write,
builds and runs programs, and goes through them line by line.

"Open a folder..." in the menu "File" opens a project, "New project..." makes one. The files
are at the left; any program in OMG can be a file there. As in the
[text editor](edit.md), a text that is not saved is there again the next time.

## While you write

- `Ctrl+Space`: names that could come next; `Enter` takes one, and they also come by themselves
- `Ctrl+I`: what the name at the caret is; the pointer that rests on a name asks the same
- `F8`, `Shift+F8`: the next problem, the one before; `Alt+Enter` offers to repair it
- `Ctrl+Shift+I`: puts the lines in order

A red line below a word is a mistake, a yellow one something to look at.

## Finding the way

- `F12`: where a name was made, also with `Ctrl` and a click; `Alt+Left` goes back
- `Shift+F12`: every place that uses it
- `F2`: gives it another name, in all files at once
- `Ctrl+P`: a file, by some letters of its name
- `Ctrl+Shift+O`, `Ctrl+T`: a name in this file, in the whole project
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: finds a text in all files, replaces it there

## Running

- `F5`: runs the program in the debugger; `Ctrl+F5` runs it without
- `F7`: builds it, as a file that runs by itself
- `Shift+F5`: ends it
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: what it has written, all problems

"Terminal" in the menu "View" has a shell in the folder of the project. At the top you choose which program that is: the one you look at, or always the same.
"Arguments..." in the menu "Program" are the words behind its name.

## In the debugger

- `F9`: a breakpoint in this line; the program stops before it. A click beside the number
  of the line does the same
- `F5`: goes on
- `F10`, `F11`, `Shift+F11`: to the next line, into the call, out of the proc
- `F6`: stops where it is

While the program stands, the side shows its variables and who called whom, and the pointer
on a name shows its value. `F2` or a double click on a variable changes it. "Condition..." in the menu of a
breakpoint makes it stop only sometimes, such as with `n > 100`. It also stops at an error that nothing
catches, before the program ends. [`omg-debug`](../commands/omg-debug.md) does the same in a
terminal.

## With git

Colours beside the text show which lines are new or changed since the last commit.
`Ctrl+Shift+G` lists the files that have changed; mark those that belong together, say
what you did, and commit with `Ctrl+K` and `Ctrl+Enter`. The menu "Git" has branches, the
history, and sends commits to others. More is in the command [git](../commands/git.md).
