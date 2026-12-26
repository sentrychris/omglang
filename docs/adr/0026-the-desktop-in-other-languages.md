# 26. Texts are looked up by their English, and a window can be a mirror

2026-12-25. Accepted. Built, with translations into 17 languages that no
native speaker has read.

## Context

All programs of the desktop spoke English only, with dates and numbers put
together by hand. The keyboards, fonts and input methods for most of the
world's languages were there. About 1,200 texts stood in some hundred
files, and most of them went straight into a widget of the toolkit.

## Decision

**The English text is the key.** `say.of("Save")` gives the text of the
user's language, and the English one where there is none. The toolkit looks
up what it is given, so that most places needed no change. Programs stay
readable, and a translation that is missing is a text in English, not a hole
or a number.

**The files are those of GNU gettext** (`.po`), because the programs
that translators use read them. They are read as they are when a program
starts, in 6 to 9 ms; there is no compiled form that could be out of date.

**`collect.omg` reads the source of the programs** and writes new texts into
the files of all languages. A comment (`# say these`) marks texts that are
looked up later. A suite fails when a language lacks one.

**Dates, numbers and plurals follow Unicode's CLDR.** Patterns and names are
in a file for each language, made from its packages. The rules for plurals
are a few lines in `say.omg`, and compared with another implementation.

**A window from right to left is laid out in the mirror by the window, not
by its widgets.** For a widget x grows in the direction of reading, always.
Events are turned round when they come in, and pictures when they are
drawn. A text, a pad of digits and a terminal say that they are not to be
turned.

**The language is a setting of the user** like the theme. The login
screen has one of its own, the installer hands its language on, and a new
user begins with that of the login screen.

**Chinese is two languages here**, `zh` and `zh-Hant` (added on 2026-12-26). A
desktop that writes traditional signs for a user of Taiwan by exchanging those of
`zh` would still say 文件 for a file, which means a document there. So it has
texts, help pages, words for typing and a word list for the voice of its own.
Only what is the same in both is shared: the grammar of plurals and joining, and
the sounds of the voice.

## Why not something else

- *Names for texts* (`dialog.save.title`): every program would have to be read
  beside a second file, and a name with no text shows the name.
- *The gettext library*: C, and it needs locales that OMG OS does not have.
- *Fluent or ICU's MessageFormat*: they can say more, such as the gender of
  what is put in. Sentences here were written so that they do without.
- *A `start` and an `end` in every widget instead of the mirror*: several
  hundred places in the toolkit and in all programs, each of which can be
  forgotten. The mirror is about thirty lines and right by itself, also for
  programs that do not know of it.
- *Fewer languages with better translations*: a native speaker can
  repair a text more easily than write 1,200. Where the texts come from is
  said in the guide, and they can be switched off by choosing English.

## Consequences

- A new text costs 18 translations. Whoever adds one writes them, and says
  if nobody who speaks the language has read them.
- Changing an English text loses its translations until they are looked at
  again. That is right when the meaning has changed, and work when not.
- One word in English that is two in another language needs
  `say.meant("which one", ...)`, and nothing finds such a place but
  somebody who reads the screen.
- Programs take a new language when they start; only the shell, the login
  screen and the settings change while they run.
- Commands, the terminal and what programs write into files stay English.
