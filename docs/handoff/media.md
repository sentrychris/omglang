# Handoff: films, music, sound, fonts and pictures

State of 29 December 2026. The guides say how things work: [films](../10-video.md),
[the film player](../../tools/apps/films/README.md), [music files](../../tools/audio/README.md),
[the music player](../../tools/apps/music/README.md), [the sound server](../../tools/desktop/sound/README.md),
[pictures and fonts](../../tools/draw/README.md). This page has what they do not say.

## What is there

| Part | Where | Suite |
| ---- | ----- | ----- |
| Films: H.264, also interlaced, MPEG-2, MPEG-1, VP8, VP9, AV1, and H.265 if somebody builds it; MP4, MOV, MKV, WebM, `.ts`, `.mts`, `.m2ts`; chapters; subtitles, also those of DVD, Blu-ray and television | `tools/video/`, `tools/apps/films/` | `video`, `films`, `h265` |
| Sound of films and songs: AAC-LC, AC-3, E-AC-3, MP3, MP2 (in films), Opus, Vorbis, FLAC, Apple Lossless, WAV, AIFF, and HE-AAC if somebody builds it | `tools/audio/`, `tools/video/aac.omg`, `heaac.omg` | `audio`, `heaac` |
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

Both players have their texts in all 18 languages and a page of help.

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

## HE-AAC

`tools/video/heaac.omg` with `sbr.omg`, `sbrtables.omg` and `ps.omg` makes the high tones of HE-AAC and the two channels of its version 2.
It is **in no build by default** either, by [decision 69](../adr/0069-the-high-tones-of-he-aac-are-left-out-of-builds.md). The coordinator of the agents decided that
on 29 December 2026; the owner of OMG has not, and can still choose to include it. The players start `omg-sound-heaac` (`tools/audio/heaac.omg`)
through `tools/audio/beside.omg` if it is there. The suite `heaac` builds it, and looks that nothing else imports the four files.

- It was compared with ffmpeg 6.1, changed in twelve places, and with Fraunhofer's fdk-aac 2.0.2
  ([which places, and how to do it again](../../tests/video/README.md#he-aac)). Nobody has told the makers of ffmpeg.
- It lacks blocks of 960 moments (digital radio), and the "low power" way to do it, which is only a cheaper way to do the same.
- Files say in three ways that they have an upper half, and one of them is not to say it: then the first packet is looked at
  (`aac.has_upper`), but only if the rate is 24000 or less.

## Films of camcorders and television

`ts.omg` reads the pieces of 188 bytes, `streams.omg` makes packets of pictures and sound out of them, `mpeg2.omg` and
`mp2.omg` decode what is in them, and H.264 has pictures of two fields and rows of both kinds.
[The guide](../10-video.md) says what it can do.

- **What was compared:** [tests/video/README.md](../../tests/video/README.md) has the numbers. 169 of the 195 official
  films for H.264 are the same as from ffmpeg; the other 26 are refused by name (4:2:2, more than 8 bits, and what
  no camera writes).
- **ffmpeg as a judge of fields:** always with `-threads 1`; with several it gives other pictures each time. Version 6.1.1 is
  also wrong where the second field of a B picture is guessed from the first field of the same picture: it
  reads what was there before. `tests/video/fields/make.py` leaves that case out. Nobody has told its makers.
- **MPEG-2 has no exact result:** the standard allows several ways to turn numbers into samples. So the transform was measured
  by itself (`tests/video/mpeg2/exact.py`), and all the rest against an ffmpeg with our transform in it, repaired in three places.
  [What was compared with what](../../tests/video/README.md#mpeg-2-and-mpeg-1) says how far each of these goes.
- **A recording has no end and no table.** The length comes from the clocks in it, piece by piece where recordings were
  joined, and a jump looks for the next place that it can begin at. Packets are given out only when the next
  one shows that they are whole; where a piece is missing, what was there is given out first (`sure` in `streams.omg`).
- **A time counts only if the next one fits to it** (`when`, `lonely` and `follows` in `ts.omg`): in the row, when the file is
  surveyed, and when a place is searched for a jump. A jump of the clock that nobody knew becomes a new part
  (`jumped`), whichever row meets it first.
- **The window and the decoder each have the file open.** They survey it alike, but a cut that was too short for the survey
  (the guide says how short) is noticed by each when it gets there. Who jumps to a place behind it in the second or two
  in between can have sound and picture apart by as much, until both have passed it. Nobody has seen that; it follows from
  the code. To repair it, `engine.omg` could send its `parts` along with a jump.
- **The window reads sound and subtitles itself**, so what is slow there makes it stand still. That is why there are limits for
  everything that a file can ask for: `PATIENCE` in `engine.omg`, `MOST_ROWS` and `MOST_CHANGES` in `ts.omg`, `MOST_WORDS` in
  `streams.omg`, `MOST_PLACES` and `MOST_WORK` in `drawn.omg`, `MOST_PIXELS` in `letters.omg`.
- **Subtitles may come long before their sound.** The player reads on until it has sound again, up to a limit (`FAR` in `engine.omg`).
- **A helper of the H.264 team that can no longer reach another one ends itself** (`exit(0)`). The leader sees that it is gone and
  goes on alone. If it reported an error instead, the film would be called broken.
- Procs in `mpeg2.omg` begin with `m2_`, so that `certain.omg` does not mix them up with those of other decoders.

## AV1

[The guide](../10-video.md#decoding-av1) says what it can do. 120 films of three encoders and 23,500 made at random are the same as from dav1d.
Since 29 December [several processors](../10-video.md#av1-on-several-processors) share a film, and pictures that no other one needs
are left out when it falls behind. Photos are pictures of AV1, too: AVIF (`avif.omg`). What it lacks is
**speed.** On one processor two thirds of the time is in the filters and in moving blocks. Where many share a
film, the reader is the limit: 18 to 40 ms a picture for real films of 1920x1080. A picture with several tiles could be read by
several, one tile each; few films have them.

Rules of the shared decoder, for whoever changes it (`readers.omg`, `av1team.omg`, and "several copies of the program" in `av1.omg`):

- All copies read all heads, and have to come to the same books: which places are free, which picture has
  which number, who builds the next band. Whatever changes these must not depend on who is faster. So all wait until the
  reader says that a picture is whole before they go on to the next, and after an error in one of them (`again`)
  all begin anew, with empty books and a number that the leader gives.
- In VP9 the places of pictures are those that the player holds, too, which only the leader knows. So it says for each
  picture which place it gets (`together` in `vp9.omg`), and the others follow.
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
find it, and the check of the language server (`tests/run.sh lsp`) does.

**Names of procs** in `tools/video` should not repeat those in the list of `tests/video.sh` (`build`, `fetch`, `numbers`): the test
of their loops finds procs by name alone.

## What nobody has tried

- How fast films are on a real computer with OMG OS; it was only measured in QEMU, whose clock says little about speed.
- Listening. Sound was compared as numbers, never heard from a loudspeaker or a headset.
- The film player on Windows and on ARM.

## What comes next, most useful first

1. Rows between those of a field that are guessed (deinterlacing): interlaced films show combs at edges that move.
2. DTS. VP8, H.265 and MPEG-2 on several processors.
3. The rest of television and discs: program streams (`.mpg`, `.vob`), H.265 in `.ts` files, MPEG-2 in 4:2:2 (studio
   camcorders), teletext. Files in MP2 for the music player: `mp2.omg` is there, `audio.omg` does not ask it.
4. The file manager calls a recording that ends in `.ts` a "TypeScript program" in its list, which goes by names; it opens it as a film.
5. Matroska files whose chapters are to be played in another order.
6. Colour profiles of photos in the picture viewer; animated WebP and PNG beyond the first picture.
7. Ligatures for icon fonts, colour fonts, hinting.
