# Fixtures of the drawing library's tests

`tests/draw.sh` builds and runs `draw_test.omg`, which tests
[`tools/draw/`](../../tools/draw/README.md), `svg_test.omg`, which
tests the part of it that draws SVG, and `board_test.omg`, which tests
the part that a web page's `<canvas>` is drawn with. What boards look
like beside Chromium's is a test of the browser
([`sketches.js`](../browser/README.md)).

Where the expected answers come from:

| File | What it is | Made with |
|------|------------|-----------|
| `kerning.txt` | pairs of letters and how much closer they stand: font, two Unicode numbers, font units | [HarfBuzz](https://harfbuzz.github.io/) (Python's `uharfbuzz`), shaping each pair with every feature but `kern` turned off and again without `kern`. Letters picked at random from Latin, Greek and Cyrillic, a sixth of them pairs that do not move |
| `shapes.txt` | 790 made-up words in Arabic, Hebrew, Thai, Latin and 22 scripts that are written in syllables or join: font, script, characters, and which outlines the font takes for them and where they go | HarfBuzz 15.0, by [`harfbuzz.py`](harfbuzz.py), which makes as many more as one likes. On 2026-12-25, 47,400 others came out the same (but for 9 in Syriac, where a joiner counts as part of the letter before it here), as did 1,500 words in each of 60 scripts with the fonts of Debian's `fonts-noto-core`, 9,000 words of Hindi, and HarfBuzz's own test cases for scripts with syllables whose fonts can be read here (578 of 606) |
| `emoji.txt` | every 16th line of Unicode's `emoji-test.txt` 17.0: its characters, and which picture of our font it is, or that it is drawn like a letter | HarfBuzz, by `harfbuzz.py --emoji`. On 2026-12-25 all lines of 15.1 and 17.0, over 10,000, came out the same, but for seven signs that no other font of ours has, such as U+2139 |
| `pictures.txt` | three emoji of 24 pixels on 28 x 28 white ones: the characters, and the colours | Chromium 159 (its canvas, `fillText`). On 2026-12-25 all 3,944 emoji of Unicode 17, drawn with 40 pixels by both, differed by 0.6 of 255 on average, the worst one by 2.4 |
| `bidi.txt` | which way each part of a line runs | a part of Unicode's `BidiCharacterTest.txt` 15.1.0. On 2026-12-25 all 91,707 lines of it were right, and the 770,241 cases of `BidiTest.txt` |
| `breaks.txt` | where a reader sees a new character | a part of Unicode's `GraphemeBreakTest.txt` 15.1.0. All of it was right too |
| `words.txt` | 80 lines in Thai, Lao, Khmer and Burmese, with a bar where a word begins | sentences of the Universal Declaration of Human Rights (npm's `udhr` 6.0.0, MIT), 20 of each language of those where Chromium 159 (`Intl.Segmenter`) and `words.omg` agree. Of all of them on 2026-12-25 they agreed in 211 of 225 in Thai, 71 of 213 in Lao, 79 of 374 in Khmer and 611 of 670 in Burmese; Chromium has smaller lists for Lao and Khmer |
| `letters.txt` | letters as pictures: font, size, Unicode number, width, height, left, top, then the cover of every pixel, 0 to 255 | [FreeType](https://freetype.org/) without hinting at sixteen times the size, every 16 x 16 pixels averaged to one. Some of the letters have curves that lie over one another |
| `film.gif`, and the checksums of its frames in `draw_test.omg` | five frames, with each way to leave the ground to the next one | [ImageMagick](https://imagemagick.org/): `convert` made it, and `convert film.gif -coalesce rgba:` says what the frames look like (see-through pixels counted as black) |
| `webp/`, and the checksums in `webp/list.txt` | 21 small WebP files that together reach every part of `webp.omg` that a whole file can reach | [libwebp](https://chromium.googlesource.com/webm/libwebp/) wrote those called `alpha`, `film`, `lossless`, `lossy` and `photo`, from pictures drawn for this; [`webp/make.py`](webp/make.py) wrote the `odd` ones, with settings that no usual encoder uses. libwebp says what the pixels are |
| `jpeg/`, with the checksums in `jpeg/list.txt` | 22 small JPEG files that together reach every part of `jpeg.omg` that a whole file can reach | [`jpeg/make.py`](jpeg/make.py): how the colours are stored, what comes in which pass, codes, steps and restarts are random. [libjpeg-turbo](https://libjpeg-turbo.org/) says what the pixels are. `jpeg/eighth.txt` has the checksums of seven of them at an eighth of their size, as Pillow's `draft` gives them: those where libjpeg does the same as `jpeg.omg`, which reads colours that are stored smaller in its own way |
| `jpeg/writing.txt` | what `jpeg_write.omg` has to write for 40 made-up pictures of all qualities | [`jpeg/writing.py`](jpeg/writing.py), which asks libjpeg-turbo. `draw_test FOLDER --written FILE` compares more of them: 1,500 were the same on 2026-12-29 |
| `png/`, `gif/`, with their `list.txt` | 17 PNG and 15 GIF files, of every kind that there is | [`png/make.py`](png/make.py) and [`gif/make.py`](gif/make.py), which also work out the pixels from the standards. Chromium shows the same ones |
| `woff/` | web fonts, and the plain ones (`small.ttf`, `odd.ttf`, `three.ttc`) that they have to be when they are unpacked | [`woff/make.py`](woff/make.py) with [fontTools](https://github.com/fonttools/fonttools). `small` is a part of Inter, which comes with OMG ([license](../../tools/draw/fonts/Inter-LICENSE.txt)), `odd` is noise. Those called `usual` and `plain` are as fontTools writes them. `any` are by a writer of our own, which writes every number in one of the ways that the standard allows |
| `cff/` | two fonts whose outlines are in the CFF format, and how many curves each glyph has, the box around it and its area | [`cff/make.py`](cff/make.py) wrote the fonts, whose letters are noise but use every command of the format. [FreeType](https://freetype.org/) says what they look like |
| `slide/` | three fonts with a sliding weight, and what their letters, lines and kerning are at four places among their looks | [`slide/make.py`](slide/make.py) wrote the fonts, whose letters and changes are noise. [HarfBuzz](https://harfbuzz.github.io/) says what they look like |
| `drawings.txt`, `drawings.png` | sixty SVG drawings, one to a line, and what they look like: ten in a row, 64 x 64 pixels each | the drawings were made up at random, out of everything that SVG has but text, and chosen from two thousand so that nothing is left out; `drawings.js` had Chromium draw them. Edges are softened differently, so each picture may differ a little |
| the second checksum in `draw.sh` | the CRC-32 of a board with a gradient, a dashed line and its shadow, a pattern, a picture and a hole | the library itself, after the picture was looked at: `board_test --picture FILE.png`. It is the same as machine code, on the VM and as JavaScript |
| the checksum in `draw.sh` | the CRC-32 of a picture with a bit of everything | the library itself, after the picture was looked at. It is the same as machine code, through C, on the VM and as JavaScript. To look at it: `draw_test FOLDER --picture` writes `FOLDER/picture.png` |

Damaged fonts, which any web page can send, are tried with 30 fonts and
ten changes to each. `DRAW_DAMAGED=1000 ./draw_test` tries more: on
2026-12-25, 102,500 of 41 fonts raised nothing, and the slowest took 0.3
seconds for six words.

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
