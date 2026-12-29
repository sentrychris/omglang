# The tests of the screen reader

`tests/reader.sh` starts the real window server, the real
[reader](../../tools/desktop/reader/README.md) and real programs, with a
user made of text ([`script.omg`](../../tools/desktop/server/script.omg)).
The reader runs with `--log`: it writes down what it would say, a line
with a number for each text, and makes no sound.

- `NAME.script` is what the user does. After every key it waits for the
  line that this key must bring (`until file DIR/heard 5 Cancel, button`),
  so a line too many or too few is noticed where it happens.
- `NAME.expected` is all that was heard, and after it what the programs
  printed, which should be nothing.
- `DIR`, `BIN`, `TODAY` and `DAYBEFORE` are filled in by `reader.sh`, and
  the time, the date and the directory are replaced in what comes out.

| Name | |
| ---- | - |
| `toolkit` | every control of [`tools/ui`](../../tools/ui/README.md): its gallery |
| `shell` | the launcher, the bar and its calendar, a message; the keys of the reader |
| `terminal` | what is typed, what programs write, and selecting with the keys |
| `web` | `page.html` in the browser: links, fields, a message, finding text |
| `asked` | what the browser itself asks: files for a page, a name and a password for a server (`asked.html`; the server is `tests/browser/server.omg`) |
| `settings` | the page for all of this in the settings |
| `signs` | looking for an emoji by its name, and going over it in a text |
| `edit` | a text in the [editor](../../tools/apps/edit/README.md) |
| `print` | the same text on paper, with a printer that is [made up](../print/printer.omg) |
| `network` | [folders of other computers](../../tools/folders/README.md): a password, a new key; behind it is a program that [only pretends](../folders/window_test.omg) |
| `files` | the [file manager](../../tools/apps/files/README.md): several rows, a new folder, a search |
| `music` | the [music player](../../tools/apps/music/README.md) with three songs of two albums (`songs.omg`): the pictures of the albums, and opening one |
| `long` | reading on in a page of 14,000 lines |
| `trouble` | a program that does not answer, a full disk and [what is on it](../../tools/apps/space/README.md), a battery |
| `kept` | what the keys change where the settings cannot be written, as at the login screen |
| `spy` | `spy.omg`, a program that tries to find out what other programs tell the reader (`spied.expected`: nothing), and then says nonsense about itself |
| `speaking` | `speaking.omg`, no script: the voice itself, while the sound server ends and another one starts |
| `braille`, `braille-web`, `braille-term` | a text, a page and a terminal with nothing but the keys of a [Braille display](../braille/README.md); what must be on it is written as text (`shown Name \| Ada[ ]`), and `tests/braille/user.omg` makes the cells of that |

When a change is meant to change what is said, run it with
`READER_KEEP=1`, which writes the expected files anew, and read the
difference.

The login screen and the locked one are read aloud in the suite `login`.
The voice has a suite of its own, [`speech`](../speech/README.md).
