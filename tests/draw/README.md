# Fixtures of the drawing library's tests

`tests/draw.sh` builds and runs `draw_test.omg`, which tests
[`tools/draw/`](../../tools/draw/README.md), and `svg_test.omg`, which
tests the part of it that draws SVG.

Where the expected answers come from:

| File | What it is | Made with |
|------|------------|-----------|
| `kerning.txt` | pairs of letters and how much closer they stand: font, two Unicode numbers, font units | [HarfBuzz](https://harfbuzz.github.io/) (Python's `uharfbuzz`), shaping each pair with every feature but `kern` turned off and again without `kern`. Letters picked at random from Latin, Greek and Cyrillic, a sixth of them pairs that do not move |
| `letters.txt` | letters as pictures: font, size, Unicode number, width, height, left, top, then the cover of every pixel, 0 to 255 | [FreeType](https://freetype.org/) without hinting at sixteen times the size, every 16 x 16 pixels averaged to one. Some of the letters have curves that lie over one another |
| `film.gif`, and the checksums of its frames in `draw_test.omg` | five frames, with each way to leave the ground to the next one | [ImageMagick](https://imagemagick.org/): `convert` made it, and `convert film.gif -coalesce rgba:` says what the frames look like (see-through pixels counted as black) |
| `webp/`, and the checksums in `webp/list.txt` | 21 small WebP files that together reach every part of `webp.omg` that a whole file can reach | [libwebp](https://chromium.googlesource.com/webm/libwebp/) wrote those called `alpha`, `film`, `lossless`, `lossy` and `photo`, from pictures drawn for this; [`webp/make.py`](webp/make.py) wrote the `odd` ones, with settings that no usual encoder uses. libwebp says what the pixels are |
| `jpeg/`, with the checksums in `jpeg/list.txt` | 22 small JPEG files that together reach every part of `jpeg.omg` that a whole file can reach | [`jpeg/make.py`](jpeg/make.py): how the colours are stored, what comes in which pass, codes, steps and restarts are random. [libjpeg-turbo](https://libjpeg-turbo.org/) says what the pixels are |
| `png/`, `gif/`, with their `list.txt` | 17 PNG and 15 GIF files, of every kind that there is | [`png/make.py`](png/make.py) and [`gif/make.py`](gif/make.py), which also work out the pixels from the standards. Chromium shows the same ones |
| `woff/` | web fonts, and the plain ones (`small.ttf`, `odd.ttf`, `three.ttc`) that they have to be when they are unpacked | [`woff/make.py`](woff/make.py) with [fontTools](https://github.com/fonttools/fonttools). `small` is a part of Inter, which comes with OMG ([license](../../tools/draw/fonts/Inter-LICENSE.txt)), `odd` is noise. Those called `usual` and `plain` are as fontTools writes them. `any` are by a writer of our own, which writes every number in one of the ways that the standard allows |
| `cff/` | two fonts whose outlines are in the CFF format, and how many curves each glyph has, the box around it and its area | [`cff/make.py`](cff/make.py) wrote the fonts, whose letters are noise but use every command of the format. [FreeType](https://freetype.org/) says what they look like |
| `slide/` | three fonts with a sliding weight, and what their letters, lines and kerning are at four places among their looks | [`slide/make.py`](slide/make.py) wrote the fonts, whose letters and changes are noise. [HarfBuzz](https://harfbuzz.github.io/) says what they look like |
| `drawings.txt`, `drawings.png` | sixty SVG drawings, one to a line, and what they look like: ten in a row, 64 x 64 pixels each | the drawings were made up at random, out of everything that SVG has but text, and chosen from two thousand so that nothing is left out; `drawings.js` had Chromium draw them. Edges are softened differently, so each picture may differ a little |
| the checksum in `draw.sh` | the CRC-32 of a picture with a bit of everything | the library itself, after the picture was looked at. It is the same as machine code, through C, on the VM and as JavaScript. To look at it: `draw_test FOLDER --picture` writes `FOLDER/picture.png` |

After a change to `webp.omg`, compare a few thousand pictures more with
libwebp. It takes seconds, but needs Python with Pillow. The same goes for
`jpeg.omg` with `jpeg/make.py`, and for `image.omg` with `png/make.py` and
`gif/make.py`, which need nothing but Python:

```sh
bin/omg --build tests/draw/draw_test.omg draw_test
python3 tests/draw/webp/make.py FOLDER 1 1000      # another number, other pictures
./draw_test FOLDER --pictures FOLDER/list.txt          # how many are right, and which are not
```

After a change to `woff.omg`, the same script makes web fonts at random, and
real ones are in the packages `@fontsource/...` on npm. fontTools can read
them too, so its glyphs can be compared with those of the file that
`woff.open` gives.

After a change to `cff.omg`, compare a few thousand glyphs more. This needs
the packages `fonttools` and `freetype-py` from PyPI:

```sh
python3 tests/draw/cff/make.py FOLDER 1 100       # another number, other fonts
./draw_test OTHER_FOLDER --cff FOLDER/            # how many are right, and which are not
```

After a change to `slide.omg` the same with `tests/draw/slide/make.py` and
`--slide`; it needs `fonttools` and `uharfbuzz`. Real fonts are in the packages
`@fontsource-variable/...` on npm, and `getGlyphSet(location=...)` of fontTools
says what they are to look like. Where the two disagree about the left edge of a
letter that moves, `slide.omg` does as HarfBuzz does.

`svg_test --random SEED ROUNDS` damages more of the drawings at random
and draws them; none may stop the program.

A change that is meant to change how letters look has to change that
checksum, and the one of `text.html` in `tests/browser.sh` too if it
reaches the fonts of the browser.
