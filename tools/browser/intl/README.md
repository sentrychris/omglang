# `Intl` for scripts: half done

This branch has one thing that main does not: a beginning of `Intl`, with which
scripts write numbers, dates and lists the way a language does. It is not on
main because it has no tests there and because half an `Intl` can be worse than
none: a page that finds `Intl` may go on to use a part that is missing.
nodejs.org and archive.org stop without it.

The standard is [ECMA-402](https://tc39.es/ecma402/). Where it leaves something
open, the browser does what ICU does, the library in Chromium.

## The files

| File | What is in it |
| ---- | ------------- |
| `../js/lib_intl.omg` | What scripts see: the constructors, their options in the order of the standard, the errors |
| `tags.omg` | Names of languages ("zh-Hant-TW-u-nu-hanidec"): reading, writing, finding the nearest that is known |
| `figures.omg` | Numbers, currencies, units, percent, compact and scientific notation, ranges |
| `plurals.omg` | Which form of a word goes with a number |
| `sayings.omg` | Lists, "in 3 days", names of languages, countries, scripts and currencies |
| `know.omg` | Asks the data |
| `data.omg` | The data, 1.5 MB, written by `tests/browser/mkintl.js`. Do not edit |
| `../../../tests/browser/intl.js` | 732 questions, for comparing with node. Its head says how |

`mkintl.js` reads version 48.2.0 of Unicode's CLDR, as npm has it: for each name in its
head, `npm pack cldr-NAME@48.2.0`, unpacked into a folder NAME. The licence of the data is
`../LICENSE-unicode.txt`. The data has months, days, time zones and rules for
weeks already, which nothing uses yet.

## What is there

`getCanonicalLocales`, `NumberFormat`, `PluralRules`, `RelativeTimeFormat`, `ListFormat`
and `DisplayNames`, with `supportedLocalesOf`, `resolvedOptions`, `formatToParts` and the
ranges of numbers.

Of the 732 questions 680 have the answer of node (ICU 78.3, CLDR 48.0). The other 52:

- 20: `new Intl.PluralRules().resolvedOptions()` has `notation` here and not in node. The
  newer standard has it.
- 19 more about Welsh, which is not in the data: only the languages of Chromium are.
  The answer is English.
- 8 ask for what is missing, see below.
- 4 have the number 1e21 with a word in French or Portuguese: node says "yen" and
  "litre", we say "yens" and "litres". Not looked into.
- 1 is "-1 litre" in Arabic: the sign is there and not in node. Not looked into.

## What is missing

In this order it makes most pages work:

1. **`DateTimeFormat`**, the largest part, with `formatToParts`, `formatRange` and
   `resolvedOptions().timeZone`, which many pages ask for first. The dates of scripts
   are all in UTC until now: the engine (`../js`) has to ask `tools/lib/zones.omg`
   first, also for `new Date().getHours()`.
2. **`toLocaleString`, `toLocaleDateString`, `toLocaleTimeString`** of numbers, dates and
   lists, and **`localeCompare`**, through these. They ignore the language now.
3. **`Collator`**: `../js/collate.omg` has the rules of sorting.
4. **`Locale`** and **`supportedValuesOf`**: `tags.omg` and the data have what they need.
5. **`Segmenter`**: `../breaks.omg` has the rules for lines. Those for letters and words
   are not there.
6. **`DurationFormat`**.
7. `BigInt`, which the engine does not have at all, is a number here.
8. **Tests**: a page `tests/browser/pages/js/intl.html` with its answers in
   `tests/browser/want/js-intl.txt`, made with Chromium and not with node, and a line in
   `tests/browser.sh`. Then [the guide](../../../docs/11-browser.md), which says "no `Intl`" in its
   last section, and [the handoff](../../../docs/handoff/browser.md).

The browser grows by 2.1 MB with it (34.8 instead of 32.7). It does not start
measurably later: a language is unpacked when it is asked for.
