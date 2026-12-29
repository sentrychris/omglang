# OMG Documents

Shows PDF files, page by page.

```sh
bin/omg --build tools/apps/documents/documents.omg omg-documents
./omg-documents paper.pdf
./omg-documents one.pdf two.pdf       # a window for each
./omg-documents --page 12 paper.pdf   # begin there
./omg-documents --present slides.pdf  # begin with a presentation
```

- **Size**: as wide as the window (Ctrl+2), the whole page (Ctrl+1), as on
  paper (Ctrl+0), or anything from 10 % to 800 % with Ctrl and the wheel,
  which keeps what is under the pointer where it is. Pages can be turned
  (Ctrl+R) and lie two and two beside one another.
- **Where to**: chapters and small pages at the side (F9), a number or the
  name that is printed on the page (Ctrl+G), links. Alt+Left goes back to
  where one was before.
- **Find** (Ctrl+F) in all pages, with a line that says how many there
  are. Capitals count only when that is asked for.
- **Select and copy** text with the mouse, by letters, words (twice) or
  lines (three times), over several pages, and all of it with Ctrl+A.
- **Scans**: a page that is only a picture is read a moment after somebody has come to it, and
  a search reads all of them. Then its words can be found, selected, copied and read aloud like others
  ([`tools/ocr`](../../ocr/README.md)). That changes nothing in the document; "Make scanned pages
  searchable" (Pages) writes them into it, behind the picture.
- **Fill in forms**: text, boxes to tick, lists. Tab goes from field to field,
  Ctrl+Z takes back, the button of a form that clears it does so. Ctrl+S saves
  that in the file, and the window asks before anything is lost. Every other
  program shows what was filled in, in any script. Numbers and days are shown as the
  author wants them, can be typed as people write them, and are added up.
- **Pages** can be turned, moved, removed, added from other documents, and saved as a document
  of their own: in the list at the side with the mouse, the keyboard or the menu Pages. What was
  on a page that is removed is not in the saved file any more. The pages of a signed document stay
  as they are ([decision 60](../../../docs/adr/0060-pages-of-documents.md)).
- **Notes**: mark text (Ctrl+H, underline Ctrl+U, strike out Ctrl+K), put a sheet
  on a page, write on it, draw. A list of all notes is at the side. They are written
  into the file as every other program knows them.
- **Sign** (File), and see who has signed: over the page stands whose signatures
  there are and whether they are right, behind "Signatures..." when, why, what was
  changed after them, and the document as it was signed. What the author wants to have
  locked after a signature is said before one signs, and stays locked. A service can confirm the time.
- **Print** (Ctrl+P) with the window of [`tools/print`](../../print/README.md),
  which shows the pages as they will be on paper, with what was filled in.
- **Presentation** (F5): one page after the other on all of the screen.
- **Locked documents** ask for their password, which is not kept.
- **A document that is written again**, for example by a program that
  makes it, is shown anew at the same place. While only half of it is
  there the old one stays.
- **Properties** (Alt+Enter), and **save a copy** (Ctrl+Shift+S).

Each document opens where it was left: the program remembers the place,
the size and how it was turned for the last 200 of them, in
`~/.local/state/omg/documents.json` (`OMG_DOCUMENTS_STATE` names another
file). It remembers neither passwords nor anything that is written in a
document.

A link to the web is opened only after a question that shows its address,
and only `http`, `https` and `mailto` are. A link to another document asks
too. One that starts a program or runs a script does nothing.

## How it works

| | |
| --- | --- |
| `documents.omg` | the program: options, the window |
| `pages.omg` | menus, buttons, dialogs, finding, links, files that change |
| `view.omg` | the pages themselves, the small ones and the chapters |
| `fields.omg` | what lies over a field of a form while somebody fills it in |
| `read.omg` | the process that reads and draws, and how the window talks to it |
| [`../../ocr/apart.omg`](../../ocr/apart.omg) | one more process, which `read.omg` starts for pages that are pictures |
| `notes.omg` | notes: their names and colours, the list at the side, lines while they are drawn |
| `stamp.omg` | asking a service for the time of a signature, in a process of its own |
| `sign.omg`, `signatures.omg` | the dialogs for signing; the user's own signatures and those they know, and what is said about one |
| `keep.omg` | what is remembered |

The library that understands the documents is
[`tools/pdf`](../../pdf/README.md).

The program starts itself again to read a document, and talks to that
process through a pipe: a line of JSON for each thing, and pictures as
their bytes. So the window goes on working while a page is drawn, a page
that has gone by is given up at once, and a document that takes too much
memory ends only that process.

A page of up to three million pixels is one picture, a larger one is made of
pieces, of which only those that are seen are drawn. Until a new size is
ready the old picture is shown, stretched. Pages before and after the one
that is seen are drawn ahead.

In a window from right to left all else changes sides, but a page is never in the
mirror: places in `view.omg` are counted from the left, by `sight()` and
`real_x()`.

What is filled in goes to the other process, which changes the document in its
memory and draws only that part of the page again; until the new part is there
the widget stays over it. To save, all of the document comes back through the
pipe. It is written beside the file first and then takes its place, so a full
disk costs nothing.

### Signatures

One's own are `.p12` files in `~/.local/share/omg/signatures` (`OMG_SIGNATURES` names
another folder), which only the user can read, each with its certificate beside it. An
authority can have given one, or it is made here. `known/` in the same folder has the
certificates of others, one for each that the user has said they know. An administrator or
the user can put the certificate of an authority there (`.crt`, `.cer`, `.der`, `.pem`): then
whoever has theirs from it is known, too.

The key stays in the process of the window, which signs what the other one has made ready
([decision 51](../../../docs/adr/0051-signatures-in-documents.md)). The document is
written with it at once, together with all that was changed, and read again.

A name in a signature proves nothing, as anybody can write one. The window therefore says
two things apart: whether the signature is right, and whether the user knows it. It does
not ask over the network whether a certificate was taken back, and says so.

When a service is to confirm the time, the program starts itself once more (`--clock
ADDRESS`), with the signature on its standard input and the answer in one line. The service gets
a checksum of the signature. The window checks the answer, puts it into the signature, and
checks the document again as it is saved. There is no address until the user writes one, which is
kept in `documents.json`. A proxy is taken from `https_proxy` and `http_proxy`.

Without a second process (where the system cannot start one) everything
works in the same way, a piece at a time.

## Limits

- Scripts of forms are not run. The usual sums and formats are worked out without
  them; when a document has others the window says so, and those fields are filled in by hand.
  A button that sends a form does nothing. Not filled in are passwords, names of files,
  and forms that exist only as XFA.
- Keys on cards and sticks cannot be used for signing.
- What is on a page cannot be changed, only written over with notes.
- Text cannot be selected in a column alone when the document does not
  say what its columns are and the library does not see them.
- What the library cannot read is in [its README](../../pdf/README.md#limits).

Tests: `tests/run.sh documents` ([`tests/documents/`](../../../tests/documents/README.md)).
