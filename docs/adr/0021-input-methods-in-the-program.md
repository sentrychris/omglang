# 21. Input methods run in the program that is typed into

2026-12-25. Accepted. Built, and tested on Linux with scripted users and
on OMG OS in QEMU. Nobody who writes Chinese, Japanese or Korean every day
has used it.

## Context

Text in these languages could be shown since the drawing library has a
font for them, but not typed. On Linux a server does that (IBus, Fcitx): it
gets the keys of every program, shows its own window with choices, and
sends text back, over XIM, D-Bus or Wayland's protocols. Its words are
those of large libraries in C++.

## Decision

**A method is a part of the program.** `tools/typing` turns keys into
text, `tools/ui/typing.omg` brings it to every field of the toolkit. No
other program sees what is typed, there is no protocol, and nothing can
hang but the program itself.

**The window server only says that a method is on.** A keyboard with a
method is one with a second alphabet that has the same letters on it. The
key that changes the alphabet, the sign in the bar and the property
`_OMG_KEYBOARD` were there already.

**A field shows what is not finished itself**, in the text and underlined,
and gets what is finished as if it had been typed. Fields for passwords
take no part.

**The words are files that programs find**, as fonts are: 1.3 MB for
Chinese and 6.9 MB for Japanese. They are read when the first letter is
typed, so nobody pays who does not need them.

**Only data that anybody may pass on under OMG's own terms**: Google's
pinyin list, jieba and pypinyin for Chinese, Mozc's free dictionary for
Japanese. Korean needs none.

**What a user chooses is remembered in a file of that user**, one for each
language, which all of their programs share. The settings delete it.

**Emoji and signs are looked for by name with a method too**, on Ctrl+. in
every field, whatever the keyboard. So they work in the terminal and on web
pages at once, and need no window of their own. The names are those of
Unicode's CLDR, 3.9 MB for 122 languages, of which a program unpacks two.

## Why not something else

- *A server for all programs*: it hears every key, so it has to be trusted
  like the window server, and what a field shows would need a protocol
  that the terminal, the browser and the toolkit all speak. It would save
  memory: a program that writes Japanese holds the words, 7 MB, for itself.
- *Kkc, Anthy, libpinyin, Rime*: C and C++, most under the GPL or the LGPL.
- *Words from open-gram with their pairs*: three points better in Chinese
  sentences, but under CC BY-SA.
- *A neural model*: better, and tens of megabytes that somebody else has
  trained.

## Consequences

- Programs without the toolkit have to use `tools/typing/methods.omg`
  themselves, as the browser and the terminal do, or they get letters.
- Our programs do not use the input methods of a Linux desktop. The way is
  not closed: one could be a method like the others.
- For Taiwan (added on 2026-12-26) zhuyin is a class of its own, because its
  text stays open and is changed in the middle, and pinyin with traditional signs
  is the class for pinyin with other words. An event says whether a key is one
  of the number pad, or that would write signs of zhuyin and no digits.
- A language is a class with a dozen procs, and a line in three tables.
- Chinese sentences are right less often than with systems that know which
  words go together. A list of pairs that we may use would help most.
