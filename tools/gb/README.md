# OMG Boy (`omggb`)

A **Game Boy (DMG)**, **Game Boy Color (GBC)**, and **Game Boy Advance (GBA)** emulator written entirely in OMG — Sharp SM83 + ARM7TDMI CPUs, MMU/MBC1–5 + RTC, GBA Flash/SRAM/EEPROM/GPIO RTC, scanline PPUs (GB/GBC + GBA Modes 0–5, Affine, Windows & Blending), stereo APUs (GB PSG + GBA Direct Sound DMA FIFOs), HLE GBA BIOS, SM83 & ARM/THUMB assemblers, PNG encoder, link cable over TCP, and a full desktop GUI frontend with menus, file browser, and live status bar — with zero external libraries.

Compiled with `omg --build`, `omggb` produces a single standalone native executable of about 3.5 MB that runs both bundled games at **60 FPS with stereo audio** interactively, and without a window, on one core of a 2.3 GHz Xeon, at about **6,100 FPS** for **STAR BOY** (GBC) and **2,500 FPS** for **HYPER STAR ADVANCE** (GBA).

---

## Building

From the repository root:

```sh
# Linux (x86-64 ELF)
bin/omg --build tools/gb/omggb.omg omggb

# Windows (x86-64 PE)
bin\omg.exe --build tools\gb\omggb.omg omggb.exe

# Cross-compile a Windows executable from Linux
bin/omg --build tools/gb/omggb.omg omggb.exe --target windows-x64
```

You can also run `omggb` without building it (`bin/omg tools/gb/omggb.omg --demo-gba --info`); on x86-64 Linux and Windows that is the same machine code.

---

## Quick Start

### Play the Bundled GBC Game: **STAR BOY**

Running `omggb` with no ROM argument (or with `--demo`) launches **STAR BOY**, a playable Game Boy Color & DMG showcase mini-game assembled on the fly by `tools/gb/asm.omg` and `tools/gb/demo.omg`:

```sh
./omggb
# or explicitly:
./omggb --demo
```

Export **STAR BOY** as a standalone 32 KB `.gbc` ROM with valid Nintendo header & global checksums:

```sh
./omggb --dump-demo starboy.gbc
```

### Play the Bundled GBA Game: **HYPER STAR ADVANCE**

Launch **HYPER STAR ADVANCE**, a playable 240×160 Game Boy Advance space arcade shooter assembled on the fly by `tools/gb/gba_asm.omg` and `tools/gb/gba_demo.omg`:

```sh
./omggb --demo-gba
```

**HYPER STAR ADVANCE** showcases real GBA hardware features: Mode 1 tiled + affine graphics (BG0 crisp HUD, BG1 multi-layer starfield, BG2 8bpp rotating & breathing cosmic spiral nebula via `SWI 0x0E BgAffineSet`), 16×16 affine player starfighter with `L`/`R` 360° barrel-roll dodge (`SWI 0x0F ObjAffineSet`), alpha-blended semi-transparent energy shield (`B`), Direct Sound FIFO A (DMA1 + Timer 0) PCM retro drum & bass groove mixed with PSG chiptune melodies & SFX, ARM↔THUMB interworking, and SRAM high-score persistence.

Export **HYPER STAR ADVANCE** as a genuine standalone `.gba` ROM with valid Nintendo logo & header checksum:

```sh
./omggb --dump-demo-gba hyperstar.gba
```

### Run Your Own `.gb`, `.gbc`, or `.gba` ROMs

`omggb` automatically detects Game Boy, Game Boy Color, and Game Boy Advance cartridges (by `.gba` extension or GBA cartridge header/Nintendo logo) and adjusts resolution (`160×144` at default `4×` scale → `640×626` with GUI chrome or `640×576` with `--no-ui` for GB/GBC; `240×160` at default `3×` scale → `720×530` with GUI chrome or `720×480` with `--no-ui` for GBA). Files with the ending `.mb` are programs for the same console that were made to be sent through the link cable:

```sh
./omggb path/to/game.gba
./omggb path/to/game.gba --bios gba_bios.bin   # Boot with a real 16 KB GBA BIOS
./omggb path/to/game.gbc
./omggb path/to/game.gb --scale 5 --palette 2
./omggb path/to/dual_mode.gbc --dmg            # Force classic DMG hardware mode
./omggb path/to/homebrew.bin --gba             # Force GBA hardware mode
./omggb path/to/game.gba --mute                # Run without audio device
./omggb path/to/game.gba --no-ui               # Borderless game-only window (no menus/status bar)
```

---

## Desktop GUI

The desktop of OMG OS has a program of its own for these emulators,
[`tools/apps/gameboy`](../apps/gameboy/README.md): games side by side, going back in time,
keys that can be changed. `omggb` is for the terminal, for tests and for the link cable, and
its window needs nothing but itself.

Interactive launches open with OMG Boy's built-in desktop interface (`tools/gb/ui.omg`), featuring a dark-mode top menu bar, live bottom status bar (system badge, ROM title, status pills, active save slot, toast notifications, and live FPS), integer or aspect-fit viewport scaling, and interactive modals. Pass `--no-ui` to launch a raw borderless game-only window instead, or press `F11` at any time to toggle the menu bar.

### Menus

| Menu | Highlights |
| ---- | ---------- |
| **File** | **Open ROM...** (`Ctrl+O`), **Load GBA BIOS...** (16 KB real BIOS), launch bundled **STAR BOY (GBC)** or **HYPER STAR ADVANCE (GBA)** demos, **ROM Info...** (`Ctrl+I`), **Save Screenshot** (`F12`), recent ROMs list, and **Quit** (`Ctrl+Q`) |
| **Emulation** | **Pause / Resume** (`Space`), **Step Frame** (`.`), **Reset** (`F2`), **Fast Forward** (`Tab`), and live **Mode: Auto / Force DMG / Force GBC** switching on GB/GBC ROMs |
| **State** | **Quick Save** (`F5`) / **Quick Load** (`F8`) for the active slot, plus clickable **Save Slot 1–5** and **Load Slot 1–5** with live `[Saved]` / `[Empty]` indicators |
| **Video** | Live **DMG palette swatches** (Classic Olive, Pocket Gray, Mint, Amber, SGB Warm) or **LCD Color Corrected / Raw RGB** toggle for GBC/GBA, **Integer Scaling**, **Status Bar**, and **Hide Menu Bar** (`F11`) |
| **Audio** | **Mute Sound** (`M`) and live audio output status (`44.1 kHz Stereo (Active)` / `Audio Muted` / `No Audio Device`) |
| **Help** | **Controls & Shortcuts...** (`F1`) and **About OMG Boy...** |

### Built-In File Browser (`Ctrl+O`)

- Click **File > Open ROM...** (or press `Ctrl+O`) or **File > Load GBA BIOS...** to hot-load `.gb`, `.gbc`, `.gba`, `.sgb`, or 16 KB GBA BIOS files live without restarting.
- Switching ROMs automatically flushes the current game's battery `.sav` before loading, validates ROM/BIOS size before replacing the active game, and displays inline errors inside the browser on invalid files.
- Supports **Up** / **Home** navigation, clickable **Windows drive pills** (`C:`, `D:`, ...), **ROMs Only / All Files** filtering, live **Find** search filtering, keyboard navigation (`Up`/`Down`/`PageUp`/`PageDown`/`Enter`/`Backspace`/`Tab`), and direct **Path** editing with `Ctrl+V` clipboard paste.

---

## Controls & Hotkeys

### Joypad Controls (GB / GBC / GBA)

| Console Button | Primary Key | Alternate Key | System |
| -------------- | ----------- | ------------- | ------ |
| **D-Pad Up** | `Up Arrow` | `W` | GB / GBC / GBA |
| **D-Pad Down** | `Down Arrow` | `S` | GB / GBC / GBA |
| **D-Pad Left** | `Left Arrow` | `A` | GB / GBC / GBA |
| **D-Pad Right** | `Right Arrow` | `D` | GB / GBC / GBA |
| **A** | `Z` | `J` | GB / GBC / GBA |
| **B** | `X` | `K` | GB / GBC / GBA |
| **L Shoulder** | `Q` | `U` | GBA |
| **R Shoulder** | `E` | `I` | GBA |
| **Select** | `Backspace` | `C` | GB / GBC / GBA |
| **Start** | `Enter` | — | GB / GBC / GBA |

Both primary and alternate keys can be held simultaneously without dropping button state on release, and Shift-modified letters are normalized automatically.

### Emulator Hotkeys

| Key | Action |
| --- | ------ |
| `Tab` (hold) | **Fast-forward turbo** (`4×` on GB/GBC, `2×` on GBA; audio skipped cleanly) |
| `Space` | **Pause / Resume** emulation and audio |
| `.` | **Single-step** 1 frame while paused |
| `P` | Cycle **DMG palette** (`0..4`) or toggle **GBC / GBA LCD color correction** |
| `M` | **Mute / Unmute** audio |
| `1` – `5` | Select **save-state slot** `1..5` |
| `F5` | **Save state** to `<rom>.state<slot>` |
| `F8` | **Load state** from `<rom>.state<slot>` |
| `F12` | Save native-resolution PNG **screenshot** (`160×144` GB/GBC, `240×160` GBA) to `<rom>_shot_<N>.png` |
| `F2` | **Hard reset** console (preserves battery save data) |
| `Ctrl+O` | Open the built-in **File Browser** (`File > Open ROM...`) |
| `Ctrl+I` | Open the **ROM Information** modal |
| `F1` | Open / close the **Controls & Shortcuts** modal |
| `F11` | **Hide / Show Menu Bar** |
| `Ctrl+Q` | Flush battery `.sav` and **quit** cleanly |
| `Escape` | Close an open menu/modal, or flush battery `.sav` and **quit** when none is open |

Status notifications (palette/color mode changes, save/load confirmations, screenshots, ROM loads, link connections) appear in both the bottom status bar and the window title bar alongside the active hardware tag (`[DMG]`, `[GBC]`, or `[GBA]`).

### DMG Palettes & GBC / GBA Color Modes (`--palette N` / `P`)

| Index | DMG Palette | GBC / GBA Color Mode |
| ----- | ----------- | -------------------- |
| `0` | Classic Olive (default) | LCD Color Corrected (default) |
| `1` | Pocket Gray | Raw 15-bit RGB555 |
| `2` | Mint | LCD Color Corrected |
| `3` | Amber | Raw 15-bit RGB555 |
| `4` | SGB Warm | LCD Color Corrected |

---

## Hardware Coverage

### Game Boy (DMG) & Game Boy Color (GBC)

- **Sharp SM83 CPU:** Full 256 base + 256 `CB`-prefixed opcodes, HALT bug, `EI` one-instruction delay, GBC double-speed `KEY1` switching, and accurate interrupt priorities.
- **Cartridges:** `ROM ONLY`, `MBC1`, `MBC2`, `MBC3` and `HuC3` (with clocks that go on while the game is off), `MBC5` (with rumble), `MBC7` (tilt), `HuC1`, `MMM01` and `MBC1` collections, and the Game Boy Camera without its lens.
- **PPU (160×144):** Draws line by line, and in pieces where a game changes a register in the middle of a line, with BG, Window, 10-sprite-per-line OAM, GBC VRAM banking, 15-bit RGB555 CRAM palettes with LCD gamma correction, and GDMA/HDMA.
- **APU (44,100 Hz stereo):** All 4 channels (sweep pulse, pulse, Wave RAM, LFSR noise) with stereo panning and DC-blocking high-pass filter.

### Game Boy Advance (GBA)

- **ARM7TDMI CPU (16.78 MHz):** Complete 32-bit ARM and 16-bit THUMB instruction sets, ARM↔THUMB interworking (`BX`), banked registers & SPSRs across all 7 privilege modes, and cycle-accurate event scheduling for IRQs, HALT, and SWIs.
- **PPU (240×160, 15-bit RGB555):** All 6 hardware video modes — tiled **Modes 0–2** (regular & rotating/scaling **Affine** backgrounds), bitmap **Modes 3–5**, 128 OAM regular & affine sprites (1D/2D tile mapping, double-size, mosaic), **WIN0 / WIN1 / OBJWIN** windowing, and **Color Special Effects** (alpha blending, semi-transparent sprites, brightness increase/decrease).
- **Audio (44,100 Hz stereo):** Dual **Direct Sound** FIFO A & FIFO B channels driven by **DMA1/DMA2** and **Timer 0/1**, mixed with all 4 legacy Game Boy **PSG** channels (including 64-sample dual-bank Wave RAM).
- **DMA, Timers & HLE BIOS:** All 4 DMA channels (immediate, VBlank, HBlank, Direct Sound FIFO), 4 prescaled/cascading 16-bit timers, and a built-in **HLE BIOS** (`SoftReset`, `RegisterRamReset`, `Halt`, `IntrWait`, `VBlankIntrWait`, `Div`, `Sqrt`, `ArcTan`, `CpuSet`, `CpuFastSet`, `BgAffineSet`, `ObjAffineSet`, `BitUnPack`, `LZ77`, `Huffman`, `RL`, `Diff8`/`16`, `MidiKey2Freq`) — or boot a real 16 KB GBA BIOS with `--bios <path>`.
- **Save Media & RTC:** Automatic SDK-tag detection (plus lazy SRAM fallback for homebrew) for **SRAM 32 KB**, **Flash 64 KB**, **Flash 128 KB** (2-bank switching), **EEPROM** (512 B / 8 KB), and the hardware some Game Paks carry: a clock, a light sensor, a gyroscope, a tilt sensor and rumble.

What passes, what does not and what is missing: [ACCURACY.md](ACCURACY.md).

---

## Battery Saves (`.sav`) & Save States

- **Battery-Backed Saves (`.sav`):**
  - On **GB/GBC**, enabled automatically for cartridges declaring battery-backed RAM (`MBC1+RAM+BATTERY`, `MBC2+BATTERY`, `MBC3+TIMER+RAM+BATTERY`, `MBC5+RAM+BATTERY` and the rarer ones). The clock stands behind the memory, as in other emulators.
  - On **GBA**, enabled automatically for ROMs using **SRAM 32K**, **Flash 64K**, **Flash 128K**, or **EEPROM** (as well as homebrew that writes to `0x0E000000` SRAM).
  - `omggb` computes `<rom_without_ext>.sav` (stripping `.gb`, `.gbc`, `.sgb`, or `.gba`), auto-loads an existing `.sav` at startup, auto-saves dirty save data every ~3 seconds (180 frames), and flushes on clean exit (`Escape`, closing the window, or `Ctrl-C`).
- **Save States (`.state1` – `.state5`):** Atomic validated binary snapshots — `"OGBS"` v5 for GB/GBC (v3 and v4 still load) and `"OGAS"` v2 for GBA (v1 still loads) — capturing full CPU, registers, timers, interrupts, mappers/DMA, PPU, APU, RAMs, and save media. Select a slot with `1`–`5`, save with `F5`, and restore with `F8`.

---

## Link Cable (GB, GBC and GBA)

Two `omggb` programs can be joined by a link cable, for games with two players:

```sh
./omggb game.gbc --link-host 8765                   # player 1
./omggb game.gbc --link-connect 127.0.0.1:8765      # player 2
```

The title bar shows `[LINK]` as soon as both are there. With `--frames N` each waits up to
3 seconds for the other one.

The two consoles run in step: each counts its clocks from the moment when the cable was
plugged in, tells the other one how far it has come, and waits when it would get too far
ahead for a transfer to come at its time. So a transfer takes as long as on the consoles,
however slow the connection is, and both windows stand still while one of them does.

- Both need a game for the same kind of console, but not the same game.
- On the GBA the first player (`--link-host`) is the one with the plug that begins the
  transfers. All modes for two consoles work, and the one for several players with two of
  them. Three and four players do not.
- While the cable is in, no saved state can be loaded: the other console would not go back.
- When the other program ends, the game goes on as with the cable pulled out.
- `--link-host` listens on `127.0.0.1` only. What comes over the cable is checked, but not
  encrypted.

[`cable.omg`](cable.omg) does all of this for both cores and any program that has a way to
send bytes; its first lines describe how it is used and the messages.

---

## Headless & CLI Options

`omggb` doubles as a fast deterministic test runner for ROM inspection, regression testing, screenshot capture, and GB/GBC serial test ROMs (such as Blargg's CPU instruction tests).

```sh
# Inspect GB/GBC or GBA cartridge header, save type, and checksums
./omggb --demo --info
./omggb --demo-gba --info

# Run frames headlessly, save a PNG, and print deterministic CRCs + FPS
./omggb --demo --frames 120 --crc --screenshot starboy.png
./omggb --demo-gba --frames 60 --crc --screenshot hyperstar.png

# Run a Blargg serial test ROM and print its serial output
./omggb cpu_instrs.gb --frames 600 --serial

# Force DMG mode with the Amber palette headlessly
./omggb --demo --dmg --palette 3 --frames 60 --crc --screenshot demo_amber.png
```

Example GBC `--info` output (`--demo --info`):

```text
Title:           STAR BOY
Hardware Mode:   GBC / DMG dual (flag 0x80)
Cartridge Type:  ROM ONLY (0x00)
ROM Size:        32 KB (2 banks)
RAM Size:        None
Battery / RTC:   Battery: no, RTC: no
Header Checksum: 0xEF (OK)
Global Checksum: 0xE19A (OK)
```

Example GBA `--info` output (`--demo-gba --info`):

```text
Title:       HYPER STAR
Game Code:   HSTA
Maker Code:  OG
Hardware:    GBA (240x160)
ROM Size:    39008 bytes (38 KB)
Save Type:   SRAM 32K (32768 bytes)
RTC:         No
Header:      0xA9 (OK)
Logo:        OK
BIOS:        HLE (built-in)
```

Example headless `--frames 60 --crc --screenshot` output (GBA):

```text
screenshot: hyperstar.png (240x160, 115433 bytes)
frames=60 fb_crc=0xae3b2c8c audio_crc=0x049d2e84 serial=none fps=2500.0
```

### Complete Option Reference

| Option | Description |
| ------ | ----------- |
| `<rom.gb\|rom.gbc\|rom.gba>` | Path to a Game Boy, Game Boy Color, or Game Boy Advance ROM file |
| `--demo` | Launch the bundled **STAR BOY** GBC showcase game (default if no ROM given) |
| `--demo-gba` | Launch the bundled **HYPER STAR ADVANCE** GBA showcase game |
| `--dump-demo <out.gbc>` | Export **STAR BOY** as a standalone `.gbc` ROM and exit `0` |
| `--dump-demo-gba <out.gba>` | Export **HYPER STAR ADVANCE** as a standalone `.gba` ROM and exit `0` |
| `--info` | Print cartridge header metadata & checksum verification and exit `0` |
| `--dmg` | Force original Game Boy (DMG) hardware mode |
| `--gbc` | Force Game Boy Color (GBC) hardware mode |
| `--gba` | Force Game Boy Advance (GBA) hardware mode |
| `--bios <path>` | Load a real 16 KB GBA BIOS binary instead of the built-in HLE BIOS |
| `--scale N` | Initial window scale `1..8` (default `4` → `640×626` GUI / `640×576` `--no-ui` GB/GBC; `3` → `720×530` GUI / `720×480` `--no-ui` GBA) |
| `--palette N` | Initial DMG palette `0..4` or GBC/GBA color mode (`0` = LCD, `1` = Raw RGB) |
| `--mute` | Disable audio output and pace via wall clock |
| `--no-ui` | Launch interactive window in raw borderless game-only mode (no menu bar or status bar) |
| `--frames N` | Run `N` frames headlessly (no window or audio) and exit `0` |
| `--screenshot <out.png>` | Save final native-resolution PNG after headless run (defaults to `60` frames) |
| `--crc` | Print `frames= fb_crc= audio_crc= serial= fps=` summary after headless run |
| `--serial` | Print GB/GBC serial port output (`SB`/`SC`) as text or hex after headless run |
| `--link-host <port>` | Wait for the other end of a [link cable](#link-cable-gb-gbc-and-gba) on `127.0.0.1:<port>` |
| `--link-connect <host:port>` | Plug a link cable into the program that waits there |
| `-h`, `--help` | Display usage, options, and controls |

---

## Using the cores in another program

`core.omg` and `gba_core.omg` need no window: a program loads a ROM
(`init(bytes)`, GBA `load_rom(bytes)`), calls
`step_frame_opts(render_video, render_audio)` 59.7 times a second and takes
the picture from `get_fb()` and the sound from `get_audio()` (GBA:
`get_audio_buf()`), of which `get_audio_len()` values are new. `omggb.omg`
and `tests/gb/run_rom.omg` are the examples. Without a picture or a sound a
frame costs less, and the game goes on just the same.

Some cartridges have more than buttons. All of these may be left alone:

| Call | Core | What it is for |
| ---- | ---- | -------------- |
| `get_rumble()` | both | How much the motor ran since the last call, 0 to 100 |
| `set_tilt(x, y)` | both | How the device leans to the right and towards the player, -100 to 100. Until the first call the D-pad (GB) or L and R (GBA) lean it |
| `set_gyro(z)` | GBA | How fast it turns to the right, -100 to 100 |
| `set_light(percent)` | GBA | How bright it is around it, 0 to 100 |
| `set_time_zone(seconds)` | GBA | How far the clocks on the wall are ahead of `time_ms()`, for the clock in a cartridge. Games for the Game Boy only see how much time has passed |
| `cheat_peek(address, width)`, `cheat_poke(address, width, value)`, `cheat_rom(places)` | both | What `cheats.omg` needs: memory as the game sees it, and changes of the ROM that can be taken back |
| `set_sgb(on)` | GB | Whether games that are loaded from now on get the adapter for the Super Nintendo, if they know it. Many black and white games have colours for it. Off until the first call |
| `has_sgb()` | GB | Whether the game that runs has it |
| `show_sgb_colours(on)` | GB | Whether its colours are shown, or those of `set_palette`; on at the start |
| `has_frame()`, `frame_no()`, `in_frame(picture)` | GB | Whether the game has sent a frame for the Super Game Boy, and a number that is another one whenever something in it has changed. `in_frame` gives 256 x 224 dots with `picture`, a list as from `get_fb()`, in the middle from (48, 40) on. The list is the same one each time. Dots of the frame that lie over the picture are in `get_fb()` already |
| `set_gbc_colours(how)` | GB | A black and white game in the colours that a Game Boy Color gives it: 0 not at all, 1 by its title, 2 to 13 as with a button held at the start (up, up and A, up and B, then left, down, right). `set_palette` then chooses between the console's screen and stronger colours |
| `has_gbc_colours()` | GB | Whether a Game Boy Color has colours just for this game: it knows 93 titles, all sold by Nintendo |

`get_sram()` and `load_sram(bytes)` are the content of a `.sav` file. Set the
computer's clock first: a year before 2020 (GB) or 2000 (GBA) counts as a
clock that was never set.

Compiled through C, `clang -O3` makes a clearly faster program of the cores
than `gcc`, which does not turn their large branches into tables.

---

## Architecture

Everything under `tools/gb/` is written in pure OMG with zero third-party dependencies:

| File | Role |
| ---- | ---- |
| `tools/gb/core.omg` | DMG + GBC emulation core in a single hot-path module ([how exact it is](ACCURACY.md)): full Sharp SM83 CPU (all 256 base + 256 `CB` opcodes, HALT bug, EI delay, GBC double-speed `KEY1`), MMU, cartridge chips and their clocks, falling-edge `DIV`/`TIMA` timer, scanline PPU (BG/Window/10-sprite OAM, GBC VRAM banking, 15-bit RGB555 CRAM palettes with LCD correction, GDMA/HDMA), 4-channel stereo APU at 44,100 Hz (sweep pulse, pulse, Wave RAM, LFSR noise + DC-blocking high-pass filter), the port for a link cable, `"OGBS"` save states, and IEEE 802.3 CRC-32 helpers. |
| `tools/gb/gba_core.omg` | Game Boy Advance emulation core in a single hot-path module ([how exact it is](ACCURACY.md)): full 32-bit ARM + 16-bit THUMB ARM7TDMI CPU with banked modes & interworking, event-driven scheduler, full memory bus with BIOS protection & open bus, scanline PPU supporting Modes 0–5, regular & affine BGs/sprites, Mosaic, WIN0/WIN1/OBJWIN, and alpha/brightness blending, 4 DMA channels, 4 prescaled/cascading timers, Direct Sound FIFO A/B + legacy PSG stereo APU at 44,100 Hz, built-in HLE BIOS (plus 16 KB real BIOS loading), SRAM/Flash64/Flash128/EEPROM, clock and sensors of Game Paks, the port for a link cable, atomic `"OGAS"` save states, and CRC-32 helpers. |
| `tools/gb/omggb.omg` | Unified interactive, headless, and TCP-linked emulator frontend for DMG, GBC, and GBA: CLI parser, auto-detection, GB/GBC & GBA header inspectors, unified core dispatch, live ROM/BIOS/mode hot-loading, battery `.sav` persistence, 5-slot save states, 59.73 FPS audio-clock & wall-clock frame pacing, 8-button GB/GBC & 10-button GBA dual-key normalized joypad + `keyup` handling, turbo fast-forward, desktop GUI event/render wiring (`--no-ui` fallback), and the [link cable](#link-cable-gb-gbc-and-gba) to another `omggb`. |
| `tools/gb/ui.omg` | Zero-dependency desktop GUI engine for `omggb`: built-in 7×11 bitmap font, procedural pixel icons & live 4-color DMG palette swatches, specialized 1×/2×/3×/4× + LUT viewport blitter, 6 dynamic dropdown menus (`File`, `Emulation`, `State`, `Video`, `Audio`, `Help`), live status bar, cross-platform File Browser modal (drive pills, search filter, `Ctrl+V` path paste), and ROM Info / Controls / About modals. |
| `tools/gb/asm.omg` | Two-pass Sharp SM83 (Game Boy) macro assembler supporting full instruction set, local `.labels`, expressions, `equ`/`org`/`db`/`dw`/`ds`, and automatic Nintendo logo + header/global ROM checksum patching. |
| `tools/gb/gba_asm.omg` | Two-pass ARM7TDMI (ARM + THUMB) assembler & GBA ROM builder supporting full ARM/THUMB mnemonics, `.arm`/`.thumb`/`.pool`/`.align`, literal pools, local `.labels`, and automatic 156-byte GBA Nintendo logo + header complement checksum generation. |
| `tools/gb/demo.omg` | Source and asset generator for **STAR BOY**, a playable dual DMG+GBC arcade game with custom 8×8 pixel art, scrolling starfield, Window HUD, HRAM OAM DMA, and a 4-channel VBlank chiptune soundtrack. |
| `tools/gb/gba_demo.omg` | Source and asset generator for **HYPER STAR ADVANCE**, a playable 240×160 GBA Mode 1 space arcade shooter featuring an 8bpp affine spiral nebula vortex, affine banking/barrel-rolling starfighter, alpha-blended shield, Direct Sound DMA PCM groove + PSG soundtrack, ARM↔THUMB HUD renderer, and SRAM high-score saving. |
| `tools/gb/roms.omg` | The games in a file or a ZIP file: which there are, for which system, and their bytes. The handheld's program uses it. |
| `tools/gb/png.omg` | Standalone 8-bit truecolor RGB PNG encoder (zlib stored DEFLATE + Adler-32 + CRC-32) used for `--screenshot` and `F12` captures at both `160×144` and `240×160`. |
| `tools/gb/cable.omg` | The link cable between two programs, in step to the clock: `cable.Cable(0, send)`, and `go()` in place of the core's own frame |
| `tools/gb/patch.omg` | IPS, UPS and BPS changes to a game, as translations come: `patch.apply(rom, bytes)`, in memory only |
| `tools/gb/blend.omg` | Mixes what a game shows in every other picture only, as the slow screens of the consoles did: `blend.next(fb, dots, blend.FLICKER)` |
| `tools/gb/cheats.omg` | Codes of GameShark, Game Genie, Action Replay, CodeBreaker and Xploder: `cheats.All(cheats.read(text), "gba")`, and `run(peek, poke)` after every picture |
| `tools/gb/history.omg` | The last minutes of a game as saved states, of which only the differences are kept, to go back in |
