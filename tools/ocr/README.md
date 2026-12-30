# Reading scans

Makes text out of a picture of text: a scan, a fax, a photo of a letter, or a PDF
document whose pages are only pictures. It knows twenty languages, finds out by itself
which one it is, turns pages that lie on their side, and sends nothing anywhere. It is written
in OMG; the networks that know the letters come from
[Tesseract](models/README.md).

```sh
bin/omg --build tools/ocr/ocr.omg ocr
./ocr letter.jpg                       # the text
./ocr -o letter.pdf page1.jpg page2.jpg  # a PDF whose words can be searched
./ocr -o new.pdf scan.pdf              # the same for a scan that is a PDF already
./ocr -l de -w page.png                # where each word is, as JSON
./ocr -L                               # which languages there are
```

The other options are in the [help](../help/pages/en/commands/ocr.md).

On the desktop nobody has to start it. The [document viewer](../apps/documents/README.md) reads
pages that are only pictures when somebody looks at them or searches, the
[scanner window](../scan/README.md#the-words) reads each page as soon as it is scanned, and the
screen reader reads both aloud.

## In a program

```omg
import "tools/ocr/read.omg" as reading
alloc found := reading.file(b, reading.usual())       # the bytes of a picture
emit reading.text(found)
for block in found.blocks { for line in block { emit [line.text, line.x, line.y] } }
```

The head of [`read.omg`](read.omg) says what is in `found`. A program with a window uses
[`apart.omg`](apart.omg), which reads in a process of its own.

## How it works

1. **Ink** ([`ink.omg`](ink.omg)). Where is a dot dark? What is dark differs from place to
   place, because light falls on paper unevenly. Dark boxes with light letters are turned round. What
   hangs together is a piece: a letter, or part of one. Photos in print are made of thousands of
   dots; places like that are left out.
2. **Lines** ([`layout.omg`](layout.omg)). Pieces that are next to each other are words, words
   are lines, and lines are paragraphs. How the page is tilted, where columns are apart and
   what is read before what is found out here. Bad print breaks letters into pieces; then the page is
   looked at once more with the pieces joined.
3. **A strip** ([`strip.omg`](strip.omg)). Each line is cut out, straight and as high as the
   network wants it: 36 or 48 dots.
4. **The network** ([`net.omg`](net.omg), [`model.omg`](model.omg)) goes over the strip from both
   sides and says for each step how likely each letter is there. It counts in whole numbers of 8
   bits, as Tesseract does, and gives the same numbers.
5. **Letters** ([`decode.omg`](decode.omg)): the most likely way through all steps. The
   signs of Chinese and Korean are several steps long. What is read from the right is put into the
   order in which it is spoken ([`direction.omg`](direction.omg)).
6. **Which language?** ([`languages.omg`](languages.omg), [`read.omg`](read.omg)) Some lines are read with
   a network for each script. The one that is sure of what it reads is right. Then the most
   frequent words say which language it is. If none is sure, the page may lie on its side. The networks
   of six scripts know no Latin letters, so names in a Russian or Arabic text are read a second time with the
   English one.

Lines are shared among all processors. A page of a letter takes 1 to 2 seconds with four of them. Pages that are
pale or noisy, or whose words are in no list, take 5 to 20 seconds, because more is tried.

## How good it is

Measured on 2026-12-29 on real scans, beside Tesseract 5.3.4 with its own files of the same
networks, which were told the language; here it had to be found out. "Letters wrong" is how many
letters would have to be changed, added or taken away, for 100 in the right text. That counts a
paragraph that is read too early or too late as wrong altogether, so "words found", whatever
their order, says more about reading.

| | pages | letters wrong, here / Tesseract | on the middle page | words found |
| --- | ---: | ---: | ---: | ---: |
| English business letters | 25 | 3.6 / 7.0 % | 3.1 / 2.6 % | 97.0 / 97.3 % |
| English newspapers | 25 | 9.6 / 5.6 % | 2.6 / 1.7 % | 99.0 / 99.4 % |
| English magazines | 25 | 24.0 / 19.8 % | 8.6 / 8.5 % | 97.6 / 98.6 % |
| English papers of courts | 38 | 7.9 / 8.9 % | 1.3 / 3.1 % | 98.7 / 98.8 % |
| Spanish newspapers | 18 | 14.0 / 9.8 % | 3.4 / 2.4 % | 99.3 / 99.6 % |
| Chinese (simplified) | 25 | 46.1 / 77.9 % | 13.9 / 14.6 % | 95.0 / 89.6 % (signs) |
| Hindi | 10 | 7.4 / 7.5 % | 6.5 / 6.0 % | 93.8 / 94.4 % |
| Vietnamese | 10 | 19.0 / 20.9 % | 14.6 / 14.0 % | 77.1 / 78.0 % |
| Russian | 10 | 20.4 / 24.7 % | 13.8 / 20.7 % | 64.2 / 62.7 % |
| Greek | 10 | 17.3 / 17.3 % | 14.8 / 15.4 % | 62.9 / 61.8 % |
| Arabic | 9 | 24.6 / 38.9 % | 21.9 / 30.4 % | 55.7 / 44.2 % |
| Hebrew | 7 | 39.4 / 35.5 % | 39.7 / 39.5 % | 58.1 / 56.2 % |
| Korean | 3 | 4.1 / 38.9 % | 5.1 / 48.5 % | 92.7 / 55.8 % |
| Japanese | 8 | 89.0 / 86.8 % | 91.7 / 97.0 % | 26.1 / 32.2 % (signs) |

- The English and Spanish pages are from the collection of ISRI (University of Nevada, 1990s: 300
  dots to an inch, black and white, many of them copies of copies). They were chosen after the program was
  written: every eighth page, and nobody had looked at them before. The Chinese pages are from OmniDocBench: exams, books,
  slides, and three whole newspaper pages that hold three quarters of the letters. The others are scans of old
  books and official papers at Wikisource, whose text was typed by people. When the program
  took some of these for another language, it was repaired, so for them the figures are a bit too good.
- **Few pages, and old ones.** Eleven more (seven Korean, two Hebrew, one Arabic, one Japanese) were left out,
  because neither program found one word in ten on them: they are written by hand or in letters that are no
  longer used. Many of the Russian, Greek, Arabic and Hebrew ones were printed around 1900, with letters, accents and vowel
  signs that the networks do not know, or that were left out by whoever typed the text; both programs lose
  words there. On a page of a Russian law of today less than one letter in 100 is wrong. Nobody has collected
  scans of today's letters in twenty languages. With pages that are made here (clean print,
  blurred a little and with noise) 0 to 5 of 100 letters are wrong, but such pages are easy.
- Where Tesseract is better at newspapers and magazines, it is because of the order in which columns and boxes are read;
  the words are nearly all there.
- Japanese on real paper is mostly written from top to bottom, which neither program can read.

## Limits

- **No handwriting**, and no letters that are drawn, such as those of old German print.
- **No Japanese or Chinese from top to bottom.** From left to right they are read.
- Formulas, music and what is written in circles become nonsense. Text over a photo is often lost.
- Tables are read row by row with a tabulator between the columns; which cells belong together
  nobody knows afterwards.
- A page in a window (the document viewer, the scanner) is given up after five minutes. A picture can be made of
  patterns that look like thousands of short lines. The command has no limit: Ctrl+C ends it, and all files are as before.
- One language to a page. English words in the others are read, German ones in a Russian text
  mostly not.
- Greek with the accents of before 1982 is read with the new ones.
- TIFF pictures are not read, neither are pictures of more than 40 million dots, except JPEG.
- A word that cannot be read is guessed letter by letter and can become another one. Nobody should
  sign what a program has read aloud without having it checked by somebody who sees the paper.

## Files besides these

| | |
| --- | --- |
| [`ocr.omg`](ocr.omg) | the command |
| [`pages.omg`](pages.omg) | pages of PDF documents: whether they have words, and how to get their picture |
| [`make_models.omg`](make_models.omg), [`models/`](models/README.md) | the networks, their licence and what was left out of them |
| [`../pdf/unseen.omg`](../pdf/unseen.omg) | words behind a picture in a PDF |

[Decision 66](../../docs/adr/0066-reading-scans.md) says why it is like this.
Suite: `tests/run.sh ocr`.
