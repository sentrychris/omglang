# tools/audio: music files

Readers for the music files people have, in plain OMG, for the music player
and any other program:

```omg
;;;omg
import "tools/audio/audio.omg" as audio

alloc song := audio.open("song.flac", false)      # false: not music
alloc out := audio_open(song.rate, song.channels)
loop true {
    alloc pcm := song.read()                      # 16-bit numbers, left and right in turn
    if length(pcm) == 0 { break }
    alloc at := 0
    loop at < length(pcm) {
        at += audio_write(out, pcm, at)           # never waits: takes what there is room for
        sleep_ms(10)
    }
}
audio.close(song)
```

| File | What it reads |
| ---- | ------------- |
| `audio.omg` | any of them: `open(path, quick)`, `kind(song)`, `close(song)` |
| `mp2.omg` | MP2 and MP1, the sound of television, for [the films](../../docs/10-video.md); files of their own (`.mp2`) are not opened |
| `mp3.omg` | MP3: MPEG 1, 2 and 2.5, layer III, any rate and way to join channels, without the silence that encoders put in front |
| `flac.omg` | FLAC, 4 to 32 bits, up to eight channels |
| `ogg.omg`, with `vorbis.omg`, `opus.omg` (`silk.omg`, `celt.omg`, `odds.omg`) | Ogg Vorbis and Opus, also several songs one after the other in a file |
| `m4a.omg`, with `alac.omg` | MP4 files with AAC-LC or Apple Lossless, and bare AAC (`.aac`). The AAC decoder and the MP4 reader are those of the film player (`tools/video`) |
| `beside.omg`, `heaac.omg` | all of HE-AAC, if somebody has built the program for it: see below |
| `dolby.omg`, with `ac3.omg` | AC-3 and E-AC-3 (Dolby Digital, Dolby Digital Plus), as files and in films, any number of channels mixed to two as the file says it |
| `wav.omg` | WAV and AIFF: whole and floating point numbers, A-law and mu-law |
| `tags.omg` | title, artists, album, genre, year, number, cover, loudness: ID3, APE, the comments of FLAC, Vorbis and Opus, MP4, RIFF and AIFF |
| `packets.omg` | the sound track of a film, packet by packet (`tools/video/film.omg` hands them out) |
| `source.omg` | a file or a list of bytes, read in parts |
| `mix.omg` | more than two channels for two loudspeakers |
| `sums.omg`, `waves.omg` | sines, roots and the transform that several formats share |

A song has `rate`, `channels` (1 or 2), `total` and `at` in moments (one number
for each channel), `read()`, which gives the next piece and `[]` at the end,
and `seek(moment)`.

## Rules

- **Nothing in a file is to be believed.** Every size is held against what is
  there and every loop has an end. A broken place is played as silence or
  passed over; no reader raises for what is in a file.
- **Only `+ - * /`** in the arithmetic with fractions, and the sines and roots
  are worked out here. So all back ends give the same numbers, and tests keep
  sums of them.
- One minute of stereo takes 0.4 s (FLAC), 0.6 s (Apple Lossless), 0.7 s
  (Vorbis), 0.9 s (MP3, AAC) and 1.7 s (Opus) on one core of a Xeon with
  2.1 GHz. One minute of AC-3 with six channels takes 0.8 s, of E-AC-3 with two 0.6 s.
- One song with AAC at a time; of the others as many as wanted.
- Some of these formats are, or were, covered by patents:
  [what we found](../../docs/10-video.md#patents).

## What is not there

- The channels that E-AC-3 adds for seven loudspeakers and more: the six that every
  such file has are played, which hold all of the sound. Nor what E-AC-3 can say to take away the noise in front
  of sudden sounds.
- HE-AAC sounds muffled: its upper half of the pitches is made only by a program of its own, because
  [patents](../../docs/10-video.md#patents) cover it, and nothing here comes with that
  ([decision 69](../../docs/adr/0069-the-high-tones-of-he-aac-are-left-out-of-builds.md)).
  `bin/omg --build tools/audio/heaac.omg omg-sound-heaac` makes it; put it beside the player or into a folder of `PATH`.
  `beside.omg` starts it, and `kind(song)` says "HE-AAC" then. Tests: `tests/run.sh heaac`.
- Files in MP2 (films have it), WMA, APE, Musepack, WavPack, DSD, FLAC in Ogg, ADPCM in WAV files, and
  MP4 files in fragments.
- Of more than 16 bits the upper 16 are played.

Tests: `tests/run.sh audio`; `tests/audio/README.md` says with what the
readers were compared, and how to compare thousands of files more.
