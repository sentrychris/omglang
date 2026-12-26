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
- **Fill in forms**: text, boxes to tick, lists. Tab goes from field to field,
  Ctrl+Z takes back, the button of a form that clears it does so. Ctrl+S saves
  that in the file, and the window asks before anything is lost. Every other
  program shows what was filled in, in any script.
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

Without a second process (where the system cannot start one) everything
works in the same way, a piece at a time.

## Limits

- It writes no notes, and signs nothing.
- Forms do not calculate: a document that works out sums with a script says so,
  and they are filled in by hand. A button that sends a form does nothing. Not
  filled in are passwords, names of files, and forms that exist only as XFA.
- Text cannot be selected in a column alone when the document does not
  say what its columns are and the library does not see them.
- What the library cannot read is in [its README](../../pdf/README.md#limits).

Tests: `tests/run.sh documents` ([`tests/documents/`](../../../tests/documents/README.md)).
