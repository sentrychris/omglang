# `Intl` for scripts

With `Intl` scripts write numbers, dates, durations and lists the way a language does, sort names, and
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
| `lib_dates.omg` | `DateTimeFormat`, and `toLocaleString()`, `toLocaleDateString()` and `toLocaleTimeString()` of a `Date` |
| `lib_date.omg` | `Date` itself: the clock of the user, reading dates, setting hours |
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
| `patterns.omg` | The pattern that a language has for some fields of a date: "d. MMM y" for year, month and day in German |
| `dates.omg` | Writes a moment by a pattern |
| `spans.omg` | Two moments as one text: "Dec 29 – 31, 2026" |
| `calendars.omg` | Which day it is in 18 calendars |
| `zones.omg` | How far the clock of a time zone is from Greenwich at a moment, and the other names of a zone |
| `zone_names.omg` | "Central European Summer Time", "Germany Time", "GMT+2" |
| `know.omg` | Asks the data |

The data are generated. Do not edit them; the head of each program says which files it wants and
where they are.

| File | Size | Written by, in `tests/browser/` |
| ---- | ---- | ---------- |
| `data.omg` | 1.7 MB | `mkintl.js`, from version 48.2.0 of Unicode's CLDR as npm has it |
| `zone_data.omg` | 27 KB | `mkzones.js`, from the time zone database as the ICU in node has it (2026e) |
| `plural_data.omg` | 10 KB | `mkplurals.js`, from the same |
| `order_data.omg` | 306 KB | `mkcollate.js`, from CLDR 48.2 as unicode.org has it |
| `segment_data.omg` | 7 KB | `mksegments.js`, from Unicode 17 and the rules of the ICU in Chromium |
| `../../draw/fonts/words-web.data` | 1.0 MB | the same, from the word lists of the ICU in Chromium |

The licence of the data is `../LICENSE-unicode.txt`, that of the words
[`words-web-LICENSE.txt`](../../draw/fonts/words-web-LICENSE.txt). A page's process may not open
files, so the words come to it with the fonts, when a script first asks for a word in one of these
languages.

A language is unpacked when it is asked for. The first question of a kind takes 1 to 7 thousandths of a
second, the first date 2 to 8. Showing a small
page takes 0.1 to 0.4 thousandths of a second more of the processor, of 10, than before `Locale`, `Collator`, `Segmenter`
and `DurationFormat` came.

## Compared with Chromium

Each has a page in `tests/browser/pages/js/` (`intl-numbers`, `intl-locale`, `intl-collate`, `intl-segment`,
`intl-duration`, `intl-dates`, `dates-text`, `dates-clock`) whose 11,000 answers are Chromium's, and more was tried when it was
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
| `DateTimeFormat`: dates made up at random (1890 to 2100), with random options, in 414 languages and countries | 28,000 | 19 |
| the same in 16 calendars | 26,000 | 59 |
| `formatRange()` and `formatRangeToParts()`, half of them in 16 calendars | 56,000 | 77 |
| `toLocaleString()` of a `Date` and its sisters, in five time zones | 30,000 | 27 |
| names of time zones: 418 zones, all languages, compared with node, for Chromium has less data | 40,000 | 84 |
| `Date`: hours of the clock, reading and setting, in eleven zones | 45,316 | 0 |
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

Of dates:

- **Names of time zones.** Chromium has left out the names of cities and of groups of zones that are no more. It says
  "Sao Paulo Time", where we have CLDR's "São Paulo Time". In Great Britain and Ireland it has lost the name of the
  winter: "GMT+0" there, "GMT" here.
- **Languages.** Akan has fewer names there; French of Morocco and English of Ireland have "a.m." instead of "AM" and "am"; Korean
  has two other words; Serbian of Montenegro in Cyrillic letters has the names of zones in Latin ones. All of these are the data
  of that Chromium: node, with the same ICU, answers as we do in all but the last.
- An hour with a zone and without minutes ("15 h UTC") is written by CLDR 48.2 in another way than by 48.0 in some languages.
- **Other calendars.** In some languages (Spanish of America, Chinese outside of China, Dutch, Kannada, Polish, Czech, English
  of India) ICU takes the pattern for the time, a comma or the name of a month from another place than CLDR says. Chromium cannot write Hebrew letters as numbers, so a Hebrew date in Hebrew is wrong
  there ("02" for `ב׳`).
- `toString()` of a `Date` says "Central European Standard Time" for a day in July 1960, when Germany had no summer time.
  Chromium looks for the name in a newer year that is like it and says "Summer Time" before 1970 and after 2037.
- Of 321,160 offsets of the zones (418 zones, 1890 to 2100) 199 are not as in Chromium, whose time zone database is an
  older one.
- The language of the browser is English of the United States for scripts, whatever the desktop speaks.

One thing is different everywhere in this browser: a string counts characters and not UTF-16 units, and so do the
places that `Segmenter` gives.

## What is missing

- **`Temporal`**, the new way to count dates, which the installed Chromium has. With it `Date` has got
  `toTemporalInstant()`, and `format()` takes its objects.
- The time zone `Factory`, which stands for "nobody has set the clock".
- Orders for sorting that Chromium does not have either: those of the old Chinese character sets
  (`big5han`, `gb2312`) and of languages that it does not know.
