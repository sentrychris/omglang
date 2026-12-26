# Handoff: films, music, sound, fonts and pictures

State of 26 December 2026. The guides say how things work: [films](../10-video.md),
[the film player](../../tools/apps/films/README.md), [music files](../../tools/audio/README.md),
[the music player](../../tools/apps/music/README.md), [the sound server](../../tools/desktop/sound/README.md),
[pictures and fonts](../../tools/draw/README.md). This page has what they do not say.

## What is there

| Part | Where | Suite |
| ---- | ----- | ----- |
| Films: H.264, VP8, VP9 (8 bits), AV1; MP4, MOV, MKV, WebM; subtitles | `tools/video/`, `tools/apps/films/` | `video`, `films` |
| Sound of films and songs: AAC-LC, AC-3, E-AC-3, MP3, Opus, Vorbis, FLAC, Apple Lossless, WAV, AIFF | `tools/audio/`, `tools/video/aac.omg` | `audio` |
| Music player | `tools/apps/music/` | `music` |
| Sound server | `tools/desktop/sound/` | `sound` |
| PNG, JPEG, GIF, WebP; a large JPEG at an eighth of its size (`jpeg.eighth`) | `tools/draw/image.omg` and beside it | `draw`, `pictures` |
| Fonts: TrueType, CFF, sliding weights, WOFF, WOFF2 | `tools/draw/font.omg`, `cff.omg`, `slide.omg`, `woff.omg` | `draw`, `archives` |

The film player and VP8 and VP9 came last, in the commits just before this page, and AV1 after it. Everything
passed on Linux x86-64, and `os-system` plays a song and a film in OMG OS in QEMU.

## What is not on main

- **Translations and help pages** of the film player and the music player. The music player's
  113 texts are translated in the branch with the other languages. For the film player nobody
  has begun: collect its texts with `tools/lang/collect.omg` once that is on main, and give
  it a page of help.
- **Sound over USB**, several sound cards and volumes that are remembered: with the kernel's
  pull requests.
- **`@font-face` in the browser**: with the browser's.
- **H.265 (films) and HEIC (photos of newer phones).** Written, tested, and held back on
  purpose: patents on H.265 are licensed actively, so whether it comes with OMG OS, and how, is
  the owner's decision, which was open when this was written. The choices were: a program of its
  own that is left out unless somebody builds it (recommended, and how it is made), like
  H.264, or not at all. Nothing on main imports it or needs it. The code is not in this
  repository; the owner has it as a git bundle, `film/h265.bundle` among the files of the project
  that wrote it. It is based on this work, and its commits are called "wip" and want better names.
  - It reads Main, Main 10, 12 bits and black and white, and refuses 4:2:2, 4:4:4, screen
    content and photos over 50 million pixels. 1280x720 took 15 to 21 ms a picture.
  - Compared with libde265 1.0.15 on more than 20,000 films made at random, all the same to the
    bit, after libde265 was repaired by the standard in eight places. ffmpeg is wrong for some
    random films with several slices or tiles. 555 photos were compared with libheif 1.23.7.
  - Nobody has told the makers of libde265 about the eight places.

## AV1

[The guide](../10-video.md#decoding-av1) says what it can do. 120 films of three encoders are the same as from dav1d.
What it lacks, most useful first:

1. **Speed.** 1280x720 takes 27 to 41 ms a picture on one processor. A picture that no other one needs could be left
   out when it is late (`refresh_frame_flags` 0 in all heads of a packet; `droppable` in `decoder.omg` says no today).
   Then several processors, as `team.omg` does for H.264.
2. **Films made at random**, which found nearly all mistakes in the other decoders. The parts that no film
   went through are listed in [tests/video/README.md](../../tests/video/README.md#av1).
3. **The light of HDR films**, which look grey now; the same is needed for VP9 with 10 bits.
4. **AVIF photos**: a picture of AV1 in a box like that of HEIC.
5. The licence of the makers' patents asks that its text lies beside the program
   ([Patents](../10-video.md#patents)). Whether OMG does that is for its owner to decide.

## Traps

**Speed of loops.** `b[o] | b[o + 1] << 8 | ... | b[o + 7] << 56` on one line becomes one load, and eight
stores in a row one store, but only if the compiler is certain that `b` is a byte list, that
`o` is an Int, and that no offset is negative. `tests/video/certain.omg PROGRAM PROC...` says what it is
not certain of. What takes the certainty away:

- a value out of a dict or an object. That is why the planes of pictures lie in a list of the module;
- a parameter that is given a new value anywhere in its proc: use a new name;
- `for i, x in lists`: `x` is uncertain, in the whole module. Use an index;
- `module.Class(...)` on one line, for that whole module. Write `alloc make := module.Class`, then `make(...)`;
- a list that is also put into an object: others could store anything there. Give away a copy.

Four samples of 16 bits in one Int, or two numbers of 32, made most loops three or four times
faster. `+`, `-` and `*` raise when an Int overflows, so the top one of the four must stay
below 32768; `<<`, `|` and `^` never raise.

**Comparing decoders.** Official test films and real encoders show few mistakes, because they use a
small part of a format. Each format here has a `make.py` or its like that writes valid files at
random and uses all of it, and says how to compare thousands more. That found nearly all mistakes.

- To choose which small films to check in: put hundreds of small mistakes into the decoder, one at a
  time, and take the films that notice all of them. A mistake that no film notices shows what the random
  films leave out.
- For damaged files: decode one twice, with other work in between, and compare.
- Judges are wrong too. ffmpeg differs from the standard in four places of AC-3
  ([which](../../tests/audio/README.md)); for VP8 and VP9 libvpx is right where ffmpeg differs. FreeType
  2.13.2 and fontTools have mistakes with rare fonts. libopus counts with 32 bits and differs for random packets;
  built with `double` it agrees.
- Where numbers have more than 16 bits, decoders differ, and that is no mistake.

**Measuring.** The film player shows a message for six seconds if there is no sound server: measure with one.
Cloud machines change their speed by a factor of two: take turns and keep the best of many.

**Files from strangers.** Hold every count and size against the file before memory is taken for it, and give
every loop an end. Unpack with a limit (`inflate.first`, `brotli.unpack(bytes, most)`).

**Through C** the readers of all sound formats together take minutes with `gcc -O3`; tables written as text and not
as lists save much of it.

**Films in OMG OS** are decoded by one process, because `workers.count()` ([std/workers.omg](../../std/workers.omg)) looks
for the line `Cpus_allowed_list` in `/proc/self/status`, which the kernel does not write. With that line H.264 films use all processors.

## What nobody has tried

- Any of it on a real computer with OMG OS; films there only in QEMU, whose clock says little about speed.
- Listening. Sound was compared as numbers, never heard from a loudspeaker or a headset.
- The film player on Windows and on ARM.

## What comes next, most useful first

1. The decision about H.265; what AV1 lacks.
2. The film player in the languages of the desktop, with help.
3. VP9 with 10 bits (films in HDR), VP8 and VP9 on several processors.
4. The upper half of HE-AAC: such files play, but dull. DTS. Chapters. Subtitles that are pictures.
5. Colour profiles of photos in the picture viewer; animated WebP and PNG beyond the first picture.
6. Ligatures for icon fonts, colour fonts, hinting.
