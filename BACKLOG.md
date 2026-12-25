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
| L | #158 | L22, L37 |
| K | K31 | K29 |
| D | | K27 |
| G | G25 | G26 |
| I | | I9 |
| T | T15 | T6 |

**Finished and waiting.** Pull requests go in one at a time, because each
has to pass on top of the one before. In this order:

| | Items | What |
| - | ----- | ---- |
| 1 | T10 to T14 | The browser: sites kept apart, certificates that were taken back, P-521 |
| 2 | T16 | The fuzzer makes programs of several files |
| 3 | L9, L11, L18, L36 | Types, work on several processors, values that hold each other are freed |
| 4 | I3, I6 | Updates that can be undone, encrypted disks |
| 5 | I7, I8, K33 | USB sticks, windows for updates and for the disk's password, exFAT |
| 6 | K24, K32 | IPv6, `ping` and more for the network, disks and cards of virtual machines |
| 7 | T15 | The browser: Content-Security-Policy, and what it remembers |
| 8 | G18, G19, G24 | Writing from right to left, a screen reader, Chinese, Japanese and Korean |
| 9 | L16, I4 | Packages, and installing programs |
| 10 | K28 | Threads, files in memory, shared libraries, a scheduler that knows priorities |
| 11 | K11, G20 | The old desktop leaves the kernel, the screen at its real size |
| 12 | G23, G25 | Archives, pictures of the screen, more commands |

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L9 | L | finished, #158 | **Optional types** that are checked when a program runs, and by `--check`, which follows the kinds of values through a program with or without them ([ADR 13](https://github.com/sentrychris/omglang/pull/158)) |
| L11 | L | finished, #158 | **More than one core**: `std/workers` shares a list of work out to copies of the program (ADR 16). On Windows and in JavaScript it is done one after the other |
| L16 | L | finished, a pull request of its own | **Packages.** A manifest, versions, a lock file, sources that are fetched, and `omg-pkg`. The language finds the packages of a project already |
| L18 | M | finished, #158 | **Shared libraries from a normal Linux build**: `ffi_open` without a C compiler |
| L22 | S | open | **Memory after a caught error.** The values that an expression was working with when it raised stay in memory, and in C builds also the variables of the procs that were left. With #158 this is the last thing that is never given back |
| L23 | S | open | **sin, cos and tan of large numbers** lose digits on x86-64: seven are right at 10^12 |
| L24 | S | mostly finished | **`omg` through C takes `gcc -O1` 311 seconds**, because of a few very large functions. Matters to every system that has no binary of its own. CI keeps what clang made of each file, and large tables are data now (the browser at `-O3`: 351 seconds instead of 568); gcc was not measured again |
| L29 | M | open | **What the faster loops left over.** Sorting with a proc that compares became 12% slower with the faster loops, cause unknown; comparing texts is 17% of the time that `omg` takes to build itself; loops outside of a proc have no fast version |
| L30 | S | open | **Setting the clock.** No builtin sets the date, and the kernel of OMG OS has no call for it, so the settings can only show it |
| L31 | S | open | **Dead keys in windows of the runtime.** On other X servers `´` and `e` make `e` in a program that uses `window_open`, such as the browser. Windows of the toolkit have them, and so does everything on the desktop of OMG |
| L32 | S | open | **Small things that programs ran into**: `tcp_listen(host, 0)` does not say which port it got, and a stack overflow in a C build says "line 0" |
| L33 | M | open | **Debug information for Windows**, and lines for the runtime's own procs |
| L34 | S | open | **Files relative to an open directory** (`openat`, `unlinkat` and the like). Without them a command that goes through a tree as root can be led elsewhere by a link that somebody puts in its way, and so can the login service when it makes a home directory. In the same go a mode of `file_open` that only makes new files, for those that stand in for others for a moment (`sed -i`, `mv` to another disk) |
| L35 | M | open | **Programs without what they do not use.** A program with the toolkit is 6 to 7 MB, because every proc of every module it imports is in it. Leave out those that nothing can call, and say how procs that are only reached through a value or a name are kept |
| L36 | S | finished, #158 | **C builds, found by the tests of the desktop**: a double free after some calls with relative paths, keys that a terminal of macOS keeps for itself, and a stack of 8 MB there |
| L37 | M | after L9 | **Types in the toolchain itself.** `src/` and `std/` say what their procs take and give, once the checked-in `omg` knows types. Then in `tools/lib` and `tools/ui`, which most programs import |
| L38 | S | after L11 | **Workers on Windows**, where a program cannot be copied: a new one that is given its work. And a profiler that sees into shared libraries |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K11 | M | taken | **The desktop leaves the kernel.** The new one starts through `/bin/init` on a disk made by `build_system.omg` (`tests/run.sh os-system`). Done when `gui.omg`, `apps_ext.omg` and the small interpreter `omg_vm.omg` are deleted, and killing any application leaves the others running |
| K28 | L | finished, being put together | **Threads and files in memory.** What C programs of others miss most: threads with `futex`, `mmap` of a file, shared libraries, `epoll`, hard links; with them a scheduler that knows priorities and processors, and a new heap (ADR 25) |
| K29 | M | open | **A review of its security by somebody else.** Passwords, the login service, `admin` and the checks on system calls were attacked only by those who wrote them and by another thread of this project |
| K31 | L | taken | **The file system that lasts** (ADR 24). Before the first release, because later every change needs a conversion: names of 255 bytes instead of 63, no limit on the number of files that anybody meets, checksums. Done when a disk of today is refused with a reason, a disk made on Linux and one made on OMG OS are the same, and cutting the power at any write loses nothing older |
| K33 | M | finished, a pull request of its own | **exFAT**, which large sticks and memory cards have. Formatting one is left |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K24 | M | finished, a pull request of its own | **More for the network**: IPv6, `ping` and `traceroute`, the settings of the network for programs of others. The time from the network and a firewall are left, as items of their own |
| K32 | M | finished, a pull request of its own | **Disks and network cards of virtual machines** (virtio), which clouds and Proxmox offer first. Tried in QEMU only |
| K27 | M | open | **Cards of real machines.** The one network driver is for Intel's e1000 family. Next Realtek's, which most cheap boards have. Needs somebody with the hardware to say that it works; QEMU has only an old one of them (`rtl8139`) |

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
| G20 | S | the screen is finished, with K11 | **What the settings do not do yet**: set the date (L30). The screen has its real size when UEFI starts the machine, and everything on it a size that suits it |
| G23 | S | finished, a pull request of its own | **Archives**: `tar`, `gzip`, `zip`, xz, bzip2 and Zstandard as commands and in the file manager. The key Print saves a picture of the screen |
| G24 | L | finished, a pull request of its own | **Typing Chinese, Japanese and Korean** in every program of the toolkit, the terminal and the browser (ADR 21) |
| G25 | M | taken | **Commands that people expect and that are not there**: `less`, `time`, `timeout`, `pkill`, `sha256sum`, `split`, `join`, `comm`, `od`, `top` and others. Done when a script from elsewhere no longer stops at a command that POSIX has, and what they print was compared with GNU's |
| G26 | M | open | **Help on the machine itself.** There is no `man`, and no window that explains the desktop. The guides are in the repository and could come along |

## Installing

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| I3 | M | finished, a pull request of its own | **Updates that can be undone** (ADR 12). Two copies of the system: an update writes the one not in use and starts it once. Signed. Also the way to repair a system that does not start |
| I4 | M | finished, with L16 | **Installing programs**: packages from a list, with a window for it |
| I6 | M | finished, with I3 | **Encrypted disks** (ADR 15), which Linux's `cryptsetup` can open too |
| I7 | M | finished, a pull request of its own | **USB sticks in the desktop**: open, eject, erase, encrypt |
| I8 | S | finished, a pull request of its own | **Windows for updates, for the password of the disk and for a repair** |
| I9 | S | needs a decision by a person | **Who signs updates.** The key of the project has to be made and kept by a person. With it, updates from the network and a job that makes them |

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T6 | S | needs a decision by a person | **The first release.** The workflow is there ([how to](docs/agents/releasing.md)): a tag `v0.2.0` builds, tries and publishes everything. A tag is public and cannot be taken back quietly. The language could go first; a disk of OMG OS waits for K31, so that nobody has to move their files to another format |
| T10 | S | finished, one pull request for T10 to T14 | **More certificate chains for the browser**: 170 that are made to be hard |
| T11 | S | finished, one pull request for T10 to T14 | **The curve P-521** in `tools/browser` |
| T12 | M | finished, one pull request for T10 to T14 | **Certificates that were taken back** are refused, by stapled answers and by lists (ADR 14) |
| T14 | M | finished, one pull request for T10 to T14 | **Web pages that are kept apart** (ADR 17): same origin, CORS, what a script may send and read. Until it is on `main`, nobody should log in anywhere with this browser |
| T13 | S | finished, one pull request for T10 to T14 | **Names that nobody owns**: the list of public suffixes |
| T15 | M | part one is finished | **What the browser remembers** (ADR 20): cookies, storage, history; `--private`. Then new windows, saved files and bookmarks (ADR 23) |
| T16 | S | finished, a pull request of its own | **The fuzzer makes programs of several files** that import each other |
| T9 | S | open | **Say which hardware works.** A page of machines, filled in only by people who tried them. Needs someone with a machine |
