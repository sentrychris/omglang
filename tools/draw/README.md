# The drawing library

Fonts, shapes and pictures for programs that open a window. The web
browser draws with it, and so do the window server and the applications
of the OMG desktop. It needs nothing but OMG: no C, no system library.

| File | What it is |
| ---- | ---------- |
| [`canvas.omg`](canvas.omg) | A picture to draw into: rectangles, text, other pictures, gradients, a clip. Saves PNG files |
| [`font.omg`](font.omg) | TrueType fonts: finding and reading them, how wide a text is, letters as pictures |
| [`shape.omg`](shape.omg) | From curves to pixels with smooth edges, and blurring for shadows |
| [`symbols.omg`](symbols.omg) | Pointers and the marks of a window's buttons, sharp at every scale |
| [`image.omg`](image.omg) | Reads PNG, JPEG and GIF files, animated ones too (`Film`), and scales pictures |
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
    window_draw(win, canvas.numbers(), canvas.width())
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
  the names that style sheets use, with letters a whole number of pixels
  wide and no kerning. The browser's layout is made for that.
- `font.measure`, `font.places` (where each letter starts: for a caret
  or a selection), `font.fit` (a text cut short with an ellipsis).
  `f.asc`, `f.desc` and `f.line` are the pixels above the baseline,
  below it, and from one line to the next.

A program looks for the fonts in the folder that `OMG_FONTS` names, in
`fonts` beside itself or in the folder it was started from, in
`tools/draw/fonts` of the repository around either, and in
`/usr/share/fonts/omg` and `/usr/local/share/fonts/omg`. Where it finds
none it takes the system's. With `OMG_FONTS` set, `pick()` takes fonts
from there only.

## What a picture is

`canvas.make(w, h)` gives a dict with `w`, `h`, `clip` and `px`: a byte
list with blue, green, red and a 0 for each pixel, row by row from the
top. A screen and a window of X11 have the same form, so nothing has to
be worked out on the way there, and `bytes_copy` moves whole rows. A
program that makes pictures itself, such as a film player, can write
into `px`.

- `canvas.at(pic, x, y)` is the colour of one pixel, 0xRRGGBB.
- `canvas.numbers()` is what `window_draw` wants, one Int for each
  pixel. `canvas.to_numbers` brings a part of such a list up to date.
  The windows of the toolkit do that by themselves where they have to.
- `canvas.to_bgrx` copies a part of the picture into other bytes, and
  `canvas.over_bgrx` lays a shape over bytes that are no canvas: a
  pointer, a shadow.

## Limits

- No hinting, no ligatures, no text from right to left, no marks placed
  by the font's rules. Fonts with CFF outlines (most `.otf` files)
  cannot be read.
- Colour letters (emoji) are drawn in one colour, if a font has them.
- `shape.cover` makes maps of up to 4,000 x 4,000 pixels, and nothing
  for larger ones.

## Speed

Built, on one core of a shared cloud machine (December 2026): about
30,000 lines of 54 letters a second into a canvas. For all 1920 x 1080
pixels, one colour takes 0.4 ms, copying them 0.7 ms, and
`canvas.numbers()` 10 ms.

Tests: `tests/run.sh draw` ([`tests/draw/`](../../tests/draw/README.md)).
