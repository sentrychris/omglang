# OMG OS on the Anbernic RG35XXSP

There are two ways to run it:

- **A card that starts the handheld by itself** ([below](#a-card-that-starts-the-handheld-by-itself)).
  Nothing of Anbernic's system is used. This is the first step towards OMG OS
  with its own kernel on this machine.
- **An app inside Anbernic's own system** ([further below](#an-app-inside-anbernics-own-system)),
  which draws and plays through SDL2.

Both are the same program, `omgos_sp.omg`: the list of games and the
emulators of `tools/gb`.

## A card that starts the handheld by itself

**State on 2026-12-26:** it runs on a real RG35XXSP with the small Linux kernel:
screen, buttons, sound and games, seven to nine minutes at a time without a crash,
at 1416 MHz and 37 to 46 degrees. A picture may take 16.7 ms. At normal speed Pokemon
Emerald (GBA) took 4.7 to 5.2 ms of work for one, Pokemon Gold (GBC) 2.6 to 3.1, and
none came late. In the first tries it had crashed within seconds, because the memory
got too little voltage (below).

A save made inside of Pokemon Emerald was whole on the card afterwards, and with the
second system the handheld took charge from a cable; the log covers about a minute of
that. Nobody has charged it from empty to full this way, or tried the card in a handheld
that has the other kind of memory (LPDDR4) or of screen: those two were only tried in
QEMU with a model of the handheld (`card/qemu`).

What is on it, in the order in which it runs:

| Part | Where | What it does |
| ---- | ----- | ------------ |
| U-Boot with Trusted Firmware | before the first partition | finds out which kind of memory chips the handheld has, reads the rest |
| `omgos/start.scr` | from `card/start.cmd` | chooses the device tree for the screen and starts the kernel |
| `omgos/kernel`, `omgos/screen-a.dtb`, `screen-b.dtb` | Linux 7.3.5 with the patches of ROCKNIX for this chip | drivers, nothing else |
| `omgos/system` | `omgos_sp.omg` with `omg_bare_hal.h` and `omg_bare_first.h` | the first and only program: screen, buttons and sound straight from the kernel |

The handheld was sold with two kinds of screens that look the same from
outside. At the first start the program asks "Can you read this?"; if nobody
holds L1 and R1 within 45 seconds, it starts again with the other kind. The
answer is kept in `omgos/screen.txt`.

Each start leaves three files in `omgos/logs`: what the program did and how
long frames took, the kernel's messages, and the state of the hardware
(registers, clocks, voltages), which is what OMG OS's own kernel needs to know. With a
file `omgos/measure-linux` or `omgos/measure-own` on the card, the next start with that
system also measures itself once: memory, calls of the system, and four games
(`omg_bare_measure.h`).

### Voltages, clocks and charging

Only values that an established project uses for this handheld, and never higher
ones to see whether it helps. The source stands beside each value.

| What | Value | From |
| ---- | ----- | ---- |
| memory | LPDDR4 1.1 V, LPDDR3 1.2 V, both 672 MHz | ROCKNIX's two builds of U-Boot for this handheld |
| processor | up to 1416 MHz at 1.1 V, if the chip's fuses allow it; asleep 480 MHz at 0.9 V | Linux, `sun50i-h616-cpu-opp.dtsi`; ROCKNIX's copy of it names 480 MHz for sleep |
| charging | 1024 mA, 4.2 V, no sensor for the battery's heat | Linux, `sun50i-h700-anbernic-rg35xx-2024.dts` |

The loader finds out by training which kind of memory is there and notes it in
register `0x07000114`. U-Boot then sets 1.1 V for both, as its device tree says;
`start.cmd` sets 1.2 V again when the note says LPDDR3. The log has a line
`memory: lpddr3 at 1200 mV`.

### Lid, power key and battery

With the lid closed the handheld sleeps, with both systems (`omg_bare_rest.h`). At once the
light and the sound go off and the game stands still; after three seconds the panel loses
its power and the chip stops making a picture; after six the processor goes down to 480 MHz
at 0.9 V. The green light blinks every five seconds: it sleeps and is not off. Opening the
lid brings the picture back in half a second (measured in the emulated handheld). The same
happens when nobody presses a button for ten minutes, and then any button goes on: the log
of a real one showed the list of games lit for two hours, for a fifth of the battery.

After four hours, when sleeping has used a tenth of the battery, or with the power key, the
program saves the game and switches off.

The memory and the clocks stay on. ROCKNIX has a deeper sleep for this chip, with a part of
its own in the firmware, in which the memory looks after itself. It was not taken: its makers
measured [2.5 to 3.3 % of the battery in an hour with it and 3 to 3.5 % without](https://github.com/ROCKNIX/distribution/pull/3316),
and it had not run with LPDDR3 there, which the tried handheld has. What sleeping costs here
nobody has measured. The log has it: a line `asleep` with what the power chip measures after
each step, and a line `awake` with the battery before and after.

The program keeps the place in the game (`save/omgos/carry_on.state`), and the next start goes
on there, once. From 5 % of the battery on it keeps the place every two minutes. When the
save has changed since, the place is dropped: the save counts.

A card that is pulled out during a game can be put back, and what was not saved
meanwhile is saved then.

### A stick or a keyboard at the USB-C socket

With an adapter for USB sticks in the USB-C socket at the bottom, the one for charging, the
handheld gives power there. Games from a stick show up in the list while the list is on the
screen, marked USB: those at the top of the stick, in the folders there, and up to four
folders deeper in `Roms`, `GB`, `GBC` and `GBA`. A game is read whole before it starts, so the
stick can be pulled out while it runs, and saves always go to the card. Nothing is written to
a stick. The small Linux knows FAT, exFAT, NTFS and ext4, OMG OS's own kernel FAT, exFAT and
its own OMGFS; sticks with FAT32 were tried here. A keyboard works as the buttons do, with the keys in the [table](#controls) below.

The first program looks once a second what there is (`bare_sticks` in `omg_bare_first.h`) and
puts each stick into `/mnt/usb`. For the own kernel `tools/os/kernel/arm/usbport.omg` switches
the socket: a pin says that an adapter is there, then the power chip makes 5 V out of the
battery and the wires go from the part for charging to the controllers. All values are from
Linux (`phy-sun4i-usb.c` with ROCKNIX's patches, `ccu-sun50i-h616.c`).

**No real handheld has done this yet.** It was tried with sticks and a keyboard in the emulated
one, which has the same switches but no cables, no real power and no cache. Game pads have not been
tried, and the own kernel has no driver for them. The battery has to feed what is plugged in,
also while the handheld sleeps.

### Saves

A handheld is switched off at any moment, and on the FAT of a card a rename is
several writes. `omg_bare_saves.h` stands between the program and the card: what
the program writes as `X.sav.new` is only in memory, and when it renames that to
`X.sav`, a thread writes it to the card with a mark that says it is whole, then
over `X.sav`, and removes it. A start finishes what was cut off. The game never
waits for the card.

What the card does not take stays in memory and is tried again until the card takes
it, also when it was pulled out and put back, and the screen says so as long. While the last write to `X.sav` has not worked,
`X.sav.new` is the only whole one, so nothing writes over it before that is finished.

The program writes a save once the game has not touched its save memory for half a
second, or every ten seconds with games that never stop. Who opens the menu, closes the
lid or presses the power key in the middle of a save does not get half of one: the game
runs ahead unseen until its save is finished, five seconds of its time at most, the card
gets that, and the game stands again where it was left. `X.sav.bak` is the save from
before the game was started, `X.sav.before-fault` the one from before the emulator had a
fault: nobody knows what a game does after that.
`tests/run.sh handheld-saves` tries all this with a folder as the card, and the sleep with
a folder as `/sys`.

Build it on Linux (packages: see the beginning of the script):

```sh
tools/rg35xxsp/card/build.sh /tmp/card            # from the sources of everything
tools/rg35xxsp/card/build.sh /tmp/card program    # only our program, and the image again
```

`omg-os-rg35xxsp.zip` in that directory is the image for every card from 8 GB on. An
image writer such as [balenaEtcher](https://etcher.balena.io) or
[Raspberry Pi Imager](https://www.raspberrypi.com/software) ("Use custom") takes it as
it is. **Writing it erases the whole card that you choose there, with all games and saves
on it.** On Linux and macOS `dd` with the unpacked image does the same. Nobody has started
a real handheld from this image yet, only from a card that was made for its size.

The image's partition is 6 GB, and a computer shows no more before the first start in the
handheld. That start makes room for the whole card, up to 512 GB
(`omg_bare_grow.h`): the tables of the image already have the size for that, so it writes
four sectors and moves nothing. The last of them is what makes the card larger, so it can
be switched off at any moment. `tests/run.sh handheld-card` tries that with files as cards
of 8 GB to 3 TB. The emulated handheld did it with cards of 8, 64 and 512 GB, where it took
up to 14 seconds.

### Going back, settings, patches and cheats

While a game runs, `omgos_sp.omg` adds its state to a history every six pictures
(`tools/gb/history.omg`, which keeps only what differs; 64 MB). L2 shows them in the other
direction, three times as fast.
**Mix Pictures** shows what flickers in every other picture as the slow screens of the
consoles did (`tools/gb/blend.omg`). On the card `omg_bare_mix.h` does that while it copies the
picture, with the same result, dot by dot, and a fifth of the memory to go through.

What is chosen in the menus, the volume, the brightness and the last game are in
`save/omgos/settings.txt`, a name and a value in each line. The layer below the program
changes volume and brightness itself and tells it with keys named `volume7` and `light8`; the
program gives them back at the next start with `window_title(win, "OMG_SET:volume 7")`.

Beside `Roms/GBA/Game.gba` there can be `Game.ips`, `.ups` or `.bps`, which is put on in
memory, and `Game.cht` with cheats. Which of those are on is in `save/omgos/KEY.cheats`.

### OMG OS's own kernel on this processor

The kernel in `tools/os/kernel` is written in [raw mode](../../docs/12-raw-mode.md). For
this processor it is written as C, as `omg --emit-c --raw` does it, and clang makes the
machine code. `tests/run.sh os-arm` starts it in QEMU's general ARM machine with one, two
and four cores, and compares what 23 programs print with what they print on Linux.

What the kernel has of its own on ARM is in `tools/os/kernel/arm`: `build.sh` there joins
it with the files that x86-64 has as well. It runs the same program as the small Linux
does, with games, sound, saves, sticks and the second to fourth core. It runs on a real RG35XXSP
since 2026-12-26 and was as fast there as the small Linux: the same 200 pictures took it
2.73 ms each in Pokemon Emerald and 2.09 ms in Pokemon Gold, and the small Linux 2.73 and
2.10. It has run for minutes, not for days, so it is the second system on the card
(SELECT held while switching on), and it is on trial:

- A register that keeps its value over a restart says how far it got.
- What it says also goes to a piece of memory that nobody else uses.
- A watchdog starts the handheld again when it stands still for 16 seconds. It starts
  it again itself after a panic, and when there is no picture after 45 seconds.

After any of these `start.cmd` takes the small Linux, which says so on the screen and
writes the last words to `omgos/logs/start-NNN-crash.txt`. `last.omg` has the numbers for
how far it got. In the emulator this was tried with a kernel whose first instruction is an
endless loop, one that stands still in a game, one without a first program, one whose first
program ends, and one without a screen.

Its values for clocks, pins, the screen and its light were compared with what Linux had
set on a real RG35XXSP (`start-NNN-machine.txt`): they are the same where both use a part.

| File in `card/` | What it is |
| --------------- | ---------- |
| `build.sh`, `empty.sh`, `card.omg` | make the image; `empty.sh` the partition without files, `card.omg` the partition table and the kernel's first files |
| `linux-7.3.5.defconfig`, `u-boot-2026.01.defconfig` | the settings |
| `omg-rg35xxsp-{a,b}.dts` | the handheld for the kernel, one for each screen |
| `linux-sun6i-dma-race.patch` | repairs a crash of the kernel when sound stops |
| `u-boot-both-memories.patch` | one loader for LPDDR4 and LPDDR3 |
| `files/` | what a person finds on the card |
| `qemu/` | `-M rg35xxsp` for QEMU 10.2.0: the parts of the H700 that all of this uses |
| `qemu/drive.py` | starts a card in it, presses keys and takes pictures of the screen |
| `speed.sh` | counts the instructions of the emulators; run it before a card gets a new program |

---

## An app inside Anbernic's own system

**OMG-OS SP** runs the pure-OMG Game Boy (`DMG`), Game Boy Color (`GBC`), and Game Boy Advance (`GBA`) emulator suite (`tools/gb/`) natively on the **Anbernic RG35XXSP** (Allwinner H700 ARM64 Linux) via a custom zero-overhead **SDL2 Hardware Abstraction Layer** (`omg_sdl_hal.h`).

Everything — the launcher UI, ROM scanner, save-state manager, boot logo asset generator, and the GB/GBC/GBA CPU/PPU/APU emulators — is written in **100% pure OMG** (zero C emulator cores) and compiled to an optimized Cortex-A53 AArch64 native binary via `omg --emit-c` + `aarch64-linux-gnu-gcc -O3 -mcpu=cortex-a53 -fomit-frame-pointer`.

### Pure-OMG Performance & RG35XXSP H700 Tuning

- **H700 CPU `performance` governor boost & automatic restore**: `OMG-OS.sh` saves the Stock OS governor (`/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor`), boosts all online Cortex-A53 cores to `performance` (full **1.5 GHz**), and cleanly restores the original governor on exit via `trap restore_cpu EXIT INT TERM`.
- **No Mali-G31 VSync halving**: `OMG-OS.sh` defaults `OMG_VSYNC=0` so `SDL_RenderPresent` never halves 59.73 Hz frames down to 30 FPS; smooth audio-driven pacing with 512-sample (~11.6 ms) SDL2 audio buffers locks playback cleanly to 59.73 FPS.
- **Native 640×480 SDL2 HUD overlay (`Show In-Game FPS`)**: Optional toggle in **Quick Menu** and **System Settings** (default `Off`). Uses `window_title("OMG_HUD:<fps>|<toast>")` inside `omg_sdl_hal.h` (zero extra builtins) to draw crisp native-resolution FPS badges and Quick Save / Quick Load / Palette toasts directly over the hardware-scaled frame.
- **Optional `Auto Frameskip` (`Off` / `Auto`)**: Available in **Quick Menu** and **System Settings** (default `Off`). When `Auto`, skips at most 1 video frame via `step_frame_opts(false, true)` if a heavy commercial GBA frame ever exceeds 18 ms while keeping audio 100% continuous.
- **Fast `R2` Fast-Forward video/audio skip**: Skipped burst frames execute with `step_frame_opts(false, false)` (skipping PPU pixel rasterization and APU sample mixing while preserving cycle-exact timing, `LY`/`VCOUNT`, `STAT`/`DISPSTAT`, `win_line`, affine refpoints, IRQs, and HDMA/DMA), giving 3×–4× faster pure-OMG fast-forward.
- **Hot-loop optimizations**: Cycle-exact SM83 `HALT` fast-forwarding and empty-tile BG/sprite skipping in `tools/gb/core.omg`; tile-span Mode 0/1 4bpp/8bpp empty-tile skipping, hot-region-first bus dispatch, ARM `AL` / THUMB `BEQ`/`BNE` short-circuits, and compact `bytes` PPU scanline buffers in `tools/gb/gba_core.omg`.

---

## Hardware & Software Requirements

- **Console**: Anbernic RG35XXSP (Allwinner H700 ARM64, 640×480 IPS display, `ANBERNIC-keys` gamepad) running **Stock OS** or **Modified Stock OS** (`GLIBC >= 2.31`, `libSDL2-2.0.so.0`). Works on both the internal 640×480 IPS screen and external HDMI output.
- **Host build machine**: Windows (PowerShell 5.1 / 7+), `bin\omg.exe`, and **Docker Desktop** with ARM64 emulation enabled (standard on Docker Desktop).

---

## Controls

OMG-OS SP binds directly to the RG35XXSP's `ANBERNIC-keys` SDL2 joystick (no `gptokeyb` wrapper needed) and also supports USB/Bluetooth keyboards.

| RG35XXSP Physical Control | SDL2 Input (`ANBERNIC-keys`) | OMG HAL Key | Home / Launcher Action | In-Game (GB / GBC / GBA) |
| ------------------------- | ---------------------------- | ----------- | ---------------------- | ------------------------ |
| **D-Pad** | Hat 0 (`h0`) / Analog (`a0`/`a1`) | `up` / `down` / `left` / `right` | Navigate games & menus | D-Pad |
| **A** (East) | Button `1` (`b1`) | `z` | Launch / Confirm | **A** |
| **B** (South) | Button `0` (`b0`) | `x` | Back / Cancel | **B** |
| **X** (North) | Button `2` (`b2`) | `f3` | Cycle System Filter | Quick Save State (`F3`) |
| **Y** (West) | Button `3` (`b3`) | `f4` | Cycle Wallpaper Theme | Quick Load State (`F4`) |
| **L1** | Button `4` (`b4`) | `q` | Switch Tab (Previous) | GBA **L** |
| **R1** | Button `5` (`b5`) | `e` | Switch Tab (Next) | GBA **R** |
| **L2** | Button `9` (`b9`) | `p` | — | Hold to go back (`P`) |
| **R2** | Button `10` (`b10`) | `tab` | — | Hold Fast-Forward (`Tab`, video-skip burst) |
| **Select** | Button `8` (`b8`) | `backspace` | — | **Select** |
| **Start** | Button `7` (`b7`) | `enter` | Rescan ROMs | **Start** |
| **Menu / F** | Button `6` (`b6`) | `f1` | — | Quick Menu (`F1`) |
| **Menu + Start** (Combo) | `b6 + b7` held together | `escape` | Exit OMG-OS to Stock OS | Save & Exit to Launcher |

> **Runtime environment toggles**:
> - `OMG_WINDOWED=1` — run in a resizable desktop window instead of `SDL_WINDOW_FULLSCREEN_DESKTOP`. All standard keyboard arrows, `Z`/`X`/`Q`/`E`/`P`/`Tab`/`Enter`/`Backspace`/`Escape`/`F1`–`F12` work identically.
> - `OMG_VSYNC=0` — defaulted by `OMG-OS.sh` (`export OMG_VSYNC="${OMG_VSYNC:-0}"`) to disable `SDL_RENDERER_PRESENTVSYNC` so Mali-G31 never locks 59.73 Hz frames down to 30 FPS (set `OMG_VSYNC=1` to re-enable VSync).

---

## Files in `tools/rg35xxsp/`

| File | Purpose |
| ---- | ------- |
| `omgos_sp.omg` | Pure-OMG handheld launcher, ROM scanner, emulator host, settings & asset generator |
| `omg_sdl_hal.h` | C SDL2 HAL included via `-DOMG_SDL2_HAL="omg_sdl_hal.h"` implementing all 13 OMG window/clipboard/audio builtins |
| `OMG-OS.sh` | Stock OS App Center launcher (Unix LF): boosts/restores H700 `performance` CPU governor, defaults `OMG_VSYNC=0`, configures `ANBERNIC-keys`, internal IPS vs HDMI audio/SDL2 preload, logs to `omgos.log` |
| `OMG-OS_Boot_Logo.sh` | Safe, reversible hardware boot logo installer/restorer with automatic `.stock_bak` backups |
| `build_and_install.ps1` | End-to-end Docker ARM64 cross-compiler, ELF/GLIBC ABI verifier, ARM64 smoke runner, and optional SD card deployer |

---

## Building the ARM64 Binary (via Docker)

Run from the repository root:

```powershell
.\tools\rg35xxsp\build_and_install.ps1
```

What the script does:
1. Runs `bin\omg.exe --check` and `bin\omg.exe --emit-c` on `tools/rg35xxsp/omgos_sp.omg`.
2. Builds (once) and caches two local Ubuntu 20.04 Docker images:
   - `omgos-rg35xxsp-builder:20.04` (`linux/arm64`): provides the exact Ubuntu 20.04 ARM64 SDL2/GLIBC 2.31 sysroot and executes live ARM64 runtime verification.
   - `omgos-rg35xxsp-cross:20.04` (host-native `$BUILDPLATFORM`): bundles `gcc-aarch64-linux-gnu` + the copied ARM64 sysroot so full C cross-compilation runs at native host speed (~seconds instead of QEMU emulation).
3. Cross-compiles `tools/rg35xxsp/dist/omgos-arm64` with `aarch64-linux-gnu-gcc -O3 -mcpu=cortex-a53 -fomit-frame-pointer -DOMG_SDL2_HAL="omg_sdl_hal.h"` linked directly against the ARM64 sysroot's `libSDL2-2.0.so.0`, `libm.so.6`, `libpthread.so.0`, and `libutil.so.1`.
4. Verifies the resulting binary with `aarch64-linux-gnu-readelf`:
   - ELF architecture is **AArch64**
   - Dynamically linked to `libSDL2-2.0.so.0`
   - Maximum required `GLIBC` version is `<= 2.31` (matching RG35XXSP Stock OS)
5. Executes `omgos-arm64 --gen-assets` and `omgos-arm64 --smoke-test` **live on ARM64 inside `omgos-rg35xxsp-builder:20.04`** using `SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy`.
6. Exports the bundled original homebrew showcase ROMs `STAR BOY.gbc` and `HYPER STAR ADVANCE.gba` into `tools/rg35xxsp/dist/roms/`.

Optional switches:
- `-OutDir <path>` — write build artifacts to a custom directory.
- `-SkipTest` — skip `--smoke-test` (assets are still generated).
- `-RebuildImage` — force rebuilding both cached Docker images (`omgos-rg35xxsp-builder:20.04` and `omgos-rg35xxsp-cross:20.04`).

---

## Installing to an RG35XXSP SD Card

Insert your RG35XXSP SD card (e.g. mounted as `I:`) and pass `-InstallDrive`:

```powershell
.\tools\rg35xxsp\build_and_install.ps1 -InstallDrive I:
```

Safety checks built into the installer:
- Validates a strict single drive letter (`^[A-Za-z]:$`), checks the drive is ready/mounted, and refuses to write to `C:\` or `%SystemDrive%`.
- Refuses to write unless `<Drive>\Roms\APPS` already exists on the target drive.
- Never modifies partitions 2–7, Stock OS system files, or existing ROMs and saves.
- Forces strict **Unix LF (`\n`)** line endings on `.sh` scripts.

Installed layout on the SD card:

```text
<Drive>\
├── anbernic\
│   └── bootlogo\
│       └── omg-os.bmp               # Copy of OMG-OS 640x480 boot logo
└── Roms\
    ├── APPS\
    │   ├── OMG-OS.sh                # Launch OMG-OS from App Center
    │   ├── OMG-OS_Boot_Logo.sh      # One-tap boot logo install / restore toggle
    │   ├── Imgs\
    │   │   ├── OMG-OS.png           # App Center icon
    │   │   └── OMG-OS_Boot_Logo.png # Boot logo app icon
    │   └── omgos\
    │       ├── omgos-arm64          # Native AArch64 OMG-OS SP binary
    │       └── assets\
    │           ├── bootlogo.bmp     # Hardware boot splash (BMP)
    │           └── bootlogo.png     # Secondary Stock OS splash (PNG)
    ├── GBC\
    │   └── STAR BOY.gbc             # Bundled original GBC demo (never overwrites)
    └── GBA\
        └── HYPER STAR ADVANCE.gba   # Bundled original GBA demo (never overwrites)
```

Safely eject the SD card, insert it into TF1/TF2 on your RG35XXSP, and open **App Center → OMG-OS**!

---

## Applying & Restoring the OMG-OS Boot Logo

The RG35XXSP displays a hardware splash image (`bootlogo.bmp` on the boot partition and optionally `/mnt/vendor/res1/boot/logo.png`) on power-on.

- **One-tap toggle in Stock OS**: Open **App Center → OMG-OS_Boot_Logo**.
  - First run: backs up the original factory `bootlogo.bmp` to `bootlogo.bmp.stock_bak` (and `logo.png` to `logo.png.stock_bak`, plus a copy under `omgos/backups/`), installs the OMG-OS splash, calls `sync`, and displays a 3-second confirmation screen.
  - Second run: restores the `.stock_bak` files cleanly and removes the installed marker.
- **From OMG-OS Settings or SSH**:
  ```bash
  /mnt/mmc/Roms/APPS/OMG-OS_Boot_Logo.sh --install
  /mnt/mmc/Roms/APPS/OMG-OS_Boot_Logo.sh --restore
  /mnt/mmc/Roms/APPS/OMG-OS_Boot_Logo.sh --status
  ```

Original `.stock_bak` backups are never overwritten by subsequent installs, so you can toggle back and forth safely at any time.

---

## Adding Your Own ROMs & BIOS

Drop your legally obtained ROM files into the standard RG35XXSP folders on the SD card (TF1 `/mnt/mmc/Roms/` or TF2 `/mnt/sdcard/Roms/`):

- **Game Boy (DMG)**: `Roms\GB\*.gb`
- **Game Boy Color (GBC)**: `Roms\GBC\*.gbc`
- **Game Boy Advance (GBA)**: `Roms\GBA\*.gba`
- **ZIP files** (`.zip`) in any of them, with one game or several inside. Folders inside of
  these three are searched too, three deep.
- **Optional GBA BIOS**: `bios\gba_bios.bin` (if absent, OMG-OS uses its built-in HLE GBA BIOS automatically).

Battery SRAM saves (`.sav`) and quick-save states are stored alongside your ROMs or in the OMG-OS saves directory and flushed with `sync` on exit.

---

## Troubleshooting

- **App returns immediately to Stock OS**: Inspect `/mnt/mmc/Roms/APPS/omgos/omgos.log` on the SD card (or via SSH) for runtime output or SDL2 errors.
- **No sound over HDMI**: Ensure the HDMI cable is connected before launching `OMG-OS` so `OMG-OS.sh` detects `display_id == 1` and sets `AUDIODEV=hw:2,0`.
- **Stuck in a game**: Hold **Menu (F) + Start** together to emit `escape` and safely exit back to the launcher / Stock OS.
