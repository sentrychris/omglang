# The screen reader

Says what is on the screen, for people who cannot see it. The logo key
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

In the terminal it reads what programs write, and Ctrl+Shift+M goes
through what was written before. In the [browser](../../../docs/11-browser.md)
it knows the names of links, buttons and fields as pages give them
(`aria-label`, `alt`, `<label>`), and reads a page on from the link that
has the keyboard. Ctrl+Shift+H there is a list of the headings: going to one
puts a caret into the text, which the arrow keys move from line to line and
letter to letter, H to the next heading, and Shift+H to the one before.
F7 takes the caret away.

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
- No Braille displays.
- It was tried with a scripted user, and the sound with programs that
  write down speech. Nobody who is blind has used it yet.

Tests: `tests/run.sh reader`; for how it is done,
[`tests/reader/README.md`](../../../tests/reader/README.md).
