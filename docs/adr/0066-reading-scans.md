# 66. Reading scans: the networks of Tesseract, everything around them our own

2026-12-29. Accepted.

## Context

A scan or a photo of a letter is a picture. Nobody can search in it, copy from it or have it
translated, and a screen reader says "picture". Who cannot see needs this most: a letter in a
scanner is the only mail that a computer could not read to them.

What reads print well today is a neural network, trained with millions of lines of text in
thousands of fonts. We have no such texts and no machines to train with. And we want it in the
twenty languages of the desktop, not only in English.

## Decision

**The networks come from Tesseract**, the files of `tessdata_fast` 4.1.0. Their licence is the
Apache License 2.0, which lets everybody pass them on, also in a project under the MIT licence, if
the licence goes along and what was changed is said. Both are in `tools/ocr/models/`. The lists
of words in these files are left out: they are half of the size, and are only used there to choose
between readings. The 22 files that are left are 13 MB.

**The program is written in OMG**: finding lines and columns, turning pages, running a network,
making text of what it says, and choosing the language. Nobody has to say the language: the
page is tried with a network for each script, and then its words decide.

**Words are written behind the picture** in a PDF, in letters that are not drawn (rendering mode 3),
each where the picture shows it. The page looks as before in every program, and all of them can
search in it.

**Reading is no change.** The document viewer reads pages that are only pictures when somebody
looks at them or searches. The words are written into the file only when somebody asks for that.
In the scanner window, where a new file is made anyway, it is the usual thing.

**A page is read by a process of its own**, which gets a picture and gives back text. The window
goes on meanwhile, and a picture that makes the reader fall over takes nothing else with it.

## Why not something else

- *Training our own*: a network for one script takes weeks on machines that we do not have, and
  the fonts and texts would have licences of their own.
- *Newer networks that read whole pages*: they read more, also handwriting, but the smallest take
  hundreds of megabytes and a graphics card, and those that are better invent words where they
  cannot read. A network that looks at one line says nothing that is not there.
- *Taking all of Tesseract*: it is a large program in C++, and OMG OS has no C++ compiler. The part
  that runs a network is small.
- *A service on the internet*: a letter from the doctor stays on this computer.

## Consequences

- What these networks cannot do, we cannot: handwriting, formulas, and Japanese and Chinese from
  top to bottom. [The guide](../../tools/ocr/README.md#limits) has the list, and how many letters
  are wrong on real pages.
- OMG OS becomes 13 MB larger. A folder without some of the files works, with fewer languages, and
  without any of them the desktop is what it was before.
- Real scans that others have collected are used to measure, but are not in the repository, because
  it is not clear that everybody may pass them on. The tests make their pages themselves.
