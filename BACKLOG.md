# Backlog

Work to do, most valuable first within each lane. An item is meant to
fit one thread of work and one or a few pull requests. The order comes
from what blocks other work, then from what hurts users most.
[ROADMAP.md](ROADMAP.md) says where it all leads.

**Lanes.** Items in different lanes can run at the same time. Items in
one lane touch the same files, so they run one after another.

| Lane | Touches | Rule |
| ---- | ------- | ---- |
| L, language | `src/`, `bin/`, `std/`, `vscode/` | One thread at a time: `bin/` is a committed binary and two rebuilds cannot be merged ([ADR 3](docs/adr/0003-one-writer-for-src-and-bin.md)) |
| K, kernel | `tools/os/kernel/` except drivers in files of their own | One thread at a time |
| D, drivers | A new file each in `tools/os/kernel/`, and one call from `main.omg` | Several at once |
| G, desktop | `tools/desktop/`, one folder or file for each item | Several at once. Ordinary OMG programs, written and tested on Linux ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)) |
| I, installing | `tools/os/` outside `kernel/` | One thread at a time |
| T, tests and tooling | `tests/`, `.github/`, `scripts/`, `benchmarks/` | Several at once |

**Size.** S: hours. M: a day or so of agent time. L: several pull
requests; split it before starting.

**State.** *open*, *begun* (with the branch), *taken* (with the pull request
once there is one), *after* or *blocked by* another item, which it needs
first, or *needs a person*. Finished items move to
[CHANGELOG.md](CHANGELOG.md).

**On 2026-12-26 all work stopped at a stable state.** Nothing is taken. The
list below is what was open then; [docs/HANDOFF.md](docs/HANDOFF.md) says how
to go on, and the pages in [docs/handoff/](docs/handoff/README.md) have for
each part what comes next in more detail than fits here.

## Next

If you do only one thing in a lane, do this one:

| Lane | Next | Why |
| ---- | ---- | --- |
| L | L44 | Programs can tell errors apart since ADR 42, and the standard library does not help them yet |
| K | T9, then K51 | Nobody has seen OMG OS on a real PC. What that shows comes before everything else in this lane |
| D | K27 | The same, for network cards |
| G | G45, G46 | The system can sleep and writes down what crashed, and the desktop says neither |
| I | I9 | No update can be published without a key |
| T | T28 | The browser runs what strangers write with all rights of the user |

**Numbers.** New items take the next free one: L46, K54, D4, G55, I12, T33, P2.
New decisions: 44.

## What only a person can do

| Item | What |
| ---- | ---- |
| T9 | **Say which hardware works.** Start OMG OS from [a stick](tools/os/stick/README.md), which writes nothing to the computer, and keep the report it makes. Then a page of machines, filled in only by people who tried them |
| K27 | **Cards of real machines.** Drivers for Realtek's RTL8168 family, Intel's from the 82574 to the I210 and I350, adapters and phones on USB (ECM, NCM, RNDIS), and Wi-Fi sticks with the MT7601U. QEMU has one card of each wired family, the Wi-Fi chip was only imitated. [The README](tools/os/README.md) lists what nobody has tried. Not there: 2.5 Gbit/s, other Wi-Fi chips |
| K29 | **A review of its security by somebody else.** Passwords, the login service, `admin`, the checks on system calls, and all cryptography (TLS, SSH, SMB, WPA, LUKS2, packages) were attacked only by those who wrote them and by another thread of this project |
| I9 | **Who signs updates.** The key of the project has to be made and kept by a person. With it, updates from the network and a job that makes them |
| G47 | **Readers for 18 languages, and users of the screen reader.** No native speaker has read the translations, heard the voices or written with the input methods; nobody blind has used the reader, and no real Braille display was plugged in |
| P1 | **Three licences to decide on.** Whether AOMedia's patent licence goes beside the AV1 decoder ([Patents](docs/10-video.md#patents)); whether the maker's file for the MT7601U comes with OMG OS (its licence allows it); and an application to pool.ntp.org for a name of its own ([network](docs/handoff/network.md)) |

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L44 | S | open | **Kinds of errors in `std/`.** `json`, `bytes`, `csv` and `regex` raise a RuntimeError for everything. A wrong text should be a ValueError, a wrong type a TypeError, a place outside an IndexError. Tried once: only `tests/conformance/stdlib_data` changes. Then `raise()` where the tools raise an error again ([language](docs/handoff/language.md)) |
| L37 | M | `std/` is finished | **Types in the toolchain itself.** `src/` has few, `tools/lib` and `tools/ui`, which most programs import, none |
| L22 | S | open, put off | **Memory after a caught error, in C builds.** Machine code gives everything back. Through C the variables of the procs that were left stay in memory: 111 to 1,081 bytes for each error. A trial with `__attribute__((cleanup))`, `-fexceptions` and `_Unwind_ForcedUnwind` works with gcc and clang, not with MinGW. It costs 5 µs for an error instead of 0.16, and clang takes 160 s for `omg` instead of 130 |
| L24 | S | mostly finished | **`omg` through C takes `gcc -O1` 311 seconds**, because of a few very large functions. Matters to every system that has no binary of its own. Not measured again since large tables became data |
| L31 | S | open | **Dead keys in windows of the runtime.** On other X servers `´` and `e` make `e` in a program that uses `window_open`. Windows of the toolkit have them, and so does everything on the desktop of OMG |
| L33 | S | Windows is finished, for gdb | **Debug information for macOS**, and lines for the runtime's own procs. Visual Studio's debugger reads another format and was not tried |
| L38 | S | open | **Workers on Windows**, where a program cannot be copied: a new one that is given its work. And a profiler that sees into shared libraries |
| L45 | S | open | **`omg --profile` on macOS can end the program.** Seen once on GitHub's machine: a program that sleeps ended after 1 ms, without a word. Likely cause and what to do: [language](docs/handoff/language.md#next-in-this-order). Done when a program that sleeps and one that writes much survive a thousand profiles there |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K51 | M | open | **Load, beside Linux.** stress-ng, fio and pgbench on OMG OS and on Linux in the same machine. The lists and runners are described in [kernel](docs/handoff/kernel.md); no run was made |
| K52 | M | open | **Calls that Linux has and OMG OS not**: about 25 small ones ([list](docs/handoff/kernel.md)), extended attributes, `io_uring`, landlock, futexes with priority inheritance, seccomp filters that ask another program, times of reading |
| K53 | S | open | **A ready program without a processor.** About one rest in 10,000 during random system calls is refused after five seconds, because a program that is ready gets no processor all that time ([kernel](docs/handoff/kernel.md#known-faults-and-differences)). Done when 100,000 of them go through |
| K48 | M | open | **Deep idle states, the processor's frequency, keys for the brightness**, so that a notebook lasts longer. Only worth it with a real one |
| K40 | L | reading is finished | **Disks of other systems**: writing to them, unlocking BitLocker with the chip in the computer, btrfs over several disks, XFS, APFS |
| K30 | S | open | **The screen at its own size, also from a BIOS.** Started from UEFI, OMG OS has the size that the screen says it has. Started from a BIOS it has 1024x768: there the size has to come from EDID through VBE |
| K33 | S | reading and writing is finished | **Formatting exFAT** |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K50 | M | the first chip is finished | **Wi-Fi, faster and with more chips.** 802.11n with block acknowledgement (now 54 Mbit/s at most), then RTL8188EU, AR9271 or MT7612U, and lower rights for the service ([decision](docs/adr/0037-wifi-as-a-program.md)) |
| D2 | M | open | **Touchpads on I2C**, which most notebooks have. Needs ACPI's methods to find them; QEMU cannot imitate the controller |
| D3 | M | open | **USB that is still missing**: hubs of USB 3 at their speed, UASP, sound on controllers from before xHCI, recording. And disks behind Intel's VMD |

## Desktop

Ordinary programs, compiled like any other, that run on Linux and on
OMG OS ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)). None of this
waits for the kernel, except where it says so. Every item comes with a
suite that runs without a screen: it opens the program on the window
server, types and clicks, and compares pictures.

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| G45 | S | open | **Sleep in the desktop**: "Sleep" beside "Switch off", the lock before it, battery and cable from the service. The kernel and `tools/power` can do it; [desktop](docs/handoff/desktop-and-commands.md) has the messages that were agreed |
| G46 | S | open | **A word when a program crashed.** `/var/log/crash` gets a report for each crash: watch it, tell the person, open the report |
| G48 | S | open | **Pages in the settings** for the date and its server, the firewall, the name of the computer, and SSH |
| G31 | M | begun, on `claude/project-thread-mxjy9a` | **Windows without copying.** Each picture of a program goes through a socket and is copied twice, which allows 14 whole pictures in a second on a screen of 3840x2160 ([measured](docs/engineering/2026-12-25-fine-screens.md)). First step, tried and left out because it touches every program that draws: pictures as byte lists, for which `window_draw` is ready. Second: memory that a program and the window server share (MIT-SHM in X11). Done when a film fills such a screen at its own speed |
| G41 | M | open | **What the Game Boy emulators still lack**: the exact timing of the Advance's cartridges (232 of mGBA's checks fail, mGBA itself fails 252), two rare cartridges, infrared ([list](tools/gb/ACCURACY.md)). In the window, status and lists speak English only |
| G44 | S | open | **Scanning, what is left**: scanners that want a password, copying (scan, then print), old printers and scanners that need a driver ([scanning](tools/scan/README.md)) |
| G49 | M | open | **The handheld**: sleep with the lid closed; its own kernel as the normal start once it has run for hours; on ARM no `ptrace`, core files, seccomp or USB ([handheld](docs/handoff/handheld.md)) |
| G50 | S | open | **git**: signatures through `gpg` or `ssh-keygen -Y`, `git daemon`, a quarantine for what is pushed ([what else](tools/git/README.md)) |
| G51 | S | open | **PDF documents**: notes of one's own, sums and formats that a form works out without scripts, signing |
| G52 | S | open | **Files and time**: the file manager follows changes with inotify; the last step of an archive, and counting in Disk space, leave the window; `mv`, `cp`, `install`, `tar` and `zip` say it when `file_close` fails; a window for tasks at set times |
| G53 | M | open | **Texts that are English only**: errors of TLS, the installer without a window, the password of an encrypted disk at the start, the browser's dialogs for passwords and files |
| G54 | M | open | **Films**: AV1 on several processors, and leaving out pictures that no other one needs; AVIF photos; VP9 with 10 bits; the upper half of HE-AAC; chapters; subtitles that are pictures ([media](docs/handoff/media.md)) |
| G27 | S | mostly finished | **`lex`, `yacc` and `m4`**, if somebody misses them |

## Installing

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| I11 | S | open | **Programs for everybody**: `omg-pkg --prefix /opt` through `admin`, and in the window; sources over https, Windows and macOS were not tried |

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T28 | L | open | **Pages without rights.** The process that runs a page also holds the user's cookies and can read their files. It should have nothing but the page (seccomp, which Linux and OMG OS have), and a small one beside it the network, cookies and files ([browser](docs/handoff/browser.md)) |
| T29 | M | begun | **`Intl` for scripts**, half done on the branch `claude/project-thread-2auooj`, whose guide says what is missing ([browser](docs/handoff/browser.md)). Without it nodejs.org and archive.org stop |
| T24 | M | open | **Frames**: a page inside a page, kept apart as ADR 17 asks. Many logins and all payments use them |
| T30 | S | open | **Several requests at once.** A page with 50 pictures waits for each |
| T31 | M | open | **What else pages ask for**: workers, canvas, animations, `BigInt`, HTTP/2 |
