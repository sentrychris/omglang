# OMG Boy (`omggb`)

A hardware-accurate **Game Boy (DMG)** and **Game Boy Color (GBC)** emulator written entirely in OMG — CPU, MMU, MBC1/2/3/5 + RTC, scanline PPU, 4-channel stereo APU, SM83 assembler, PNG encoder, TCP Game Link Cable, and interactive window/audio frontend — with zero external libraries.

Compiled with `omg --build`, `omggb` produces a single standalone ~1.4 MB native executable that runs **STAR BOY** (the bundled GBC game) at **60 FPS with stereo chiptune audio** interactively and **1,400–1,500+ FPS** headlessly.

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

You can also run `omggb` directly on the OMG bytecode VM without building (`bin/omg tools/gb/omggb.omg --demo --info`), though native `--build` is strongly recommended for full-speed 60 FPS interactive play.

---

## Quick Start

### Play the Bundled GBC Game: **STAR BOY**

Running `omggb` with no ROM argument (or with `--demo`) launches **STAR BOY**, a playable Game Boy Color & DMG showcase mini-game assembled on the fly by `tools/gb/asm.omg` and `tools/gb/demo.omg`:

```sh
./omggb
# or explicitly:
./omggb --demo
```

Want to inspect or play **STAR BOY** on another Game Boy emulator or flashcart? Export it as a genuine 32 KB `.gbc` ROM with valid Nintendo header & global checksums:

```sh
./omggb --dump-demo starboy.gbc
```

### Run Your Own `.gb` or `.gbc` ROMs

```sh
./omggb path/to/game.gbc
./omggb path/to/game.gb --scale 5 --palette 2
./omggb path/to/dual_mode.gbc --dmg        # Force classic DMG hardware mode
./omggb path/to/game.gb --mute             # Run without audio device
```

---

## Controls & Hotkeys

### Game Boy Joypad

| Game Boy Button | Primary Key | Alternate Key |
| --------------- | ----------- | ------------- |
| **D-Pad Up** | `Up Arrow` | `W` |
| **D-Pad Down** | `Down Arrow` | `S` |
| **D-Pad Left** | `Left Arrow` | `A` |
| **D-Pad Right** | `Right Arrow` | `D` |
| **A** | `Z` | `J` |
| **B** | `X` | `K` |
| **Select** | `Backspace` | `C` |
| **Start** | `Enter` | — |

Both primary and alternate keys can be held simultaneously without dropping button state on release, and Shift-modified letters are normalized automatically.

### Emulator Hotkeys

| Key | Action |
| --- | ------ |
| `Tab` (hold) | **Fast-forward turbo** (4× emulated speed, audio skipped cleanly) |
| `Space` | **Pause / Resume** emulation and audio |
| `.` | **Single-step** 1 frame while paused |
| `P` | Cycle **DMG palette** (`0..4`) or toggle **GBC LCD color correction** |
| `M` | **Mute / Unmute** audio |
| `1` – `5` | Select **save-state slot** `1..5` |
| `F5` | **Save state** to `<rom>.state<slot>` |
| `F8` | **Load state** from `<rom>.state<slot>` |
| `F12` | Save 160×144 PNG **screenshot** to `<rom>_shot_<N>.png` |
| `F2` | **Hard reset** console (preserves battery SRAM) |
| `Escape` | Flush battery `.sav` and **quit** cleanly |

Status notifications (palette changes, save/load confirmations, screenshots, link connections) appear briefly in the window title bar.

### DMG Palettes & GBC Color Modes (`--palette N` / `P`)

| Index | DMG Palette | GBC Color Mode |
| ----- | ----------- | -------------- |
| `0` | Classic Olive (default) | LCD Color Corrected (default) |
| `1` | Pocket Gray | Raw 15-bit RGB555 |
| `2` | Mint | LCD Color Corrected |
| `3` | Amber | Raw 15-bit RGB555 |
| `4` | SGB Warm | LCD Color Corrected |

---

## Battery Saves (`.sav`) & Save States

- **Battery-Backed SRAM (`.sav`):** When loading a cartridge whose header declares battery-backed RAM (e.g. `MBC1+RAM+BATTERY`, `MBC2+BATTERY`, `MBC3+TIMER+RAM+BATTERY`, `MBC5+RAM+BATTERY`), `omggb` automatically computes `<rom_without_ext>.sav` (or `<rom>.sav` for other extensions):
  - Auto-loads `<rom>.sav` at startup if it exists.
  - Auto-saves dirty SRAM every ~3 seconds (180 frames) during play.
  - Flushes any unsaved SRAM on clean exit (`Escape`, closing the window, or `Ctrl-C`).
- **Save States (`.state1` – `.state5`):** Full binary `"OGBS"` v1 snapshots of CPU, timers, interrupts, MBC/RTC registers, GBC banking/HDMA, PPU, APU, VRAM, WRAM, OAM, HRAM, palette CRAM, wave RAM, and external RAM. Select a slot with `1`–`5`, save with `F5`, and restore with `F8`.

---

## TCP Game Link Cable Multiplayer

Two `omggb` instances can connect their serial ports (`SB` / `SC`) over TCP to emulate a physical Game Link Cable on localhost (`--link-host` binds `127.0.0.1`).

**Player 1 (Host):**

```sh
./omggb game.gbc --link-host 8765
```

**Player 2 (Client):**

```sh
./omggb game.gbc --link-connect 127.0.0.1:8765
```

- In interactive mode, `--link-host` accepts incoming peer connections without blocking the window and displays `[LINK]` in the title bar once connected.
- In headless mode (`--frames N`), `--link-host` waits up to 3 seconds for a peer to connect and `--link-connect` retries for up to 3 seconds so two scripts launched together synchronize cleanly.
- If a connected peer stalls or disconnects mid-transfer, master transfers time out gracefully to open-bus `0xFF` so the emulator never freezes.

### Wire Protocol

Transfers use a minimal 2-byte framed protocol over a non-blocking TCP stream:

| Byte 0 (Type) | Byte 1 (Payload) | Meaning |
| ------------- | ---------------- | ------- |
| `0x01` | `0x00..0xFF` | Master-clocked serial transfer byte (`SB` shifted out by master) |
| `0x02` | `0x00..0xFF` | Slave reply byte (`SB` shifted out by slave, or `0xFF` if not armed) |

---

## Headless & CLI Options

`omggb` doubles as a fast deterministic test runner for ROM inspection, regression testing, screenshot capture, and serial test ROMs (such as Blargg's CPU instruction tests).

```sh
# Inspect cartridge header, mapper, sizes, and checksums
./omggb --demo --info

# Run 120 frames headlessly, save a PNG, and print deterministic CRCs + FPS
./omggb --demo --frames 120 --crc --screenshot demo.png

# Run a Blargg serial test ROM and print its serial output
./omggb cpu_instrs.gb --frames 600 --serial

# Force DMG mode with the Amber palette headlessly
./omggb --demo --dmg --palette 3 --frames 60 --crc --screenshot demo_amber.png
```

Example `--info` output:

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

Example `--frames 120 --crc --screenshot` output:

```text
screenshot: demo.png (160x144, 69337 bytes)
frames=120 fb_crc=0x2ee89790 audio_crc=0xfecec205 serial=none fps=1538.4
```

### Complete Option Reference

| Option | Description |
| ------ | ----------- |
| `<rom.gb\|rom.gbc>` | Path to a Game Boy or Game Boy Color ROM file |
| `--demo` | Launch the bundled **STAR BOY** GBC showcase game (default if no ROM given) |
| `--dump-demo <out.gbc>` | Export **STAR BOY** as a standalone `.gbc` ROM and exit `0` |
| `--info` | Print cartridge header metadata & checksum verification and exit `0` |
| `--dmg` | Force original Game Boy (DMG) hardware mode |
| `--gbc` | Force Game Boy Color (GBC) hardware mode |
| `--scale N` | Initial window scale `1..8` (default `4` → `640×576`) |
| `--palette N` | Initial DMG palette `0..4` or GBC color mode (`0` = LCD, `1` = Raw RGB) |
| `--mute` | Disable audio output and pace via wall clock |
| `--frames N` | Run `N` frames headlessly (no window or audio) and exit `0` |
| `--screenshot <out.png>` | Save final 160×144 PNG after headless run (defaults to `60` frames) |
| `--crc` | Print `frames= fb_crc= audio_crc= serial= fps=` summary after headless run |
| `--serial` | Print serial port output (`SB`/`SC`) as text or hex after headless run |
| `--link-host <port>` | Listen on `127.0.0.1:<port>` for a TCP Game Link Cable peer |
| `--link-connect <host:port>` | Connect to a TCP Game Link Cable host |
| `-h`, `--help` | Display usage, options, and controls |

---

## Architecture

Everything under `tools/gb/` is written in pure OMG with zero third-party dependencies:

| File | Role |
| ---- | ---- |
| `tools/gb/core.omg` | Hardware-accurate DMG + GBC emulation core in a single hot-path module: full Sharp SM83 CPU (all 256 base + 256 `CB` opcodes, HALT bug, EI delay, GBC double-speed `KEY1`), MMU + MBC1/2/3/5 + MBC3 RTC, falling-edge `DIV`/`TIMA` timer, scanline PPU (BG/Window/10-sprite OAM, GBC VRAM banking, 15-bit RGB555 CRAM palettes with LCD correction, GDMA/HDMA), 4-channel stereo APU at 44,100 Hz (sweep pulse, pulse, Wave RAM, LFSR noise + DC-blocking high-pass filter), serial link hooks, `"OGBS"` save states, and IEEE 802.3 CRC-32 helpers. |
| `tools/gb/omggb.omg` | Interactive, headless, and TCP-linked emulator frontend: CLI parser, cartridge header inspector, battery `.sav` persistence, 5-slot save states, 59.73 FPS audio-clock & wall-clock frame pacing, dual-key normalized joypad + `keyup` handling, 4× turbo fast-forward, title-bar status toasts, and non-blocking 2-byte TCP Game Link Cable networking. |
| `tools/gb/asm.omg` | Two-pass Sharp SM83 (Game Boy) macro assembler supporting full instruction set, local `.labels`, expressions, `equ`/`org`/`db`/`dw`/`ds`, and automatic Nintendo logo + header/global ROM checksum patching. |
| `tools/gb/demo.omg` | Source and asset generator for **STAR BOY**, a playable dual DMG+GBC arcade game with custom 8×8 pixel art, scrolling starfield, Window HUD, HRAM OAM DMA, and a 4-channel VBlank chiptune soundtrack. |
| `tools/gb/png.omg` | Standalone 8-bit truecolor RGB PNG encoder (zlib stored DEFLATE + Adler-32 + CRC-32) used for `--screenshot` and `F12` captures. |
