# 19. Programs tell a screen reader what the user is at, and the voice is our own

2026-12-25. Accepted. Built, and tested on Linux with scripted users and
on OMG OS in QEMU. Nobody who is blind has used it.

## Context

Somebody who does not see the screen could not use OMG OS at all. The
toolkit knew the role, name and value of every widget, but nobody read
them. On Linux the answer is AT-SPI: programs offer a tree of objects on
D-Bus, readers walk through it with many small calls, and a voice such as
espeak-ng speaks. OMG OS has no D-Bus, and all that it has is written in
OMG.

## Decision

**A program says where the user is, not what its window is made of.** It
keeps one property of its window up to date, `_OMG_ACCESS`, a short JSON
text: the thing that has the keyboard, what holds it, the line with the
cursor, messages. All of the window is written to `_OMG_WHOLE` when the
reader asks for it. `tools/ui/access.omg` is the description. The toolkit
does it for every program that uses it.

**The reader compares and speaks.** Programs do not say what to say:
they have no "announce this". What is new follows from what they told
before, so every program sounds alike, and the rules are in one file.

**The window server decides who may listen.** It starts the reader
itself, gives it a key, and shows these properties to nobody else. While
there is no reader it says so, and programs write nothing.

**It works before there is a user.** The server has the key that turns
it on, so the login screen and the locked screen are read aloud as well.

**The voice is made by rules, in OMG** (`tools/speech`): a formant
synthesizer, with the CMU Pronouncing Dictionary behind its words.

**The magnifier, high contrast and help for hands are in the server and
the toolkit**, so no program has to know of them either.

## Why not something else

- *AT-SPI*: it needs D-Bus, about thirty interfaces, and hundreds of
  round trips for a window. What it would bring, Orca and Linux
  programs, does not run on OMG OS. The way is not closed: roles and
  states are those of ARIA, which AT-SPI has names for too.
- *A tree that the server keeps*: it would have to be kept up to date
  for lists with thousands of rows, though a reader wants one of them.
- *Programs that send sentences*: each would sound different, and be
  silent where its author forgot.
- *espeak-ng*: C, under the GPL. *Recordings or a neural voice*: they
  sound better, and need tens of megabytes and a recording or a model
  that somebody else made.

## Consequences

- A program that draws its window itself has to write `_OMG_ACCESS`, or
  only its title is said. The browser and the terminal do.
- A fault in a name, a role or a state is a fault that somebody hears.
  The suite `reader` compares every line.
- Reading a page or a long text on from the middle takes all of it in
  one property, up to the size that the server allows.
- Other languages need their own words, rules and sounds. There are
  seventeen besides English: Chinese and Japanese need a dictionary of 5.5 MB,
  Arabic and Hebrew a list of words with the vowels that nobody writes; a
  language that has no voice is read in English, and windows and pages say
  which language they are in.
- Orca does not work with programs of ours on a Linux desktop.
