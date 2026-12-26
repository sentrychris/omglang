# Braille

Texts as raised dots, for people who read with their fingers, and the
displays that raise them. The [screen reader](../desktop/reader/README.md)
uses it. Why it is made like this: [decision 35](../../docs/adr/0035-braille-displays.md).

| File | |
| ---- | - |
| [`braille.omg`](braille.omg) | from a text to cells, and which cell belongs to which character |
| [`typing.omg`](typing.omg) | from cells back to letters, while somebody writes them |
| [`codes.omg`](codes.omg), [`codes/`](codes) | the rules: a file for each language |
| [`line.omg`](line.omg) | a row of several texts, and the piece of it that a display has room for |
| [`displays/`](displays) | finds a display on USB and speaks to it |

```omg
;;;omg
import "tools/braille/braille.omg" as braille

alloc r := braille.write("People like it.", {language: "en", contracted: true})
emit braille.shown(r.cells)            # ⠠⠏⠀⠇⠀⠭⠲
```

A cell is a number, dot 1 being 1, dot 2 being 2, dot 3 being 4 and so on
to dot 8, 128: as in Unicode behind U+2800.

## The languages

| | Rules |
| - | - |
| English | Unified English Braille, with short forms (Grade 2) or without |
| German | the system of 2021: Vollschrift, or Basisschrift without its groups of letters. No Kurzschrift |
| French, Spanish, Italian, Portuguese, Dutch, Polish, Turkish, Russian, Ukrainian, Vietnamese | as they are printed today, without short forms |
| Arabic, Hebrew, Hindi | without short forms. Vowel signs are written where the text has them |
| Korean | the regulation of 2024, with the short forms that all Korean Braille has |
| Japanese | kana Braille: the readings are those of the [input method](../typing/README.md) and the [voice](../speech/README.md), and so are the blanks between words |
| Chinese | current Braille with all tones; the readings are those of the voice |
| Traditional Chinese | zhuyin Braille, as in Taiwan |

Each file in `codes/` says at its top which rules it follows and where it
does not. Some things are written differently from place to place or are
said nowhere, and had to be chosen:

- Latin words between Hebrew, Arabic, Hindi and Chinese ones begin with
  dots 5 6. The rules of these languages leave open how a reader is to
  know them.
- Texts in several languages are written in the code of the language of
  the window, with its own way to announce another alphabet.
- In French ö is written like œ, as the rules say, and in all languages
  letters with marks that theirs does not have look like others.

Known mistakes: some English words where short forms would hide a prefix
or a name (*where'er*, foreign words); Japanese texts that are written in
hiragana alone are not always divided where a person would; Chinese signs
with several readings are read wrongly now and then
([how often](../speech/README.md)).

How this was compared with the rules and with liblouis is in
[`tests/braille/README.md`](../../tests/braille/README.md). **Nobody who
reads Braille has checked any of it.**

## Writing

```omg
import "tools/braille/typing.omg" as typing

alloc w := typing.Typing()
alloc how := {language: "en", contracted: false, before: "", opened: "", by: ""}
w.take(32, how)                        # {back: 0, text: ""}: a capital sign
w.take(1, how)                         # {back: 0, text: "A"}
w.end(how)                             # a blank comes
```

`back` is how many of the letters that were there have to go before `text`
comes. With short forms nothing comes before the word ends, as each cell
may change those before it; `w.open` has the cells that wait.

There is no second set of tables for this. The cells are looked up in the
tables that `braille.omg` writes with, and of the readings that come of
that the first one counts that is written with the same cells again.
What cannot be told apart comes as the sign that a keyboard has: a
hyphen for a dash, `"` for “.

Japanese comes as hiragana, and Chinese as pinyin or zhuyin, for the
input method to make signs of.

## The displays

`displays/display.omg` looks at every device on USB and takes the first
that is a display:

| | |
| - | - |
| [`hid.omg`](displays/hid.omg) | those that describe themselves with the page for Braille of the [USB standard](https://usb.org/document-library/hid-usage-tables-15) (since 2018) |
| [`baum.omg`](displays/baum.omg) | those that speak as Baum's Vario does, through an FTDI chip |

One with several rows works, and so do displays that come and go. Not
known are displays with a protocol of their own, and Bluetooth. **No real
display was ever connected**: what is tested are imitations, which were
written from the standard and from what QEMU's `usb-braille` does.
