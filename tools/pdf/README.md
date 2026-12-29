# PDF documents

A library that reads PDF files (ISO 32000), written in OMG from the
standard and from those of the pictures and fonts inside of them. It
draws pages, says what is written on them, finds words, fills in forms, writes
notes, turns, moves, removes and joins pages, and signs. The commands `pdftotext`,
`pdfinfo`, `pdftoppm`, `pdfunite` and `pdfseparate` ([`tools/unix`](../unix/README.md))
use it, and whatever you write:

```omg
;;;omg
import "tools/pdf/document.omg" as document
import "tools/pdf/about.omg" as about

alloc h := file_open("tests/pdf/files/paper.pdf", "rb")
alloc d := document.open(file_read(h))
file_close(h)
if d.locked { d.unlock("secret") }      # false: that is not the password
emit about.info(d).title
for p in d.pages {
    alloc s := d.draw(p, 1.5)           # 1.5 pixels for a point (1/72 inch)
    emit f"{s.w} x {s.h}"               # s.px: a list of 0xRRGGBB
    emit d.text(p).whole()
}
```

A form is filled in, and written behind the file as it was:

```omg
;;;omg
import "tools/pdf/document.omg" as document
import "tools/pdf/forms.omg" as forms

proc fill_in(b) {
    alloc f := forms.of(document.open(b))      # none: there is no form
    for p in f.places {
        if p.field.kind == "text" and f.is_open(p) { f.write(p, "Ada Lovelace") }
    }
    return f.saved()                           # all bytes of the new file
}
```

Notes are written in the same way, and both can be taken back in the order in
which they were done:

```omg
;;;omg
import "tools/pdf/changes.omg" as changes
import "tools/pdf/document.omg" as document

proc mark(b) {
    alloc c := changes.of(document.open(b))    # c.form as above, and c.marks
    c.marks.add(0, {kind: "note", at: [100, 700], color: 0xFFE14D, says: "Who says so?", by: "Ada"})
    c.noted()                                  # that was one step
    return c.saved()
}
```

So can what is done with pages. The document is then written anew, and nothing of the
pages that are gone is in it ([decision 60](../../docs/adr/0060-pages-of-documents.md)):

```omg
;;;omg
import "tools/pdf/bind.omg" as bind
import "tools/pdf/changes.omg" as changes
import "tools/pdf/document.omg" as document

proc tidy(b, other) {
    alloc c := changes.of(document.open(b))
    if c.closed() != "" { return b }           # signed, or the author does not allow it
    c.turn([0, 1], 90)                         # pages count from 0, as they are at that moment
    c.move([4], 0)                             # before the first
    c.remove([2, 3])
    c.add(document.open(other), "Appendix", 3) # before the fourth; the name for the table of contents
    return c.saved()
}
# In one step: page 1 of the one, then page 3 of the other
proc two(a, b) { return bind.of([document.open(a), document.open(b)], [[0, 0], [1, 2]], ["", ""]) }
```

Signing takes two steps, so that whoever has the key need not be the one who reads
the document ([decision 51](../../docs/adr/0051-signatures-in-documents.md)):

```omg
;;;omg
import "tools/lib/cms.omg" as cms
import "tools/lib/p12.omg" as p12
import "tools/pdf/document.omg" as document
import "tools/pdf/objects.omg" as objects
import "tools/pdf/signed.omg" as signed
import "tools/pdf/signing.omg" as signing

proc sign(b, key_file, password) {
    alloc k := p12.read(key_file, password)
    alloc r := signing.prepare(b, "", {
        place: -1, page: 0, box: [50.0, 60.0, 250.0, 110.0], name: "Ada", reason: "", lines: ["Ada"], room: 6000,
        moment: objects.Text(string_bytes("D:20261229130500+01'00'"))
    })
    return signing.finish(r.b, r.at, cms.make(cms.of_bytes(signing.message(r.b, r.at)), k.key, k.certs))
}
proc who(b) { return [[s.state, s.who, s.whole, s.after] for s in signed.of(document.open(b), "", [])] }
```

A service can confirm the time of a signature: `tools/lib/stamps.omg` makes the question
and checks the answer, which `cms.done()` puts in. Sending it is left to the caller, as in
[`stamp.omg`](../apps/documents/stamp.omg) of the viewer.

`open()` takes whatever it gets. Only a file in which there is nothing at
all to be found is an error; damaged ones are searched for their parts,
and a page shows what can be read of it.

## What is where

| | |
| --- | --- |
| `document.omg` | the way in: pages, drawing all or a part of one, its text |
| `about.omg` | title, chapters, links, names of pages |
| `file.omg`, `objects.omg` | the file as numbered objects, tables, repair |
| `filters.omg`, `lock.omg` | packing (Flate, LZW and others), passwords (RC4, AES) |
| `page.omg` | what a page says is to be drawn, step by step |
| `sheet.omg`, `raster.omg`, `stroke.omg` | the paper: covering, mixing, masks; paths to pixels; lines |
| `colors.omg`, `profile.omg`, `functions.omg`, `shadings.omg` | what a colour is on a screen, and colours that run into one another |
| `pictures.omg` | pictures of a page, with `fax.omg`, `jbig2.omg`, `jpx.omg` (JPEG 2000), `arithmetic.omg` for how they can be packed; JPEG is read by [`tools/draw`](../draw/README.md) |
| `fonts.omg`, `type1.omg`, `truetype.omg` | the fonts in a document; CFF outlines are read by `tools/draw/cff.omg` |
| `cmap.omg`, `cmaps.omg`, `names.omg`, `words.omg`, `shapes.omg` | from bytes to letters to Unicode |
| `text.omg` | what is written on a page, in the order in which it is read: lines, columns, words, finding |
| `layers.omg`, `notes.omg` | layers that can be off; notes and stamps that lie on a page |
| `forms.omg`, `looks.omg`, `embed.omg`, `write.omg` | the fields of a form, how they look, the letters of fonts that a document gets with that, and objects written behind a file |
| `rules.omg` | how a field wants numbers and days to be shown and typed, and which sums it is made of: read from the scripts that the usual programs write, without running them |
| `marks.omg`, `changes.omg` | notes: writing, changing and removing them; the steps of all that is changed, pages too |
| `bind.omg` | a new document out of pages of one or several others |
| `whole.omg` | a new document written from nothing, with fonts of every kind that `tools/draw` reads: for programs that save what they show as PDF |
| `signing.omg`, `signed.omg` | putting a signature into a document; whether one is right, and what was changed after it |

`cmap_data.omg` (Adobe's maps for Chinese, Japanese and Korean),
`names_data.omg` (Adobe's names of letters) and `shapes.omg` (from the
Unicode Character Database) are made from other people's tables. Each
says at its top where they come from, under which licence, and what made
it.

## Documents may come from anybody

- Nothing in a document is run. Scripts in it are found (`about.scripts`)
  and left alone.
- What a file says about sizes, lengths and places is never believed. A
  tree or a form that holds itself ends, a page takes at most so many
  steps, and a picture so much memory.
- More than 69,000 documents that were damaged at random were opened and
  drawn without stopping the program. A program that shows documents
  should still do the reading in a process of its own, as the viewer
  does: it can run out of memory, or take long.

## How good is it?

It was compared with Poppler 24.02 and with Chrome on 1,860 pages of 1,602
documents, those with which other readers are tested, so most of them odd
in some way. Both pictures were blurred a little, because edges never have
the same pixels in two programs, and then compared with the nearer of the
two. On 1,807 of the pages less than half a percent of the pixels are
visibly off (by more than 40 of 255), on 1,833 less than two percent. The
rest are mostly damaged files, which each reader repairs in its own way,
and fonts that are not in the file.

Built, on one core of a shared cloud machine (December 2026), all 137
pages of a report take 7.8 seconds at 96 pixels an inch, 57 ms each;
Poppler takes 2.8 seconds.

Forms were tried on the 161 different documents with fields among those files.
158 have one that can be filled in, and in each of them all fields were, once with
Latin letters and once with a line in seven scripts, and the documents saved. qpdf
12.4.4 finds nothing wrong with them that was not wrong before. MuPDF reads 1,453 of
1,461 values as they were written; it does not find the other eight fields, which
lie in two documents made to be odd. What the fields look like was compared with
MuPDF, PDFium and Poppler. That was done by hand, in December 2026.

The sums and formats of forms were compared with pdf.js, which runs the scripts. Where the
two differ it is known why: pdf.js reads "12.5" as no number where a comma is wanted,
takes "24.12." for the twelfth day, and rounds down where people round up.

Signatures were compared with pyHanko, OpenSSL and Poppler. All of them accept what is
signed here, with RSA and with curves, in documents of every sort. `signed.omg` finds some 60
documents that pyHanko signed and changed to be what they are, and eight real ones, of
the governments of the United States and of Austria, to be right. In 36,000 signed
documents one byte or a few were changed at random: none of them was taken for right.

What an author locks with a signature was compared with pyHanko on 50 documents, signed by both,
with one of five fields filled in afterwards under one of five locks: 48 times both say the same. The
other two are a group of buttons, which pyHanko never takes for a field that was filled in.

Pages of one to three of 533 documents were put together at random, 440 times. Poppler
draws the same pixels as for the pages where they came from (24 an inch), except for one
document that Poppler cannot open and whose page it can draw afterwards. qpdf finds nothing wrong
that was not wrong before. Documents that were damaged at random were put together, too,
some 3,000 of them: each result can be read again.

Time stamps were fetched from OpenSSL's `ts`; pyHanko and Poppler accept the signatures that have
one. The answers of three public services, to a checksum of three bytes, were read as well.

## Limits

- What is on the pages of a document cannot be changed, and pages of a signed one cannot be
  moved or removed.
- When pages change, chains of articles that lead from page to page are left out.
- Scripts of forms are not run. The usual ones, which shape and check numbers and days
  and add fields up, are recognised by their text. With any other
  `Form.by_hand` is true, and its field can be filled in by hand. Forms that exist only
  as XFA are not shown.
- Notes are of five kinds: marked text, sheets, words on the page, drawings, and
  answers that are only shown. Files and sounds that hang on a page are not opened.
- Signatures: RSA with PKCS #1 and PSS, and the curves P-256, P-384 and P-521, with SHA-1
  only for reading. Whether a certificate was taken back is not asked, and whose name can
  be believed is for the caller to say (`known`). Keys on cards and sticks cannot be used.
  The arithmetic does not take the same time for every key.
- Of colour profiles only those with curves are used, as screens and
  cameras have them. The inks of a printing press are always shown as an
  ordinary press would print them, and overprinting is not shown.
- Fonts that are not in the file are replaced by those that come with
  OMG. For Chinese, Japanese and Korean that is a single one, Droid Sans
  Fallback: the letters are right, but look the same whatever the document
  asked for, and are those of China where countries write them in ways of
  their own.
- Not read: videos, sound, 3D models, XFA forms and public-key encryption.
