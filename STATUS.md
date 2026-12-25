# Status

Where OMG and OMG OS stand, subsystem by subsystem, and what the rating
rests on. Last full audit: 2026-12-24, at commit `ab3afbc`, on Linux
x86-64 and QEMU 8.2 without KVM. How each figure was obtained is in
[the audit journal](docs/engineering/2026-12-24-audit.md). Rows that
changed since then rest on the suites they name; the last of them came
with the machine code for ARM on 2026-12-26 (#174).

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
  ways, and starts a program as machine code in a millisecond. Its weak
  spots are that there is no release and no way to fetch packages yet, and
  that programs built through C keep some memory after a caught error.
- **The operating system runs ordinary programs.** It starts from BIOS and
  UEFI, can be installed on a disk, asks who will use it, and shows a
  desktop on which each program is a process of its own. It
  compiles its own compiler and kernel. All of this was seen in QEMU only.
- **Never tried on real hardware**, as far as anything in the repository
  shows. Nobody outside the project has looked at its security.

## The language

| Subsystem | Level | Evidence | Largest gap |
| --------- | ----: | -------- | ----------- |
| Lexer, parser, code generator | 4 | `syntax` and `conformance` suites; the `fuzz` suite makes random programs, damages real ones, and compares four back ends with an interpreter of its own | |
| Static checking (`omg --check`) | 3 | Undefined names, wrongly called modules, and values of a kind that can only fail, with written types or without. All 2,344 lines that it called wrong in 861 random programs did fail, and it was silent about 260 programs of the repository; `types` suite | Says nothing where something could be right |
| Type system | 3 | Optional types for variables, parameters and results, which hold on all back ends ([ADR 13](docs/adr/0013-optional-types.md)) | None for fields of classes or raw mode; the kind of what is in a list is looked at by `--check` only |
| Diagnostics | 3 | A syntax error shows the line, a marker under the place and often a hint, up to ten at once; `syntax` suite | Errors that are found when a program runs have a line and no column |
| Errors and tracebacks | 4 | `try` / `except` / `finally` and tracebacks agree on every back end | |
| Bytecode VM | 4 | Runs the whole corpus and the REPL; `omg --vm` | Slow on loops, which matters little since `omg foo.omg` runs machine code |
| x86-64 back end and runtime | 4 | Corpus, self-rebuild, second rebuild byte-identical; Linux and Windows in CI; 47,000 random procedures gave the same as on the VM. Faster than the C route on `nbody` and `matmul`, 1.2 to 1.9 times slower on `mandelbrot`, `gcd` and `sieve`. `memory` suite: a runtime that watches what it hands out and gets back | No debug information on Windows (L33) |
| ARM back end: Linux and macOS | 3 | The same optimiser and runtime as for x86-64 ([ADR 32](docs/adr/0032-machine-code-for-arm.md), [ADR 33](docs/adr/0033-machine-code-for-macos.md)). CI runs the suites on a real ARM machine and a real Mac, and `omg` builds itself there; every instruction is compared with the GNU assembler's | On macOS no windows, no sound and no `--debug`; no kernel for ARM in machine code |
| C back end and runtime | 3 | Corpus passes under AddressSanitizer and UndefinedBehaviorSanitizer in CI; strings, lists and dicts are given back | A caught error leaves 111 to 1,081 bytes behind (L22); `omg` itself took gcc five minutes at `-O1` (L24) |
| JavaScript back end and runtime | 3 | Corpus passes under node; 3,866 random programs did the same as on the other back ends; runs the web playground. Whole numbers are Numbers since #174: the interpreter in the playground takes a quarter of the time | No sockets, windows or sound |
| Memory management | 4 | Reference counting, and a search for values that hold each other ([ADR 18](docs/adr/0018-values-that-hold-each-other.md)); an error that is caught leaves nothing behind in machine code. The `cycles` suite runs the language's tests with a search at every 7th chance | The program stands still during a search: 28 ms with 100,000 values in use |
| Concurrency | 2 | One event loop over `tcp_poll`; `std/workers` shares a list of work out to copies of the program ([ADR 16](docs/adr/0016-workers-are-copies.md)): four of them take 81 ms for what takes one 272 | One after the other on Windows (L38) and in JavaScript; no threads, by design |
| Foreign function interface | 3 | All ten builtins, callbacks included, on Linux, Windows and in C builds; tried with SQLite and SDL2 | Not in the interpreter and the REPL |
| Standard library | 3 | 20 modules with conformance programs, processes and files among them | No dates, no compression, no TLS as a module |
| Compile-time evaluation | 1 | Constants are folded | Nothing the programmer can ask for |
| Low-level code (raw mode) | 3 | The runtime and the OS kernel are written in it; [layouts](docs/adr/0008-layouts-in-raw-mode.md) name the fields of what is in memory | The kernel still reads most of its fields by adding offsets |
| Building and cross-compiling | 4 | Builds itself in about 1.2 s; Linux, Windows and macOS, on x86-64 and ARM, build for each other | Macs from Intel's time need a C compiler |
| Formatter and test runner | 3 | `omg --fmt`, `omg --test`, `std/test` | |
| Debugging and profiling | 3 | `omg --profile`; `--build --debug` for gdb and perf, the kernel of OMG OS included; `gdb` suite | Nothing for Windows (L33) |
| Editor support | 4 | VS Code extension with a language server, 61 tests in CI | Written in TypeScript as a second front end, so every syntax change is made twice |
| Packages | 1 | `import "packages/name"` finds the packages of a project | No manifest, versions or way to fetch one on `main` yet (L16) |
| Releases | 1 | A workflow builds, tries and publishes all files from a tag, and was tried without publishing | There has been none yet (T6) |

## OMG OS

Seen in QEMU, on its `pc` and `q35` boards. The suites are `os-boot`,
`os-net`, `os-install`, `os-unix`, `os-self`, and `os-system`, which starts
the whole system and uses it as a person would: about 1,600 checks. All run on pull requests that
touch the system. Where a program calls the kernel, Linux is the
reference: the same file runs on both and must print the same.

| Subsystem | Level | Evidence | Largest gap |
| --------- | ----: | -------- | ----------- |
| Starting from BIOS and UEFI | 4 | `os-boot` starts machines of 32 MiB to 5 GiB both ways and reads the verdict of the kernel's self-test | Not with Secure Boot |
| Physical memory | 3 | All of it, up to 512 GiB by design; tried with 5 GiB | |
| Memory protection | 3 | Each program in ring 3 in memory of its own; no page is both writable and executable, stacks have guard pages; the suite breaks these rules on purpose | A driver or a filesystem with a mistake in it can still do anything: they run in ring 0 |
| Interrupts and timer | 3 | Message interrupts for disks, USB and network; PCs without the old timer | |
| Scheduler | 3 | Preemptive, up to 16 processor cores under one kernel lock; up to 1,024 tasks, and whoever has had least is next ([ADR 25](docs/adr/0025-who-runs-next.md)), with `nice` and programs tied to a core. Starting a program while 900 others run takes 3 ms. Waits end to the microsecond | One lock for the kernel; files wait for one another (K34) |
| Processes and system calls | 3 | More than 200 of Linux's calls: `fork`, `execve`, threads, files in memory, shared libraries, `epoll`, timers, pipes, terminals, sessions, signals, job control, limits. GNU bash, busybox, Python, git and Perl as Ubuntu builds them printed the same as on Linux, by hand. Random calls from many programs at once in every run | No `inotify`, no `/proc/PID/fd` (K41); no extended attributes, no classes for real time |
| Faults | 3 | A fault ends the program that made it, says what and where, and the rest goes on | |
| ACPI, power | 3 | Switches off through the tables on both boards; the power button is heard; damaged tables are refused | No sleep, no battery |
| Keyboard, mouse, USB | 3 | PS/2; xHCI with hubs, keyboards, mice and sticks that come and go | No other kind of USB controller, no touchpads beyond a mouse |
| Disk drivers | 3 | IDE with DMA, SATA, NVMe, virtio and USB sticks, with interrupts; retries, disks that report errors, sticks that are pulled out | Only sectors of 512 bytes (K36) |
| File system ([OMGFS 3](tools/os/OMGFS.md)) | 3 | Names of 255 bytes, files with several names, a checksum for every block, nothing written over that is still needed ([ADR 24](docs/adr/0024-filesystem.md)). Over 10,000 power cuts, one at each write, disks that refuse, and 1,400 disks made to do harm, in `os`; a second reader written from the description alone; power cuts in `os-boot` | Never on a real disk. Renaming takes twice as long as with the one before, `fsync` too |
| Disks of other systems | 3 | FAT12, 16 and 32, MBR and GPT; `fsck.fat`, `mtools` and `sfdisk` are the judges | Not NTFS, exFAT or ext4 |
| Network | 3 | IPv4 and IPv6, DHCP, TCP with selective acknowledgements, UDP, DNS; eight programs make the same socket calls here and on Linux and get the same answers; a program at the other end of the cable loses, repeats and forges packets; `ping`, `ip` and `netstat` of BusyBox run unchanged; `http_server.omg` serves pages to Linux | No multicast (K38), no DHCPv6; never in a real IPv6 network |
| Firewall | 2 | Rules for who may call and be called, over both kinds of addresses; a whole system starts with one that lets nobody in; part of `os-net` | No review from outside |
| Network cards | 2 | Intel, Realtek, virtio, and adapters on USB; one card of each family in QEMU passes the same tests | No real card, adapter or phone was tried (K27) |
| Sound | 3 | HD Audio and Sound Blaster 16; [a sound server](tools/desktop/sound/README.md) mixes programs, with a volume for each. `os-system` finds two programs that play at once in the recording of the card | Never heard from a real sound chip |
| Screen | 2 | A frame buffer at 1024 × 768, or what UEFI gives | One display, no choice of size, no acceleration |
| First program and services | 3 | `init` suite on Linux: order, crashes, logs, nonsense requests; starts the desktop in `os-system` | |
| Users, passwords, permissions | 3 | [A login screen](tools/login/README.md), `admin`, a screen that locks; hashes compared with OpenSSL; `login` suite on Linux, the real thing in `os-system` ([ADR 10](docs/adr/0010-users-and-logging-in.md)) | No review from outside (K29) |
| Building itself | 3 | `os-self`: on OMG OS, `omg` compiles its own source, and the result builds the kernel and a disk, both the same as on Linux, byte for byte; the disk starts and passes the self-test | The disk with the whole desktop takes too long there without KVM to be tested |
| Installing | 3 | [The installer](tools/os/install/README.md) puts the system on a whole disk and erases what was there, after asking; in text or in a window. `os-install` starts from that disk alone | Not beside another system on the same disk; seen in QEMU only |
| Encrypted disks | 3 | [LUKS2](tools/os/crypt/README.md) as Linux writes it, opened by `cryptsetup` and the other way round; the password is asked for before the system starts ([ADR 15](docs/adr/0015-encrypted-disks.md)); part of `os` and `os-boot` | Nobody outside has reviewed the cryptography |
| Updating, recovery | 3 | Two systems on a disk; [an update](tools/os/update/README.md) is signed, tried once, and undone when it does not prove itself ([ADR 12](docs/adr/0012-updates-that-can-be-undone.md)); a disk that does not start can be repaired. `os` fails or loses every single write of an update and a repair once; `os-boot` does it from BIOS and UEFI | No key of the project, so no official updates (I9); no window for it (I8) |
| The console of the kernel | 3 | What is on the screen until a program takes it, with commands for files, disks, programs and the network; used all through `os-boot` | Its font has no letters beyond ASCII |
| Real hardware | 0 | No record of any machine it was tried on | Needs a person with a machine (T9) |

## Programs in `tools/`

| Program | Level | Evidence |
| ------- | ----: | -------- |
| HTTP server library | 4 | 114 checks; no TLS on the server side |
| Drawing library (fonts, shapes, pictures) | 3 | `draw` suite: kerning against HarfBuzz, letters against FreeType; JPEG to the bit as libjpeg-turbo for 5,750 files, web fonts as fontTools reads them. No hinting, no right to left |
| Shell of the desktop (bar, launcher, messages, pictures of the screen) | 3 | `desktop-shell` suite: scripted users who read what a screen reader would; on OMG OS in `os-system` | |
| Toolkit for programs with a window | 3 | `ui` suite: events in, pictures and spoken text out, at two scales; the shell and all applications are made of it. Dragging between programs, also those of others (`drag` suite) | No right to left, no input methods (G18); nothing reads the spoken text to anybody yet (G19) |
| Editor, terminal, files, settings, monitor, pictures, calculator, disk space | 3 | A suite each, without a screen, with a user who does things at random; the terminal is compared with tmux | On Windows only what CI opens |
| Help (guides, a page for each program and command, search, `man`, F1) | 3 | `help` suite: the window with keys, mouse and a user who does things at random; the options in the pages are compared with the programs; F1 and `man` on OMG OS in `os-system` | In English only (G28); not in the browser and the games, which draw their own windows |
| Window server of the desktop | 3 | Runs the web browser, OMG-DOOM, the Game Boy emulator and the video player side by side; `desktop` suite with scripted users and random requests. 39 keyboards with dead keys, checked against X11's tables | Never tried with a real keyboard |
| Web browser, JavaScript engine, TLS | 2 | 118 checks offline against reference vectors, 6,320 questions of Project Wycheproof, Node and Chromium. Pages of different sites are kept apart, and certificates that were taken back are refused | Nobody outside has reviewed the cryptography, so do not log in with it where a stolen password would hurt; [the manual](docs/11-browser.md) lists which sums take a time that depends on secrets. Of 20 well-known public pages, opened next to Chromium by hand, all load and 9 look much as they should: many public pages can be read, few look right (T17 to T24). That was through a proxy, so TLS with the sites themselves is still untried. No Content-Security-Policy yet (T15) |
| Music player, and readers of MP3, FLAC, Vorbis, Opus, AAC and M4A | 3 | `audio` and `music` suites; FLAC and ALAC to the bit as the reference programs, the others at most 1 of 32,768 beside but for 42 of 4,600 files ([figures](tests/audio/README.md)); on OMG OS in `os-system` | Compared as numbers: nobody has listened to it. In English only |
| Video player (H.264, AAC, MP4) | 4 | Matches ffmpeg's checksums; 42 checks |
| Game Boy, Color and Advance emulator | 4 | [What passes and what does not](tools/gb/ACCURACY.md): 5,639 of 6,130 free test programs for the Game Boy, 932 of 940 free games look as in SameBoy; the timing of the Advance's cartridge is the weak side (G41) |
| SQL database | 3 | 19 checks; no indexes, joins or transactions |
| Command shell | 3 | `shell` suite: 312 scripts and 494 made up ones do the same as under `dash`; somebody types at it, with Ctrl-Z, `fg` and `bg`, on Linux and on OMG OS | bash's additions are mistakes in it, by design |
| Commands (`ls`, `cp`, `grep`, `ps`, `less`, `patch` ...) | 3 | `unix` suite: about 2,400 calls must print what GNU's commands (for a few, Debian's) printed for them; `os-unix` asks the same on OMG OS | [What differs](tools/unix/README.md) is listed |
| JSON, Markdown, `nano` | 3 | `tools` suite |
| Pulse, OMG-GPT, OMG-Craft | 3 | 119, 108 and 170 checks of their own, in the `apps` suite |
| OMG-DOOM | 3 | 227 checks of its own in the `apps` suite, random games among them; its window and sound are not covered |
| RG35XXSP edition | 2 | Starts from a card by itself and plays three games at full speed on one real device. `handheld-saves` and `handheld-card` on Linux: saves survive a power cut after each of 711 writes. Pulling the card, charging and other versions of the device were not tried on a real one |

## The project itself

| Thing | Level | Evidence |
| ----- | ----: | -------- |
| Tests | 4 | 57 suites, about 2,000 checks, about ten minutes on four processors, half of it for OMG OS in QEMU |
| Continuous integration | 3 | Linux on x86-64 and ARM, Windows, macOS and bare systems, all green on #174. Machines for macOS are scarce, so changes that cannot affect it skip it until they are on main |
| Bootstrap | 4 | `bin/omg` rebuilds itself to the same bytes; the frozen Rust seed was not tried in this audit |
| Benchmarks | 3 | [`benchmarks/`](benchmarks/README.md); a workflow compares a changed toolchain with the one on `main` |
| Fuzzing, sanitizers | 3 | [`tests/fuzz`](tests/fuzz/README.md) with a fixed seed in every run, random ones by hand; a CI job for the sanitizers. It found 11 bugs, all fixed |
| Website | 2 | Failed to build from `3dc7759` until the fix that came with this page |

The codes (L22, K29, T6) are items in [BACKLOG.md](BACKLOG.md).
