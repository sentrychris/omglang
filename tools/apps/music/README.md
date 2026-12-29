# OMG Music

Plays the music in your folders: MP3, FLAC, Ogg Vorbis, Opus, M4A (AAC and
Apple Lossless), AAC, AC-3, WAV and AIFF.

```sh
bin/omg --build tools/apps/music/music.omg omg-music
./omg-music                           # the window
./omg-music Heroes/ more.mp3          # play a folder, files or a playlist
./omg-music --play Heroes/            # the same without a window
./omg-music --toggle                  # and --next, --previous, --pause, --status
```

- **Albums, artists, songs, folders** and what was **recently added**, from
  what the files say of themselves. It looks through the folder `Music` in
  the user's own, or those that you choose (File, "Folders with music..."),
  again every few minutes and with F5. Covers come from the files, or from
  a `cover.jpg` or `folder.png` beside them.
- **Search** with Ctrl+F: every word may be in the title, the artist or the
  album, and capitals and accents do not matter.
- **Next songs**, at the right: drag songs, albums and folders to where they
  shall be played, move them, take them out with Delete. A song that is
  opened with two clicks is played with the others of its page behind it.
- **Songs follow each other without a gap**, as on the record. Shuffle, and
  repeat all songs or one.
- **As loud as each other**: with "Every song alike" or "Every album alike"
  (Play, "Loudness"), songs that carry a value for it (ReplayGain, or that of
  Opus) are made louder or quieter.
- **Playlists** are `.m3u8` files in the folder `Playlists` of the first
  folder with music, with paths that are still right when all of it is
  moved, so other players can read them. Playlists of other programs
  (`.m3u`, `.m3u8`, `.pls`) are shown and played, but not changed.
- **It goes on when the window is closed**, unless you say otherwise in the
  menu "Play", and the next window shows what is played. What was played last
  is there again the next time, held at the same place in the song.
- **In 19 languages**. In Arabic and Hebrew all of the window is in the mirror,
  also the line of the song and the signs for the next and the one before,
  and the arrow keys go where they point.
- **Keys**: Space plays and holds, Ctrl+Left and Ctrl+Right go to another
  song, Shift+Left and Shift+Right ten seconds, Ctrl+Up and Ctrl+Down
  change the volume, Ctrl+1 to Ctrl+5 the page, Alt+Left goes back, Ctrl+L
  hides the next songs. The keys for music that keyboards have work in the
  [desktop](../../desktop/README.md) whatever window is in front.

It never changes, moves or deletes a file with music.

## How it works

Four processes, all of them this program:

- **One plays** (`--player`, [`player.omg`](player.omg)). It has the list, reads
  the files and gives the sound to the sound server a third of a second
  ahead. Windows and commands talk to it over a socket, in lines of JSON. So
  the music does not stop when the window is busy or closed, and a file that
  brings the player down does not take the window with it. It ends by itself
  two seconds after nobody wants anything of it any more. When the sound
  server does not answer or the loudspeaker stands still, it opens a new stream
  up to three times before it says so and holds the music: a computer that has
  too much to do looks just like that for a moment.
- **The window** ([`pages.omg`](pages.omg)) shows what the player says and what
  the library holds.
- **One looks through the folders** (`--look`, [`scan.omg`](scan.omg)) and ends.
  What it learned is kept in `songs.json`, so the next time only files are
  read that are new or have changed. A file that brings it down is passed over
  by the one that follows.
- **One for each cover** (`--cover`, [`covers.omg`](covers.omg)), two at a time.

On Windows there is no socket of this kind: there the window plays itself, and
the commands for a player that runs are not there. That has not been tried on
a real Windows yet.

It remembers things in `$XDG_STATE_HOME/omg/music`, which is
`~/.local/state/omg/music` (`%LOCALAPPDATA%\omg\music` on Windows):
`songs.json`, `list.json` and `now.json` (what is played), `window.json`.
`OMG_MUSIC_STATE` names another folder and `OMG_MUSIC_SOCKET` another socket.

Measured with 19,200 songs in 1,600 albums, built, on one core of a shared cloud
machine (December 2026): 0.24 seconds until the library is there, 3 ms for a
search, 0.16 seconds for the page with the albums. Looking through 88 files took
0.18 seconds the first time and 6 ms the second.

## Limits

- Songs in HE-AAC sound dull, unless there is a program called `omg-sound-heaac` beside the player or in `PATH`. It makes
  the upper half of their pitches, and OMG does not come with it because of [patents](../../../docs/10-video.md#patents):
  `bin/omg --build tools/audio/heaac.omg omg-sound-heaac`.
- No WMA, no MP2, no music from the network and no CDs.
- What files say of themselves cannot be changed here.
- Loudness is taken from the files, not measured.
- There is no equaliser, and songs are not faded into each other.
- A file that brings the player down stops the music: the window starts the
  player again, held at that song, and you go on with the next one.

## Files

| File | |
| ---- | - |
| [`music.omg`](music.omg) | the program and its commands |
| [`engine.omg`](engine.omg) | plays a list: what comes next, gaps, volume, the place in the song |
| [`player.omg`](player.omg) | the process that does it, and the other end of its socket |
| [`scan.omg`](scan.omg) | looks through folders |
| [`library.omg`](library.omg) | songs, albums, artists, search |
| [`lists.omg`](lists.omg) | playlists, and the order of names |
| [`covers.omg`](covers.omg) | covers of albums |
| [`pages.omg`](pages.omg) | the window |
| [`widgets.omg`](widgets.omg), [`signs.omg`](signs.omg) | tiles with covers, the time line, icons |

The readers of music files are in [`tools/audio/`](../../audio/README.md).

Tests: `tests/run.sh music` ([`tests/music/`](../../../tests/music/README.md)).
