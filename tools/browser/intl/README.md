# `Intl` for scripts

With `Intl` scripts write numbers, durations and lists the way a language does, sort names, and
cut texts into words. nodejs.org, archive.org and many other sites stop without it.

The standard is [ECMA-402](https://tc39.es/ecma402/). Where it leaves something open, the browser
does what ICU does, the library in Chromium.

## The files

What scripts see is in `../js/`: the constructors, their options in the order of the standard, and
the errors.

| File in `../js/` | What is in it |
| ---- | ------------- |
| `lib_intl.omg` | What all have in common; `NumberFormat`, `PluralRules`, `ListFormat`, `RelativeTimeFormat`, `DisplayNames`, `getCanonicalLocales` |
| `lib_locale.omg` | `Locale`, `supportedValuesOf` |
| `lib_collate.omg` | `Collator`, and `localeCompare()` of texts |
| `lib_segment.omg` | `Segmenter` |
| `lib_duration.omg` | `DurationFormat` |
| `lib_local.omg` | `toLocaleString()` of numbers, lists, typed arrays and all other objects |

What languages do is here:

| File | What is in it |
| ---- | ------------- |
| `tags.omg` | Names of languages ("zh-Hant-TW-u-nu-hanidec"): reading, writing, finding the nearest that is known |
| `figures.omg` | Numbers, currencies, units, percent, compact and scientific notation, ranges |
| `quick.omg` | A short way for plain numbers and prices that are written with the same settings again and again |
| `plurals.omg` | Which form of a word goes with a number |
| `sayings.omg` | Lists, "in 3 days", names of languages, countries, scripts and currencies |
| `order.omg` | Which of two texts comes first |
| `segments.omg` | Where characters, words and sentences end |
| `word_lists.omg` | The words of Thai, Lao, Khmer, Burmese, Chinese and Japanese, which are written without blanks |
| `know.omg` | Asks the data |

The data are generated. Do not edit them; the head of each program says which files it wants and
where they are.

| File | Size | Written by, in `tests/browser/` |
| ---- | ---- | ---------- |
| `data.omg` | 1.5 MB | `mkintl.js`, from version 48.2.0 of Unicode's CLDR as npm has it |
| `plural_data.omg` | 10 KB | `mkplurals.js`, from the same |
| `order_data.omg` | 306 KB | `mkcollate.js`, from CLDR 48.2 as unicode.org has it |
| `segment_data.omg` | 7 KB | `mksegments.js`, from Unicode 17 and the rules of the ICU in Chromium |
| `../../draw/fonts/words-web.data` | 1.0 MB | the same, from the word lists of the ICU in Chromium |

The licence of the data is `../LICENSE-unicode.txt`, that of the words
[`words-web-LICENSE.txt`](../../draw/fonts/words-web-LICENSE.txt). A page's process may not open
files, so the words come to it with the fonts, when a script first asks for a word in one of these
languages.

A language is unpacked when it is asked for. The first question of a kind takes 1 to 7 thousandths of a
second. Showing a small
page takes 0.1 to 0.4 thousandths of a second more of the processor, of 10, than before `Locale`, `Collator`, `Segmenter`
and `DurationFormat` came.

## Compared with Chromium

Each has a page in `tests/browser/pages/js/` (`intl-numbers`, `intl-locale`, `intl-collate`, `intl-segment`,
`intl-duration`) whose 5,000 answers are Chromium's, and more was tried when it was
written:

| What | Asked | Another answer |
| ---- | ----- | -------------- |
| `Locale`: names of languages with their options, and all that can be asked | 3,316 | 11 |
| `Collator`: each of 48,966 characters in 88 orders | 4.3 million | 0 |
| `Collator`: pairs of texts made up at random | 652,800 | 48 |
| `Segmenter`: each kind of character in up to 30 surroundings | 159,246 | 0 |
| `Segmenter`: texts made up at random | 16,000 | 0 |
| `Segmenter`: lines in the seven languages with word lists | 52,000 | 1 |
| `DurationFormat`, made up at random | 6,000 | 9 |
| `NumberFormat` and `toLocaleString()`, numbers made up at random | 30,000 | 49 |
| `PluralRules`: all 219 languages, 51 numbers each way | 438 | 0 |
| `RelativeTimeFormat` and `ListFormat` in the 441 languages and countries that Chromium can write numbers for | 7,056 | 217 |

What is different, and why:

- **Languages that Chromium leaves out.** It has no units, lists or "in 3 days" in Azerbaijani, Bosnian,
  Kazakh, Konkani, Punjabi, Sindhi and Uzbek, or only some of them, and writes English there. We have what
  CLDR says. That is all of the 217 but 20.
- **Numbers with 16 digits and more.** ICU rounds them with the sums of floating-point numbers and is
  sometimes off by one in the last place (5530507326126.101 becomes "5 530 507 326 126,1"). We
  round the digits as they are written. That is all of the 49.
- **French in Switzerland** has `'` between groups of digits in our CLDR (48.2), and a blank in that of Chromium (48.0).
- `DisplayNames` knows "us", "latn" and "GREGORY" as "US", "Latn" and "gregory", as the standard says. Chromium
  does not, nor "001" (the world).
- Chromium knows Occitan in Spain (`oc-ES`), Yoruba in Benin (`yo-BJ`) and Quechua in Bolivia (`qu-BO`). For us these are unknown,
  and scripts get English.
- The 11 of `Locale` are odd corners: an error inside of ICU, the time zones of the whole world, the words of an
  error, and the digits and hours of a few names such as `sd` and `und-ZZ`.

Two things are different everywhere in this browser: a string counts characters and not UTF-16 units, and so do the
places that `Segmenter` gives; and there is no `BigInt`, so an `n` behind a number changes nothing.

## What is missing

- **`DateTimeFormat`**, and `toLocaleString`, `toLocaleDateString` and `toLocaleTimeString` of dates.
  The data has months, days, time zones and rules for weeks already.
- **`BigInt`**, which the engine does not have at all.
- Orders for sorting that Chromium does not have either: those of the old Chinese character sets
  (`big5han`, `gb2312`) and of languages that it does not know.
