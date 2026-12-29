# The drawing library

Fonts, shapes and pictures for programs that open a window. The web
browser draws with it, and so do the window server and the applications
of the OMG desktop. It needs nothing but OMG: no C, no system library.

| File | What it is |
| ---- | ---------- |
| [`canvas.omg`](canvas.omg) | A picture to draw into: rectangles, text, other pictures, gradients, a clip. Saves PNG files |
| [`font.omg`](font.omg) | Fonts: finding them, how wide a text is, letters as pictures, lines of text of any direction |
| [`truetype.omg`](truetype.omg) | Reads TrueType and OpenType files |
| [`cff.omg`](cff.omg) | The outlines of most `.otf` files, and of many icon fonts |
| [`slide.omg`](slide.omg) | Fonts with a sliding weight: how points and widths change between light and heavy |
| [`woff.omg`](woff.omg) | The fonts that web pages bring along, WOFF and WOFF2 |
| [`shaping.omg`](shaping.omg) | Which outlines a font takes for a word, and where they go: letters that join, marks on letters |
| [`syllables.omg`](syllables.omg), [`order.omg`](order.omg) | For scripts such as those of India: where the syllables of a text are, and the order in which their letters are drawn |
| [`bidi.omg`](bidi.omg) | The order of a line in which some parts run from right to left |
| [`unicode.omg`](unicode.omg) | What Unicode says about characters. Its tables, `unicode_data.omg` and `syllables_data.omg`, are made by [`make_unicode.omg`](make_unicode.omg) |
| [`words.omg`](words.omg) | Where words begin in Thai, Lao, Khmer and Burmese. Its list, `fonts/words.data`, is made by [`make_words.omg`](make_words.omg) |
| [`shape.omg`](shape.omg) | From curves to pixels with smooth edges, and blurring for shadows |
| [`symbols.omg`](symbols.omg) | Pointers and the marks of a window's buttons, sharp at every scale |
| [`image.omg`](image.omg) | Reads PNG, JPEG, GIF and WebP files, animated GIFs too (`Film`), turns photographs as the camera was held (`upright`), and scales pictures |
| [`jpeg_write.omg`](jpeg_write.omg) | Writes JPEG files: `encode(im, quality)` gives the bytes. A picture of 1280 x 720 takes about 60 ms |
| [`bmp.omg`](bmp.omg) | Reads BMP files, and ICO files with the small pictures of sites |
| [`jpeg.omg`](jpeg.omg), [`webp.omg`](webp.omg), [`vp8.omg`](vp8.omg) | What it reads JPEG and WebP files with. `jpeg.eighth` gives a large picture at an eighth of its size, without needing the memory for all of it; `vp8.omg` is also half of the [decoder for films](../../docs/10-video.md#decoding-vp8) in VP8 |
| [`heif.omg`](heif.omg) | The boxes of AVIF files, the photos of many web sites, and of HEIC files, those of many phones: what is in them and where. [`tools/video/avif.omg`](../../docs/10-video.md#photos-avif) and [`heic.omg`](../../docs/10-video.md#photos-heic) there unpack the pictures, and OMG does not come with the second one built |
| [`svg.omg`](svg.omg) | Reads and draws SVG |
| [`path.omg`](path.omg) | Outlines as SVG writes them: curves, strokes, dashes, how long they are, and from there to pixels |
| [`sheet.omg`](sheet.omg) | A picture that can be seen through and is drawn into many times: coverage maps, clips, gradients, patterns, and the 26 ways of `globalCompositeOperation` |
| [`board.omg`](board.omg) | Drawing on a sheet step by step, as on the `<canvas>` of a web page: matrix, path, clip, lines, shadows, text |
| [`layer.omg`](layer.omg) | Pictures with colours in fractions and their own see-through parts: gradients, patterns, blurring, mixing |
| [`gradients.omg`](gradients.omg) | Colours that run into one another: along a line, out from a point, around one |
| [`shadows.omg`](shadows.omg) | Shadows of boxes, soft or sharp, behind them and into them |
| [`filters.omg`](filters.omg) | A layer made soft, grey, darker and so on, as CSS has it |
| [`round.omg`](round.omg) | Boxes with round corners, each in its own way: filled, as a frame, and as a hole for other things |
| [`colors.omg`](colors.omg) | Colours as CSS writes them |
| [`png.omg`](png.omg) | Packs a picture into a small PNG file |
| [`fonts/`](fonts/README.md) | The fonts that come with OMG |

The comment at the top of each file says how to use it, and the one
above each proc what it takes and returns.

## A window with a button

```omg
;;;omg
# omg --build button.omg button
import "tools/draw/canvas.omg" as canvas
import "tools/draw/font.omg" as font
import "tools/draw/shape.omg" as shape

canvas.resize(320, 120)
alloc f := font.own("ui", 14, true, false)
canvas.over(shape.cover([shape.rounded(100, 40, 120, 36, 6)]), 0, 0, 0xFF1976D2)
canvas.write(f, "Save", 143, 63, 0xFFFFFFFF)

alloc win := window_open("Button", 320, 120)
loop true {
    alloc event := window_poll(win)
    loop event != false {
        if event[0] == "close" { exit(0) }
        event := window_poll(win)
    }
    window_draw(win, canvas.pixels(), canvas.width())
    sleep_ms(20)
}
```

## Text

A text is a list of Unicode numbers; `utf8.cps("...")` in
[`tools/lib/utf8.omg`](../lib/utf8.omg) makes one from a string, and
`canvas.write` takes the string itself.

- `font.own(kind, size, bold, italic)` is what new programs use. `kind`
  is `"ui"` for windows, `"mono"` for code and terminals, `"sans"` or
  `"serif"` for documents. These fonts come with OMG, so a window looks
  the same everywhere and a test can compare its pixels. Sizes are in
  pixels and may be fractions. Letters stand to a quarter of a pixel
  and pairs like "AV" move together, so widths are Floats.
- `font.pick(names, size, bold, italic)` finds a font of the system by
  the names that style sheets use. What it lacks comes from other fonts of
  the system first, and `f.line` is as high as other browsers have it: it is
  for web pages.
- `woff.face(bytes)` makes a font of the bytes of a `.woff2`, `.woff` or
  `.ttf` file, or `false`, and `font.sized(face, size, bold, italic)`
  gives it a size. Such files may come from strangers: a damaged one, or
  one that was made to keep a program busy, draws nothing or nonsense and
  does no other harm.
- `font.at(face, {wght: 650})` is the face of a font with a sliding weight
  (a "variable font") at that weight, and `face.axes` says what can slide in
  it: `["wght", 100, 400, 900]` is the weight from 100 to 900, usually 400.
  Values outside of that are moved to the nearest. For any other font `at`
  gives the face back, so nobody has to ask first.
- `font.measure`, and `font.fit` (a text cut short with an ellipsis).
  `f.asc`, `f.desc` and `f.line` are the pixels above the baseline,
  below it, and from one line to the next.

### Every language

`canvas.write`, `canvas.text`, `font.measure` and `font.fit` take text of
any script. Arabic and Hebrew run from right to left and numbers in them
from left to right, letters of Arabic join, and marks go to their place
on a letter. In the scripts of India, Khmer, Burmese and about seventy
others a vowel may stand before the consonant that it is spoken after, and
consonants melt together. So where a character stands depends on the rest of the line,
and a program with a caret, a selection or a mouse asks for the line:

```omg
alloc l := font.line(f, list, 0, length(list), font.AUTO)
canvas.line(l, x, y, color)       # color: a number, or a proc that gives that of character i
font.caret(l, i)                  # where a caret before character i stands
font.index_at(l, px)              # the place in the text next to px
font.spans(l, a, b)               # the characters a to b: pieces [left, right]
```

Where the whole window runs from right to left, `canvas.mirror(true)` counts
x from the right edge for everything that is drawn. The toolkit
[does that by itself](../ui/README.md#from-right-to-left).

`font.AUTO` takes the direction from the first letter. For a text that is
broken into several lines, `font.paragraph` looks at all of it and
`font.part_line` gives one of its lines; `font.wrap` says where they end.
`unicode.breaks` says where a caret may stop: a letter with its marks is one character for a reader.

Thai, Lao, Khmer and Burmese are written without spaces between words.
`words.omg` cuts them, with a list of 179,000 words, and `font.wrap`, the
browser and the text fields use it: a line ends between two words, and a
double click takes one. On the Universal Declaration of Human Rights it
finds 99 % of the places that Chromium's lists find in Thai and 95 % in
Burmese; in Lao and Khmer it keeps more compounds in one piece.

Emoji are pictures in colours, and one step for a caret, however many
characters they are: a family, a flag, a hand with a colour of skin.
`canvas.over` and `font.glyph` have to do with them too: a sixth item in
a coverage map is its colours. Signs that are older than emoji, such as
U+263A, are letters unless U+FE0F follows (`unicode.as_picture`).

Text without such letters takes the short way, and is as fast as it
would be without all this.

What is compared with what: [tests/draw/README.md](../../tests/draw/README.md).

### Where the fonts are

A program looks for the fonts in the folder that `OMG_FONTS` names, in
`fonts` beside itself, in `tools/draw/fonts` of the repository around it, in
`/usr/share/fonts/omg` and `/usr/local/share/fonts/omg`, and only then
around the place where it was built and the folder it was started from,
which could be anybody's. Where it finds none it takes the system's. With `OMG_FONTS` set, `pick()` takes fonts
from there only.

## What a picture is

`canvas.make(w, h)` gives a dict with `w`, `h`, `clip` and `px`: a byte
list with blue, green, red and a 0 for each pixel, row by row from the
top. A screen, a window of X11 and `window_draw` take the same form, so
nothing has to be worked out on the way there, and `bytes_copy` moves
whole rows. A program that makes pictures itself, such as a film player,
can write into `px`.

- `canvas.at(pic, x, y)` is the colour of one pixel, 0xRRGGBB.
- `canvas.numbers(pic)` is a list with such a number for each pixel, and
  `canvas.of_numbers(list, w, h)` a picture out of one. Both are slow, for
  tests and for pictures that are made in another way.
- `canvas.to_bgrx` copies a part of the picture into other bytes, and
  `canvas.over_bgrx` lays a shape over bytes that are no canvas: a
  pointer, a shadow.

## Drawings

`svg.read(bytes)` returns a drawing or false, `svg.size` what it says
about its size, and `svg.picture(doc, w, h)` the picture as
`[w, h, RGBA bytes]`, for `canvas.image`. It draws everything of SVG 1.1
but text and animations, and the usual filters. Files from strangers are
safe to draw: it stops after four seconds, or when it has worked
through 150 million pixels, and keeps what is there by then.

## Limits

- No hinting.
- Han characters have the shapes of China in every language, and there is
  no writing from top to bottom.
- Ligatures of Latin ("fi") are not used, and Arabic needs a font with
  OpenType's tables, which all have had since about 2005.
- Javanese and a few others have no spaces between words, and nothing here
  knows their words: a line ends where a syllable begins. For Thai, Lao,
  Khmer and Burmese there is a list of words, but none of names, and none
  that says which of two ways to read a text is the likelier.
- Nobody who reads the scripts of India and South East Asia every day has
  looked at them here yet. They are the same as HarfBuzz draws them.
- Colours in fonts are read from the tables COLR (version 0) and CPAL.
  Fonts whose emoji are photographs or SVG (CBDT, sbix, SVG) or have
  gradients (COLR version 1) cannot be used. The emoji of Unicode 18 are
  not in our font.
- `shape.cover` makes maps of up to 4,000 x 4,000 pixels, and nothing
  for larger ones.

## Speed

Built, on one core of a shared cloud machine (December 2026): about
30,000 lines of 54 letters a second into a canvas, and 0.4 ms for one
colour over all of 1920 x 1080 pixels. A line of Arabic as long takes half a
millisecond the first time, one of Hindi 1 and one of Burmese 2, and as
little as a Latin one after that, because the last 300 lines of each font
are kept.

Tests: `tests/run.sh draw` ([`tests/draw/`](../../tests/draw/README.md)).
