# Help

The pages that explain OMG OS on the machine itself: guides, one page for
each program with a window, and one for each command.

| | |
| --- | --- |
| `pages/en/guides/` | how something is done; `start.md` is the first page, and the others are listed in the order in which it links to them |
| `pages/en/programs/` | a program with a window, by the name of its file in `/usr/share/applications` |
| `pages/en/commands/` | a command, or several that belong together: `gzip.md` has the title `gzip, gunzip, zcat` |
| [`markdown.omg`](markdown.omg) | reads a page |
| [`shelf.omg`](shelf.omg) | lists, finds and searches pages |
| [`terminal.omg`](terminal.omg) | a page as lines for a terminal |
| [`reader.omg`](reader.omg) | a page as a widget of [the toolkit](../ui/README.md) |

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
- Keys are written as they are on the keyboard: `Ctrl+C`, `Page Up`.

## Where pages are looked for

In `omg/help/LANGUAGE/` below `~/.local/share` and each folder of
`XDG_DATA_DIRS` (`/usr/local/share` and `/usr/share`), so a program that
somebody installs can bring its own. `LANG` says the language: with
`de_AT.UTF-8` that is `de_AT`, then `de`, then `en`, page by page. All
pages that come with OMG are in English so far.

`OMG_HELP=tools/help/pages` names another folder, for trying out.

## Limits

- Pages in the format of roff (`man` on Linux) are not read.
- Searching reads all pages that do not have the word in their title or
  first sentence. With 146 pages nobody notices.
