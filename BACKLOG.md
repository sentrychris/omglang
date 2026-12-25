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
| L | L16, L9 | L22, L11 |
| K | K8 | K28 |
| D | K24 | K27 |
| G | G18, K11 | G19 |
| I | I3, I4, I6 | |
| T | T14, T13 | T10 |

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L9 | L | taken | **Optional types.** Annotations that `--check` verifies and the back ends can use. Decision record first: what is checked, what an unannotated value means, how generics look |
| L11 | L | open | **More than one core.** Counts in the runtime are not atomic, so the likely shape is workers with a heap each and messages between them. Decision record first |
| L16 | L | finished, a pull request of its own | **Packages.** A manifest, versions, a lock file, sources that are fetched, and `omg-pkg`. The language finds the packages of a project already |
| L17 | S | open | **Buffered files** in the x86-64 runtime |
| L18 | M | open | **Shared libraries from a normal Linux build.** `ffi_open` works only with `--target c` there |
| L22 | S | open | **Memory after a caught error.** The values that an expression was working with when it raised stay in memory, and in C builds also the variables of the procs that were left |
| L23 | S | open | **sin, cos and tan of large numbers** lose digits on x86-64: seven are right at 10^12 |
| L24 | S | mostly finished | **`omg` through C takes `gcc -O1` 311 seconds**, because of a few very large functions. Matters to every system that has no binary of its own. CI keeps what clang made of each file, and large tables are data now (the browser at `-O3`: 351 seconds instead of 568); gcc was not measured again |
| L29 | M | open | **What the faster loops left over.** Sorting with a proc that compares became 12% slower with the faster loops, cause unknown; comparing texts is 17% of the time that `omg` takes to build itself; loops outside of a proc have no fast version |
| L30 | S | open | **Setting the clock.** No builtin sets the date, and the kernel of OMG OS has no call for it, so the settings can only show it |
| L31 | S | open | **Dead keys in windows of the runtime.** On other X servers `´` and `e` make `e` in a program that uses `window_open`, such as the browser. Windows of the toolkit have them, and so does everything on the desktop of OMG |
| L32 | S | open | **Small things that programs ran into**: `tcp_listen(host, 0)` does not say which port it got, and a stack overflow in a C build says "line 0" |
| L33 | M | open | **Debug information for Windows**, and lines for the runtime's own procs |
| L34 | S | open | **Files relative to an open directory** (`openat`, `unlinkat` and the like). Without them a command that goes through a tree as root can be led elsewhere by a link that somebody puts in its way, and so can the login service when it makes a home directory. In the same go a mode of `file_open` that only makes new files, for those that stand in for others for a moment (`sed -i`, `mv` to another disk) |
| L35 | M | open | **Programs without what they do not use.** A program with the toolkit is 6 to 7 MB, because every proc of every module it imports is in it. Leave out those that nothing can call, and say how procs that are only reached through a value or a name are kept |
| L36 | S | open | **C builds, found by the tests of the desktop.** `file_rename`, `file_remove` and `remove_dir` free a relative path that `omg_resolve_path` still keeps, and some calls later the program ends with a double free, on every system. Raw mode leaves `IEXTEN` on, so a terminal of macOS keeps `^O` and `^V` for itself. The stack is 8 MB on macOS, and 64 MB on Linux and Windows. Done when a test has all three |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K8 | L | taken | **More than one core**, with one lock for the kernel at first |
| K11 | M | taken | **The desktop leaves the kernel.** The new one starts through `/bin/init` on a disk made by `build_system.omg` (`tests/run.sh os-system`). Done when `gui.omg`, `apps_ext.omg` and the small interpreter `omg_vm.omg` are deleted, and killing any application leaves the others running |
| K28 | L | open | **Threads and files in memory.** What C programs of others miss most: `clone` for threads with `futex`, `mmap` of a file, hard links. Decide first which programs are worth it, since programs in OMG need none of these |
| K29 | M | open | **A review of its security by somebody else.** Passwords, the login service, `admin` and the checks on system calls were attacked only by those who wrote them and by another thread of this project |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K24 | M | taken | **More for the network.** The time from the network, and `ping` and the like as programs. Then IPv6, then a firewall, as items of their own |
| K27 | M | open | **Cards of real machines.** The one network driver is for Intel's e1000 family. Next Realtek's, which most cheap boards have. Needs somebody with the hardware to say that it works; QEMU has only an old one of them (`rtl8139`) |

## Desktop

Ordinary programs, compiled like any other, that run on Linux and on
OMG OS ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)). None of this
waits for the kernel, except where it says so. Every item comes with a
suite that runs without a screen: it opens the program on the window
server, types and clicks, and compares pictures.

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| G18 | L | taken | **All the writing of the world.** Text runs from left to right only, and there is no way to type Chinese, Japanese or Korean. Arabic and Hebrew need shaping, both directions in one line, and fonts |
| G19 | M | open | **A screen reader.** Every widget knows its role, name and value, and says when it changes. Nothing reads them to anybody |
| G20 | S | open | **What the settings do not do yet**: set the date (L30), choose the size of the screen |

## Installing

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| I3 | M | finished, a pull request of its own | **Updates that can be undone.** Two copies of the system: an update writes the one not in use and starts it once. Signed. Also the way to repair a system that does not start. Done when a broken update, and one cut off half way, both end in the old system running |
| I4 | M | finished, with L16 | **Installing programs**: packages from a list, with a window for it |
| I6 | M | taken | **Encrypted disks.** Whoever takes the disk out of a machine can read everything on it |

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T6 | S | needs a decision by a person | **The first release.** The workflow is there ([how to](docs/agents/releasing.md)): a tag `v0.2.0` builds, tries and publishes everything. A tag is public and cannot be taken back quietly, so it waits until most of the work on the OS is on `main` |
| T10 | S | open | **More certificate chains for the browser**: those of C2SP's x509-limbo, which are made to be hard. Needs a way to get them into the repository |
| T11 | S | finished, a pull request of its own | **The curve P-521** in `tools/browser`. One authority on the built-in list signs with it, so the sites below it cannot be opened |
| T12 | M | finished, a pull request of its own | **Certificates that were taken back.** The browser does not notice. First the answers that a server sends along (OCSP stapling, and certificates that demand it), then the lists of the authorities (CRLs). Done when a certificate that was taken back is refused in a test against `openssl s_server`, by a stapled answer and by a list, and a list that cannot be reached does not stop a page |
| T14 | M | taken | **Web pages that are kept apart.** A script of one site can read the pages of others and files of the user (`fetch("file:///...")`), and can show any address it likes. So nobody should log in anywhere with this browser. It needs the rules that browsers share: same origin, CORS, which headers a script may set |
| T13 | S | taken | **Names that nobody owns.** The browser has no list of public suffixes, so it would believe a certificate for `*.co.uk`, and a cookie for all of it |
| T9 | S | open | **Say which hardware works.** A page of machines, filled in only by people who tried them. Needs someone with a machine |
