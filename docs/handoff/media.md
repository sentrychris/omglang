# Handoff: films, music, sound, fonts and pictures

State of 29 December 2026. The guides say how things work: [films](../10-video.md),
[the film player](../../tools/apps/films/README.md), [music files](../../tools/audio/README.md),
[the music player](../../tools/apps/music/README.md), [the sound server](../../tools/desktop/sound/README.md),
[pictures and fonts](../../tools/draw/README.md). This page has what they do not say.

## What is there

| Part | Where | Suite |
| ---- | ----- | ----- |
| Films: H.264, VP8, VP9 (8 bits), AV1, and H.265 if somebody builds it; MP4, MOV, MKV, WebM; subtitles | `tools/video/`, `tools/apps/films/` | `video`, `films`, `h265` |
| Sound of films and songs: AAC-LC, AC-3, E-AC-3, MP3, Opus, Vorbis, FLAC, Apple Lossless, WAV, AIFF | `tools/audio/`, `tools/video/aac.omg` | `audio` |
| Music player | `tools/apps/music/` | `music` |
| Sound server | `tools/desktop/sound/` | `sound` |
| PNG, JPEG, GIF, WebP; a large JPEG at an eighth of its size (`jpeg.eighth`) | `tools/draw/image.omg` and beside it | `draw`, `pictures` |
| Fonts: TrueType, CFF, sliding weights, WOFF, WOFF2 | `tools/draw/font.omg`, `cff.omg`, `slide.omg`, `woff.omg` | `draw`, `archives` |

The film player, VP8, VP9 and AV1 came last. Everything
passed on Linux x86-64, and `os-system` plays a song and a film in OMG OS in QEMU.

If the recording is short, compare the two players' exit codes and sample
counts in `os-system` with the recording check. The players report what the
sound server acknowledged. The recording measures what came out of the
emulated card. Each boot has its own QEMU log.

The last picture can appear before playback ends. Films returns to its
window when it finishes. In `films` and `os-system`, wait for both the
final position and the Play button in the window outline before pressing F.

Both players have their texts in all 18 languages and a page of help. All of it is on `main`.

## H.265 and HEIC

`tools/video/h265*.omg`, `heic.omg` and `tools/draw/heif.omg` read films in H.265 and the photos of newer
phones. Patents on H.265 are licensed actively ([Patents](../10-video.md#patents)), so the owner of OMG
decided on 26 December 2026: the code is here, in files of its own, and **no build and no image of
OMG OS has it unless somebody turns it on**. Keep it so:

- nothing else may import `h265*.omg` or `heic.omg` (`heif.omg` only says what is in a file). The film
  player and the picture viewer start `omg-films-hevc` and `omg-pictures-heic`, programs of their
  own, if somebody has built them ([how](../10-video.md#decoding-h265));
- `tools/os/build_os.omg` and the release scripts do not name them;
- the suite `h265` builds them only to test them.

More than 20,000 films made at random are the same as from libde265 1.0.15, once that was repaired by
the standard in eight places, and 555 photos were compared with libheif 1.23.7
([tests/video/README.md](../../tests/video/README.md#h265)). Nobody has told the makers of libde265 about the
eight places. It refuses 4:2:2, 4:4:4, screen content and photos over 50 million pixels.

## AV1

[The guide](../10-video.md#decoding-av1) says what it can do. 120 films of three encoders are the same as from dav1d.
Since 29 December [several processors](../10-video.md#av1-on-several-processors) share a film, and pictures that no other one needs
are left out when it falls behind. What it lacks, most useful first:

1. **Films made at random**, which found nearly all mistakes in the other decoders. The parts that no film
   went through are listed in [tests/video/README.md](../../tests/video/README.md#av1).
2. **AVIF photos**: a picture of AV1 in a box like that of HEIC.
3. **Speed.** On one processor two thirds of the time is in the filters and in moving blocks. Where many share a
   film, the reader is the limit: 18 to 40 ms a picture for real films of 1920x1080. A picture with several tiles could be read by
   several, one tile each; few films have them.

Rules of the shared decoder, for whoever changes it (`av1team.omg`, and "several copies of the program" in `av1.omg`):

- All copies read all heads, and have to come to the same books: which places are free, which picture has
  which number, who builds the next band. Whatever changes these must not depend on who is faster. So all wait until the
  reader says that a picture is whole before they go on to the next, and after an error in one of them (`again`)
  all begin anew, with empty books and a number that the leader gives.
- A place that is given back rests until all pictures that were on their way then are finished: others may still read it.
- A copy that waits looks first whether it is still wanted (`go_on`), then into the socket.
- Look with `crew_test`: `./crew_test FOLDER 150 SEED` with several seeds at once, so that the computer is
  busy. A copy that waits forever is the usual mistake.

The licence of its makers' patents asks that its text goes with the program
([Patents](../10-video.md#patents)). It does, by decision of OMG's owner: `tools/video/AV1-PATENTS.txt`,
unchanged, on the disk of OMG OS, and in the archive of a release. Whatever else gets this decoder
and is given away needs the text as well.

## Traps

**Sound in QEMU.** The first boot in `os-system` records the mix through
`hda-output,use-timer=off` when the card offers it. QEMU 11 removed the
option. With the codec timer on, a late WAV writer can
lose a buffer after the card has read it. QEMU's `-trace hda_audio_overrun`
shows when. The recording must still contain at least 95% of each pattern
in order. The separate driver checks in `os-boot` use the default timer.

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

**A module's variable that holds a number** is read once by those who import the module, when they do so: `mover.number` is
always what it was then. Give it away with a proc. And nobody may write `module.x := ...`: that raises, `omg --check` does not
find it, and the check of the language server (`npm test` in `vscode/`) does.

**Names of procs** in `tools/video` should not repeat those in the list of `tests/video.sh` (`build`, `fetch`, `numbers`): the test
of their loops finds procs by name alone.

## What nobody has tried

- How fast films are on a real computer with OMG OS; it was only measured in QEMU, whose clock says little about speed.
- Listening. Sound was compared as numbers, never heard from a loudspeaker or a headset.
- The film player on Windows and on ARM.

## What comes next, most useful first

1. What AV1 lacks.
2. The film player in the languages of the desktop, with help.
3. VP9 with 10 bits (`tools/video/hdr.omg` has the light of HDR films already), VP8 and VP9 on several processors.
4. The upper half of HE-AAC: such files play, but dull. DTS. Chapters. Subtitles that are pictures.
5. Colour profiles of photos in the picture viewer; animated WebP and PNG beyond the first picture.
6. Ligatures for icon fonts, colour fonts, hinting.
