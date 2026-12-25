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
| L | L25, L26, L27 | L8, L10 |
| K | K5, K14, K16, K17 and most of K18, finished, a pull request each; K19 written | K20 |
| D | K6, K7, K9, K10, K15, K22 and K23, finished; K8 | K24 |
| G | G5 to G8, G10, G12, G16 and most of G11, finished; G17 | G14 |
| I | I5, finished | I2 |
| T | T11, T12 | T10 |

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L8 | M | open | **Better diagnostics.** Column numbers, the source line with a marker, and more than one syntax error per run. The language server's tests compare its messages with the compiler's |
| L10 | M | open | **Named layouts in raw mode.** The kernel and the runtime read fields as `__peek64(p + TASK_STATE)`. Add a record declaration that raw mode turns into the same load, with sizes checked. Needs a decision record. Helps every K item after it |
| L12 | M | open | **Run programs at full speed by default.** `omg foo.omg` interprets, 200 to 700 times slower than built on loops. A build costs 126 ms, most of it compiling the same runtime again. Keep the runtime compiled, then run the built program unless asked not to |
| L9 | L | open | **Optional types.** Annotations that `--check` verifies and the back ends can use. Decision record first: what is checked, what an unannotated value means, how generics look |
| L11 | L | open | **More than one core.** Counts in the runtime are not atomic, so the likely shape is workers with a heap each and messages between them. Decision record first |
| L14 | L | open | **Faster loops on x86-64.** The C route is 2.2 to 2.7 times faster on the Int, Float and byte loops. Keep loop variables in registers |
| L15 | M | open | **Debug information and a profiler.** Line tables that `gdb` and `perf` read, and `omg --profile` |
| L16 | L | open | **Packages.** A manifest (`std/toml` can read one), versions, a lock file, a folder of fetched packages. Decision record first |
| L17 | S | open | **Buffered files** in the x86-64 runtime |
| L18 | M | open | **Shared libraries from a normal Linux build.** `ffi_open` works only with `--target c` there |
| L22 | S | open | **Memory after a caught error.** The values that an expression was working with when it raised stay in memory, and in C builds also the variables of the procs that were left |
| L23 | S | open | **sin, cos and tan of large numbers** lose digits on x86-64: seven are right at 10^12 |
| L25 | S | next | **Directories and links.** Nothing can remove a directory, and a program cannot tell a link from what it leads to, so it cannot delete a folder safely. The file manager (G7) and `/bin/init` need both |
| L26 | S | next | **A program's own name.** The runtime tells every sound server that it is called "OMG", so a list of volumes cannot say which program is which, and tells the window server nothing, so the shell has to guess which program a window belongs to |
| L27 | S | open | **Three calls that programs miss**: ending another process by its number, how full a disk is, and the folder that a program was started in |
| L28 | S | open | **What a program can ask about files and the terminal**: how wide the terminal is, who owns a file and how many names it has, and setting a file's time. `ls` shows one name to a line and no colours without the first, `ls -l` no owner without the second, `cp -p` and `touch` need the third |
| L24 | S | open | **`omg` through C takes `gcc -O1` 311 seconds**, because of a few very large functions. Matters to every system that has no binary of its own |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K5 | L | finished, next to merge | **OMGFS 2.** Folders, files of any size, long names, a free map, permissions, and an order of writes that survives losing power. Behind an interface that other file systems can use. Done when a test that stops QEMU during writes never loses an older file |
| K7 | M | finished, after K22 | **All of the memory.** 512 MiB is the most it uses; memory above 4 GiB is not mapped |
| K8 | L | taken | **More than one core**, with one lock for the kernel at first |
| K11 | M | after I5 | **The desktop leaves the kernel.** The new one starts through `/bin/init` when the image has it (`tests/run.sh os-system`), and the image with everything on it (I5) has room for it. Done when `gui.omg`, `apps_ext.omg` and the small interpreter `omg_vm.omg` are deleted, and killing any application leaves the others running |
| K14 | M | finished, with K5 | **The toolchain on OMG OS.** Done when `omg --build` run inside the OS builds a program that runs there |
| K16 | M | finished, after K5 | **Programs start programs.** `fork`, `execve`, `wait4`, `pipe2`, `dup2`, `kill` and the signals the runtime uses. Room for more than 14 tasks. Done when `subprocess`, `fork` and `pty_spawn` work on OMG OS with the checks of `tests/builtins.sh` |
| K17 | M | finished for programs of the same machine, after K16; the network's with K9 | **Sockets between programs, and `poll`** over sockets, pipes, terminals and the console. Done when the window server (G1) runs on OMG OS and a second program connects to it |
| K18 | M | finished without sound and whole disks, after K16 | **Devices as files.** The screen (size, and write at an offset), keyboard and mouse events, sound, pseudo-terminals, `null`, `random`, and whole disks for the installer. With Linux's names and formats where the runtime or a program already expects them |
| K19 | S | written, after K18 | **What the system is doing, as files.** `/proc` with the files that a system monitor and `ps` read, in Linux's format, and the kernel's log. Done when the monitor of G8 shows the processes of OMG OS and ends one of them, and `monitor_test FOLDER --real` passes there; the second part needs L27 |
| K20 | L | after K5 | **More than one file system.** A table of mounts, GPT and MBR partitions, and FAT32, which UEFI and USB sticks need. Done when the OS mounts a FAT32 disk made on Linux, changes it, and `fsck.fat` finds nothing wrong |
| K21 | M | after K16 | **Users and permissions.** An owner for each process and file (OMGFS 2 stores a mode but no owner, so decide this before anyone has a disk worth keeping), and checks on every call. Done when a program of one user cannot read a private file of another |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K6 | L | finished, after #150 | **UEFI boot.** `native-x64.omg` already writes PE files. Done when OVMF starts the same image that the BIOS does |
| K9 | L | finished, #148 and one more | **Network.** First a driver (virtio-net or e1000), ARP, IPv4, UDP, ICMP and DHCP; then TCP; then the socket calls of K2. Done when `tools/site/http_server.omg` serves a page from the OS |
| K10 | L | finished, after K6 | **USB keyboard and mouse** (xHCI), with hubs, and sticks and card readers as disks |
| K22 | M | finished, after K9 | **ACPI tables.** Power off and restart on real machines, and the list of processors and interrupt controllers that K8 needs. Done when OMG OS finds and checks the tables after a BIOS start and after a UEFI start, prints the processors and interrupt controllers, and switches QEMU off through the FADT and `_S5` on both `pc` and `q35`, with the ports that only QEMU has removed. A table that is damaged on purpose is refused, not followed. No interpreter for AML: `_S5` is read by its pattern |
| K23 | M | finished, after K15 | **HD Audio**, the sound of machines made after 2004. Done when QEMU's `intel-hda` records what a program plays |
| K24 | M | after K9 | **More for the network.** The time from the network, selective acknowledgements in TCP, `ping` and the like as programs. Then IPv6, then a firewall, as items of their own |
| K25 | M | after K10, K20 | **USB sticks**, found when they are plugged in |
| K15 | S | finished, after K10 | **Disks with interrupts**, SATA, NVMe and USB. The driver polls: other tasks run while it waits, but the processor never rests during a slow command. Needs the kernel's `sched_wait` and the network driver's `irq_attach` |

## Desktop

Ordinary programs, compiled like any other, that run on Linux and on
OMG OS ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)). None of this
waits for the kernel, except where it says so. Every item comes with a
suite that runs without a screen: it opens the program on the window
server, types and clicks, and compares pictures.

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| G5 | M | finished on Linux, after L25 | **A command shell.** Pipes, redirection, background jobs, history, completion, scripts. Done when pipelines of the programs in `tools/unix/` print the same as under `sh`, on Linux and, with K16, on OMG OS |
| G6 | M | finished, next to merge | **Terminal.** A terminal emulator on `pty_spawn` with colours, scrolling back, selection and resizing. Done when `tools/nano.omg` works in it |
| G7 | M | finished, after L25 and L27 | **Files.** Folders, copy, move, delete to a bin, search, and opening a file with the right program |
| G8 | M | finished, next to merge | **System monitor and log viewer.** Reads `/proc`, so it works on Linux today and on OMG OS with K19 |
| G10 | S | finished, after G8 | **Picture viewer and calculator** |
| G11 | M | mostly finished | **Settings.** There is a window for look, keyboard, shortcuts, clock and time zone, and the network of OMG OS. To come: sound with G12, users with K21, setting the date |
| G14 | S | after G7 | **Dragging files** from one program to another, on the window server and in the toolkit |
| G15 | S | open | **Dead keys and more layouts** in the window server: `´` and `e` make `é` |
| G16 | M | finished, after L25 and L27 | **The commands of a system**: `ls`, `cp`, `mv`, `rm`, `mkdir`, `cat`, `grep`, `ps`, `kill`, `free`, `uname` and the like, in `tools/unix/`. Done when scripts print what the GNU commands print, on Linux and on OMG OS |
| G17 | M | taken | **The other half of them**: `sed`, `find`, `xargs`, `awk`, `cut`, `tr`, `diff`, `date`, `stat`, `chmod` and the like, and all of `sort`, `uniq`, `wc`, `head` and `tail`. Done like G16 |
| G12 | M | finished, next to merge | **The sound server.** Answers the PulseAudio commands that the runtime sends, mixes several programs, volume for each. Done when the sound checks of `tests/video.sh` pass against it |

## Installing

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| I5 | S | finished, after G16 | **The whole system on one disk.** One command builds the kernel, the desktop, all programs and the toolchain onto an image of any size. Done when a test starts it in QEMU, uses it with the keyboard and finds the results on the disk |
| I2 | L | after K6, K18, K20 | **The installer.** Partitions a disk (GPT, with an EFI partition), copies the system, makes it start with BIOS and UEFI, asks for a name, a password and a time zone. As text first, then with the toolkit. Done when CI installs onto an empty disk in QEMU and starts from that disk alone |
| I3 | M | after I2 | **Updates that can be undone.** Two copies of the system: an update writes the one not in use and starts it once. Signed. Also the way to repair a system that does not start. Done when a broken update, and one cut off half way, both end in the old system running |
| I4 | M | after L16 | **Installing programs**: packages from a list, with a window for it |

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T6 | S | needs a decision by a person | **The first release.** The workflow is there ([how to](docs/agents/releasing.md)): a tag `v0.2.0` builds, tries and publishes everything. A tag is public and cannot be taken back quietly, so it waits until most of the work on the OS is on `main` |
| T10 | S | open | **More certificate chains for the browser**: those of C2SP's x509-limbo, which are made to be hard. Needs a way to get them into the repository |
| T11 | S | taken | **The curve P-521** in `tools/browser`. One authority on the built-in list signs with it, so the sites below it cannot be opened |
| T12 | M | taken | **Certificates that were taken back.** The browser does not notice. First the answers that a server sends along (OCSP stapling, and certificates that demand it), then the lists of the authorities (CRLs). Done when a certificate that was taken back is refused in a test against `openssl s_server`, by a stapled answer and by a list, and a list that cannot be reached does not stop a page |
| T9 | S | open | **Say which hardware works.** A page of machines, filled in only by people who tried them. Needs someone with a machine |
