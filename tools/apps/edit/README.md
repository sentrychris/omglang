# OMG Edit

A text editor for letters and notes, and for programs in OMG and other
languages.

```sh
bin/omg --build tools/apps/edit/edit.omg omg-edit
./omg-edit notes.txt program.omg:12
```

A number after a file is a line to go to. Without files it opens what
was open the last time. It runs on Linux (X11), also when it is built
through C, and on Windows. On macOS it would need an X server; that was
never tried.

## Nothing is lost

The editor never asks whether to save when its window closes. A text
that is not saved is kept, and is there again the next time, with a dot
before its name. The same goes for a crash, which costs at most the last
two seconds. Only closing one file (Ctrl+W) asks.

These texts are in `~/.local/state/omg/edit` (`XDG_STATE_HOME` moves it)
and on Windows in `%LOCALAPPDATA%\omg\edit`, in a folder that only you
can read. `OMG_EDIT_STATE` names another folder. The files themselves
change only when they are saved.

A file has the same bytes after opening and saving, whatever is in it:
the ends of its lines (LF or CRLF), a byte order mark, and its character
set where it is not UTF-8. The line at the bottom says which. Only a file
whose lines end in both ways gets one of them; it says "Mixed line ends"
before that.

A file does not say in which character set it is. One of 26 old ones is
guessed from its letters and from the language of the user, by
[`std/charset/guess.omg`](../../../std/charset/guess.omg). In texts of 41 languages
it was right for each of 89 whole ones, for 98.7 % of single paragraphs,
and for 93 % of single lines from a program's window, some of which have
only one letter that ASCII lacks. (The texts and paragraphs were from the
Declaration of Human Rights, which the frequencies of the letters come
from too; the lines were not.) File > Characters
shows how a line of the file looks in the others, reads it again in one of
them, or takes one for saving. A letter that the set lacks makes the file
UTF-8, and the editor says so.

When another program changes a file that is open, the editor loads it
again. If there are changes here too, it asks which to keep.

## Keys

| Keys | |
| --- | --- |
| Ctrl+N, O, S, Shift+S, W, Q | new, open, save, save as, close the file, quit |
| Ctrl+Page Up, Page Down | the file before, the next one |
| Ctrl+F, Ctrl+H, F3, Shift+F3 | find, replace, the next, the one before |
| Ctrl+G | go to a line, or to "12:5", a line and a column |
| Ctrl+Z, Ctrl+Y | undo, redo |
| Tab, Shift+Tab | indent and unindent the lines that are selected |
| Ctrl+/ | make them comments, or not |
| Ctrl+P | [print](../../print/README.md) it as it is now, saved or not |
| Ctrl+D, Ctrl+Shift+K | double the line, delete it |
| Alt+Up, Alt+Down | move it |
| Ctrl+B | go to the other bracket |
| F5, Ctrl+F5, Shift+F5 | run an OMG program, run it with arguments, stop it |
| F6 | build it |
| F7, F8 | check it, go to the next problem |
| Ctrl+Shift+I | format it |
| Ctrl++, Ctrl+- | larger, smaller |

Everything else that text fields know works too: see
[the toolkit](../../ui/README.md#the-keyboard).

With the mouse, a selected text can be dragged to another place, with
Ctrl to have it in both, and on an X server to other programs and from
them. Files that are dropped on the window are opened.

## Programs

OMG, C, CSS, JavaScript, JSON, Markdown, Python, shell scripts and TOML
have colours. The language comes from the ending of the file, or from its
first line; View > Language changes it. Tab and Enter go by how the file
is indented already.

For OMG programs the editor calls the `omg` command: the one that the
variable `OMG` names, or the one in its own folder, or the one that the
system finds. Saving a program checks it, and marks the lines with a
problem in red. A program that is run says what it has to say below the
text, and can be given lines to read. Two clicks on `File "a.omg", line
3`, or Enter, open that place.

A pattern in the find bar is one of `std/regex`, a line at a time. In
the text that replaces it, `\n` is a new line and `\t` a tab.

## How large

Files up to 32 MB can be opened. In a program of 90,000 lines a key
takes about 10 ms. One line of a megabyte, as in some generated files,
works too, but a key takes nearly half a second there.

Text in Arabic or Hebrew begins at the right in `.txt` and `.md` files.
In a program every line begins at the left, and what is in its remarks
and strings runs as it should.

## Not there yet

Finding in many files, completing words, and several views of one text.

## Files

| File | |
| --- | --- |
| `edit.omg` | the program: opens the window |
| `editor.omg` | what is in the window and what the menus do |
| `code.omg` | the text widget with what programs need |
| `syntax.omg` | which letters have which colour; a new language is one entry here |
| `search.omg` | finding |
| `files.omg` | reading and writing files without changing their bytes |
| `characters.omg` | the dialog for the character set |
| `drafts.omg` | what is kept from one time to the next |
| `output.omg`, `task.omg`, `places.omg` | what a program says, running it, the files and lines in its messages |

The tests are in [`tests/edit/`](../../../tests/edit/README.md).
