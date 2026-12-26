# How exact the emulators are

What `core.omg` (Game Boy, Game Boy Color) and `gba_core.omg` (Game Boy
Advance) were tested with, what passes, and what is known to be wrong or
missing. All figures are from 2026-12-26. Apart from the speed, no
commercial game was used for them, and none of this was compared with a real
console by us: the test ROMs carry the answers their authors measured on
consoles, and the free games were compared with two other emulators,
[SameBoy](https://sameboy.github.io/) and [mGBA](https://mgba.io/).

## Speed

On an Anbernic RG35XXSP (one Cortex-A53 at 1416 MHz, the cores through C with
`clang -O3`, commit cba84b1, with sound) a picture may take 16.7 ms:

| | On average | At most |
| - | ---------: | ------: |
| a large commercial GBA game | 4.7 to 5.2 ms | 9.6 ms |
| Hyper Star Advance (GBA, from this repository) | 3.5 ms | 4.2 ms |
| a large commercial Game Boy Color game | 2.6 to 3.1 ms | 4.3 ms |

The averages are those of stretches of 600 pictures at normal speed.
Commit e49c7e8 was played for some minutes in other places of the same two
games: 5.6 to 7.0 ms and 2.8 to 3.1 ms, and no picture came late.

## Test ROMs: Game Boy and Game Boy Color

The [collection of c-sp](https://github.com/c-sp/game-boy-test-roms), run by

```sh
CC_FLAGS=-O2 tests/gb/test_roms.py path/to/the/unpacked/collection
```

The models are the first Game Boy (DMG, chip C) and the Game Boy Color
(CGB, chip C). Tests for other models only are not counted.

| Tests | Passed | Of | What fails |
| ----- | -----: | -: | ---------- |
| mooneye, Game Boy | 94 | 94 | |
| mooneye, Game Boy Color | 82 | 86 | what registers hold right after the start; bits of registers that do nothing |
| blargg: cpu_instrs, instr_timing, mem_timing 1 and 2, halt_bug, interrupt_time | 22 | 22 | |
| blargg: dmg_sound, cgb_sound | 24 | 24 | |
| blargg: oam_bug | 7 | 8 | 7-timing_effect, the exact moments of the fault that spoils the sprite table |
| dmg-acid2, cgb-acid2, cgb-acid-hell | 3 | 3 | |
| mealybug-tearoom, Game Boy | 17 | 24 | registers changed in the middle of a line, at most 3 of 100 dots |
| gbmicrotest | 480 | 513 | |
| gambatte, Game Boy | 1808 | 1873 | |
| gambatte, Game Boy Color | 3101 | 3349 | copying between lines (HDMA) at the moment the processor sleeps or changes speed; a picture that starts an odd number of dots off after a change of speed |
| gambatte, old cartridge in a Game Boy Color | 3 | 3 | |
| same-suite | 55 | 78 | channel 4 read out while it runs (chips differ here too) |
| AGE | 35 | 41 | interrupts and channel 2 right after a change of speed; LCDC changed in the middle of a line |
| mbc3-tester, rtc3test | 4 | 4 | |
| scribbltests, turtle-tests, little-things | 5 | 6 | telling LYs: buttons reach the game between two pictures |
| bully, strikethrough | 1 | 2 | bully wants random memory at the start, ours is all zero |
| **All** | **5741** | **6130** | |

Where SameBoy and a test that was measured on consoles say different things, ours
follows the test.

## Moments within a line

`tests/gb/moments.omg` writes 121 small programs that read or write one register, the
sprite table, the video memory or the palettes at every moment of a line, start a DMA
there, change the speed, or change what is drawn. Their results, in numbers or as
pictures, stand in `tests/gb/moments.txt`. 117 are the same as in SameBoy. The other
four are remarks there: STAT in line 153 at double speed, tall sprites on the Color,
and a window that is switched off before its first tile, where we go by tests from
consoles. `tests/run.sh gb` runs them whole, in small steps, and with a saved state in
the middle, and expects the same each time.

## Test ROMs: Game Boy Advance

[jsmolka's gba-tests](https://github.com/jsmolka/gba-tests): `arm`, `thumb`,
`memory`, `bios`, `nes`, and the ones for saves (`none`, `sram`, `flash64`,
`flash128`) pass. `unsafe` stops at its second test, by our choice: it reads past
the end of its own file and expects what a console shows without a chip there.
Ours does that for files as large as a chip, and gives zeros behind others,
because homebrew relies on the empty memory of the cartridges it was made on.

[mGBA's suite](https://github.com/mgba-emu/suite), failures counted from what
it writes to its save memory, next to those of mGBA 0.10.2 in the same tests:

| Group | Ours | mGBA |
| ----- | ---: | ---: |
| Memory | 0 | 6 |
| I/O registers | 0 | 10 |
| Timing | 232 | 252 |
| Timer count-up | 12 | 297 |
| Timer interrupts | 0 | 20 |
| Shifter | 0 | 0 |
| Carry | 0 | 0 |
| Multiply long | 20 | 20 |
| BIOS math | 0 | 24 |
| DMA | 0 | 16 |
| Serial registers | 0 | 64 |
| Serial timing | 0 | 4 |
| Others | 8 | 9 |

Its seven video tests hold pictures of what a console draws. Ours were compared
with them dot by dot, and so were mGBA's:

| Test | Ours | mGBA |
| ---- | ---- | ---- |
| Basic Mode 3, Basic Mode 4, Degenerate OBJ transforms | the same | the same |
| Layer toggle | the same | 1 line differs |
| Layer toggle 2 | 8 dots of one line differ | 11 lines differ |
| OAM Update Delay | the same | 2 lines differ |
| Window offscreen reset | the same | the upper half differs |

What is left in the timing group is the queue in front of the cartridge
(prefetch): the time it saves is taken off the instruction that lets it run
ahead, not off the ones that follow and find their code there.

## Free games beside other emulators

The games of the [Homebrew Hub](https://hh.gbdev.io/) were played for 600
pictures with the same buttons pressed at the same moments, and the pictures
60, 200, 400 and 600 compared. A game counts when all four are the same in at
least 99 of 100 dots, give or take a few steps of brightness.

| | The same | Of | Beside |
| - | -------: | -: | ------ |
| Game Boy and Game Boy Color | 932 | 940 | SameBoy |
| Game Boy Advance | 179 | 209 | mGBA |

Then with random buttons ([`tests/gb/beside`](../../tests/gb/beside/README.md) has the
programs for it), a new choice every 8 pictures at the same clock, and every dot
counted that is more than three steps of 31 off (Game Boy) or more than one (Advance):

| | The same | Of | Beside |
| - | -------: | -: | ------ |
| Game Boy and Color: 780 pictures with two rows of buttons, 26 compared | 931 | 940 | SameBoy |
| Advance: 1,800 pictures, 30 compared | 119 | 209 | mGBA |
| Advance: 1,200 pictures, other buttons, 20 compared | 135 | 209 | mGBA |

The nine Game Boy games that differ: three (`dunked-pooper`, `pie-crust-v1-0`, `stalker`)
change the speed, which takes some dots longer here, as gambatte's tests say, and then draw
other random numbers or change a line at another moment; three (`beberg`, `brainfox`,
`brylknol`) show what is in memory at the start, or are damaged files; in `a-p-a` SameBoy
copies a second block in one line when an interrupt comes, which we take for a mistake;
in `madpews-battlegrounds` it shows white after STOP where ours keeps the picture; and
in `roboto-demo` 8 dots differ where a DMA begins.

The GBA games part more often, because the clocks of the two emulators do: one picture
more or less while a game loads gives it other random numbers. In 25 of the 90 that
differed at least 98 of 100 pictures were found again in mGBA, up to 12 pictures
earlier or later. We looked at the place where they part in 59 of the 90 and in the eight
that differed only in the second run, and saw nothing drawn wrongly. Four were traced to their cause:
`toadally-awesome` stores words to the save memory, of which a console keeps one byte and
mGBA four; `auntflora` asks for a register that only mGBA has; in
`glitchcauldron_ambushed` mGBA draws a mosaic beyond the edge of a sprite; and
`thedarknessuser_spelunky-gba` takes a button from its 60th picture on, which came one
picture earlier here. `gbamicrojam23` and `varooom3d` write how sprites are
turned after every line, which shows one line later here than in mGBA, as in the console's
picture of the test "OAM Update Delay" above. That is what looking can tell, not a proof.

Long plays: 111 Game Boy games ran for 70,000 pictures (20 minutes) and 35 GBA
games for 18,000 (5 minutes) without stopping, which is past the moment when a
count of clocks no longer fits into 32 bits. Seven of the Game Boy games were
compared with SameBoy at the picture 62,000 and showed the same.

**Games known to be hard.** Some games need something that emulators often do not
have. We have none of these games, so we wrote small programs that do what is written
about them:

- From the gbdev wiki's list of games that are
  [tricky to emulate](https://gbdev.gg8.se/wiki/articles/Tricky-to-emulate_games):
  Daiku no Gen-san and Tokyo Disneyland - Fantasy Tour read save memory that is
  switched off, and find what moved on its lines before. That was missing. All 23 ways
  to read there now give the same as in SameBoy, from ROM and from RAM, at both
  speeds. What the others on the list need is checked by the test ROMs above, as far as we
  can tell, but for the chip of Game de Hakken!! Tamagotchi - Osutchi to Mesutchi
  (TAMA5), which is missing.
- What mGBA's author
  [found in 2020](https://mgba.io/2020/01/25/infinite-loop-holy-grail/): Hello
  Kitty Collection - Miracle Fashion Maker and Sonic Pinball Party wait in a loop for
  what a DMA leaves behind. The value was there, but the emulator took the loop for one
  that only waits and jumped over the moment. Now it does not.
- The sleep that many GBA games have in their menus stops everything but the buttons.
  It was the same as waiting for an interrupt before, so a game could wake up again
  at once. Holding a button asked for the buttons' interrupt again with every
  picture; now only pressing it does.

**The calls of the GBA's BIOS** are our own code. The registers that copying and
unpacking leave behind are the same as in mGBA (21 calls compared), whose list of
changes has a report of a game that went on with them. How a sprite or a background
is turned is counted with 14 bits, cut off; mGBA rounds otherwise, by 1 of 256 at
most. That comes from what is known of the BIOS, not from a console. 53,000 random
calls with interrupts in the middle of them, whose handlers make calls of their own
and are interrupted themselves, gave the same as without interrupts.

The BIOS also has a music driver (0x1A to 0x1E, 0x20 to 0x24 and 0x28 to 0x2A). Ours
is silent: a game that uses it goes on without that sound. Nearly every game
[brings its own](https://loveemu.github.io/vgmdocs/Summary_of_GBA_Standard_Sound_Driver_MusicPlayer2000.html);
one that is known to use the BIOS's is [Phantasy Star Collection, in its
opening](https://sourceforge.net/p/vbam/patches/67). With a file of the real BIOS
(`omggb --bios`) it is there.

**Programs for the link cable** (`.mb`), which a console without a cartridge
gets from another one, start in the work memory. Four of the 209 free games are made that way
and look the same as when they are started as cartridges.

The sound of 117 Game Boy games was compared with SameBoy's as well: 109 are
close.

The sound of the 209 Game Boy Advance games was compared with mGBA's, each half
second on its own. Of the 156 that make a sound, 113 have a middle correlation
above 0.95. The ones below that we looked at played the same sounds at other
moments. In a few games mGBA puts out other volumes where ours follows the
description of the hardware.

Random notes on the four channels that come from the Game Boy, 200 seconds for
each, were compared with mGBA too. Volume, length and noise agree. So does the
wave, except after its two halves were played in a row: mGBA then has the memory
turned, ours has not. The sweep differs where mGBA lets a channel go on after its
length has run out, and where it changes the frequency though the shift is 0.
Which tones a real console makes in these cases we have not heard.

## Cartridges and saves

The chips were compared by sending the same random orders to them in both
emulators and comparing every answer.

| Cartridge | State |
| --------- | ----- |
| No chip, MBC1, MBC2, MBC3 with clock, MBC5 with rumble | work, no differences found |
| MBC1 and MMM01 with several games | work, no differences found |
| MBC7 (tilt) | works; follows the memory chip's data sheet where SameBoy does not |
| HuC1, HuC3 with clock | work; infrared sees nothing |
| Game Boy Camera | registers and memory work; there is no lens, photos come out white |
| MBC6, TAMA5, chips of pirated cartridges | **missing** |
| GBA: SRAM, flash 64 and 128 KB, EEPROM 512 bytes and 8 KB | work, no differences found |
| GBA: clock, light, gyro, tilt, rumble | work; the clock differs from mGBA in the PM flag of the 12-hour mode |
| GBA: NES Classics | work with their EEPROM (tested by jsmolka's `nes` and our own checks) |
| GBA: e-Reader, Play-Yan, wireless adapter | **missing** |

What kind of save memory a GBA game has is guessed from a text in the ROM and
corrected by the first thing the game does with it.

The files are the ones other emulators read: the clock stands behind the
memory (48 bytes for MBC3, 17 for HuC3), and an EEPROM is kept with the first
byte of each block first. **OMG versions before this one wrote the 8 bytes of
an EEPROM block the other way round**; such a `.sav` has to be started anew
or turned round. Flash and SRAM saves are not affected.

Small games of our own, one for each of 19 kinds of save memory (Game Boy with
MBC1, MBC2, MBC3 without and with its clock, MBC5, MBC7, HuC1 and the camera; GBA
with SRAM, both sizes of flash and of EEPROM, the clock), save when a button is
pressed. In the emulated handheld ([`tools/rg35xxsp`](../rg35xxsp/README.md)) each
was saved, switched off, started again, and saved once more: what they found was
right every time, in both of its systems. The writes to its card were
recorded, and the card was looked at as it would be if the power had gone after any single one
of them: in all 5,818 cases every game had a whole save, never one older than the last
that was finished. No save made inside of a commercial game was looked at.

A clock that shows a year before 2020 (Game Boy) or 2000 (GBA) is taken for
one that was never set, and the game's clock then runs on from the saved time.

Save states were made at odd moments, loaded into a fresh emulator and played
on: no difference in 180 of 180 for the pictures of the GBA (its sound is not
kept to the last bit), one in 354 for the Game Boy.

## Damaged files

`tests/gb/broken.omg` changes bytes of ROMs, saves and saved states, or cuts
them short, and plays on. More than 25,000 such files, made from the games
above, raise no error in either core; the three faults they found are mended.
It also writes any value to any register and memory while a game runs: 3,600
rounds without an error. `tests/run.sh gba` runs 60 rounds of all that.
A saved state of the Game Boy carries a checksum and is refused when
it does not fit.

## Random programs for the GBA's processor

30,300 programs of 24 blocks of random ARM and THUMB code each, copied to RAM,
changed and run again, end with the same registers and memory as in mGBA
0.10.2; 6,300 of them while a timer interrupts all the time. Three things were
left out, because the two differ and ours follows ARM's description or
jsmolka's tests: the carry after an ARM multiplication (ARM gives it no
meaning; ours leaves it alone), the overflow flag of `NEG 0x80000000`, and a
block store with writeback whose base is in the list, but not first. One fault
was found and mended: an addition with an operand shifted by 31 could stop the
emulator.

`tests/gb/random_code.omg SEED ROUNDS` makes such programs, too, and compares
the fast path of the processor with single steps. It needs no other emulator
and is part of `tests/run.sh gba`.

## Random screens for the Game Boy

Random tiles, sprites, windows and scrolling, compared with SameBoy, every dot:

| | The same | Of |
| - | -------: | -: |
| Still pictures, Game Boy Color | 1000 | 1000 |
| Still pictures, Game Boy | 1000 | 1000 |
| Three registers changed after each line, Game Boy Color | 962 | 1000 |
| Three registers changed after each line, Game Boy | 994 | 1000 |
| Registers written at any moment of a line, Game Boy | 400 | 400 |
| Registers written at any moment of a line, Game Boy Color | 400 | 400 |
| Registers written at any moment of a line, Color at double speed | 397 | 400 |

WX 0 was left out of the still pictures; there a few dots of the window's
first line differ on the Color. What differs in the others is mostly some dots
of one line, where a register is written while the console reads it: WX of 0
or of 247 and more on the Color, the size of the sprites while they are
looked for, WY at the start of its line, and WX 166 on the first Game Boy.

## Super Game Boy

1,200 random rows of orders to the adapter (palettes, boxes, lines, single
tiles, tables, masks, joypads) end with the same picture as in SameBoy in
1,198, and with the same answers of the joypads in all. The two others stop
the picture in the first one after the LCD was switched on.

Of the free games above, 46 say in their header that they know the adapter.
After 300, 600 and 900 pictures the colours are SameBoy's in the 29 that had
sent any.
16 had sent none; those are shown in the palette the player has chosen, with
the same shades. One stops on a grey Game Boy in both emulators.

29 of the 46 had sent a frame by then. Together with the picture it is
SameBoy's in 25, dot by dot, as soon as SameBoy has faded it in; we show it at
once. The other four are among those that send no colours, so that the
picture and what is seen through holes in the frame differ. 120 random frames
(tiles, places, palettes, tables sent again, changed colours) are all the same.

## Old games in the colours of a Game Boy Color

`set_gbc_colours` finds the palettes for a game as the console's start program does.
For the 94 titles in its tables, each once with the old and once with the new mark of the
maker, for 350 others, and for the 12 choices with buttons, all twelve colours are those that
SameBoy's start program leaves behind; the tables come from there. In 100 free
games that got such a title, the colours in 291 of 300 pictures were the same as in
SameBoy, and 223 were the same dot by dot. The others we looked into run
otherwise on a Game Boy Color, whose processor they notice; ours goes on
being a Game Boy with other colours.

## Random screens for the GBA

5,000 random screens (every background mode, sprites plain, turned and
doubled, crowds of sprites, windows, mosaic, blending, odd values) were drawn by
our core, by mGBA, and dot by dot by a plain program written from the description
of the hardware. Ours is the same as the plain one in all 5,000, and mGBA in
3,083; one step of a colour in 31 is let pass, because ours rounds when it blends
and mGBA cuts off. The differences we looked into were mGBA's: with a mosaic it
lets a colour run on into an empty tile, and it moves tiles that the edge of the
screen or of a window cuts. About one we do not know: a half-transparent sprite
with nothing to mix with, while the picture is made darker or brighter and
sprites are not chosen for that. mGBA changes it all the same; ours does not.
Maps and tiles that reach from the backgrounds' memory into the sprites' were left
out. A sprite of 256 colours that starts at the last tile stopped the emulator;
that was found here and mended.

Two rules for sprites were found by comparing, and both are now as in mGBA, in
1,000 of 1,000 crowded screens without backgrounds:

- A line has 1,210 cycles for sprites, or 954 when the game keeps the rest for
  itself. A plain sprite takes one for each dot of its width, a turned one two and
  10 more. Those at the end of the table are left out when the time is used up.
  Sprites beside the screen cost nothing here; one description says that they
  cost a console something too.
- A sprite whose priority is nearer leaves this priority, where it is empty, to
  the sprite under it. One of 209 free games shows it (Forever Witch Fighter: 8 dots
  that now are as in mGBA). Whether it also leaves that it is half-transparent is
  not settled: mGBA 0.10.2 says yes, a [description of the line
  buffer](https://raddad772.github.io/2025/02/19/notes-on-GBA-PPU-how-mosaic-works.html)
  says no, and so do we. Of 500 crowded screens with blending, 85 show it; none of
  627 pictures of the free games does.

Those are still pictures. In 2,000 more, DMA changes registers after every line:
scrolling, turning, windows, blending, mosaic, palettes, BGCNT or DISPCNT. Ours
is the same as the plain program in all 2,000. That says that both follow the
same rules, not that the rules are right. Where these come from:

- A background that is turned on shows two lines late, a window that never ends
  stays open, and sprites are looked up one line ahead: from the pictures in
  mGBA's suite, see above. mGBA 0.10.2 does it otherwise.
- In the modes with a picture a background shows one line late, and a turned
  background stays where it is while it does not show: from what other emulators
  say about themselves. We have no picture of a console for these two.

A register that changes in the middle of a line counts for the whole line.

## Cheats

[`cheats.omg`](cheats.omg) reads codes as GBATEK and Pan Docs describe them. To
check that, 22,500 random cheats for the Advance, encrypted and not, were put on in
libmgba too, and memory and ROM compared after one round: 22,466 did the same.
The device was found by itself in all but three, each a single line that two of them
read in two ways. The other differences are of two kinds: a change of the ROM
inside a question, which mGBA leaves out when it counts lines, and questions for less
and more, which have a sign in GBATEK and none in mGBA. An ELSE belongs to the
question it stands in, and a question without an end reaches to the last line; mGBA
does both otherwise, so such cheats were left out of the comparison.
3,000 random codes for the Game Boy were read as SameBoy reads them.

Refused, with a message: codes for the button of the device, those that make a game
slower, and those that change the device's keys (DEADFACE), whose table neither
description has. No code for a commercial game was tried, because we have no such
game.

## The link cable

Two consoles run in two programs ([`cable.omg`](cable.omg)), in step to the clock.
`tests/gb/verify_cable.omg` has two of them exchange 1,024 bytes on the Game Boy, at
both speeds of the Game Boy Color, and 500 values in each of the GBA's eight modes for
two consoles: 8 and 32 bits at both speeds, and the mode for several players at all
four. Every value and every register has to be what was sent.

Eight free games for the Game Boy use the port. Each was joined to itself with random
buttons on both sides, five times, for 1,400 pictures, and the same pair ran in two
SameBoys with SameBoy's cable. Five pictures of each side were compared, 50 of a game. A dot counts as the same up to
24 steps of 255, because the two mix colours differently:

| Game | Bytes that one side sends in a run | Pictures that differ |
| ---- | ---------------------------------- | -------------------- |
| FGB (fast mode) | 900 to 6,700 | 2, both while a picture fades in |
| GB Snake | 1 to 240 | none |
| Pelmanism | 1,781 | none |
| gbcshell, Blarble 1290 | up to 50 | none |
| S World 2 | 0 to 5,884 | 1, by a few dots |
| Super Connard | 10, to a printer | 8, all of one side |
| Robotech | 0 or 1 | 19: starting a game crashes it, in SameBoy too, and then it shows garbage |

Super Connard looks for a printer, on both consoles in the same moment. In SameBoy one
of the two then hears zeros, which is what a printer says, and goes on sending; here
both hear ones.

A port that is switched off sends zeros, as in SameBoy, and one that gives a clock itself
sends ones. A byte that begins before the other side is ready is lost as a whole; on the
console the other one gets some of its bits.

For the GBA there was nothing to compare with but its description in GBATEK. Of 209 free
games only one uses the port, Klokpack 6: with two consoles it shows two players, each
with a number of its own. In the modes for two consoles the first one always receives 0,
because its wire is tied to ground in the usual cable; mGBA gives ones. How long a console
with two players takes for one transfer nobody has written down; ours takes 36 bits and
the 520 clocks that mGBA's suite found for one.

No commercial game was tried with the cable, because we have no such game.

## Not there

- More than two consoles at the link cable, a GBA beside a Game Boy, the GBA's port as
  a plain serial line (UART), and the GameCube.
- The sounds of the Super Game Boy, its programs for the Super Nintendo, and the
  way in which one frame fades into the next.
- Infrared.
