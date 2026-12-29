# OMG OS on the Anbernic RG35XXSP: handoff, 2026-12-29

What is where: [`tools/rg35xxsp/README.md`](../../tools/rg35xxsp/README.md) describes the card,
the program and the controls, [`tools/os/kernel/arm`](../../tools/os/kernel/arm) is what the
kernel has of its own on ARM. This page has what those two do not say.

## State

Work on the handheld ended on 2026-12-29 with the version of 19:00 UTC, which has everything on
this page. The next step is to read its logs once somebody has played with it.

- A card starts the handheld by itself, without Anbernic's system. It has two starts with the
  same program and the same games and saves: a small Linux (the normal one), and OMG OS's own
  kernel (SELECT held while switching on, or chosen on the page SYSTEM, which writes
  `omgos/choose.txt`).
- Both have run on **one** real RG35XXSP, the own kernel for two hours in the list of games and
  ten minutes at a time in games, without a crash. Pokemon Emerald takes 2.98 ms a picture,
  Gold 2.08; there are 16.7. Fast forward is 5.7 times normal speed in Emerald and 9 to 18
  in Blue and Yellow. In 8 starts from 26 to 29 December one picture came late: the first
  after the lid had been closed.
- In the emulated handheld a save was whole at each of 1,247 moments at which the power was cut,
  the card was pulled out and put back in a game, and the own kernel was stopped in several
  ways: the small Linux came each time and wrote down why.
- The version of the morning of 29 December, with going back, settings that stay and mixing,
  was played on the real one with the own kernel as the normal start: "very
  smoothly", four starts without a crash in the logs.
- Tested in the emulated handheld and not yet seen on the real one: patches and cheats, mixing
  while the picture is copied, sleep with the lid closed or when nobody presses a button for
  ten minutes, and games from a USB stick and keyboards. What sleeping costs is not known.

## Build the card, and update one

On Debian or Ubuntu with the packages named in the script:

```sh
tools/rg35xxsp/card/build.sh /tmp/card            # everything, 15 minutes, 5 GB
tools/rg35xxsp/card/build.sh /tmp/card program    # after changes to our own programs, 3 minutes
```

- A new card: `omg-os-rg35xxsp.zip`, with an image writer. That erases the whole card.
- **A card that has games and saves: copy what is in `update/` (or `update.zip`) over it.** Do
  not touch `save`, `Roms`, `omgos/logs` and `omgos/screen.txt`; the last one has the kind of
  screen that was found. Keep `omgos/choose.txt` if it was changed. `omgos/kernel` (Linux) is not
  part of an update, it changes rarely. Compare what was written, and eject the card.
- **Before that run `card/speed.sh NEW/omgos OLD/omgos`.** A program written by an older
  `bin/omg` worked, passed all tests and was three times slower. `bin/omg` must be main's.
- States from the menu belong to a version of the emulators. Try an old one with the new program
  before an update, or say that one has to save inside of the game first.

## Test it

- `tests/run.sh os-arm` (kernel in QEMU's general machine, 100 s), `handheld-saves`,
  `handheld-card`, `gb`, `gba`. After changes to shared files in `tools/os/kernel` run `os-arm`
  too: a proc that both sides have is refused unless `arm/replaced.txt` names it behind its file.
- The emulated handheld: QEMU 10.2.0 with `card/qemu/qemu-10.2.0.patch`, `rg35xxsp.c` copied to
  `hw/arm/`, `../configure --target-list=aarch64-softmmu --enable-png --enable-pixman`. Then
  [`card/qemu/drive.py`](../../tools/rg35xxsp/card/qemu/drive.py) with a copy of
  `whole-card.img`. The real one has LPDDR3: `MACHINE=chips=lpddr3`. More than three machines
  on four processors at once make keys come too early for what is on the screen.
- A stick at its USB-C socket: `-drive if=none,id=s,file=STICK,format=raw -device
  usb-storage,bus=usb-bus.0,drive=s`, plugged in with `qom-set /machine adapter true` at the
  monitor and pulled out with `false`; `adapter=on` in `MACHINE` has it there from the start.
  What the socket lacks to work is in the log (`usb: ...`).
- It shows that the parts fit together. It does not show speed, heat, sound, a missing memory
  barrier (the kernel for ARM orders every access as x86-64 does: `RAW_ORDERED` in `raw_rt.h`)
  or memory that a USB controller reads before the cache has written it.
- A fault that comes only now and then: `-icount shift=0,sleep=off -rtc
  base=2026-01-01,clock=vm` with one core makes it come at the same place each time.

## When something goes wrong on the real one

`omgos/logs/start-NNN-program.txt` has a line every ten seconds with the time of a picture, what
came late, sound that ran dry, clock and temperature, and two for each sleep (`asleep`, `awake`);
`-kernel.txt` what the kernel said, and
`-crash.txt` the last words of the own one. Look for `FAILED`, `crash`, `Charger`, `measured`,
`loaded in`. An empty file `omgos/measure-own` or `measure-linux` makes the next start with
that system measure itself once.

With the own kernel this log ends when the card is pulled out in a game, also after it is back.
What is saved after that is on the card and whole.

## The hardware, and from where that is known

- Allwinner H700 (nearly an H616), 4 Cortex-A53, 1 GiB, 640x480. There are two kinds of
  screens (a and b) and of memory (LPDDR4, LPDDR3). The tried one has screen b and LPDDR3 at
  1.2 V: with the 1.1 V of the other kind it crashed within seconds.
- Values for voltages, clocks and charging come only from Linux and ROCKNIX for this handheld, and
  the README names the source of each. Keep that rule: never try higher ones to see if it helps.
- Read Linux's driver for each bit, and give the model in QEMU the registers' values after a
  reset. SRAM C (bit 24 of 0x03000004) has to be given to the display engine, or the screen
  stays blue. Registers are read four bytes at a time.
- 0x40000000 belongs to the start-up code (BL31), the top of memory to U-Boot. The own kernel's
  last words are at 0x62000000.
- Linux's sun6i DMA driver has a race when sound stops; `linux-sun6i-dma-race.patch` repairs it.
- The temperature is Linux's formula for the H616 plus 8 degrees; slower above 85, off at 108.

## Never tried on a real one

- The image for all card sizes (`omg-os-rg35xxsp.zip`); the tried card was made for its size.
- The other memory and the other screen, any other H700 handheld, and HDMI.
- Charging from empty to full: the log covers about a minute, 69 % and 36 to 44 degrees.
- Hours of playing in one go with the own kernel. On a new card it is not the normal start.
- What the last line under "State" says.

## What is missing, in the order that seems best

1. Read `start-NNN-program.txt` of the last version once it was on the real one (from start 034
   on): lines with `asleep`, `awake`, `battery`, `stick`.
2. See in the same log what sleeping costs: the battery before and after, and what the power
   chip measures after each step (as in Linux raw, nobody has said where its 0 is). If the own
   kernel uses more than Linux, stop the clocks of the card's controller while nobody uses it,
   which Linux does and the own kernel does not; that is the largest difference left between
   the registers of both (traced with `-d unimp`).
3. Make the own kernel the normal start once it has run for hours.
4. USB on a real one: an adapter with a stick. `start-NNN-kernel.txt` should have `USB socket:
   gives power, there is an adapter`, then the stick. If the adapter is not seen, compare pin PI4
   with Linux's `gpio-260 usb0_id_det` in `start-NNN-machine.txt`.
5. For ARM: network cards on USB; accesses that are ordered only where the kernel needs it; `clone3` and `rseq`,
   which x86-64 does not have either (C libraries do without).

## What a picture costs

The version that was played on the real one on 29 December took 8.7 to 9.7 ms for each picture in a
game, the one before it 5.3 to 7.9; there are 16.7. Some of its pictures came late, which going
back with L2 explains: it shows each for 33 ms, and the log counts 25 as late.

To find out where the time goes without the handheld, the emulated one counts instructions
(`-icount shift=0`), and its cores are asked some thousand times where they are (`info
registers`), which the symbols of `omgos-own` and `kernel.elf` turn into procs. HYPER STAR
ADVANCE, 600 pictures, in ms of work for each:

| | |
| --- | --- |
| before going back and mixing were there | 3.8 |
| with both | 5.2 |
| mixing done in `omg_bare_mix.h` while the picture is copied | 4.1 |

The rest of the difference is the state that is kept every six pictures: about 1.3 million
instructions, most of them in `between` of `tools/gb/history.omg`. This says nothing about the
real one's memory, which is slower than an emulator's. See there in `start-NNN-program.txt`.

## Debuggers, filters and core files on ARM

`kernel/arm/debug.omg` has all of it, and `kernel/arm/copy.omg` the copying from and to programs.
They are in the kernel on the card, where nothing uses them.

- `tests/os-arm/trace.c`, `filters.c` and `cores.c` say what they find, and the `.expected` beside
  each is what Linux 7.3.5 for ARM said in the same machine of QEMU. `tests/os-arm/record.sh`
  records them again, and says how to build that Linux.
- gdb 16.3 and strace 6.13 of Debian 13 for ARM ran on it unmodified (2026-12-29, by hand, in QEMU):
  breakpoints, watchpoints, steps, threads, calling a function, writing and reading core files.
- The kernel works with the numbers of x86-64 for system calls. What a program, a filter or a
  debugger sees goes through `call_told` and `call_known`. A call that the kernel does not know has
  a number from `CALL_STRANGE` on, so that a filter can still tell which one it was.
- In x0 are the first argument and the result. `IFRAME_RDI` keeps the argument.
- A debugger never sees a call that a signal has cut short: Linux for ARM has set the program back
  in front of it by then. `trace_shown` does that, and `trace_shown_no_more` takes it back.
- After a step over `svc` Linux says twice that it is behind it, we once. The test allows for that.
