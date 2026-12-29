# The desktop in other languages

Every program with a window speaks 19 languages: English, Arabic, Chinese
(simplified, and traditional as in Taiwan), Dutch, French, German, Hebrew, Hindi, Italian, Japanese,
Korean, Polish, Portuguese (Brazil), Russian, Spanish, Turkish, Ukrainian and
Vietnamese. In Arabic and Hebrew the windows run from right to left.

**No native speaker has read the translations.** They were written with
the English text and the place of each one at hand, and every program was
looked at in every language, but by nobody who uses a computer in
that language each day. Expect words that are unusual; a line in a `.po`
file is quickly made better.

The user chooses the language in the settings, on the login screen or for
one program with `OMG_LANGUAGE=de`. Without a choice `LC_ALL`, `LC_MESSAGES`
and `LANG` decide, as on other systems. The desktop and the settings change at
once, other programs when they are started the next time.

| File | What it is |
| ---- | ---------- |
| `say.omg` | looks up texts, and writes numbers, dates and times |
| `order.omg` | sorts texts as a dictionary does, and finds them without accents |
| `keys.omg` | what keys are called: Ctrl+Shift+Left is Strg+Umschalt+Links |
| `places.omg` | what the places of time zones are called: Europe/Vienna is Wien, Österreich |
| `errors.omg` | what an error of the system means: "No space left on device" is "the disk is full" |
| `heard.omg` | finds what a command or a service said in English in a table, and shows it in the language of the user |
| `keyboards.omg` | what keyboards are called: German (Switzerland) is Deutsch (Schweiz) |
| `collect.omg` | finds the texts in the programs, for those who translate |
| `make_formats.omg` | makes `data/CODE.txt` and `data/places` from Unicode's CLDR |
| `make_sounds.omg`, `make_strokes.js` | make the lists by which Chinese names are sorted: `data/zh.sounds`, `data/zh-Hant.strokes` |
| `data/CODE.po` | the translations, in the format of GNU gettext |
| `data/CODE.txt` | months, days, patterns for dates and numbers, names of languages and countries |
| `data/places/CODE.txt` | the places that time zones are named after, and their countries |
| `data/texts.pot` | all texts without a translation, the start of a new language |

## In a program

The toolkit looks up what it is given: the text of a `ui.Label`, a
`ui.Button`, an item of a menu, the title of a window. For those there is
nothing to do. Everything that is put together goes through `say`:

```omg
import "../../lang/say.omg" as say

say.of("No disk was found")
say.fill("Delete {1} for good?", [name])
say.many(n, "{n} file", "{n} files", [])          # {n} is the number
say.many(n, "{n} file in {1}", "{n} files in {1}", [folder])
say.meant("a verb", "Open")                       # one word in English, two in others
say.number("0.50")                                # 0,50 in German
say.percent(45)
say.date(clock.local(time_ms()), "full")          # "long", "day", "month", "short"
say.about(file, why)                              # "notes.txt: it is not there"
say.sentence(why)                                 # capital in front, full stop behind
```

- Whole sentences after one another go through `say.together([a, b])`: Chinese and
  Japanese have no space between them.
- **Never put sentences together from pieces**, or a name into an f-string
  with words around it. The order of words is another one elsewhere, so
  a whole sentence is one text with gaps.
- Texts are looked up when they are shown, not when the program begins: a
  table at the top of a file holds the English ones.
- An error is shown with `errors.told(e)` or, as a sentence, `errors.sentence(e)`,
  never with `f"{e}"`: people read what it means, not what the call was named.
- A window that shows what a command or a service of ours said has a table of its
  sentences with their gaps, and shows them with `heard.shown(text, WHY)`: see
  `tools/print/lib/choose.omg`, `tools/scan/lib/dialog.omg` and
  `tools/folders/window/texts.omg`. A new sentence there gets a line in the table; the
  suite `lang` finds lines whose sentence is not said any more.
- What programs write into files, what they read, and what goes to a
  terminal stays in English. A program that does something as root for a window
  (`omg-sticks`, `omg-backup`, `omg-update`, `omg-disk`, with `--talk`) answers in the
  language of that window: [`rights.omg`](../login/rights.omg) says it to the login service,
  which starts the program with `OMG_LANGUAGE`. It calls `lang.use("")` only
  with `--talk`: on a terminal it speaks English.
- Do not count on the length of a text. German and Russian need up to half
  as much room again. The columns of a table are at least as wide as their
  titles; `table.fit(k)` makes one as wide as what is in it.
- In a text from right to left everything that is put in keeps its own
  direction, with signs that nobody sees around it. `say.bare(text)` takes
  them away, for the name of a file.
- Say left and right only for places on the screen. In the code of a
  widget x grows in the direction of reading ([the toolkit](../ui/README.md#from-right-to-left)).

Names are found and sorted with `order.omg`, never with `str.to_lower` and
`<`, which know A to Z only. The lists, tables and menus of the toolkit do so
by themselves.

```omg
import "../../lang/order.omg" as order

order.plain("Éditeur")                            # "editeur": what to look in, and for
order.starts(name, typed)
order.fits(name, order.plain(typed))              # 3: so it begins, 2: a word in it does, 1: somewhere in it, 0: no
order.sorted_by(files, proc(f) { return f.name }) # "Page 9" before "Page 10"
order.key(a) < order.key(b)
```

The order is that of Unicode's collation: signs, numbers, then letters. In
simplified Chinese it is that of the sounds, from `data/zh.sounds`, which
`make_sounds.omg` makes from Unihan, and in traditional Chinese that of the
strokes, from `data/zh-Hant.strokes`: 丁 before 三 before 中. `starts` and `fits`
find Chinese names by their pinyin or its first letters, when the program
speaks Chinese, and Korean ones by the letters on the keys (`ㅍㅇ` for 파일).

`collect.omg` finds a text where it stands as it is, as the argument of one
of those procs or of the toolkit. For a text that is looked up later, a
comment says so:

```omg
# say these
alloc SHOWS := ["All lines", "Warnings", "Errors"]
# say in these: 2
alloc PAGES := [["look", "Look"], ["keys", "Keyboard"]]      # the second of each
# say: "Pages"
```

A module whose own procs take texts for people names them in `THERE`, for its folder only: in `tools/sheet/`
the first argument of `cannot("...")` is one.

After a change, from the root of the repository:

```sh
omg tools/lang/collect.omg            # writes new texts into all .po files
omg tools/lang/collect.omg --check    # what is missing or wrong; the suite `lang` does the same
omg tools/lang/collect.omg --loose    # texts that people see and nobody can translate; the suite `lang` fails if there is one
omg tools/lang/collect.omg --rest     # others that look like texts for people
```

`--loose` finds f-strings that are given to the toolkit, texts that are given to a proc
such as `say`, `tell` or `ask` in a program with a window and that nobody looks up, and
windows without `say.omg` anywhere beside them. It does not find a text that goes another
way, such as through a variable: for those there is `--rest`, which also lists thousands that
are not for people.

The suite fails until a new text is there in every language. A
translation that was not checked by somebody who speaks the language is
better than none, but say in the change that it is one.

## For translators

Any program for `.po` files works, or an editor. For each text there is a
place:

```po
#: tools/apps/files/manager.omg
msgid "{n} file in {1}"
msgid_plural "{n} files in {1}"
msgstr[0] "{n} Datei in {1}"
msgstr[1] "{n} Dateien in {1}"
```

- `{1}`, `{2}` and `{n}` are filled in. They may stand in another order,
  but all have to be there. (`{n}` may be left out of the form for one.)
- `msgctxt` says what is meant where English has one word for two things.
- A language has as many forms as Unicode gives it for whole numbers: one
  in Japanese, three in Polish, six in Arabic. The rules are in `say.omg`,
  `form_of`.
- What the text is for is easier to see in the program:
  `OMG_LANGUAGE=de omg tools/apps/files/files.omg`.
- Say `…` where a dialog follows, and no full stop after a name or a button.

### Two kinds of Chinese

`zh` is Chinese with simplified signs, `zh-Hant` with traditional ones and in
the words of Taiwan: 檔案 and not 文件, 滑鼠 and not 鼠標. Hong Kong and Macao get
it too. `say.known("zh_TW.UTF-8")` says which one a name means, and
`say.in_chinese()` whether it is either. Such a text cannot be made from the
other by exchanging signs. The first version was made so, with the lists of
[OpenCC](https://github.com/BYVoid/OpenCC) and one of our own of words that are
other ones in Taiwan. Then each text was read, and many were mended.

## Another language

1. Its code and its name in `LANGUAGES` of `say.omg`, in `FROM_RIGHT` if it
   is one, and in `FORMS` and `form_of` if it does not have two forms, one
   of them for 1. `raised` has to know its small letters. Letters that have
   a place of their own in its alphabet go into `OWN` of `order.omg`, and the
   language into `FIRST` if it is not written with A to Z.
2. `make_formats.omg` for dates and numbers; the top of the file says how.
3. `collect.omg` writes the `.po` file with nothing in it. Translate.
4. Its code in `tests/lang/expected.js`, and make `expected.txt` with it. This
   compares plurals, dates and the order of words with those of node.
5. Look at the programs. Is a [font](../draw/README.md#every-language) there
   for the letters?

## What is not there

- Nobody who speaks one of the languages every day has read the texts.
- The terminal, the commands and the installer without a window speak
  English.
- Errors inside of TLS and about settings files written by hand are in English.
- The status line, the panel for finding and the scrollbar of the browser do
  not run from right to left, but the rest of its window does.
- Digits are 0 to 9 everywhere, also in Arabic and Hindi, and the calendar
  is the Gregorian one.
- In Japanese, characters are sorted by their numbers in Unicode and not by how
  they are spoken. So are signs, and the letters of alphabets that are not the
  one of the language.
- Texts for Hong Kong are those of Taiwan, though some words are other ones
  there.
- Finding in the text editor, the logs and the list of programs that run
  leaves out capitals but not accents.
