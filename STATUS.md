# Status

Where OMG and OMG OS stand, subsystem by subsystem, and what the rating
rests on. Last full audit: 2026-12-24, at commit `ab3afbc`, on Linux
x86-64 and QEMU 8.2 without KVM. How each figure was obtained is in
[the audit journal](docs/engineering/2026-12-24-audit.md). Rows that
changed since then rest on the suites they name. What has changed since the first
release, 0.2.0, is in [the changelog](CHANGELOG.md).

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
  spots are that hardly anybody outside the project has used it and that
  programs built through C keep some memory after a caught error.
- **The operating system runs ordinary programs**, those of Linux
  among them. It starts from BIOS and UEFI, can be installed on a disk
  or tried from a stick, asks who will use it, and shows a desktop in 19
  languages on which each program is a process of its own. It compiles its
  own compiler and kernel. Nearly all of this was seen in virtual machines only.
- **One PC has it installed**, since 27 December 2026:
  [a laptop](docs/handoff/disks-and-devices.md#the-first-laptop), an Asus
  X1500E. The other real machine is a handheld, the Anbernic RG35XXSP. Nobody
  outside the project has looked at its security or its cryptography.

## The language

| Subsystem | Level | Evidence | Largest gap |
| --------- | ----: | -------- | ----------- |
| Lexer, parser, code generator | 4 | `syntax` and `conformance` suites; the `fuzz` suite makes random programs, damages real ones, and compares four back ends with an interpreter of its own | |
| Static checking (`omg --check`) | 3 | Undefined names, wrongly called modules, and values of a kind that can only fail, with written types or without. All 2,344 lines that it called wrong in 861 random programs did fail, and it was silent about 260 programs of the repository; `types` suite | Says nothing where something could be right |
| Type system | 3 | Optional types for variables, parameters and results, which hold on all back ends ([ADR 13](docs/adr/0013-optional-types.md)) | None for fields of classes or raw mode; the kind of what is in a list is looked at by `--check` only |
| Diagnostics | 3 | A syntax error shows the line, a marker under the place and often a hint, up to ten at once; `syntax` suite | Errors that are found when a program runs have a line and no column |
| Errors and tracebacks | 4 | [`stdlib_data`](tests/conformance/stdlib_data.omg) checks the error kinds for malformed input, wrong types and byte offsets on the VM, in machine code, through C and in JavaScript ([ADR 42](docs/adr/0042-errors-have-kinds.md)) | Catching another error during cleanup can lose the original traceback (L46) |
| Bytecode VM | 4 | Runs the whole corpus and the REPL; `omg --vm` | Slow on loops, which matters little since `omg foo.omg` runs machine code |
| x86-64 back end and runtime | 4 | Corpus, self-rebuild, second rebuild byte-identical; Linux and Windows in CI; 47,000 random procedures gave the same as on the VM. Faster than the C route on `nbody` and `matmul`, 1.2 to 1.9 times slower on `mandelbrot`, `gcd` and `sieve`. `memory` suite: a runtime that watches what it hands out and gets back. Objects have shapes ([ADR 36](docs/adr/0036-objects-have-shapes.md)), programs stand at another address each time ([ADR 40](docs/adr/0040-programs-anywhere-in-memory.md)) | |
| ARM back end: Linux and macOS | 3 | The same optimiser and runtime as for x86-64 ([ADR 32](docs/adr/0032-machine-code-for-arm.md), [ADR 33](docs/adr/0033-machine-code-for-macos.md)). CI runs the suites on a real ARM machine and a real Mac, and `omg` builds itself there; every instruction is compared with the GNU assembler's | On macOS no windows, no sound and no `--debug`, and `omg FILE` interprets a program of more than about 4 MB of machine code without a word, 100 times slower than built (L56); the kernel for ARM goes through C |
| C back end and runtime | 3 | Corpus passes under AddressSanitizer and UndefinedBehaviorSanitizer in CI; strings, lists and dicts are given back | A caught error leaves 111 to 1,081 bytes behind (L22); `omg` itself took gcc five minutes at `-O1` (L24) |
| JavaScript back end and runtime | 3 | Corpus passes under node; 3,866 random programs did the same as on the other back ends; runs the web playground. Whole numbers are Numbers since #174: the interpreter in the playground takes a quarter of the time | No sockets, windows or sound |
| Memory management | 4 | Reference counting, and a search for values that hold each other ([ADR 18](docs/adr/0018-values-that-hold-each-other.md)); an error that is caught leaves nothing behind in machine code. The `cycles` suite runs the language's tests with a search at every 7th chance | The program stands still during a search: 1 to 4 ms with up to 1,000,000 values in use in machine code; through C each search still goes over everything |
| Concurrency | 2 | One event loop over `tcp_poll`; `std/workers` shares a list of work out to copies of the program ([ADR 16](docs/adr/0016-workers-are-copies.md)): four of them take 81 ms for what takes one 272 | One after the other on Windows (L38) and in JavaScript; no threads, by design |
| Foreign function interface | 3 | All ten builtins, callbacks included, on Linux, Windows and in C builds; tried with SQLite and SDL2 | Not in the interpreter and the REPL |
| Standard library | 3 | 22 modules with conformance programs, processes, files, dates and time zones among them; its procs say with types what they take | Compression, HTTP and TLS are in `tools/lib`, not in `std/` |
| Compile-time evaluation | 1 | Constants are folded | Nothing the programmer can ask for |
| Low-level code (raw mode) | 3 | The runtime and the OS kernel are written in it; [layouts](docs/adr/0008-layouts-in-raw-mode.md) name the fields of what is in memory | The kernel still reads most of its fields by adding offsets |
| Building and cross-compiling | 4 | Builds itself in about 1.2 s; Linux, Windows and macOS, on x86-64 and ARM, build for each other | Macs from Intel's time need a C compiler |
| Formatter and test runner | 3 | `omg --fmt`, `omg --test`, `std/test` | |
| Debugging and profiling | 3 | `omg --profile`, including [sampling a library on macOS](docs/handoff/language.md#profiling-on-macos). `--build --debug` for gdb and perf, on Windows too, the kernel of OMG OS included. See the `driver`, `macos` and `gdb` suites | Time in a macOS library has no OMG call stack. Windows debugging tried with gdb in Wine only. No debug information for macOS (L33) |
| Editor support | 4 | VS Code extension with a language server, 71 tests in CI | Written in TypeScript as a second front end, so every syntax change is made twice |
| Packages | 2 | [`omg-pkg`](docs/13-packages.md) has manifests, versions, lock files and signed sources. The `pkg` suite exercises local directories and an HTTP server on Linux, [Windows](https://github.com/sentrychris/omglang/actions/runs/52054152064/job/160952009553) and [macOS](https://github.com/sentrychris/omglang/actions/runs/52054152064/job/160952009545). The `software` suite covers the window | No source on the web was tried, only servers on the same computer |
| Releases | 2 | [A workflow](docs/agents/releasing.md) builds, tries and publishes all files from a tag; 0.2.0 is the first one | No key that signs updates of OMG OS (I9) |

## OMG OS

Seen in QEMU, on its `pc` and `q35` boards. The suites are `os-boot`,
`os-net`, `os-install`, `os-unix`, `os-self`, `os-stick`, `os-ssh`, `os-arm`, and
`os-system`, which starts the whole system and uses it as a person would:
more than 3,000 checks. All run on pull requests that
touch the system. Where a program calls the kernel, Linux is the
reference: the same file runs on both and must print the same.

On Windows, [a separate VirtualBox check](docs/handoff/desktop-and-commands.md#virtualbox-on-windows)
covered importing the full desktop as an OVA, creating a user and opening
Terminal as that user after a restart. It was installed on one real PC, a
laptop, whose owner uses it.

| Subsystem | Level | Evidence | Largest gap |
| --------- | ----: | -------- | ----------- |
| Starting from BIOS and UEFI | 4 | `os-boot` starts machines of 32 MiB to 5 GiB both ways and reads the verdict of the kernel's self-test | Not with Secure Boot |
| Physical memory | 3 | All of it, up to 512 GiB by design; tried with 5 GiB | |
| Memory protection | 3 | Each program in ring 3 in memory of its own; no page is both writable and executable, stacks have guard pages; the suite breaks these rules on purpose. The kernel's memory is out of the page tables of programs where the processor has Meltdown; what is done against Spectre 2 and MDS stands in `/sys/devices/system/cpu/vulnerabilities`; seccomp as on Linux | A driver with a mistake in it can still do anything: they run in ring 0. Emulators cannot show that the ways around Meltdown and Spectre help. Spectre 1 is open |
| Interrupts and timer | 3 | Message interrupts for disks, USB and network; PCs without the old timer. [Socket timeouts](docs/handoff/network.md#socket-timeouts) tested with delayed interrupts | |
| Scheduler | 3 | Preemptive, up to 16 processor cores under one kernel lock; up to 1,024 tasks, and whoever has had least is next ([ADR 25](docs/adr/0025-who-runs-next.md)), with `nice` and programs tied to a core. Starting a program while 900 others run takes 3 ms. Waits end to the microsecond. Classes for programs that have to run at once | One lock for the kernel |
| Processes and system calls | 3 | More than 200 of Linux's calls: `fork`, `execve`, threads, files in memory, shared libraries, `epoll`, timers, pipes, terminals, sessions, signals, job control, limits, holes in files, what a program has used. By hand, Python, git, Perl, Ruby, PHP, gcc, clang, Go, Rust, gdb, strace, tmux, ffmpeg, Redis, nginx, PostgreSQL, Node.js and Java as Ubuntu builds them printed the same as on Linux; of the 1,640 programs of the Open POSIX test suite one ends otherwise. Random calls from many programs at once in every run | No `io_uring`, landlock, extended attributes or futexes with priority inheritance (K52) |
| Faults | 3 | The system keeps running when a program crashes. The [crash service](tools/crash/README.md) records the cause and the callers. The desktop offers to open new reports for this user in Logs (`crash` and `desktop-shell` suites). In QEMU the kernel log survives a restart | Whether a real PC's memory keeps the last words |
| ACPI, power | 3 | Switches off on both boards, hears the power button and refuses damaged tables. Batteries, the lid and sleep ([ADR 34](docs/adr/0034-sleep.md)) use made-up tables in QEMU. On [a laptop](docs/handoff/disks-and-devices.md#the-first-laptop) the battery and the cable are read and it switches off. The desktop offers Sleep and follows the battery and cable through the power service. In `os-system` the kernel sleeps, Shift on a USB keyboard wakes it and the user unlocks the desktop with a password. `desktop` checks that an unlock sent before sleep cannot open the screen after wake | No real notebook has slept. Deep idle states and the processor's speed have run on an imitated processor only, and the brightness of the screen with imitated registers and made-up tables (K48). It cannot be changed on screens that are told over their data line, as many OLEDs are, nor with graphics of AMD and NVIDIA unless the tables do it |
| Keyboard, mouse, USB | 3 | PS/2; xHCI, EHCI, OHCI and UHCI with hubs, keyboards, mice and sticks that come and go; USB devices for programs, as on Linux. [Touchpads on I2C](tools/touchpad/README.md) behind Intel's controller, tried with one real ELAN1200 and with imitated ones, which Linux's own drivers take for real (`touchpad`) | Settings for touchpads and scrolling to the sides were tried with an imitated one only. Hubs of USB 3 were only imitated. No touch screens (D2), no UASP (D3) |
| Disk drivers | 3 | IDE with DMA, SATA, NVMe, virtio and USB sticks, with interrupts; retries, disks that report errors, sticks that are pulled out; sectors of 512 and 4,096 bytes; disks behind Intel's VMD, tried with an imitated one only | RAID volumes |
| File system ([OMGFS 3](tools/os/OMGFS.md)) | 3 | Names of 255 bytes, files with several names, a checksum for every block, nothing written over that is still needed ([ADR 24](docs/adr/0024-filesystem.md)). The `os` suite covers over 10,000 power cuts, disks that refuse writes, 1,400 damaged disks and [misplaced tree separators](tests/os/tree.omg) with valid checksums. An independent reader checks the format. The `os-boot` suite cuts power in QEMU | `fsck` checks and repairs a disk in use; no disk that broke by itself has been tried (K63). On one real disk since 27 December 2026, a laptop's NVMe. Renaming takes twice as long as with the one before, `fsync` too |
| Disks of other systems | 3 | FAT12, 16 and 32, exFAT, MBR and GPT. The `sticks` and `os-sticks` suites check formatted volumes with `fsck.fat`, `fsck.exfat`, `mtools` and `sfdisk`. Separate [programs](tools/os/foreign/README.md) read NTFS, BitLocker, ext4, btrfs, XFS, LUKS and LVM ([ADR 30](docs/adr/0030-filesystems-as-programs.md)). NTFS, ext4, ext3 and ext2 can be changed when somebody asks for it, also inside of BitLocker and LVM; Windows' `chkdsk` looks at such disks in CI, and `e2fsck` and Linux at those with ext4. btrfs can be on several disks | No disk that somebody works with was changed yet. No disks of Macs (K64), no writing to btrfs and XFS (K40) |
| Network | 3 | IPv4 and IPv6, DHCP, TCP with selective acknowledgements, UDP, DNS and groups of machines. The `os-net` suite compares socket calls with Linux and simulates lost, repeated and forged packets. In QEMU [the browser opens an HTTPS page](docs/handoff/network.md#the-browser-in-the-guest) and `http_server.omg` serves pages to Linux. tcpdump, nmap, OpenVPN and wireguard-go run unchanged | No DHCPv6, no routing between cards. Never tried on a real IPv6 network |
| Firewall | 2 | Rules for who may call and be called, over both kinds of addresses; a whole system starts with one that lets nobody in; part of `os-net` | No review from outside |
| Network cards | 2 | Intel, Realtek, virtio, and adapters on USB; one card of each family in QEMU passes the same tests | No real card, adapter or phone was tried (K27) |
| Wi-Fi | 1 | [A program](tools/wifi/README.md) drives the MT7601U and speaks WPA2 and WPA3; tried against a real hostapd with an imitated chip and air ([ADR 37](docs/adr/0037-wifi-as-a-program.md)). Another driver is for Intel's 9461 to 9560 | One real card (9461) has joined two networks, a phone's and a building's; its speed was not measured. No real adapter on USB; 802.11n with Intel's cards was tried with an imitated card only, the MT7601U has 54 Mbit/s at most (K50) |
| Names and time | 3 | [`namesd`](tools/names/README.md) finds `laptop.local`, [`timed`](tools/timed/README.md) steers the clock by several servers; a made-up world in their suites, real packets in `os-net` | DNS over TLS, DNSSEC, NTS |
| Sound | 3 | HD Audio, Sound Blaster 16 and headsets on USB, several cards; [a sound server](tools/desktop/sound/README.md) mixes programs, with a volume for each, and records for them. `os-system` finds two programs that play at once in the recording of the card; the `sound` suite and four parts of `os-boot` record from imitated microphones, on every kind of USB controller | Heard from one real sound chip, that of [a laptop](docs/handoff/disks-and-devices.md#the-first-laptop). No real microphone or socket for headphones was tried |
| Webcams ([guide](tools/camera/README.md)) | 2 | The `camera` suite has 24 cameras that do not exist, old, new and broken ones; Linux's own driver takes the imitated one for a webcam, and OMG's driver works through Linux too | No real webcam was tried. No films, and cameras that are not on USB have no driver |
| Screen | 2 | A frame buffer of the size that the screen says it has, up to 3840 × 2160 in QEMU, started from UEFI or from a BIOS. A BIOS that knows nothing of the screen gives 1024 × 768 | One display, no acceleration. No real PC has started it from a BIOS |
| First program and services | 3 | `init` suite on Linux: order, crashes, logs, nonsense requests; starts the desktop in `os-system` | |
| Users, passwords, permissions | 3 | [A login screen](tools/login/README.md), `admin`, a screen that locks even if sleep and wake both arrive during startup. Hashes compared with OpenSSL. See `login` on Linux and `os-system` in QEMU ([ADR 10](docs/adr/0010-users-and-logging-in.md)) | No review from outside (K29) |
| Building itself | 3 | `os-self`: on OMG OS, `omg` compiles its own source, and the result builds the kernel and a disk, both the same as on Linux, byte for byte; the disk starts and passes the self-test | The disk with the whole desktop takes too long there without KVM to be tested |
| Trying it from a stick | 2 | [A stick](tools/os/stick/README.md) that writes nothing to the computer ([ADR 38](docs/adr/0038-a-guest-from-a-stick.md)) and makes a report of what works; `os-stick` compares every byte of the computer's disks afterwards | Tried on [one laptop](docs/handoff/disks-and-devices.md#the-first-laptop), which needed five repairs (T9) |
| Installing | 3 | [The installer](tools/os/install/README.md) puts the system on a whole disk and erases what was there, after asking; in text or in a window. `os-install` starts from that disk alone. Beside another system in free room, with a menu at the start ([ADR 29](docs/adr/0029-beside-another-system.md)), tried beside a real GRUB and Linux | On one real computer so far, [a laptop](docs/handoff/disks-and-devices.md#the-first-laptop); not beside another system there |
| Encrypted disks | 3 | [LUKS2](tools/os/crypt/README.md) as Linux writes it, opened by `cryptsetup` and the other way round; the password is asked for before the system starts ([ADR 15](docs/adr/0015-encrypted-disks.md)); part of `os` and `os-boot` | Nobody outside has reviewed the cryptography |
| Updating, recovery | 3 | Two systems on a disk; [an update](tools/os/update/README.md) is signed, tried once, and undone when it does not prove itself ([ADR 12](docs/adr/0012-updates-that-can-be-undone.md)); a disk that does not start can be repaired. `os` fails or loses every single write of an update and a repair once; `os-boot` does it from BIOS and UEFI | No key of the project, so no official updates (I9) |
| Sticks and backups | 3 | [Sticks](tools/os/sticks/README.md) are opened, ejected, erased and encrypted from the desktop; [backups](tools/backup/README.md) by themselves onto a stick, as ZIP files; `os-sticks`, `os-backup` | Only imitated sticks |
| The console of the kernel | 3 | What is on the screen until a program takes it, with commands for files, disks, programs and the network; used all through `os-boot` | Its font has no letters beyond ASCII |
| Real hardware: PCs | 1 | [One laptop](docs/handoff/disks-and-devices.md#the-first-laptop), an Asus X1500E, from a stick and installed on its disk: screen, keyboard, touchpad, sound, Wi-Fi, USB, battery, all 8 cores | Installed for hours, not weeks; never slept, never updated there. Needs people with other machines (T9) |
| Real hardware: ARM | 2 | The kernel runs on 64-bit ARM in QEMU (`os-arm`) and ran on one RG35XXSP, ten minutes at a time without a crash ([handheld](docs/handoff/handheld.md)) | No desktop there; no `ptrace`, core files, seccomp or USB (G49) |

## Programs in `tools/`

| Program | Level | Evidence |
| ------- | ----: | -------- |
| HTTP server library | 4 | 114 checks; no TLS on the server side |
| Drawing library (fonts, shapes, pictures) | 3 | `draw` suite: kerning against HarfBuzz, letters against FreeType; JPEG to the bit as libjpeg-turbo for 5,750 files, web fonts as fontTools reads them; text from right to left, joined letters, scripts written in syllables against HarfBuzz and Unicode's tests; Chinese, Japanese, Korean, emoji in colours. No hinting |
| Shell of the desktop (bar, launcher, messages, pictures of the screen) | 3 | `desktop-shell` suite: scripted users who read what a screen reader would; on OMG OS in `os-system` | |
| Toolkit for programs with a window | 3 | `ui` suite: events in, pictures and spoken text out, at two scales; the shell and all applications are made of it. Dragging between programs, also those of others (`drag` suite), windows in the mirror for Arabic and Hebrew, input methods | |
| Editor, terminal, files, settings, monitor, pictures, calculator, disk space, planned tasks | 3 | Each has a suite with a simulated user. The terminal tests compare with tmux and check the first size seen by a shell. The file manager copies, deletes and searches in a second process. Planned tasks was used in `os-system` with the keyboard | On Windows only what CI opens |
| Languages: 18 besides English ([guide](tools/lang/README.md)) | 2 | The `lang` suite checks the catalogues and compares dates, numbers, plurals and sorting with `Intl`. The latest film, Wi-Fi, battery and sound texts were checked on screen in three languages | Claude translated the texts. No native speaker has read them (G47). Some texts are English only ([which](docs/handoff/languages-and-accessibility.md)) |
| Input methods for Chinese, Japanese, Korean, Vietnamese, Amharic and Tamil ([guide](tools/typing/README.md)) | 2 | `typing` suite, against libhangul and UniKey | Nobody who writes these languages has used them |
| Screen reader with a voice in 19 languages, Braille, high contrast, magnifier ([guide](tools/desktop/reader/README.md)) | 2 | `reader`, `speech` and `braille` suites; the voices were understood by programs that listen, Braille was compared with liblouis; a user with nothing but the keyboard, or nothing but the keys of a Braille display | Nobody blind has used it; no real Braille display (G47) |
| PDF documents: a window that searches, prints, fills in forms, writes notes, changes pages and signs, `pdftotext`, `pdfinfo`, `pdftoppm`, `pdfunite`, `pdfseparate` ([guide](tools/apps/documents/README.md)) | 3 | `pdf` and `documents` suites with thousands of damaged files; compared with Poppler and PDFium; pages of 533 documents joined at random 440 times and compared with Poppler and qpdf; signatures, locks and time stamps compared with pyHanko, and 36,000 damaged signed documents; a form filled in on OMG OS in `os-system` | No scripts; what is on a page cannot be changed; no keys on cards (G61); no time service was asked from the program over the internet, only their answers read |
| Mail: a window, `mail` for the terminal, passwords in a keyring, words found in texts, rules for new mails ([guide](tools/mail/README.md)) | 2 | `mail` and `keys` suites with a made-up server that also misbehaves; by hand with Dovecot 2.3 and Postfix 3.8; somebody writes to themselves on OMG OS in `os-system` | Never with an account of a real provider, on Windows or on macOS. No OAuth 2 (P2), PGP, S/MIME or rules (G65) |
| Printing without drivers, on printers in the network and on USB ([guide](tools/print/README.md)) | 2 | `print` suite: made-up printers, also with TLS, and CUPS's own test printer | No real printer. None that wants a password (D7) |
| Scanning, on the network and on USB ([guide](tools/scan/README.md)) | 2 | `scan` suite: made-up scanners, SANE's own program for the same protocol asks them too; a window, and `scan` as a command; with passwords and TLS, and copies on a printer | No real scanner. None that needs a driver (D7) |
| Folders of other computers, over SSH and SMB ([guide](tools/folders/README.md)) | 2 | `folders` suite against OpenSSH, our `sshd` and Samba, with servers that answer nonsense; on OMG OS in `os-system` | No Windows, Mac or NAS on the other side |
| Files of cameras and phones on USB ([guide](tools/usb/README.md)) | 2 | The file manager shows these devices as folders. The `usb` suite imitates devices with the oddities that libmtp and libgphoto2 make allowances for. `os-boot` opens a phone twice in QEMU and checks the folder is gone after unplugging. `folders` also checks a directory another user has taken over | No real camera or phone |
| `ssh`, `scp`, `sftp`, `sshd` ([guide](tools/ssh/README.md)) | 3 | `ssh` and `os-ssh` suites; tried with OpenSSH, Dropbear, PuTTY, TinySSH, asyncssh | Nobody outside has reviewed the cryptography; Ed25519 keys only |
| `git` ([guide](tools/git/README.md)) | 3 | `git` suite: prints and leaves behind what git 2.43 did for the same input. Signatures, `git daemon`, `git shell` and hooks that refuse a push were compared with git 2.43 and OpenSSH 9.6 in the same way | Nobody has worked with it for weeks, and `git daemon` was not tried among strangers |
| `make`, `vi`, `crontab` and `at` | 3 | Suites of their own, against GNU make 4.3, vim, and the rules of Vixie's cron | |
| Help (guides, a page for each program and command, search, `man`, F1) | 3 | `help` suite: the window with keys, mouse and a user who does things at random; the options in the pages are compared with the programs; F1 and `man` on OMG OS in `os-system`. The pages of programs and the guides in 18 languages, those of commands in English only | Not in the browser and the games, which draw their own windows |
| Window server of the desktop | 3 | Runs the web browser, OMG-DOOM, the Game Boy emulator and the video player side by side; `desktop` suite with scripted users and random requests. 109 keyboards with dead keys, checked against X11's tables | Never tried with a real keyboard |
| Web browser, JavaScript engine, TLS ([manual](docs/11-browser.md)) | 3 | `browser` suite: 380 checks offline against Chromium, Node, reference vectors and 6,320 questions of Project Wycheproof; pages made up at random stand as in Chromium. SVG, grids, modules, custom elements, fonts of pages, pages in frames, `<canvas>`; it remembers sites, keeps them apart, and refuses certificates that were taken back. On Linux, OMG OS and macOS a page has no rights ([ADR 49](docs/adr/0049-pages-without-rights.md)); two reviews by other Claude sessions and a test browser that lies on purpose found 31 faults, all repaired, and 60,000 spoiled messages between pages in frames four more. About 20 live sites looked as in Chromium but for their fonts, through a proxy | Do not log in with it where a stolen password would hurt: nobody outside has reviewed it, and on Windows a page still has all rights of the user. No `Intl` and workers (T29, T31), and scripts do not reach into frames of their own site (T38) |
| Music player, and readers of MP3, FLAC, Vorbis, Opus, AAC and M4A | 3 | `audio` and `music` suites; FLAC and ALAC to the bit as the reference programs, the others at most 1 of 32,768 beside but for 42 of 4,600 files ([figures](tests/audio/README.md)); on OMG OS in `os-system` | Compared as numbers: nobody has listened to it |
| Film player (H.264, VP8, VP9, AV1, HDR; MP4, Matroska, WebM; subtitles) ([guide](docs/10-video.md)) | 3 | `video` and `films` suites: H.264 as from ffmpeg, VP8 and VP9 with 8 bits as from libvpx, AV1 as from dav1d for 120 films and 23,500 made at random (97 small ones are checked in), to the bit; VP9 with 10 and 12 bits as from libvpx in 1,419 of 1,423 films made at random; 544 subtitles that are pictures at most 2 of 255 from ffmpeg 6.1; tens of thousands of damaged films. A film on OMG OS in `os-system` | AV1 in 1920x1080 needs three to four processors for 24 pictures a second, VP8 uses one. On a screen of 3840x2160, four processors show half of a film with 60 pictures a second ([measured](docs/engineering/2026-12-29-pictures-to-the-screen.md)). No real disc has been tried. H.265 is left out unless somebody builds it ([ADR 43](docs/adr/0043-h265-is-left-out-of-builds.md)) |
| Game Boy, Color and Advance emulator | 4 | [What passes and what does not](tools/gb/ACCURACY.md): 5,741 of 6,130 free test programs for the Game Boy, 932 of 940 free games look as in SameBoy; with a window, cheats, and a cable for two players; the timing of the Advance's cartridge is the weak side (G41) |
| SQL database | 3 | 19 checks; no indexes, joins or transactions |
| Command shell | 3 | `shell` suite: 312 scripts and 494 made up ones do the same as under `dash`; somebody types at it, with Ctrl-Z, `fg` and `bg`, on Linux and on OMG OS | bash's additions are mistakes in it, by design |
| Commands (`ls`, `cp`, `grep`, `ps`, `less`, `patch` ...) | 3 | `unix` suite: about 2,400 calls must print what GNU's commands (for a few, Debian's) printed for them; `os-unix` asks the same on OMG OS | [What differs](tools/unix/README.md) is listed |
| JSON, Markdown, `nano` | 3 | `tools` suite |
| Pulse, OMG-GPT, OMG-Craft | 3 | 119, 108 and 170 checks of their own, in the `apps` suite |
| OMG-DOOM | 3 | 227 checks of its own in the `apps` suite, random games among them; its window and sound are not covered |
| RG35XXSP edition | 2 | Starts from a card by itself and plays three games at full speed on one real device, also with OMG OS's own kernel; one version went through 8 starts there without a crash. `handheld-saves` and `handheld-card` on Linux: a save was whole at each of 1,249 moments at which the power was cut in the emulated one | What is on its card since 29 December (going back, kept settings, cheats, patches, getting dark, sleep with the lid closed) was only tried in the emulated one; what sleep costs of the battery is not known, and no other version of the device |

## The project itself

| Thing | Level | Evidence |
| ----- | ----: | -------- |
| Tests | 4 | About 100 suites, more than 6,000 checks, about half an hour on four processors, most of it for OMG OS in QEMU |
| Continuous integration | 3 | Linux on x86-64 and ARM, Windows, macOS and bare systems. The suites are shared among machines, and files that a pull request was tested with are not tested again on main ([ADR 57](docs/adr/0057-files-are-tested-once.md)): the slowest machine took 10 minutes for Ubuntu and for ARM, 13 for OMG OS, 16 for Windows and 17 for macOS in trial runs | Machines for macOS are scarce, so changes that cannot affect it skip it until they are on main; one job in six gets none and is started again, by a workflow that has not run yet |
| Bootstrap | 4 | `bin/omg` rebuilds itself to the same bytes, and CI compares each `bin/` with what the one before it makes of its source ([ADR 39](docs/adr/0039-binaries-anybody-can-check.md)); the frozen Rust seed was not tried in this audit |
| Benchmarks | 3 | [`benchmarks/`](benchmarks/README.md); a workflow compares a changed toolchain with the one on `main` |
| Fuzzing, sanitizers | 3 | [`tests/fuzz`](tests/fuzz/README.md) with a fixed seed in every run, random ones by hand; a CI job for the sanitizers. It found 11 bugs, all fixed |
| [Website](https://versyx.digital/omglang/) | 3 | Eight pages with a playground and four programs that run in the page; its pages live in another repository, what they are made with in [`web/`](web/README.md) with tests | Never tried in Safari or on a real phone |

The codes (L22, K29, T38) are items in [BACKLOG.md](BACKLOG.md).
