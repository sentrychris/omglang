# Tests of the music player

`tests/music.sh` builds and runs `music_test.omg`, which tests
[`tools/apps/music/`](../../tools/apps/music/README.md) without a window, as
the [toolkit's tests](../ui/README.md) do, and without a loudspeaker. Then it
runs the program itself.

- **What is heard.** `made.omg` writes songs that say in every moment which song
  they are and where in it, and has a loudspeaker that notes what it is given.
  So a test can tell whether a sample is missing, twice there or from another
  song: at the borders of songs, after a jump, with other rates, with files that
  are missing or broken, with a loudspeaker that goes away.
- **Somebody who gives any order** to the engine, 3,000 times: what is heard has to
  be what the engine says that is heard. And 5,000 messages without sense, as the
  player could get them over its socket.
- **Playlists, the library, looking through folders and covers**: names of any
  letters written and read again, 300 lists at random, files that come, change
  and go, a helper that dies in the middle.
- **The window**, with the keys and the mouse of a user: every page, search,
  menus, dragging, playlists, folders, a narrow window.
- **Somebody who presses anything** in it, 1,000 times, while files come and go
  and the sound does too. Every fourth time the window is compared with one
  that is drawn anew, its list with that of the engine, and at the end no song
  may be missing. For a longer hunt:

  ```sh
  bin/omg --build tests/music/music_test.omg music_test
  OMG_FONTS=tools/draw/fonts ./music_test FOLDER --random SEED STEPS
  OMG_FONTS=tools/draw/fonts ./music_test FOLDER --engine SEED STEPS
  ```

  Where omg builds through C, the suite builds without optimisation and passes
  `--quick`, which makes both shorter.
- **The process that plays** (Linux on x86-64), against the
  [sound server](../../tools/desktop/sound/README.md), which writes down what it
  hears: `pattern.omg` cuts a pattern into three songs, and it has to come out in
  one piece. Then orders from a terminal, a player that is killed, one that has
  nothing to do.
- **The program on the desktop's window server**: a second one brings the window
  of the first to the front. And on a display (Xvfb): it plays what it is given,
  and takes what a second one is given.

The readers of music files have tests of their own, in
[`tests/audio/`](../audio/README.md). The keys for music are tested with the
desktop's shell (`tests/run.sh desktop-shell`).
