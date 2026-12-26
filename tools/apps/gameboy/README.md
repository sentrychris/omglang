# OMG Boy

Plays games for the Game Boy, the Game Boy Color and the Game Boy Advance in a
window, with [the emulators of `tools/gb`](../../gb/README.md).

```sh
bin/omg --build tools/apps/gameboy/gameboy.omg omg-gameboy
./omg-gameboy                         # the games there are
./omg-gameboy puzzle.gba              # play this one
./omg-gameboy --full puzzle.gba       # on the whole screen
```

- **Your games** are shown side by side: those you played last with the picture
  where you left them, then those in the folder `Games` of your own or another
  that you choose, and two that come with the program. Files end with `.gb`,
  `.gbc`, `.sgb`, `.cgb`, `.gba`, `.agb` or `.mb`, or are ZIP files with one of these
  inside. The [file manager](../files/README.md) opens them with two clicks, and
  they can be dropped on the window.
- **It goes on where you stopped**, unless you say otherwise in the menu "Play" or
  have played on with the same save in another program since.
- **What a game saves** is beside it, as `puzzle.sav`, half a second after the game
  has finished writing it, and is the old one or the new one also when the power
  goes. Other emulators and the [handheld](../../rg35xxsp/README.md) use the same
  files. Where the folder cannot be written to, it is kept with the program's own
  things.
- **States**: nine places for each game (F5 saves, F8 loads, F6 shows all with
  their pictures), and as files. Ctrl+Z takes back the last one that was loaded.
- **Back in time**: hold R and the game runs backwards, or go back 10 seconds with
  Ctrl+Left. There are 48 MB for this: ten minutes and more for most games.
- **Faster**: hold Tab, or Ctrl+F; two, three or four times, or as fast as it goes.
- **Translations and other changes**: an IPS, UPS or BPS file with the name of the
  game beside it is put on when the game is opened. The game on the disk is not
  changed. UPS and BPS files say which game they are for, and are not put on
  another one.
- **Cheats** (Ctrl+H): codes of GameShark and Game Genie for the Game Boy, of
  GameShark, Action Replay, CodeBreaker and Xploder for the Advance. Type them, or
  open a file with codes; one with the name of the game (`puzzle.cht`, as RetroArch
  has them) is found by itself. A code that is not understood says why. What codes
  do stays in the save of the game, and with some codes a save cannot be used any
  more: keep a copy.
- **Colours**: a game without colours can be shown grey, green as on the first
  Game Boy, in the colours it has for a Super Game Boy, or in those that a Game Boy
  Color gives it (menu "View").
- **Frames**: some old games draw one around the picture for a Super Game Boy. When
  the game that runs has sent one, the menu "View" can show it.
- **What flickers**: many games show shadows or shields in every other picture only,
  because the slow screens of the consoles made them half transparent. They are
  mixed here too ("What flickers" in the menu "View"); the rest stays sharp. All
  pictures can be mixed with the one before, or none.
- **Two players** ("Two players" in the menu "Play"): a second window with the same
  game, and a link cable between the two, for trading and playing against each other.
  Another game can be opened in either of them, for example the second colour of a pair,
  as long as both are for the Advance or neither is. The second player has a save of
  their own beside the game, `puzzle.sa2`, which begins as a copy of `puzzle.sav`. Both
  can play in the first window with one keyboard (below), or each in a window. The two
  consoles run in step, so pausing one makes the other wait. Meanwhile there is no going
  back in time, no fast forward and no loading of states, since the other one would not
  take part. States can be saved.
- **Full screen** with F11 or two clicks. The menus come when the pointer is at the
  upper edge.
- **Keys**, which can be changed (Ctrl+K), two for each button:

| Console | Key | | Program | Key |
| - | - | - | - | - |
| the cross | the arrows | | pause | Space |
| A, B | X, Z | | next picture, while it is paused | . |
| L, R | A, S | | fast forward | Tab |
| Start | Enter | | back in time | R |
| Select | Backspace | | louder, quieter, mute | Ctrl+Up, Ctrl+Down, Ctrl+M |

The second player of two has these in the first window, and the usual ones in the
second: I, K, J, L are the cross, O and U are A and B, 7 and 9 are L and R, P is Start
and 0 is Select. They can be changed too.

It never changes a game on the disk, and it does not look for games on the network.

## How it works

- **When a picture is due** says the clock of the computer: 59.73 in a second. The
  sound pulls that by up to half a percent, because no two clocks are the same, so
  that there are always about 60 ms of sound under way. When it runs dry all the
  same, there are 20 ms more from then on. A computer that is too slow leaves out
  pictures, not the game's time.
- **Going back** needs a saved state for every fifth picture. Of each only what
  differs from the one after it is kept
  ([`tools/gb/history.omg`](../../gb/history.omg)): about 1 of 420 KB for a game of
  the Advance, in 0.2 ms.
- **The picture** is enlarged with sharp edges, only where it has changed, and goes
  to the window without being drawn into it first.
- **The second window** is the same program once more. The two talk through a socket that
  only the same user can reach (on Windows a port of this computer), and the second one
  has to show a key that it was given in its environment. What they say to each other,
  and why nothing gets lost however slow one of them is, is described with
  [the cable](../../gb/README.md) of the emulators.
- What it remembers is in `$XDG_STATE_HOME/omg/gameboy`, which is
  `~/.local/state/omg/gameboy` (`%LOCALAPPDATA%\omg\gameboy` on Windows):
  `settings.json`, `games.json`, and a folder for each game, whose name comes from
  what is in the game. `OMG_GAMEBOY_STATE` names another one.

Measured on one core of a shared cloud machine (December 2026, on the desktop's own
window server): HYPER STAR ADVANCE at 59.7 pictures a second takes 23 % of the core
in the usual window and 50 % on a screen of 1920 x 1080, half of which is
the way of the picture to the window server.

## Limits

- No game pads yet: only the keyboard.
- Two players only, and both at this computer. Four Advances at one cable are not there.
- No sound effects of the Super Game Boy.
- An IPS file does not say which game it is for, and neither does a saved state from
  a file: one of another game stops this one, and Ctrl+Z brings it back.
- What the emulators themselves cannot do is in
  [`ACCURACY.md`](../../gb/ACCURACY.md).
- On Windows it has only been built, not tried. There a button whose key is down
  when the window loses the keyboard stays down until the key is pushed again.

## Files

| File | |
| ---- | - |
| [`gameboy.omg`](gameboy.omg) | the program |
| [`pages.omg`](pages.omg) | the window, its menus and dialogs |
| [`engine.omg`](engine.omg) | when a picture is due, sound, saves, states, back in time |
| [`machine.omg`](machine.omg) | the two emulators as one console |
| [`cartridge.omg`](cartridge.omg) | reads games, also out of ZIP files, and puts changes on |
| [`keep.omg`](keep.omg) | what the program remembers |
| [`keys.omg`](keys.omg) | which key is which button, and the dialog for that |
| [`second.omg`](second.omg) | the window for a second player |
| [`screen.omg`](screen.omg) | the picture, and how the window is divided |

Tests: `tests/run.sh gameboy`, see [`tests/gameboy/`](../../../tests/gameboy/README.md).
