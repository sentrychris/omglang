# PDF documents

A library that reads PDF files (ISO 32000), written in OMG from the
standard and from those of the pictures and fonts inside of them. It
draws pages, says what is written on them, finds words, and fills in forms.
The commands `pdftotext`, `pdfinfo` and `pdftoppm`
([`tools/unix`](../unix/README.md)) use it, and whatever you write:
and whatever you write:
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

## Limits

- Of a document only what is filled into its form can be changed: what is on its
  pages, and which pages it has, cannot.
- Forms do not calculate or check anything, because the scripts for that are not
  run (`Form.has_sums` says that there are some). Forms that exist only as XFA are
  not shown.
- Of colour profiles only those with curves are used, as screens and
  cameras have them. The inks of a printing press are always shown as an
  ordinary press would print them, and overprinting is not shown.
- Fonts that are not in the file are replaced by those that come with
  OMG. For Chinese, Japanese and Korean that is a single one, Droid Sans
  Fallback: the letters are right, but look the same whatever the document
  asked for, and are those of China where countries write them in ways of
  their own.
- Not read: videos, sound, 3D models, XFA forms, public-key encryption,
  and signatures, which are shown but not checked.
