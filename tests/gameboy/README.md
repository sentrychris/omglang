# Tests of the program for Game Boy games

`tests/gameboy.sh` builds and runs `gameboy_test.omg`, which tests
[`tools/apps/gameboy/`](../../tools/apps/gameboy/README.md) without a window, as
the [toolkit's tests](../ui/README.md) do, and without a loudspeaker. Then it runs
the program itself. The emulators have tests of their own: `tests/run.sh gb gba`.

- **A game made for this** (`made.omg`): it counts its pictures, colours the screen by
  the buttons that are down, plays a tone of 440 Hz, and writes into the battery's
  memory once for A and all the time for B. So a test can tell which picture it is at,
  and what it has saved.
- **Patches** in both directions, all kinds of steps, and 600 broken ones.
- **Reading games**: ZIP files, patches beside them that fit or do not, files that are
  none.
- **Time and sound**, with a clock and a loudspeaker of the test's own: 59.7 pictures a
  second whether the loudspeaker is a little fast or slow, without a gap; a computer
  that stops for a moment; faster and backwards; a loudspeaker that goes away or
  stands still.
- **Saves**: when they go to the disk, a folder that cannot be written to, going on
  where it was and when not, states and taking them back.
- **The window**, with the keys and the mouse of a user, and **somebody who presses
  anything** in it, 1,000 times. Every fourth time the window is compared with one that is
  drawn anew. For a longer hunt:

  ```sh
  bin/omg --build tests/gameboy/gameboy_test.omg gameboy_test
  OMG_FONTS=tools/draw/fonts ./gameboy_test FOLDER --random SEED STEPS
  ```

  Where omg builds through C, the suite builds without optimisation and passes
  `--quick`, which makes this shorter.
- **Two players**, with another player made for the test: the time of both, a game for
  another console, one that waits, goes away or talks nonsense, the save of the second one,
  and what cannot be done meanwhile.
- **The program on the desktop's window server** (Linux on x86-64), by a script
  (`play.script`): keys, the whole screen, a state, the list, and a game that is opened
  from the file manager. Then the save beside the game is read, and what the
  [sound server](../../tools/desktop/sound/README.md) has heard. `two.script` opens the
  window for a second player, and a game made for two shows in each window which
  buttons are down in the other.
