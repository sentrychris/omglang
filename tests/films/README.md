# Tests of the film player

`tests/films.sh` builds and runs `films_test.omg`, which tests
[`tools/apps/films/`](../../tools/apps/films/README.md) and the readers of films in
`tools/video` without a window, as the [toolkit's tests](../ui/README.md) do, and
without a loudspeaker. Then it runs the program itself on the desktop's window
server.

- **Films that say what has to be seen and heard.** `make.py` makes them with
  ffmpeg: picture N has a grey of its own, and sample N of the sound is N, packed
  without loss. So a test can tell for every moment whether the right picture is
  shown, and whether a sample is missing or there twice. The clock of the tests
  goes on when they say so, which makes all of it the same on slow machines.
- **What is in the files**: every packet as ffprobe finds it (`films.txt`),
  Matroska files at random with all that the format allows
  ([`../video/mkv/make.py`](../video/mkv/make.py)), jumps in them, and 400 damaged
  films, which may be refused but must not raise anything unforeseen.
- **Damaged pictures**: 400 films with a few wrong bytes in their pictures are decoded
  twice, with other pictures before them and with pictures given back at other times.
  What comes out must be the same, so nothing of it is made of what lay in the memory.
- **Playing**: to the end, held, jumps, single pictures, other sound tracks, sound
  that begins later, nine kinds of sound with clicks at known moments, a
  loudspeaker that is missing, goes away, stands still, for good or for a moment, or
  takes its time to open, a decoding process that is killed.
- **Somebody who does anything** to the engine, 400 times: picture, sound and
  subtitles must be those of the moment.
- **Subtitles** of all formats, files beside the film, languages. Those that are pictures:
  films made at random ([`../video/drawn/make.py`](../video/drawn/make.py)) with what should be
  shown when, jumps in them, damaged files, and where they lie over the picture.
- **Chapters**: of Matroska files at random, of MP4 files, the keys, the menu, the time line.
- **Colours**, beside the formulas of the standards.
- **Several processors.** `crew_test.omg` gives the same orders to a decoding process
  that works alone and to one with helpers, and compares every picture: whole films,
  jumps, damaged films, a film whose pictures get another size, and helpers that are
  killed. First H.264, then AV1 and VP9, where the work is shared in another way.
- **From decoded pictures to pixels.** `painters_test.omg`: pictures shown twice as large
  beside the formula, in parts and at once, and by one, two and four processes, one of which
  is ended on the way.
- **The window**, with keys and mouse, and somebody who presses anything in it, 300
  times. After every step it is compared with one that is drawn anew, and the
  colour in its middle must be that of the picture that belongs to the moment.

For a longer hunt:

```sh
bin/omg --build tests/films/films_test.omg films_test
export OMG_FONTS=tools/draw/fonts
./films_test FOLDER --engine SEED STEPS
./films_test FOLDER --random SEED STEPS
./films_test FOLDER --broken SEED FILES
./films_test FOLDER --leftovers SEED FILES
python3 tests/video/mkv/make.py MANY 1 2000; ./films_test FOLDER --matroska MANY/
python3 tests/video/drawn/make.py DRAWN 1 2000; ./films_test FOLDER --drawn DRAWN/
OMG_FILMS_CREW=3 ./films_test FOLDER --engine SEED STEPS     # three processes decode
bin/omg --build tests/films/crew_test.omg crew_test
./crew_test FOLDER ROUNDS SEED
```

`FOLDER` is where the test may write. Before this was checked in: 18,000 steps with the
engine, 12,000 in the window, 40,200 damaged films, 16,000 with damaged pictures and
2,000 Matroska files at random. With helpers: 1,600 rounds of jumps, as many damaged
films, 800 killed helpers, and 4,500 steps with the engine. In AV1: 750 rounds of jumps, as many damaged
films, and 375 killed helpers. In VP9: 400 rounds of jumps, as many damaged films, and 200 killed helpers.
Where omg builds through C, the suite builds without optimisation and passes `--quick`,
which makes them shorter.

Compared with ffmpeg by hand on 26 December 2026, with files that ffmpeg wrote:

- **Packets**, their times and their bytes, of 14 files with one to five tracks, in
  pieces, turned, with pixels that are not square. They are the same but for three
  things: ffprobe leaves out empty subtitles of MP4 files and the first two lines (name
  and place) of WebVTT in Matroska files, and gives the times of Opus in Matroska files
  in whole milliseconds, where half of one is missing.
- **A film that was cut** in the middle of a picture: ours begins at the moment that
  the file names, ffmpeg at the next whole picture.
- **Pictures** that the decoding process sends, of these 14 files: the same to the bit.
- **Sound** of 39 files, 20 of them with samples that are not packed: at most 2 of
  32,768 apart. Only in the last 11 milliseconds of Opus in MP4 there is up to 44 between
  ours and ffmpeg's own decoder; from libopus it is 1.
- **AC-3 and E-AC-3** of eight recordings (those that ffmpeg's own tests use), put into
  MP4 and Matroska files: the same numbers as from the bare files, also after a jump.
