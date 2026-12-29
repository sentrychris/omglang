# OMG Films

Plays the films on your disk: MP4, MOV, Matroska (`.mkv`) and WebM files, and recordings of
television and camcorders (`.ts`, `.mts`, `.m2ts`), with sound, subtitles and chapters.

```sh
bin/omg --build tools/apps/films/films.omg omg-films
./omg-films                           # the window; open a film with Ctrl+O
./omg-films holiday.mkv               # play this one
./omg-films --full holiday.mkv        # on all of the screen
```

- **Pictures** in H.264, which is what cameras, phones and most files have, in MPEG-2, as
  much of television, and in VP8, VP9 and AV1, as films from the web, in the colours the film names, turned as the
  phone was held, in any size of the window.
- **Pictures in H.265** (HEVC), which iPhones and newer cameras write, only if somebody
  has built the program for them, because [patents](../../../docs/10-video.md#patents) cover
  it: `bin/omg --build tools/apps/films/hevc.omg omg-films-hevc`, beside `omg-films` or in
  `PATH`. Films with HDR are made fit for a usual screen.
- **Sound** in AAC, AC-3 and E-AC-3 (Dolby Digital), MP3, MP2, Opus, Vorbis, FLAC, Apple
  Lossless or not packed at all. More than two channels are mixed to two.
  The button with three lines has the other sound tracks of a film.
- **The high tones of HE-AAC**, which films with little room for sound have, only if somebody
  has built the program for them, for the same reason as with H.265:
  `bin/omg --build tools/audio/heaac.omg omg-sound-heaac`. Without it such films sound dull.
- **Subtitles** in the film, and those in files beside it that begin with its
  name: for `Holiday.mkv` the files `Holiday.srt`, `Holiday.en.srt`,
  `Holiday.de.ass`, `Holiday.vtt`. They are shown by themselves if the film
  speaks another language than the user and they are in the user's. Any other
  file can be dropped on the window. Bold, italic and coloured letters and places
  on the screen are kept, and there are four sizes.
- **Subtitles that are pictures**, as Blu-ray discs (PGS), DVDs (VobSub) and television (DVB)
  have them, in the film or, but for the last, beside it: `Holiday.sup`, `Holiday.idx` with `Holiday.sub`. They lie where
  the disc has them, also when the black borders of the film have been cut off, and go up
  when the buttons lie over the film. The four sizes are for them too, the colour is
  theirs.
- **Chapters** of Matroska and MP4 files: gaps in the time line, a menu with their names
  in the user's language if the film has it, and two keys. While the knob is dragged, the
  name of the chapter below it is shown.
- **The time line**: drag the knob to look for a place. The picture that is shown
  while you do is the last one before it that needs no others; let go, and the
  film goes on exactly there.
- **It remembers** where you stopped in the last hundred films, how loud it was
  and how large the subtitles were.

| Key | Does |
| --- | ---- |
| Space, K, a click | hold the film, and go on |
| Left, Right | five seconds back or on; with Shift a minute |
| J, L | ten seconds back or on |
| PageDown, PageUp | the next chapter, the one before; in the first three seconds of one PageUp goes to the one before it, later to its own beginning |
| Up, Down, the wheel | louder, quieter |
| M | mute |
| F, F11, two clicks | all of the screen, and back; Escape too |
| S | the next subtitles, or none |
| A | the next sound track |
| `.` and `,` | the next picture, and the one before |
| Home | the beginning |
| Ctrl+O, O | open a film |
| Q, Ctrl+Q | close the window |

On all of the screen the buttons and the pointer go away when the mouse has not
moved for two and a half seconds. The [desktop](../../desktop/README.md) does not
lock the screen while a film plays.

## How it works

Several processes, all of them this program:

- **One decodes** (`--pictures`, [`decode.omg`](decode.omg)) and sends the pictures
  through a pipe, so that the window goes on while a large one takes its time. From
  about 640x480 on it has help from a copy for each processor: for H.264 at most six, that
  [decode one picture each](../../../docs/10-video.md#on-several-processors), for AV1 at most twelve, that
  [build pieces of all pictures](../../../docs/10-video.md#av1-on-several-processors). It is told now and then
  where the film is. When its last pictures came out late it leaves out the next that no other one
  needs, until it has caught up, and when it is a second and a half late it goes on at the next one that
  needs no others. A file that brings it down does not take the window with it:
  the sound goes on.
- **The window** reads the file for itself, for the sound and the subtitles.
  [`engine.omg`](engine.omg) keeps all three together. The sound is the clock: where
  the film is, is how much has come out of the loudspeaker. It is written without
  gaps, with silence where the film has none. Without a loudspeaker the clock of
  the computer is taken. When nothing comes out for three seconds, the computer may
  only have too much to do: the film waits a moment and goes on with a new stream,
  up to three times, before it goes on without sound.
- **Up to three paint** (`--paint`, [`painters.omg`](painters.omg)), when the picture on the
  screen has more than 2.5 million pixels. To enlarge a picture and give it the colours of a
  screen takes one processor 24 to 36 ms at 3840x2160, and a film leaves 33 or 41 ms for all
  that there is to do. Each of them works out some rows, in memory that all of them see, and
  the window does its share. When one of them ends, the window goes on alone.
- **A large picture is copied once on its way**, by the process that decodes: into memory that the
  window and those who paint see too (six such places, [`decode.omg`](decode.omg)). They paint
  into memory that the window server sees (`win.loan()` of the [toolkit](../../ui/README.md)), and
  that goes to the screen from there when the film fills all of it. Where there is no such
  memory, as on Windows, pictures go through pipes and sockets.

| File | What is in it |
| ---- | ------------- |
| `films.omg` | the program |
| `pages.omg` | the window: buttons, menus, keys, all of the screen |
| `stage.omg` | the picture and the time line as widgets. A new picture goes to the window at once, not through the picture that the window keeps of itself |
| `letters.omg` | draws subtitles over a picture: letters, and pictures from discs |
| `engine.omg` | playing, without a window |
| `painters.omg` | from a decoded picture to the pixels on the screen, on several processors |
| `decode.omg` | the process that decodes, and the window's end of the pipe |
| `hevc.omg` | the same process for H.265, as a program of its own |
| `state.omg` | what is remembered: `films.json` in `~/.local/state/omg/films` |
| `tongues.omg`, `signs.omg` | names of languages, pictures for the buttons |

What reads the files is in [`tools/video`](../../../docs/10-video.md) and
[`tools/audio`](../../audio/README.md). `tools/video/play.omg` is a much simpler
player in one file, as an example.

## How fast

On a cloud machine with four processors (Xeon, 2.1 GHz), beside the desktop's window
server and its sound server, on all of a screen of 1920x1080, films of ten seconds with
30 pictures a second:

| Film | Pictures shown, of 300 | With one process that decodes | Seconds of processor time to decode it, and in the window |
| ---- | ---------------------- | ----------------------------- | -------------------------------------------------------- |
| 1280x720, easy to unpack | 297 | 295 | 5.0, 6.4 |
| 1280x720, hard | 297 | 242 | 7.6, 6.0 |
| 1920x1080, easy | 296 | 253 | 9.2, 4.2 |
| 1920x1080, hard | 297 | 165 | 16.3, 4.3 |

They are the films of the [guide to video](../../../docs/10-video.md#how-fast-it-is). A
smaller film takes the window longer, because it has to be made larger.

On OMG OS nobody has measured it on a real computer. In QEMU without the help of the
processor even small films lose pictures, and the clock says little there. What can be
counted are instructions: for a picture of 1280x720, shown in 1022x574, the programs need
232 million and the kernel 31 million, where each 8 bytes that it copies are one. So on
the same computer a film should need about an eighth more than on Linux with a kernel
that costs nothing.

## What is not there

- Films in VP9 with more colour than half as much each way (its profiles 1 and 3).
- VP8 and H.265 on more than one processor, and AV1 in 1920x1080 at full speed on fewer than three or
  four: see [how fast they are](../../../docs/10-video.md#how-fast-it-is).
- DTS, which some films from discs have for sound.
- Guessing the rows between those of a field: where something moves quickly in an interlaced film, its edges
  look like a comb.
- The rest of television and discs: program streams (`.mpg`, `.vob`), H.265 in a `.ts` file, MPEG-2 in
  4:2:2, teletext.
- The movements and shapes that SubStation can draw.
- Matroska files whose chapters say that parts of the film are played in another order: they are played
  from front to back. Chapters inside of chapters stand in one row with the others.
- Playlists, films from the network, discs.
- Decoding by the graphics card. On Windows, decoding on more than one processor.
- On Windows the window cannot fill the screen, and nobody has tried it there.

Tests: `tests/run.sh films` ([`tests/films/`](../../../tests/films/README.md)).
