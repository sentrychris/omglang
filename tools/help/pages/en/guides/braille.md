# Braille

A Braille display shows with raised dots where the keyboard is, and its keys do all
that a keyboard does.

Plug it into USB. After some seconds it shows something, also at the login screen; the
voice of the [screen reader](access.md) may be on or off. OMG OS knows displays that follow
the USB standard for Braille of 2018, and those that speak as Baum's do. It does not know
others, or any with Bluetooth.

## What it shows

- What you have come to: the name, what it is, and what it is set to. `⣏⣿⣹` is ticked,
  `⣏⣀⣹` is not.
- In a text the line that you are in, with dots 7 and 8 under the caret.
- Messages, for some seconds or until you press a key.

It writes in the language of the window, in the 19 languages of the desktop. English and
German can have short forms.

## Its keys

- Beside the cells, on and back: the rest of the line, then the next thing in the
  window, or the one before. The keyboard stays where it is.
- Above a cell: puts the caret there, or presses the button.
- Dots 1 to 6 write a letter, and with dot 7 a capital one.
- Dot 7 alone is `Backspace`, dot 8 is `Enter`.

These you press together with the space bar:

| Dots | |
| --- | --- |
| 1, 4, 3, 6 | `Up`, `Down`, `Left`, `Right` |
| 4-5, 1-2 | `Tab`, `Shift+Tab` |
| 1-5 | `Escape` |
| 1-4-5 | `Delete` |
| 2, 5 | a word back, a word on |
| 1-3, 4-6 | `Home`, `End` |
| 2-3, 5-6 | `Page Up`, `Page Down` |
| 1-4, 1-3-4, 2-3-4, 2-4-5-6 | `Ctrl`, `Alt`, `Shift` or `Logo` for the next key; pressed twice, until you press it again |
| 1-2-4 | the next letter is a key from `F1` (a) to `F12` (l) |
| 1-2-3-4-5-6 | the programs |
| 1-2-5 | where am I? |
| 2-3-4-5, 1-3-4-5 | the name of the window; the messages in it |
| 1-2-3-6 | the voice on or off |
| 1-2-4-5 | short forms on or off |

## Writing

With short forms a word is there when you press the space bar after it. In a terminal and in
passwords each letter counts at once, and nothing is shortened. In Japanese and Chinese you
write the sounds, and choose the signs as [with a keyboard](typing.md).

## For those who see

"Show it on the screen", on the page "Accessibility" of the [settings](../programs/settings.md),
puts a picture of the display along the upper edge of the screen, with what the dots say. A
click on a cell is the key above it. It works without a display too.

Nobody has used OMG OS with a real Braille display yet, and nobody who reads Braille has
checked it. If something is wrong, that is a mistake of the system and not yours.
