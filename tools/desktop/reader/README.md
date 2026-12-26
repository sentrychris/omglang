# The screen reader

Says what is on the screen, for people who cannot see it, and writes it
on a Braille display. The logo key
with Alt and S turns it on and off, on the desktop, on a locked screen
and at the login screen; a new user of OMG OS can make their account
with it. It is on the page "Accessibility" of the
[settings](../../apps/settings/README.md) too, with the speed and the
height of the voice, which is [`tools/speech`](../../speech/README.md).

It follows the keyboard: whatever gets it is said with its name, what it
is, what it is set to and where in a list it stands ("Look, 1 of 8").
Then it says what changes: letters and words as they are typed, the line
to which the cursor went, what is selected, a box that opens, what a
program reports. An emoji is said by its name, and an arrow key goes over
all of it at once. It never reads out a password.

| Keys | |
| ---- | - |
| Ctrl | Be quiet |
| Ctrl+Alt + Up | Where am I? The window, what is around, and the thing itself |
| Ctrl+Alt + Down | Read on from here to the end |
| Ctrl+Alt + Left, Right | The thing before and after, without going there: also labels and text that the keyboard never comes to |
| Ctrl+Alt + Home | The name of the window |
| Ctrl+Alt + End | The messages in it, and how far something is |
| Ctrl+Alt + Page Up, Page Down | Faster, slower |

A dialog is read when it opens, and so is a page of a window that has several
one after the other, such as the installer: its name, and what stands above
the thing that has the keyboard.

In the terminal it reads what programs write, and Ctrl+Shift+M goes
through what was written before. In the [browser](../../../docs/11-browser.md)
it knows the names of links, buttons and fields as pages give them
(`aria-label`, `alt`, `<label>`), and reads a page on from the link that
has the keyboard. Ctrl+Shift+H there is a list of the headings: going to one
puts a caret into the text, which the arrow keys move from line to line and
letter to letter, H to the next heading, and Shift+H to the one before.
F7 takes the caret away.

## Braille

A Braille display is used as soon as it is plugged into USB, with the
voice or without it; nothing has to be switched on before. It shows where
the keyboard is: what is new of the way there, the name, what it is, and in a
text the line with the caret, which is dots 7 and 8 under a cell. The
language is that of the window. What is ticked has a sign, `⣏⣿⣹`, and
what is not another, `⣏⣀⣹`. News of the window, such as "Saved", stand
behind the line or take its place for some seconds.

| Keys of the display | |
| ---- | - |
| on, back (beside the cells) | The rest of the line; then what comes next in the window, or before, while the keyboard stays where it is |
| above a cell | Puts the caret there. On a button it pushes it, and on a line that one has turned to it takes the keyboard there |
| dots 1 to 6 | A letter. Dot 7 with it makes it a capital |
| dot 7, dot 8 | Backspace, Enter |
| space bar | A blank |

With the space bar held down:

| | | | |
| - | - | - | - |
| 1, 4 | Up, Down | 1 5 (e) | Escape |
| 3, 6 | Left, Right | 1 4 5 (d) | Delete |
| 2, 5 | a word back, on | 1 4 (c), 1 3 4 (m), 2 3 4 (s) | Ctrl, Alt, Shift for the next key; twice, until it is pressed again |
| 1 3, 4 6 | Home, End | 2 4 5 6 (w) | the logo key for the next key |
| 1 2 3, 4 5 6 | Ctrl+Home, Ctrl+End | 1 to 6 | the logo key alone: the programs |
| 2 3, 5 6 | Page Up, Page Down | 1 2 4 (f) | the next letter is a function key, a to l |
| 4 5, 1 2 | Tab, back | 1 2 5 (h) | Where am I? |
| 1 2 3 6 (v) | the voice on or off | 2 3 4 5 (t) | The name of the window |
| 1 2 4 5 (g) | short forms on or off | 1 3 4 5 (n) | Its messages |

Letters are read in the language that the keyboard is set to: Russian
while its second alphabet is on. In Japanese and Chinese they are the
sounds for the [input method](../../typing/README.md), whose choices are
on the display as well. With short forms (English and German) a word
appears when the blank comes; its cells stand at the caret until then.
In a terminal, in passwords and in lists every letter counts at once.

A picture of the display is put along the upper edge of the screen by the
setting "Show it on the screen": for somebody who helps, for a teacher,
and for those who write programs and have none. Below the dots stands
what they say, and a click on a cell is the key above it.

## How it works

```
a program ── _OMG_ACCESS ──> window server ──> omg-reader ──> sound server
```

- A program says what the user is at in a property of its window, as
  JSON. The [toolkit](../../ui/README.md#for-who-does-not-see-it) does
  that for all that use it; the browser and the terminal do it for what
  they draw themselves. [`access.omg`](../../ui/access.omg) has the
  details. While nobody listens, nothing is written.
- That may be a letter that somebody writes, so the
  [window server](../server/reader.omg) shows these properties to nobody
  but the reader that it started itself, and tells no other program that
  they changed.
- [`words.omg`](words.omg) compares what a window says with what it said
  before, and makes sentences of what is new. This is the file that
  decides what one hears.
- [`fingers.omg`](fingers.omg) decides what is on a display, and
  [`keys.omg`](keys.omg) what its keys mean. The cells are made by
  [`tools/braille`](../../braille/README.md). What somebody writes with
  the dots is typed by the window server, which takes that from nobody
  but the reader. [`viewer.omg`](viewer.omg) is the picture of it, a
  program that [`view.omg`](view.omg) starts.
- [`speaker.omg`](speaker.omg) plays them one after the other. Something
  newer stops what is being said; a message that can wait does not.
- [`reader.omg`](reader.omg) holds it together: windows, keys, settings.
  When it crashes the server starts it again.

## Limits

- What it says of itself ("button", "selected") is in the language of the
  desktop. In Arabic and Hebrew the [voice](../../speech/README.md)
  guesses the vowels of words that it does not know.
- Programs that do not tell say nothing but the title of their window.
  Of ours these are the games, the video player and OMG-Craft.
- On a page of the web there are lists of the headings only, none of the
  links, tables or landmarks, and a table is read as its text.
- Braille displays are known on USB only, and not all kinds
  ([which](../../braille/README.md#the-displays)). A key above a cell does
  nothing on plain text of a page, or on a row of a list that one has only
  turned to.
- It was tried with a scripted user, the sound with programs that
  write down speech, and Braille with displays that a program imitates.
  Nobody who is blind has used it yet.

Tests: `tests/run.sh reader`; for how it is done,
[`tests/reader/README.md`](../../../tests/reader/README.md).
