# Help

The pages that explain OMG OS on the machine itself: guides, one page for
each program with a window, and one for each command.

| | |
| --- | --- |
| `pages/en/guides/` | how something is done; `start.md` is the first page, and the others are listed in the order in which it links to them |
| `pages/en/programs/` | a program with a window, by the name of its file in `/usr/share/applications` |
| `pages/en/commands/` | a command, or several that belong together: `gzip.md` has the title `gzip, gunzip, zcat` |
| `pages/de/`, `pages/ja/`, ... | the same in another language, as far as somebody has translated it |
| [`markdown.omg`](markdown.omg) | reads a page |
| [`shelf.omg`](shelf.omg) | lists, finds and searches pages |
| [`terminal.omg`](terminal.omg) | a page as lines for a terminal |
| [`readable.omg`](readable.omg) | what the window and `man` do to a page before it is shown: names of keys, the note of an old translation |
| [`reader.omg`](reader.omg) | a page as a widget of [the toolkit](../ui/README.md) |
| [`translated.omg`](translated.omg) | is a translation as new as the English page? |
| [`translate.omg`](translate.omg) | for translators: what is missing, and what is old |

They are shown by [the program Help](../apps/help/README.md), which `F1`
opens, and by `man` in a terminal ([`tools/unix/`](../unix/README.md)).

## Writing a page

Markdown, as far as `markdown.omg` knows it: headings, paragraphs, lists,
tables, examples (four blanks in front, or a fence), `` `code` ``,
`**strong**`, `*soft*` and links. There are no pictures and no HTML.

- The heading is the name, and the first sentence says what it is for.
  Lists of pages show both.
- A page is short, and for somebody who wants to do something. How a
  program works inside belongs in its README.
- `` - `-a`, `--all`: also hidden files `` is an option, and stands in two
  columns. `tests/run.sh help` compares these with the source.
- A link names the file, as everywhere in Markdown: `[ls](ls.md)`,
  `[Keys](../guides/keys.md)`. So the pages can be read on GitHub, too.
- Keys are written as they are on an English keyboard: `Ctrl+C`, `Page Up`. The
  window shows them as they are called in its language: `Strg+C`.

## Translating a page

A translation has the same path below the folder of its language:
`pages/de/guides/keys.md`. A page that is missing there is shown in English.

- Headings, paragraphs, lists, examples and links are the same as in the English
  page and in the same order. `code` stays as it is, also the names of keys.
- A list of keys is shown in two columns when each line is `` - `Key`: `` with the
  colon of ASCII, also in Japanese. Several keys have a comma of the language or a
  short word between them (`` - `Up`、`Down`: ``, `` - `1` bis `6`: ``).
- What stands on the screen is called as it is called there: look it up in
  [`tools/lang/data/`](../lang/README.md).
- Then `omg tools/help/translate.omg --mark pages/de/guides/keys.md` writes at the top
  which English text it was made from. `tests/run.sh help` compares the two.

Whoever changes an English page need not wait for translators. Its translations
are older then: the window says so below the title, with a link to the English
page, `man` names the command that shows it, and `omg tools/help/translate.omg`
lists them.

The pages about commands stay in English. The translations were made by Claude; nobody who
speaks one of the languages every day has read them yet.

## Where pages are looked for

In `omg/help/LANGUAGE/` below `~/.local/share` and each folder of
`XDG_DATA_DIRS` (`/usr/local/share` and `/usr/share`), so a program that
somebody installs can bring its own. `OMG_LANGUAGE`, which the desktop gives to
its programs, or `LANG` says the language: with `de_AT.UTF-8` that is `de_AT`,
then `de`, then `en`, page by page.

`OMG_HELP=tools/help/pages` names another folder, for trying out.

## Limits

- Pages in the format of roff (`man` on Linux) are not read.
- Searching reads all pages that do not have the word in their title or
  first sentence. With 166 pages nobody notices.
