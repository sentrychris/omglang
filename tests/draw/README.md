# Fixtures of the drawing library's tests

`tests/draw.sh` builds and runs `draw_test.omg`, which tests
[`tools/draw/`](../../tools/draw/README.md).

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
| the checksum in `draw.sh` | the CRC-32 of a picture with a bit of everything | the library itself, after the picture was looked at. It is the same as machine code, through C, on the VM and as JavaScript. To look at it: `draw_test FOLDER --picture` writes `FOLDER/picture.png` |

Damaged fonts, which any web page can send, are tried with 30 fonts and
ten changes to each. `DRAW_DAMAGED=1000 ./draw_test` tries more: on
2026-12-25, 102,500 of 41 fonts raised nothing, and the slowest took 0.3
seconds for six words.

A change that is meant to change how letters look has to change that
checksum, and the one of `text.html` in `tests/browser.sh` too if it
reaches the fonts of the browser.
