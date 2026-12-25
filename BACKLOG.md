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

**State.** *open*, *taken* (with the pull request once there is one),
*after* or *blocked by* another item, which it needs first, or *finished*
and waiting for its pull request. Finished items move to
[CHANGELOG.md](CHANGELOG.md).

## Under way and next

| Lane | Now | Then |
| ---- | --- | ---- |
| L | #167 | L22, L37 |
| K | K34, K35, K40 to K42 | K29 |
| D | K37 to K39 | K27 |
| G | G32, G33, G35, G36 | G31 |
| I | I10 | I9 |
| T | T15, T17 | T18 |

**Finished and waiting.** Pull requests go in one at a time, because each
has to pass on top of the one before. In this order:

| | Items | What |
| - | ----- | ---- |
| 1 | L23, L32, L35, L39, L40 | Faster programs, and the calls that commands miss (#167) |
| 2 | T19, T20, T26 | Pictures and fonts as web pages have them; films (#171) |
| 3 | I7, I8, I10, G29, K33 to K36, K41, K42 | USB sticks, backups, exFAT, large sectors, OMG OS beside another system, and what the kernel gained since |
| 4 | G30, K38 | Commands for the network, and groups of machines |
| 5 | K37, K39, G32 | The time from the network, names without a server, SSH |
| 6 | G18, G19, G24, G28 | Writing from right to left, a screen reader, Chinese, Japanese and Korean, the desktop in 17 other languages (#162) |
| 7 | G26, G27 | Help on the machine itself, `make` |
| 8 | G33 | Printing |
| 9 | T15, T17, T18 | The browser: what it remembers, and how pages look |
| 10 | L16, I4 | Packages, and installing programs |
| 11 | G34, G35, G36 | PDF documents, folders of other computers, music |

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L16 | L | finished, a pull request of its own | **Packages.** A manifest, versions, a lock file, sources that are fetched, and `omg-pkg`. The language finds the packages of a project already |
| L22 | S | open | **Memory after a caught error, in C builds.** Machine code gives everything back since #158. Through C the variables of the procs that were left stay in memory: 60 to 1,100 bytes for each error. The way that seems best is `__attribute__((cleanup))` with `-fexceptions` and `_Unwind_ForcedUnwind`; a trial works with gcc and clang, not with MinGW, and makes `omg` take a quarter longer to compile |
| L23 | S | open | **sin, cos and tan of large numbers** lose digits on x86-64: seven are right at 10^12 |
| L24 | S | mostly finished | **`omg` through C takes `gcc -O1` 311 seconds**, because of a few very large functions. Matters to every system that has no binary of its own. CI keeps what clang made of each file, and large tables are data now (the browser at `-O3`: 351 seconds instead of 568); gcc was not measured again |
| L29 | M | open | **What the faster loops left over.** Sorting with a proc that compares became 12% slower with the faster loops, cause unknown; comparing texts is 17% of the time that `omg` takes to build itself; loops outside of a proc have no fast version |
| L31 | S | open | **Dead keys in windows of the runtime.** On other X servers `´` and `e` make `e` in a program that uses `window_open`, such as the browser. Windows of the toolkit have them, and so does everything on the desktop of OMG |
| L32 | S | open | **Small things that programs ran into**: a stack overflow in a C build says "line 0" |
| L33 | M | open | **Debug information for Windows**, and lines for the runtime's own procs |
| L35 | M | open | **Programs without what they do not use.** A program with the toolkit is 6 to 7 MB, because every proc of every module it imports is in it. Leave out those that nothing can call, and say how procs that are only reached through a value or a name are kept |
| L37 | M | open | **Types in the toolchain itself.** `src/` and `std/` say what their procs take and give, once the checked-in `omg` knows types. Then in `tools/lib` and `tools/ui`, which most programs import |
| L38 | S | open | **Workers on Windows**, where a program cannot be copied: a new one that is given its work. And a profiler that sees into shared libraries |
| L39 | M | open | **Calls that commands and the shell still miss**: to become another program (`exec`; `env`, `nohup` and `admin` have to stay beside what they start), to wait until the disk has everything (`sync`, `fsync`), to cut a file to a length, a second name for a file, `nice`, the settings of a terminal, a pipe with a name, limits, when a file was read (`touch -a`) and the times of a link. Also a path of 4,094 or 4,095 bytes, which Linux takes and `omg` refuses |
| L40 | S | open | **Ctrl-Z in the moment when a program begins.** `process_start` with `foreground` waits for ever when the new process is halted before it is the program: the shell stands still. The repair is written and tried on Linux (the parent looks, lets the child go on, and halts the program once it runs); it needs its test and macOS |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K29 | M | open | **A review of its security by somebody else.** Passwords, the login service, `admin` and the checks on system calls were attacked only by those who wrote them and by another thread of this project |
| K33 | M | finished, a pull request of its own | **exFAT**, which large sticks and memory cards have. Formatting one is left |
| K30 | S | open, after I3 | **The screen at its own size, also from a BIOS.** Started from UEFI, OMG OS has the size that the screen says it has, letters of twice the size on a very fine one, and a desktop as large as suits it. Started from a BIOS it still has 1024x768: there the size has to come from EDID through VBE. Tried in QEMU up to 3840x2160, never with a real screen |
| K34 | S | finished, with K41 | **A lock for each disk.** One lock covers all of them, so a slow stick makes everybody wait who wants a file |
| K35 | S | finished, with K41 | **Paths of 4,096 bytes.** The kernel takes 1,024 and Linux four times that. `/dev/stdin`, `/dev/stdout` and `/dev/stderr`, and a listing of `/dev/fd`, which scripts expect |
| K40 | L | taken | **File systems as programs** (ADR 30), so that a mistake in one of them brings nothing down, and other people's disks can be read. Finished on a branch: NTFS and ext4, for reading, on OMG OS and in the desktop. Next, for reading as well: BitLocker with its recovery key or password, because Windows 11 encrypts most new PCs by itself; then the encrypted disks that Ubuntu makes (LUKS with LVM); then btrfs. Left out: writing to them, and unlocking with the chip in the computer |
| K41 | L | finished, a pull request of its own | **The kernel at high addresses**, as on Linux, so that programs have all addresses below. Its reports of a fault name the proc. With it: `inotify`, pipes with a name, `pidfd`, a queue for each disk, no more waiting for a slow stick |
| K42 | S | finished, with K41 | **Memory that is written and run**, which Node.js and Java need, and a way for a program to give it up for good |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K37 | S | finished, after #167 | **The time from the network.** A service that asks several servers, passes over those that are wrong, and steers the clock instead of setting it. It needs calls that #167 brings |
| K38 | M | finished, a pull request of its own | **Groups of machines** (multicast) for programs: joining and leaving them over IPv4 and IPv6, and several programs on one port, as Linux does it |
| K39 | M | finished, with K37 | **Names on the local network.** `ping kitchen.local` finds a machine without a server for names (multicast DNS), and this machine tells its own name |
| K27 | M | needs hardware | **Cards of real machines.** Since #168 there are drivers for Realtek's RTL8168 family, for Intel's from the 82574 to the I210 and I350, and for adapters and phones on USB (ECM, NCM, RNDIS). QEMU has one card of each family. [The README](tools/os/README.md) lists those that nobody has tried: done when somebody has, for the commonest of them. Not there: cards with 2.5 Gbit/s, and wireless ones |
| K36 | S | finished, a pull request of its own | **Disks with sectors of 4,096 bytes**, which some NVMe disks have. The drivers expect 512 |

## Desktop

Ordinary programs, compiled like any other, that run on Linux and on
OMG OS ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)). None of this
waits for the kernel, except where it says so. Every item comes with a
suite that runs without a screen: it opens the program on the window
server, types and clicks, and compares pictures.

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| G18 | L | finished, a pull request of its own | **Writing from right to left**: Arabic and Hebrew, shaped, both directions in one line, with fonts |
| G19 | M | finished, with G18 | **A screen reader** with a voice, high contrast, a magnifier, and everything with the keyboard alone (ADR 19) |
| G20 | S | the screen is finished, with K11 | **What the settings do not do yet**: a page for the date and for the server that the time comes from, which comes with K37. The screen has its real size when UEFI starts the machine, and everything on it a size that suits it |
| G24 | L | finished, a pull request of its own | **Typing Chinese, Japanese and Korean** in every program of the toolkit, the terminal and the browser (ADR 21) |
| G27 | S | mostly finished | **The commands of POSIX that are still missing**: `stty`, `nice`, `renice`, `mkfifo`, `link`, and with them `sync` and `truncate`, which wait for L39. `make`, which more builds need than anything else, and `lex`, `yacc`, `m4` if somebody misses them |
| G26 | M | finished, a pull request of its own | **Help on the machine itself.** There is no `man`, and no window that explains the desktop. The guides are in the repository and could come along |
| G28 | L | finished, with G18 | **The desktop in other languages**: every word it shows from a file for each language, and dates and numbers as they are written there (ADR 26) |
| G29 | M | finished, a pull request of its own | **Backups** to a stick, only what has changed since the last one, by themselves when the stick is plugged in, with a window that brings back single files |
| G30 | M | finished, a pull request of its own | **Commands for the network** in the terminal of the whole system: `ip`, `ss`, `host`, `nc`, `wget`, `curl`, then `ping` and `traceroute`, which need a little more from the compiler after #167. So far only the kernel's own terminal has `ping` and `net` |
| G31 | M | open | **Windows without copying.** Each picture of a program goes through a socket and is copied twice, which allows 14 whole pictures in a second on a screen of 3840x2160 ([measured](docs/engineering/2026-12-25-fine-screens.md)). Memory that a program and the window server share (MIT-SHM in X11) needs no copy on the way. Done when a film fills such a screen at its own speed |
| G32 | L | finished, a pull request of its own | **SSH**: to log in to another computer, run a command there and copy files (`ssh`, `scp`, `sftp`, `ssh-keygen`), checked against OpenSSH in both directions, and a service that lets others in, off until somebody turns it on |
| G33 | L | finished, a pull request of its own | **Printing**: finding printers in the network, a window with the print jobs, "Print..." in the programs. Tried with made-up printers only |
| G34 | L | finished, three pull requests | **PDF documents**: a window that shows, searches, prints and fills them in, and `pdftotext`, `pdfinfo`, `pdftoppm`. Left: notes of one's own, sums that a form works out, signing |
| G35 | L | finished, a pull request of its own, after K40 | **Folders of other computers** (ADR 31), over SFTP and Windows' own protocol, in the file manager and for every program |
| G36 | M | finished, a pull request of its own | **Music**: MP3, FLAC, Vorbis, Opus and AAC, and a player with a window |

## Installing

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| I4 | M | finished, with L16 | **Installing programs**: packages from a list, with a window for it |
| I7 | M | finished, a pull request of its own | **USB sticks in the desktop**: open, eject, erase, encrypt |
| I8 | S | finished, a pull request of its own | **Windows for updates, for the password of the disk and for a repair** |
| I9 | S | needs a decision by a person | **Who signs updates.** The key of the project has to be made and kept by a person. With it, updates from the network and a job that makes them |
| I10 | L | finished, a pull request of its own | **OMG OS beside Windows or Linux** on one disk (ADR 29): the installer takes free room and writes nothing into what belongs to others, and a menu asks what to start. Tried in QEMU, beside a real GRUB and Linux, never on a real computer |

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T6 | S | needs a decision by a person | **The first release.** The workflow is there ([how to](docs/agents/releasing.md)): a tag `v0.2.0` builds, tries and publishes everything. A tag is public and cannot be taken back quietly. The language could go first. OMG OS waited for a file system that stays as it is, and has it (ADR 24) |
| T15 | M | part one is finished | **What the browser remembers** (ADR 20): cookies, storage, history; `--private`. Then new windows, saved files and bookmarks (ADR 23) |
| T16 | S | finished, a pull request of its own | **The fuzzer makes programs of several files** that import each other |
| T17 | L | open, next | **Pictures in SVG** in the browser. Of 20 well-known pages nearly all have some, and none is shown |
| T18 | M | open | **Grid with named areas and rows.** Wikipedia, MDN, the BBC, the Guardian and PyPI look worst without it |
| T19 | M | open | **Fonts that a page brings**: WOFF2, and pictures made of letters |
| T20 | M | open | **Pictures in WebP** |
| T21 | M | open | **JavaScript modules.** crates.io and archive.org stay empty without them |
| T22 | S | open | **`transform`** in CSS |
| T23 | M | open | **`MutationObserver`, custom elements and `BigInt`** |
| T24 | M | open | **Frames**: a page inside a page, kept apart as ADR 17 and T15 ask |
| T25 | S | open | **Pages in old character sets.** `tools/lib/charset.omg` reads all 40 that browsers know; the browser takes UTF-8 and Latin 1 |
| T9 | S | open | **Say which hardware works.** A page of machines, filled in only by people who tried them. Needs someone with a machine |
