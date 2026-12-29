# Files for the tests of tools/audio

`tests/audio.sh` runs `audio_test.omg`: it plays every file here and compares
the sum of all its numbers with the one in the `list.txt` beside it, jumps
about in the files, reads their titles and covers, and plays copies with
mistakes in them. A few of the files (`few.txt`) are also played on the VM and
as JavaScript; the arithmetic of the readers is made so that every way of
running a program gives the same numbers.

| Folder | What is in it |
| ------ | ------------- |
| `mp3`, `flac`, `vorbis`, `opus`, `m4a`, `ac3` | files made at random by the `make.py` in the same folder, which uses all that the format allows. They sound like a broken radio |
| `wav` | the same 30 ms in all the ways that WAV and AIFF files have for numbers, written by ffmpeg |
| `real` | what lame, flac, oggenc, opusenc and ffmpeg write, from sound that a program made up |
| `tags` | files whose notes were made at random by `tags/make.py`; `list.txt` says what a reader has to find |

The random files that are kept are small ones that together run every part of
the readers but for the answers to mistakes: they were chosen out of some
thousand by a copy of the readers that notes which blocks it ran.

## Comparing thousands more

An encoder uses a small part of a format, so files of encoders say little
about a reader. Each `make.py` writes as many files as wanted
(`python3 make.py FOLDER SEED COUNT`), and other programs say what they sound
like. That is how the readers were compared, in December 2026:

| Format | Compared with | How it went |
| ------ | ------------- | ----------- |
| MP3 | ffmpeg 6.1 and mpg123 | about 800 random files and files of LAME: at most 1 of 32,768 beside |
| MP2, MP1 | ffmpeg 6.1 | 180 files of `mp2/make.py OUT SEED FRAMES` and five recordings: at most 1 beside. 17 are checked in: of 478 small mistakes in `mp2.omg`, 398 changed one of 120 files, and these notice all but 12 of them |
| FLAC | the numbers that `flac/make.py` hid, and `flac -d` | 1,000 random files, no number wrong |
| Vorbis | libvorbis 1.3.7 | 400 random files at most 1 beside, but for 7 whose first page the standard has another opinion about |
| Opus | libopus 1.4, built with numbers of 64 bits | 4,200 random files: 35 of them somewhere more than 1 beside, at most 6. Before that 8,000 rows of random packets: the state of the range decoder always the same after every packet, and what was more than 1 beside (26 rows, at most 5) was sound made up for packets that are missing |
| Apple Lossless | ffmpeg 6.1 | 600 random files, no number wrong in the 555 that ffmpeg can read (it has no stereo with 32 bits) |
| AAC | ffmpeg 6.1 | files of its encoder, at most 1 beside. For HE-AAC see [the films](../video/README.md#he-aac) |
| AC-3 | ffmpeg 6.1 | 1,500 random files with what ffmpeg plays as the standard has it, and about 1,050 with everything beside a repaired ffmpeg (see below): at most 2 of 32,768 beside |
| E-AC-3 | the same | about 850 (ours with ffmpeg's table for them) and 1,050 random files, at most 2 beside. 609 pairs of files that say the same with the bands of enhanced coupling, which ffmpeg does not know, and without: the same to the bit |
| Titles and covers | what `tags/make.py` hid, and mutagen 1.48 | 14,000 random files |

What to know when doing it again:

- libopus as it is delivered counts with 32 bits, and random packets are far
  louder than music: then it is up to some thousand beside a libopus that was
  built with `double` in place of `float`. That one is a judge.
- mutagen does not step over the byte that names a group in an ID3 frame, and
  reads only the first of several ID3 notes in a row.
- `ffmpeg -aac_pns 0` for AAC: else there is noise at random in the sound,
  and a jump gives other noise.
- **ffmpeg plays some AC-3 otherwise than the standard says** (ETSI TS 102 366, all
  editions from 1.2.1 to 1.4.1; ffmpeg 6.1 and its main branch in December 2026). Its
  encoder writes none of this, and `make.py` does so only when it is asked to
  (`wild`, `fine`, `between`). What was found by hand, and mended in the copy that
  was used as the judge:
  - The table of E-AC-3 for four numbers of six (`vq_hebap4`) lacks its first row, so that each code gives the row
    after the one that is meant.
  - E-AC-3 that tells its noise level anew in each block: it reads only that of the first.
  - The usual bands of coupling and of spectral extension, and the usual speed of the coupling channel,
    are set only when these begin in the first block of a frame.
  - The first block in which left and right have different lengths, and what stays behind of
    "changes to the bits" of the coupling channel from the frame before.
- Channels without bits get noise, and the standard does not say which. Files for comparing are made without
  it (`still`), or only what has bits is compared.
- AC-3 for more than two loudspeakers is mixed here as the frame says it. For
  ffmpeg that has to be done with its channels one by one.

A new list: `./audio_test FOLDER --make FILE...` prints the lines. Look at them
with another program before they go in.

## Broken files

`./audio_test FOLDER --damage SEED COUNT FILE...` plays COUNT copies of each
file with mistakes at random, and says how long the slowest took. Nothing may
stop the program or keep it busy for long. The sums of Ogg pages are made
right again after most of the mistakes, and so are those of AC-3 frames, else the
reader would only drop them.
