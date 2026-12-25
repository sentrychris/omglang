# The drawing library

Fonts, shapes and pictures for programs that open a window. The web
browser draws with it, and so do the window server and the applications
of the OMG desktop. It needs nothing but OMG: no C, no system library.

| File | What it is |
| ---- | ---------- |
| [`canvas.omg`](canvas.omg) | A picture to draw into: rectangles, text, other pictures, gradients, a clip. Saves PNG files |
| [`font.omg`](font.omg) | TrueType and OpenType fonts: finding and reading them, how wide a text is, letters as pictures |
| [`cff.omg`](cff.omg) | The outlines of most `.otf` files, and of many icon fonts |
| [`slide.omg`](slide.omg) | Fonts with a sliding weight: how points and widths change between light and heavy |
| [`woff.omg`](woff.omg) | The fonts that web pages bring along, WOFF and WOFF2 |
| [`shape.omg`](shape.omg) | From curves to pixels with smooth edges, and blurring for shadows |
| [`symbols.omg`](symbols.omg) | Pointers and the marks of a window's buttons, sharp at every scale |
| [`image.omg`](image.omg) | Reads PNG, JPEG, GIF and WebP files, animated GIFs too (`Film`), turns photographs as the camera was held (`upright`), and scales pictures |
| [`jpeg.omg`](jpeg.omg), [`webp.omg`](webp.omg), [`vp8.omg`](vp8.omg) | What it reads JPEG and WebP files with. `jpeg.eighth` gives a large picture at an eighth of its size, without needing the memory for all of it; `vp8.omg` is also half of the [decoder for films](../../docs/10-video.md#decoding-vp8) in VP8 |
| [`heif.omg`](heif.omg) | The boxes of HEIC files, the photos of many phones: what is in them and where. [`tools/video/heic.omg`](../../docs/10-video.md#photos-heic) unpacks the pictures, and OMG does not come with it built |
| [`svg.omg`](svg.omg) | Reads and draws SVG |
| [`path.omg`](path.omg) | Outlines as SVG writes them: curves, strokes, dashes, how long they are, and from there to pixels |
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
  the names that style sheets use, with letters a whole number of pixels
  wide and no kerning. The browser's layout is made for that.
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

## Pictures as bytes

`window_draw` wants one Int for each pixel, and that is what a canvas
holds. A screen, or a window on its way to one, is a byte list with
blue, green, red and an unused byte for each pixel. `canvas.to_bgrx`
copies from the one to the other, and `canvas.over_bgrx` lays a shape
over bytes: a pointer, a shadow.

## Drawings

`svg.read(bytes)` returns a drawing or false, `svg.size` what it says
about its size, and `svg.picture(doc, w, h)` the picture as
`[w, h, RGBA bytes]`, for `canvas.image`. It draws everything of SVG 1.1
but text and animations, and the usual filters. Files from strangers are
safe to draw: it stops after four seconds, or when it has worked
through 150 million pixels, and keeps what is there by then.

## Limits

- No hinting, no ligatures, no text from right to left, no marks placed
  by the font's rules.
- Colour letters (emoji) are drawn in one colour, if a font has them.
- `shape.cover` makes maps of up to 4,000 x 4,000 pixels, and nothing
  for larger ones.

## Speed

Built, on one core of a shared cloud machine (December 2026): about
30,000 lines of 54 letters a second into a canvas, and 5 to 7 ms to copy
1000 x 800 pixels to bytes.

Tests: `tests/run.sh draw` ([`tests/draw/`](../../tests/draw/README.md)).
