# Tests of the document viewer

`tests/documents.sh` builds and runs `documents_test.omg`, which tests
[`tools/apps/documents/`](../../tools/apps/documents/README.md) without a
window, as the [toolkit's tests](../ui/README.md) do. How pages are drawn
and how their text is read is tested in [`tests/pdf/`](../pdf/README.md).

The test writes its own documents ([`made.omg`](../pdf/made.omg)) and is
its own helper: the viewer starts it to read a document, as the program
starts itself.

- **Places.** Every cell of the pages of one document says by its colour
  which page and which part of it is seen. At every size and turned
  every way, with one page beside another, at 400 places of the window
  the colour has to be that of the place that the viewer takes it for.
  Links, the selection and words that were found lie on the same places.
- **Ways through a document**: chapters, small pages, a typed number or
  name of a page, back and on, links to pages, to the web and to other
  files, and those that must not be opened.
- **Text**: selecting by letters, words and lines, copying all pages,
  finding.
- **Locks, and files that change**: a wrong password and the right one, a
  document that is written again, is there by half or is removed, files
  that are none, a helper that dies or talks nonsense, and none at all.
- **Forms**: all fields with the keyboard alone and with the mouse, taking back,
  the button that clears, another size while somebody writes, saving (also when
  another program has written the file, or its folder is gone), what is asked
  before something is lost, signed documents. The page has to be as it is when it
  is drawn anew from the file that was saved.
- **Pages**: turned, moved, removed and added with the mouse, the keyboard and the menu, taken back
  and done again, saved, and saved as a document of their own; next to notes and fields that are
  filled in; from locked and damaged documents.
- **Notes**: written, changed, moved, removed and taken back with the keyboard and the mouse,
  also in a window from right to left and on pages that are turned.
- **Signatures**: a first one is made, a wrong password, signing where the user points,
  unseen, in the place that the author has left, and in a locked document; what is said about
  fields that a signature locks; a service that confirms the time, refuses, answers nonsense or
  nothing, and is asked no more when somebody presses Cancel; what is said about
  one's own, about strangers, an authority that is known, one that is not right; the document as
  it was signed.
- **What is remembered** from one time to the next, a copy, properties.
- **Somebody who presses anything**, 700 times, while the files change
  and the theme and the scale do. Every fifth time the window is
  compared with one that is drawn anew. For a longer hunt:

  ```sh
  bin/omg --build tests/documents/documents_test.omg documents_test
  OMG_FONTS=tools/draw/fonts ./documents_test FOLDER --random SEED STEPS
  ```

- **The program itself**, on a display (Windows, or Linux with Xvfb): it
  opens its window and goes on running.
