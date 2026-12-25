# Status

Where OMG and OMG OS stand, subsystem by subsystem, and what the rating
rests on. Last full audit: 2026-12-24, at commit `ab3afbc`, on Linux
x86-64 and QEMU 8.2 without KVM. How each figure was obtained is in
[the audit journal](docs/engineering/2026-12-24-audit.md).

| Level | Name | Means |
| ----: | ---- | ----- |
| 0 | Absent | Nothing there |
| 1 | Experimental | A first proof of concept |
| 2 | Functional | The basics work |
| 3 | Integrated | Works correctly with the other parts |
| 4 | Reliable | Well tested and stable |
| 5 | Production-grade | Secure, fast, robust and maintainable |

Nothing is rated 5. A rating goes up only with evidence that someone
else can repeat: a suite in CI, a benchmark, a boot log.

## In short

- **The language is the strong half.** It compiles itself, runs four
  ways, and all 935 checks of `tests/run.sh` pass on Linux. Its weak
  spots are errors that are found only when a program runs, slow loops
  without a build, and no way to use more than one core.
- **The operating system is a working demonstration, not yet a
  platform.** It boots to a desktop in about 0.7 seconds and keeps files
  across a reset, and a fault ends one task and not the machine. It
  runs programs built with `omg` in user mode. The applications that come
  with it are still a part of the kernel; the desktop that replaces them
  is in `tools/desktop`.
- **Never tried on real hardware**, as far as anything in the repository
  shows.

## The language

| Subsystem | Level | Evidence | Largest gap |
| --------- | ----: | -------- | ----------- |
| Lexer, parser, code generator | 4 | `syntax` and `conformance` suites; the `fuzz` suite makes random programs, damages real ones, and compares four back ends with an interpreter of its own | |
| Static checking (`omg --check`) | 2 | Finds undefined names, and missing or wrongly called module exports | No types: `1 - [1]` is found when it runs |
| Type system | 0 | Values carry their types at run time only | Optional annotations and a checker (L9) |
| Diagnostics | 2 | One clear line, with file and line number | Stops at the first error; no column, no source line shown (L8) |
| Errors and tracebacks | 4 | `try` / `except` / `finally` and tracebacks agree on every back end | |
| Bytecode VM | 4 | Runs the whole corpus and the REPL | 200 to 700 times slower than a built program on loops (L12) |
| x86-64 back end and runtime | 4 | Corpus, self-rebuild, second rebuild byte-identical; Linux and Windows in CI | Loops run at half the speed of the C route (L14) |
| C back end and runtime | 3 | Corpus passes under AddressSanitizer and UndefinedBehaviorSanitizer in CI; strings, lists and dicts are given back | A caught error leaves memory behind (L22); `omg` itself takes gcc five minutes at `-O1` (L24) |
| JavaScript back end and runtime | 3 | Corpus passes under node; runs the web playground | No sockets, windows or sound |
| Memory management | 3 | Reference counting; no growth for objects, strings, lists, dicts and closures, on x86-64 and through C | Cycles are never freed |
| Concurrency | 1 | One event loop over `tcp_poll`; `fork` on Unix | No threads, tasks or use of a second core (L11) |
| Foreign function interface | 3 | All ten builtins, callbacks included, on Windows and in C builds | A normal Linux build cannot load a shared library |
| Standard library | 3 | 17 modules with conformance programs | No dates, no processes, no compression, no TLS as a module |
| Compile-time evaluation | 1 | Constants are folded | Nothing the programmer can ask for |
| Low-level code (raw mode) | 2 | The runtime and the OS kernel are written in it | No named layouts: fields are read by adding offsets by hand (L10) |
| Building and cross-compiling | 4 | Builds itself in about 1.2 s; Linux and Windows build for each other | ARM and macOS need a C compiler |
| Formatter and test runner | 3 | `omg --fmt`, `omg --test`, `std/test` | |
| Debugging and profiling | 1 | Tracebacks, `--disasm` | No debugger, no profiler, no debug information in executables (L15) |
| Editor support | 4 | VS Code extension with a language server, 61 tests in CI | Written in TypeScript as a second front end, so every syntax change is made twice |
| Packages | 0 | | No manifest, versions or way to fetch one (L16) |
| Releases | 1 | A workflow builds, tries and publishes all files from a tag, and was tried without publishing | There has been none yet (T6) |

## OMG OS

| Subsystem | Level | Evidence | Largest gap |
| --------- | ----: | -------- | ----------- |
| BIOS boot | 4 | The `os-boot` suite boots five machines in QEMU on every pull request, 32 MiB to 5 GiB, `pc` and `q35`, and reads the verdict of the kernel's self-test | |
| UEFI boot | 0 | OVMF finds nothing to boot | Most machines sold today have no BIOS mode (K6) |
| Physical memory | 2 | Page bitmap and a heap that merges free blocks | Uses 512 MiB at most; the heap is at most 16 MiB (K7) |
| Memory protection | 3 | Address 0 is not mapped, no page is both writable and executable, stacks have guard pages; the `os-boot` suite breaks these rules on purpose | The applications inside the kernel can still do anything (K11) |
| Interrupts and timer | 2 | 8259 PIC, lines that PCI devices share, 100 Hz PIT, 48 vectors | No APIC, so no second core and no message interrupts (K8) |
| Scheduler | 2 | 16 kernel tasks, preemptive, round robin; floating-point registers are saved | One core (K8) |
| Processes, system calls, program loading | 2 | Loads what `omg --build` makes for Linux into an address space of its own, in ring 3, and answers its system calls; in the `os-boot` suite | Starting programs from programs is finished, not merged (K16) |
| Faults | 3 | A fault ends the task that made it, says what and where, and the rest goes on; checked in CI | |
| PCI | 2 | Finds the devices of both QEMU boards | |
| ACPI, power | 1 | Power off by writing to three ports that virtual machines watch | Real machines will not switch off |
| Keyboard and mouse | 2 | PS/2, with a wheel | No USB (K10) |
| Disk drivers | 3 | IDE, SATA through AHCI, and NVMe; retries, disks that report errors, the right disk among several, on `pc` and `q35` in CI | The processor waits for the disk (K15) |
| File system (OMGFS) | 1 | Files survive a reset; 120 files in one flat folder | No file over 64 KiB; a crash while saving can lose the old contents (K5) |
| Network | 1 | A driver for the Intel e1000 card | IP, TCP, sockets (K9) |
| Audio | 2 | Sound Blaster 16 and PC speaker, four voices | Hardware that real machines no longer have |
| Graphics | 2 | 1024 × 768 frame buffer set up through VESA, only what changed is redrawn | One display, one fixed mode |
| Window manager and shell | 3 | Move, resize, tile, taskbar, start menu, clipboard | Applications are part of it, not programs that talk to it (K11). Its successor is below, under programs |
| Text | 1 | One 8 × 12 bitmap font | |
| Accessibility, scaling, notifications, drag and drop | 0 | | |
| Terminal and shell | 2 | 30 or so commands, history | Fixed commands, no pipes, no programs |
| Editor, files, system monitor, paint, calculator, synth, 3D, snake | 2 | All open and draw | The editor holds 4 KiB; there is one folder |
| Running OMG programs | 1 | A separate interpreter for a small part of the language: whole numbers and strings only, one statement to a line | No lists, dicts, floats, `for`, classes or imports; retire it with K11 ([ADR 2](docs/adr/0002-programs-on-omg-os.md)) |
| Users, permissions | 0 | | |
| Installing, updating, recovery | 0 | An image to write to a disk by hand | |
| Real hardware | 0 | No record of any machine it was tried on | Needs a person with a machine |

## Programs in `tools/`

| Program | Level | Evidence |
| ------- | ----: | -------- |
| HTTP server library | 4 | 114 checks; no TLS on the server side |
| Drawing library (fonts, shapes, pictures) | 3 | `draw` suite: kerning against HarfBuzz, letters against FreeType. No hinting, no right to left |
| Shell of the new desktop | 3 | `desktop-shell` suite: six scripted users who read what a screen reader would. On OMG OS by hand, not in its suite yet |
| Toolkit for programs with a window | 3 | `ui` suite: events in, pictures and spoken text out, at two scales; the shell and the editor are made of it. No right to left, no input methods |
| Text editor, settings | 3 | `edit` and `settings` suites, without a screen |
| Window server of the new desktop | 3 | Runs the web browser, OMG-DOOM, the Game Boy emulator and the video player side by side; `desktop` suite with a scripted user and random requests. On Linux in a window; on OMG OS by hand, not in its suite yet |
| First program and services of OMG OS | 2 | `init` suite on Linux: order, crashes, logs, nonsense requests; started by the kernel of OMG OS by hand, not in its suite yet |
| Web browser, JavaScript engine, TLS | 3 | 77 checks offline against reference vectors, 5,117 questions of Project Wycheproof, Node and Chromium. The cryptography has had no outside review; [the manual](docs/11-browser.md) lists which sums take a time that depends on secrets |
| Video player (H.264, AAC, MP4) | 4 | Matches ffmpeg's checksums; 42 checks |
| Game Boy, Color and Advance emulator | 4 | 62 checks, hardware test programs among them |
| SQL database | 3 | 19 checks; no indexes, joins or transactions |
| Unix tools, JSON, Markdown, editor | 3 | 13 checks |
| Pulse, OMG-GPT, OMG-Craft | 3 | 119, 108 and 170 checks of their own, in the `apps` suite |
| OMG-DOOM | 3 | 227 checks of its own in the `apps` suite, random games among them; its window and sound are not covered |
| RG35XXSP edition | 1 | Passes `--check`. Needs the device, and was not run for this audit |

## The project itself

| Thing | Level | Evidence |
| ----- | ----: | -------- |
| Tests | 4 | 24 suites, 935 checks, about four minutes on four processors |
| Continuous integration | 3 | Linux, Windows, macOS and bare systems, all green on #138. Machines for macOS are scarce, so changes that cannot affect it skip it until they are on main |
| Bootstrap | 4 | `bin/omg` rebuilds itself to the same bytes; the frozen Rust seed was not tried in this audit |
| Benchmarks | 3 | [`benchmarks/`](benchmarks/README.md); a workflow compares a changed toolchain with the one on `main` |
| Fuzzing, sanitizers | 3 | [`tests/fuzz`](tests/fuzz/README.md) with a fixed seed in every run, random ones by hand; a CI job for the sanitizers. It found 11 bugs, all fixed |
| Website | 2 | Failed to build from `3dc7759` until the fix that came with this page |

The codes (L9, K5, T6) are items in [BACKLOG.md](BACKLOG.md).
