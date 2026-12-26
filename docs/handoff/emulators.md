# Handoff: the emulators for Game Boy, Color and Advance

State of 2026-12-26. The code is `tools/gb` (cores, command `omggb`) and `tools/apps/gameboy`
(the program with a window). How exact they are, with every figure, what fails and what is
missing: [`tools/gb/ACCURACY.md`](../../tools/gb/ACCURACY.md). Read that first.

## What there is

- Pull request 175 (on main): faster cores, exact pictures and clocks, saves of all usual
  cartridges.
- The pull request this file comes with: the frame of the Super Game Boy, the link cable
  (`cable.omg`), going back in time (`history.omg`), patches (`patch.omg`: IPS, UPS, BPS),
  cheats (`cheats.omg`), mixing what flickers (`blend.omg`), the colours that a Color gives
  to old games, the first console's fault with the sprite table, moments within a line, and
  the program for the desktop. For the backlog: G42 is done, G41 is done but for the list
  under "What is missing".
- NOT in it: the program in 18 languages. Its texts are English. A version with translated
  texts was made before the link cable and the second window; it waits for the desktop in
  other languages to be on main, and then has to be made again from the texts of
  `tools/apps/gameboy` as described for every program there.

## Rules that others rely on

- `tools/rg35xxsp` (the handheld) uses `step_frame_opts`, the framebuffer and the audio
  buffers of both cores. Keep them as they are. Rewinding, patches, cheats, mixing and the
  colours for old games come into its menus with a commit of its own ("going back in a
  game"), which needs this pull request on main first.
- Saved states: the Game Boy writes version 5 and reads 3 and 4, the Advance writes 2 and
  reads 1. A new field goes to the end, with a new version. `tests/gb/verify.omg` checks it.
- `get_sram()` has the clock of the cartridge behind the memory (48 bytes for MBC3, 17 for
  HuC3), as other emulators keep it. EEPROM files from before December 2026 have the 8
  bytes of each block the other way round, and no file says which it is.

## Measuring speed

- On the handheld a picture may take 16.7 ms. It writes how long pictures take to
  `omgos/logs` on its card, and only that is a real figure. All else is an estimate.
- To compare two versions without it, count ARM instructions:

  ```sh
  bin/omg --emit-c tests/gb/run_rom.omg run.c
  clang -w -O3 --target=aarch64-linux-gnu -mcpu=cortex-a53 -static -o run.arm run.c -lm
  qemu-aarch64 -plugin libinsn.so -d plugin run.arm GAME 260 --play --raw
  ```

  Take the count of 200 pictures away and divide by 60. `libinsn.so` comes with QEMU's
  source (`tests/plugin`, later `tests/tcg/plugins`). Last figures: infinite-bobs 4.5 million a picture, apotris 5.5, varooom3d 13.7 (the heaviest
  free game). A Game Boy game needs 1 to 3% more than with pull request 175.
- Build with clang. gcc makes no jump table for the big loop and is much slower.

## Measuring accuracy

- `tests/run.sh gb gba gameboy` (under a minute) has all that needs no foreign file.
- `tests/gb/test_roms.py` runs the 6,130 test ROMs (35 s; must stay at 5,741 or more). A
  part of them alone can misread a digit, so only the whole run counts.
- `tests/gb/moments.omg` and `moments.txt`: 121 programs, one for each question about a moment
  within a line. Add one there before changing such a moment.
- [`tests/gb/beside/`](../../tests/gb/beside/README.md) plays games beside SameBoy and mGBA.

## Traps

- `cpu_run` of both cores: an inner loop, or a branch that only copies a value, makes the C
  compiler move work in front of every instruction. A proc that can call itself through
  others gets a stack check: `open_byte` once did, and every fetch became slower. Count
  instructions after each change there.
- The Advance core jumps over loops that only wait. Whatever such a loop can read that
  changes without an event has to set `idle_no`.
- HBlank DMA often writes the numbers for turned sprites into OAM on every line. Only a change
  of the other words may make the core sort the sprites again.
- An event at clock T counts for accesses from T on. SameBoy's happen after T, so its T is
  ours minus one.
- A change of speed takes some dots longer here than in SameBoy, on purpose: gambatte's tests
  say so.

## What is missing

- Advance: the exact clocks of the queue in front of the cartridge (232 of mGBA's timing tests
  fail for it), the port as a plain serial line, a cable to a Game Boy, sound of the music
  driver inside the BIOS (few games use it; `--bios` with a real file has it).
- Game Boy: cartridges with MBC6 and TAMA5, infrared, sounds of the Super Game Boy, more than
  two consoles at the cable; 389 test ROMs, listed by group in `ACCURACY.md`.
- The program reads ZIP files with a reader of its own. When `tools/gb/roms.omg` (from the
  handheld) is on main, one of the two should go.

## Never tried

- On the real handheld: anything of this pull request. Speed there is an estimate.
- The program for the desktop on a real computer with a real sound card; two computers joined
  by the cable (it was tried between programs on one computer).
- Any commercial game by the author of this part, and no such file may be committed. The
  handheld was played with a few, see its own handoff.
- Nobody blind has tried the program with the screen reader.

## What comes next

1. Play for an hour on the handheld with this version, look at the log, and save inside games.
2. Measure on the handheld what rewinding and mixing cost.
3. The program in all languages of the desktop.
4. The queue in front of the Advance's cartridge, only if a game shows that it matters.
