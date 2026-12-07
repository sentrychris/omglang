# OMG-OS

A **64-bit bare-metal x86-64 operating system** written **100% in OMG** — with **zero C compiler, zero NASM/GAS assembler, zero linker, and zero external bootloader**.

Running a single OMG script (`tools/os/build_os.omg`) uses OMG's own native x86-64 compiler backend to emit a flat 64-bit kernel binary, assembles a 2-stage BIOS bootloader (16-bit Real Mode → VESA VBE 32-bit Linear Framebuffer → Unreal Mode loader → 32-bit Protected Mode → 4 GiB identity paging → 64-bit Long Mode) from raw opcodes, formats a persistent 15 MiB **OMGFS v1** disk partition pre-loaded with starter OMG scripts, and writes both a 16 MiB raw disk image (`omgos.img`) and a Microsoft Fixed VHD (`omgos.vhd`) ready to boot in **VirtualBox**, **QEMU**, or real x86-64 hardware.

Inside the booted desktop, OMG-OS runs a preemptive hardware-timer multitasking kernel, PS/2 keyboard & mouse drivers, ATA PIO disk persistence, an in-kernel **OMG-VM** scripting engine, and six interactive graphical desktop applications in crisp `1024×768×32bpp` color.

---

## Quick Start

### 1. Build the Bootable Disk Images

From the repository root:

```sh
# Linux / macOS (directly on the OMG bytecode VM)
bin/omg tools/os/build_os.omg omgos

# Windows
bin\omg.exe tools\os\build_os.omg omgos
```

This produces `omgos.img` (`16,777,216` bytes, raw disk image) and `omgos.vhd` (`16,777,728` bytes, Fixed VHD with valid `conectix` footer and checksum).

> **Tip (sub-second rebuilds):** Compile the builder once to a native binary beside `tools/os/kernel/` for sub-second kernel iteration:
>
> ```sh
> bin/omg --build tools/os/build_os.omg tools/os/build_os
> ./tools/os/build_os omgos
> ```

You can also package any standalone custom raw-mode OMG kernel with `--kernel`:

```sh
bin/omg tools/os/build_os.omg --kernel path/to/my_kernel.omg [--entry kmain] [--isr isr_dispatch] custom
```

### 2. Boot in Oracle VirtualBox (Windows)

Launch an interactive graphical VM (128 MiB RAM, VBoxVGA, PS/2 keyboard/mouse, PIIX4 IDE):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/os/run-vbox.ps1 -VhdPath omgos.vhd
```

Run an automated headless boot verification capturing COM1 serial telemetry and a framebuffer PNG screenshot (automatically powers off and unregisters the temporary VM without touching `omgos.vhd`):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/os/run-vbox.ps1 `
    -VhdPath omgos.vhd -Headless -SerialLog boot.log -Screenshot screen.png -WaitSec 8
```

### 3. Boot in QEMU (Linux / macOS / Windows)

```sh
./tools/os/run-qemu.sh omgos.img
```

Extra arguments are forwarded directly to `qemu-system-x86_64` (for example `./tools/os/run-qemu.sh omgos.img -enable-kvm` on Linux). Or invoke QEMU directly:

```sh
qemu-system-x86_64 -m 128M -drive format=raw,file=omgos.img -serial stdio -vga std
```

### 4. Boot on Real x86-64 Hardware

`omgos.img` is a standard legacy-BIOS MBR raw disk image. On an x86-64 machine configured for Legacy BIOS / CSM boot with VESA VBE 32bpp graphics, PS/2 (or BIOS USB legacy emulation) input, and IDE/ATA compatibility mode, write `omgos.img` directly to a spare USB flash drive (e.g., `dd if=omgos.img of=/dev/sdX bs=1M status=progress` on Linux — **double-check `/dev/sdX` carefully**, as writing to the wrong device destroys data!).

---

## Architecture

### Source Layout

| File | Role |
| ---- | ---- |
| [`tools/os/build_os.omg`](build_os.omg) | Zero-dependency OS image builder: inline 16/32/64-bit x86 machine-code assembler (Stage 1 MBR + Stage 2 VBE/Unreal/PM32/LM64 bootloader), bare-metal kernel build driver (`native-x64.omg` `generate_bare`), OMGFS v1 formatter, and Fixed VHD writer |
| [`tools/os/kernel/hal.omg`](kernel/hal.omg) | Hardware Abstraction Layer: `BootInfo` & E820 parsing, COM1 serial (`0x3F8`) logging, 8259A dual PIC remapping, 48-entry 64-bit IDT, 100 Hz PIT timer, CMOS RTC, non-blocking PC speaker (`beep_start`), formatting utilities, and reboot/shutdown |
| [`tools/os/kernel/mem_sched.omg`](kernel/mem_sched.omg) | E820 Physical Memory Manager (4 KiB page bitmap covering up to 512 MiB), 16-byte-aligned coalescing kernel heap (`kmalloc`/`kcalloc`/`kfree`, 4–16 MiB), and preemptive round-robin task scheduler (up to 16 tasks, 16 KiB stacks, IRQ 0 preemption & voluntary `__yield`) |
| [`tools/os/kernel/drivers.omg`](kernel/drivers.omg) | PS/2 Keyboard (IRQ 1, Scancode Set 1 + `E0` extended keys + Shift/Ctrl/Alt/CapsLock), PS/2 Mouse (IRQ 12, 3-byte packet decoder), ATA PIO Primary Master (LBA28 R/W + cache flush), and **OMGFS v1** persistent filesystem |
| [`tools/os/kernel/omg_vm.omg`](kernel/omg_vm.omg) | Self-contained in-kernel OMG scripting interpreter (lexer, brace/proc pre-scanner, precedence-climbing evaluator over fixed pre-allocated arenas with 256 KiB string pool, 200,000-step runaway guard, and OS builtins) |
| [`tools/os/kernel/gui.omg`](kernel/gui.omg) | Double-buffered `1024×768×32bpp` graphical desktop (adaptive to `800×600` / `640×480`), pre-rendered cosmic gradient wallpaper, built-in 8×12 ASCII bitmap font, draggable Z-ordered window manager, taskbar, OMG Start Menu, cursor, and all 6 built-in apps |
| [`tools/os/kernel/main.omg`](kernel/main.omg) | `kernel_main` initialization sequence, `isr_dispatch` (CPU exception dump + spurious-IRQ-safe PIC dispatch for IRQ 0/1/12), background preemptive daemons (`sys/clockd`, `sys/sysmond`), and automated COM1 boot self-test |
| [`tools/os/run-vbox.ps1`](run-vbox.ps1) | VirtualBox launcher for Windows (interactive GUI and automated `-Headless` boot/screenshot/serial capture with safe VM teardown) |
| [`tools/os/run-qemu.sh`](run-qemu.sh) | QEMU x86-64 launcher (`128 MiB` RAM, raw disk image, serial stdio, standard VBE VGA) |

### Physical Memory Map (64-Bit Identity Mapped, 0–4 GiB)

| Physical Address | Size | Purpose |
| ---------------- | ---- | ------- |
| `0x0000_0500` | 1 B | BIOS boot drive number saved by Stage 1 |
| `0x0000_0600` – `0x0000_09FF` | 1 KiB | VESA VBE controller info (`0x0600`) & selected `ModeInfoBlock` (`0x0800`) |
| `0x0000_5000` – `0x0000_5C03` | ~3 KiB | BIOS INT 15h E820 memory map (`0x5000` count + up to 128 × 24 B entries at `0x5004`) |
| `0x0000_6000` – `0x0000_60FF` | 256 B | `BOOT_INFO` handoff block (`!OMGOS64` magic, VBE LFB address/geometry/RGB masks, E820 count, kernel/BSS sizes, OMGFS bounds) |
| `0x0000_7C00` – `0x0000_7DFF` | 512 B | Stage 1 MBR bootloader |
| `0x0000_7E00` – `0x0000_8DFF` | 4 KiB | Stage 2 bootloader (Real Mode → VBE → Unreal → PM32 → LM64) |
| `0x0001_0000` – `0x0001_3FFF` | 16 KiB | Stage 2 INT 13h disk bounce buffer (32 sectors per read) |
| `0x0002_0000` – `0x0002_5FFF` | 24 KiB | 64-bit page tables: PML4 (`0x20000`), PDPT (`0x21000`), 4× PD (`0x22000`–`0x25FFF` → 2,048 × 2 MiB identity pages = 4 GiB) |
| `0x0002_8000` – `0x0002_8039` | 58 B | Persistent 64-bit GDT (`0x28000`) & 10-byte GDTR (`0x28030`) |
| `0x0002_9000` – `0x0002_940F` | ~1 KiB | 48-entry 64-bit IDT (`0x29000`) & IDTR (`0x29400`) |
| `0x0009_F000` (grows down) | — | Initial kernel stack (`RSP`) |
| `0x0010_0000` – `0x001F_DFFF` | ≤ 1,016 KiB | Flat 64-bit OMG kernel binary (`_start` → `kernel_main`), `.data`, and zeroed `.bss` |
| `0x0040_0000` – `0x0040_3FFF` | 16 KiB | PMM 4 KiB page allocation bitmap (131,072 pages = 512 MiB tracked) |
| `0x0041_0000`+ | dynamic | PMM-allocated physical pages: coalescing kernel heap (4–16 MiB), GUI double-buffer & pre-rendered wallpaper, task stacks |
| MMIO (VBE LFB) | ~3 MiB | VESA VBE 32-bit Linear Framebuffer (identity-mapped within 0–4 GiB) |

### 16 MiB Disk & Fixed VHD Map

| Sector (LBA) | Byte Offset | Size | Contents |
| ------------ | ----------- | ---- | -------- |
| `0` | `0x000000` | 512 B | Stage 1 MBR bootloader, active partition #1 (`0x80`, type `0x83`, LBA `2048`, `30,720` sectors), signature `0x55AA` |
| `1` – `8` | `0x000200` | 4 KiB | Stage 2 bootloader (Real Mode → VBE → Unreal → PM32 → LM64) |
| `9` – `15` | `0x001200` | 3.5 KiB | Reserved |
| `16` – `2047` | `0x002000` | ≤ 1,016 KiB | 64-bit OMG kernel flat binary (loaded to `0x0010_0000`, starts with `0xFC` `cld`) |
| `2048` | `0x100000` | 512 B | **OMGFS v1** superblock (`"OMGFS01\0"`, `version=1`, `max_files=120`, `data_lba_rel=16`, `total_sectors=30720`) |
| `2049` – `2063` | `0x100200` | 7.5 KiB | OMGFS directory table (`120 × 64 B` entries: 32 B filename, flags, relative LBA, size, mtime) |
| `2064` – `32767` | `0x102000` | ~15 MiB | OMGFS data area: 120 fixed 64 KiB (`128`-sector) file slots at `LBA = 2048 + 16 + slot * 128` |
| *(VHD only)* | `0x1000000` | 512 B | Microsoft Fixed VHD footer (`"conectix"`, v1.0, disk type `2`, CHS `481/4/17`, deterministic kernel-derived UUID v4, one's-complement checksum) |

---

## Built-In Desktop Applications

The desktop boots directly into a dark-mode `1024×768×32bpp` window manager (adapting cleanly to `800×600` or `640×480`) with clickable desktop icons, draggable windows with minimize/close buttons, a taskbar with live window tabs and CMOS RTC clock, and an **OMG Start Menu** (`Esc` dismisses the menu, and it includes **Reboot** and **Shutdown** actions).

### 1. OMG Terminal (`omgshell`)

Interactive bare-metal shell (`omg@bare:/$ `) with 16-command history (`Up`/`Down`), scrollback (`PageUp`/`PageDown`), `Ctrl+L` to clear, and `Ctrl+C` to cancel the current line.

| Command | Description |
| ------- | ----------- |
| `help` | List all built-in shell commands |
| `ls` | List files stored on persistent OMGFS v1 storage with byte sizes |
| `cat <file>` | Print the contents of a file |
| `write <file> <text>` | Create or overwrite a file persistently via ATA PIO |
| `rm <file>` | Delete a file from OMGFS |
| `edit <file>` | Open (or create) `<file>` in **OMG Edit** |
| `run <file.omg>` | Execute an OMG script from OMGFS on the in-kernel **OMG-VM** |
| `eval <code>` | Evaluate an inline OMG snippet directly on the in-kernel **OMG-VM** |
| `ps` | Show all preemptive kernel tasks (`PID`, state, ticks, name) |
| `kill <pid>` | Terminate a background task (PID 0 `kernel/wm` is protected) |
| `mem` | Inspect E820 physical RAM pages and coalescing kernel heap stats |
| `cpu` / `info` | Display CPU, VBE framebuffer, ATA, and OS info |
| `date` | Show current CMOS RTC date/time and PIT uptime |
| `beep [hz]` | Play a PC speaker tone (default `660` Hz, clamped to `100`–`4000` Hz) |
| `clear` | Clear terminal output |
| `reboot` | Reboot the machine |
| `shutdown` / `halt` | Power off / halt the machine |

### 2. OMG Edit

Multi-line code and text editor (up to 4 KiB per file) with line numbers, mouse click-to-position cursor, `Arrow` / `Home` / `End` / `Tab` (4 spaces) / `Backspace` / `Delete` editing, and a live output console at the bottom:

- **Save (`Ctrl+S`)** — flushes the buffer to persistent ATA PIO **OMGFS v1** storage (survives reboot!) and plays a confirmation chime.
- **Run (`Ctrl+R`)** — executes the open buffer directly in the in-kernel **OMG-VM** and streams `emit` output into the bottom pane.
- **New** — opens a fresh `untitled.omg` template.

### 3. OMG Files

Visual file browser for persistent **OMGFS v1** storage showing color-coded `OMG` / `TXT` badges, filenames, and byte sizes. Select any file and click **Edit** (opens in OMG Edit), **Run** (executes in OMG Terminal), **Delete**, or **Refresh**.

### 4. System Monitor (`SysMon`)

Real-time hardware and kernel telemetry dashboard driven by the preemptive `sys/sysmond` background daemon:

- **E820 Physical RAM** usage bar (`used / total MiB`)
- **Kernel Heap** usage bar (`used / total KiB`)
- **Uptime** and **preemptive context-switch** counters
- **64-sample live scheduler activity sparkline**
- **Live kernel task table** (`PID`, `RUN`/`RDY`/`SLP`/`DED`, tick count, task name)

### 5. OMG Paint

Interactive `320×220` pixel-art studio featuring a 16-color retro palette, **1px / 3px / 6px** brush sizes with smooth line interpolation across drag events, and a **Clear** button.

### 6. OMG Snake

Playable `22×16` arcade game with live **SCORE** and **BEST** counters, progressive speed scaling, and PC speaker sound effects when eating apples or colliding. Control with **Arrow keys** or **WASD**, and restart with **R**, **Enter** (on game over), or the **Restart** button.

---

## Embedded OMG-VM Scripting & OS Builtins

OMG-OS includes a zero-leak, arena-backed **OMG-VM** interpreter (`tools/os/kernel/omg_vm.omg`) that executes OMG scripts directly inside the kernel — runnable from `OMG Terminal` (`run` / `eval`), `OMG Edit` (`Ctrl+R`), and `OMG Files` (**Run**).

**Supported language subset:** `;;;omg` header, `alloc`, `proc` (recursion up to depth 32), `return`, `if`/`elif`/`else`, `loop`, `break`, `continue`, `emit`, `true`/`false`/`none`, `and`/`or`/`not`, integers/booleans/strings, `:=`, `+=`, `-=`, `*=`, arithmetic (`+`, `-`, `*`, `/`, `//`, `%`), bitwise (`&`, `|`, `^`, `~`, `<<`, `>>`), comparisons (`==`, `!=`, `<`, `<=`, `>`, `>=`), and a 200,000-step guard against runaway loops.

### OMG-VM Builtins

| Builtin | Description |
| ------- | ----------- |
| `ticks()` | Current 100 Hz PIT timer tick count |
| `uptime()` | System uptime in whole seconds |
| `mem_free()` | Free physical RAM in bytes |
| `mem_total()` | Total physical RAM in bytes |
| `tasks()` | Number of active scheduler tasks |
| `files()` | Number of active files on OMGFS |
| `beep(hz, ms)` | Play a PC speaker tone and sleep for its duration (`ms`, capped at 2 s) |
| `sleep(ms)` | Sleep preemptively via the kernel scheduler |
| `read_file(name)` | Read a file from persistent OMGFS (`""` if not found) |
| `write_file(name, text)` | Write text persistently to OMGFS (`1` on success, `0` on failure) |
| `abs(x)` | Absolute value of integer `x` |
| `str(x)` | Convert integer, boolean, or string to string |
| `length(s)` | Length of string `s` in bytes |

### Pre-Installed Starter Files (OMGFS v1)

Every freshly built image ships with six files pre-populated on OMGFS:

- `readme.txt` — quick-reference welcome guide
- `hello.omg` — prints live uptime ticks and free RAM
- `fib.omg` — recursive Fibonacci (`fib(15) = 610`, also verified during boot self-test)
- `primes.omg` — prime sieve up to 100
- `melody.omg` — retro PC speaker chiptune melody
- `notes.txt` — scratchpad for testing ATA PIO disk persistence across reboots

---

## Running the Test Suite

Run the fast OMG-OS build and binary disk-image verification suite (~2 seconds, zero Python/Node dependencies — verifies `--check`, default & custom `--kernel` builds, exact image sizes, MBR signature & partition table, Stage 2 bootloader, kernel entry stub & size budget, OMGFS v1 superblock & all 6 starter files, Fixed VHD footer & checksum, and `run-qemu.sh` syntax):

```sh
tests/run.sh os
```

On Windows with Oracle VirtualBox installed, enable the optional live headless hypervisor boot check (boots `omgos.vhd` via `run-vbox.ps1 -Headless`, verifies COM1 self-test output for PIT preemption, `OMG-VM fib.omg (rc=0) -> fib(15) = 610`, `Desktop ready`, and valid framebuffer PNG capture):

```sh
OMG_OS_LIVE_BOOT=1 tests/run.sh os
```
