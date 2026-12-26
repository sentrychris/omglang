# 35. The screen reader writes Braille itself

2026-12-26. Accepted. Built, and tested on Linux with imitated displays.
Nobody who reads Braille has used it, and it has never met a real
display.

## Context

The screen reader ([0019](0019-reading-the-screen-aloud.md)) only spoke.
Who can neither see nor hear had nothing, and many who are blind prefer
to read: spelling, numbers, programs, a quiet office. A Braille display
is a row of 14 to 80 cells with pins that go up and down, and with keys.

On Linux three projects share that work: BRLTTY speaks the protocols of
many displays and reads the text console, liblouis has the rules of many
languages, and Orca puts the two together for windows.
All of it is C and Python under the LGPL, and comes with a server of its
own.

## Decision

**The display is a second voice of the same reader.** What a window says
of itself goes to one program, `omg-reader`, which decides what is said
(`words.omg`) and what is shown (`fingers.omg`). Programs know nothing of
it, and the rule stays that only the reader is told what the user does.

**It comes up by itself.** The window server looks every second whether a
display is plugged in, and starts the reader for it, without the voice if
that is not wanted. Somebody who can use the computer only with a display
cannot look for a setting first. `braille = false` is for the others.

**Braille is written from the rules of each language**, in
`tools/braille`, a file for each code: the 19 languages of the desktop,
with the short forms of English (Unified English Braille, Grade 2) and
German (Vollschrift). Japanese, Chinese and Korean use the readings and
rules that the voice has already.

**What is typed with the dots is read by trying.** A cell means different
things in different places, and a second table for the way back would say
something else than the first sooner or later. So `typing.omg` makes
readings of the cells and takes the first that `braille.omg` would write
with just these cells.

**A letter that is typed with the dots is a key for every program.** The
window server types it for the reader, as X11's KeyPress on a key that
has it. An input method leaves it alone, except in Japanese and Chinese,
where the dots are sounds and the method makes the signs.

**Two kinds of display**: those that describe themselves as the USB
standard says (HID, page 0x41), which is what new ones do, and those that
speak like Baum's through an FTDI chip. The device is reached with
`omg-usb-talk`, which has one device open and no other rights, as for
cameras.

**A picture of the display** can be put on the screen, by a program of
its own that never has the keyboard and is told only what the display
shows.

## Why not something else

- *BRLTTY and liblouis*: they would be the first C libraries in OMG OS,
  and their tables are under the LGPL. The tables were compared with
  ours, and nothing was copied. BRLTTY is what one would take for the
  many old displays with protocols of their own.
- *The driver for HID in the kernel*: it would have to know about
  Braille, or give raw HID to programs, which is another way to the same
  bytes. `/dev/bus/usb` is there.
- *Computer Braille with 8 dots, a cell for each character*: every
  country has its own, and people learn six dots at school. Capitals are
  accepted with dot 7 while typing.

## Consequences

- A new language of the desktop needs a file in `tools/braille/codes`,
  and texts in `tests/braille`.
- In the terminal and in the code of programs there are no short forms:
  every character counts there.
- English and German are contracted, or not, for the whole display. The
  word with the caret is always spelled out.
- Texts that mean the same cells cannot be told apart when they are
  typed: a dash is a hyphen, a curly quote a straight one.
- Displays with Bluetooth wait for Bluetooth. Those with protocols of
  their own (older ones by Freedom Scientific, HumanWare, Handy Tech,
  Papenmeier) are not known to us.
- Mathematics, music, and Braille on paper are not there.
