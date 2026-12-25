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
| L | L2 (#145); L1 and L4 finished behind it; L3 | L21, L20, L19: the desktop waits for them |
| K | K1 with K3 (#142); K2, K5 and K14 finished behind it; K16 | K17, K18 |
| D | K4 (#141), with K13 finished behind it; K6; K9 in a thread of its own | K10, K15 |
| G | G1, G3 and G12, each in a thread of its own | G2, then the applications |
| T | T2 with T3 (#143); T6; T8 (#146) | T5 |

T5 waits for the benchmark runner that comes with #145.

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L1 | M | taken, pull request coming | **Free class instances.** Every instance of a class with at least one method leaks: 229 bytes each on x86-64, 571 through C. The instance holds its bound methods and they hold the instance, and cycles are never freed. Bind a method when it is looked up instead of when the object is made. Done when 200,000 instances leave memory flat on x86-64 and C, with a test |
| L2 | S | taken, #145 | **Hash lookup for dicts in C builds.** `omg_dict_find_nh` compares with every key. 400,000 keys take 83 s against 0.17 s on x86-64, and on macOS the toolchain itself runs on this. Done when `dicts` in `benchmarks/run.sh` is within twice x86-64 |
| L3 | M | next, language thread | **Stop the leaks in C builds.** Per turn of a loop: 97 bytes for an f-string and a slice, 150 for a dict literal, 96 for a caught error. Done when T3 runs with leak checking on |
| L4 | S | taken, pull request coming | **A file that ends inside a list or dict literal** crashes the compiler with an IndexError from `skip_newlines`. Done when it is a SyntaxError and a case in `tests/syntax.sh` |
| L5 | S | open | **Shortest text for a Float everywhere.** The VM and x86-64 print `5e-324` as `4.9406564584124654e-324`; JavaScript prints `5e-324` |
| L8 | M | open | **Better diagnostics.** Column numbers, the source line with a marker, and more than one syntax error per run. The language server's tests compare its messages with the compiler's |
| L10 | M | open | **Named layouts in raw mode.** The kernel and the runtime read fields as `__peek64(p + TASK_STATE)`. Add a record declaration that raw mode turns into the same load, with sizes checked. Needs a decision record. Helps every K item after it |
| L12 | M | open | **Run programs at full speed by default.** `omg foo.omg` interprets, 200 to 700 times slower than built on loops. A build costs 126 ms, most of it compiling the same runtime again. Keep the runtime compiled, then run the built program unless asked not to |
| L9 | L | open | **Optional types.** Annotations that `--check` verifies and the back ends can use. Decision record first: what is checked, what an unannotated value means, how generics look |
| L11 | L | blocked by L1 | **More than one core.** Counts in the runtime are not atomic, so the likely shape is workers with a heap each and messages between them. Decision record first |
| L14 | L | open | **Faster loops on x86-64.** The C route is 2.2 to 2.7 times faster on the Int, Float and byte loops. Keep loop variables in registers |
| L15 | M | open | **Debug information and a profiler.** Line tables that `gdb` and `perf` read, and `omg --profile` |
| L16 | L | open | **Packages.** A manifest (`std/toml` can read one), versions, a lock file, a folder of fetched packages. Decision record first |
| L17 | S | open | **Buffered files** in the x86-64 runtime |
| L18 | M | open | **Shared libraries from a normal Linux build.** `ffi_open` works only with `--target c` there |
| L19 | M | open | **More than one window in a program.** `window_open` refuses the second. Dialogs, menus and tool windows need it, on Linux and Windows |
| L20 | M | open | **Start a program and talk to it.** `subprocess` waits, and shares its input and output. Add one that starts a program with its own, gives back handles that `tcp_poll` takes, sets its environment, and can wait for it or stop it. The shell (G5) and the launcher (G4) need it. Done when `ls \| wc` can be written in OMG, on Linux and Windows |
| L21 | S | open | **Sockets with a path** in `tcp_listen` and `tcp_connect` on Unix, so that the servers of the desktop are not open to other users or the network, and files in `tcp_poll`, so that one loop can wait for programs, keyboard and mouse |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K1 | M | taken, #142 | **Memory protection.** Address 0 not mapped, code not writable, data not executable, guard pages under stacks, and a fault ends the task instead of the machine |
| K2 | L | finished, after #142 | **User mode.** Load the static ELF files that `omg --build` writes, each in its own address space, and answer the Linux system calls they use ([ADR 2](docs/adr/0002-programs-on-omg-os.md)). Save floating-point registers on a switch. Done when `tools/unix/wc.omg`, built on Linux, runs from the OMG OS terminal |
| K3 | S | taken, #142 | **Refuse to save half a file.** `fs_write` cuts anything over 64 KiB and reports success: a script that saved 69,632 bytes was told it worked and read back 65,536. Done when it fails and says so. K5 removes the limit |
| K5 | L | finished, after K2 | **OMGFS 2.** Folders, files of any size, long names, a free map, permissions, and an order of writes that survives losing power. Behind an interface that other file systems can use. Done when a test that stops QEMU during writes never loses an older file |
| K7 | M | blocked by K1 | **All of the memory.** 512 MiB is the most it uses; memory above 4 GiB is not mapped |
| K8 | L | blocked by K1 | **APIC and more than one core** |
| K11 | M | blocked by G4, K17, K18 | **The desktop leaves the kernel.** OMG OS starts the window server as its first program. Done when `gui.omg`, `apps_ext.omg` and the small interpreter `omg_vm.omg` are deleted, and killing any application leaves the others running |
| K14 | M | finished, with K5 | **The toolchain on OMG OS.** Done when `omg --build` run inside the OS builds a program that runs there |
| K16 | M | taken | **Programs start programs.** `fork`, `execve`, `wait4`, `pipe2`, `dup2`, `kill` and the signals the runtime uses. Room for more than 14 tasks. Done when `subprocess`, `fork` and `pty_spawn` work on OMG OS with the checks of `tests/builtins.sh` |
| K17 | M | after K9, K16 | **Sockets between programs, and `poll`** over sockets, pipes, terminals and the console. Done when the window server (G1) runs on OMG OS and a second program connects to it |
| K18 | M | after K16 | **Devices as files.** The screen (size, and write at an offset), keyboard and mouse events, sound, pseudo-terminals, `null`, `random`, and whole disks for the installer. With Linux's names and formats where the runtime or a program already expects them |
| K19 | S | after K2 | **What the system is doing, as files.** `/proc` with the few files that a system monitor and `ps` read, in Linux's format, so that G8 can be written on Linux. The kernel's log too |
| K20 | L | after K5 | **More than one file system.** A table of mounts, GPT and MBR partitions, and FAT32, which UEFI and USB sticks need. Done when the OS mounts a FAT32 disk made on Linux, changes it, and `fsck.fat` finds nothing wrong |
| K21 | M | after K16 | **Users and permissions.** An owner for each process and file (OMGFS 2 stores a mode but no owner, so decide this before anyone has a disk worth keeping), and checks on every call. Done when a program of one user cannot read a private file of another |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K4 | M | taken, #141 | **AHCI.** Without it there is no disk on QEMU's `q35` board or on most SATA machines. Done when the OS boots and keeps a file on `q35` |
| K6 | L | taken | **UEFI boot.** `native-x64.omg` already writes PE files. Done when OVMF starts the same image that the BIOS does |
| K9 | L | taken, own thread | **Network.** First a driver (virtio-net or e1000), ARP, IPv4, UDP, ICMP and DHCP; then TCP; then the socket calls of K2. Done when `tools/site/http_server.omg` serves a page from the OS |
| K10 | L | taken, after K6 | **USB keyboard and mouse** (xHCI) |
| K13 | M | finished, waits for #141 | **NVMe** |
| K22 | M | open | **ACPI tables.** Power off and restart on real machines, and the list of cores and interrupt controllers that K8 needs |
| K23 | M | open | **HD Audio**, the sound of machines made after 2004. Done when QEMU's `intel-hda` records what a program plays |
| K24 | M | after K9 | **Names and tools for the network.** DNS, `ping`, the time from the network, settings that stay. Then IPv6, then a firewall, as items of their own |
| K25 | M | after K10, K20 | **USB sticks**, found when they are plugged in |
| K15 | S | taken, after K10; blocked by K4, K9 | **SATA with interrupts.** The driver polls: other tasks run while it waits, but the processor never rests during a slow command. Needs the kernel's `sched_wait` and the network driver's `irq_attach` |

## Desktop

Ordinary programs, compiled like any other, that run on Linux and on
OMG OS ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)). None of this
waits for the kernel, except where it says so. Every item comes with a
suite that runs without a screen: it opens the program on the window
server, types and clicks, and compares pictures.

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| G1 | L | taken | **The window server.** Answers the X11 requests that the runtime makes, puts windows on top of each other, and has frames, moving, resizing, focus, keyboard layouts, pointer shapes and the clipboard. Runs inside a window on Linux, and with none for tests. Done when OMG-DOOM, the video player, the web browser and the Game Boy emulator run side by side on it, unchanged, and one that crashes takes nothing with it |
| G3 | M | taken | **One library for drawing.** Move text, shapes and pictures out of `tools/browser/` (`font.omg`, `gfx.omg`, `image.omg`) to where the desktop can use them too. Add kerning, and font files with a free licence, since OMG OS has none. Done when the browser paints the same pixels as before with its fonts from there |
| G2 | L | after G3 | **A toolkit.** Buttons, text fields with selection and clipboard, lists, tables, scrolling, menus, dialogs, layout that follows the window's size, a light and a dark theme, any scale. Everything can be reached from the keyboard, and has a name that a screen reader could say. Done when a gallery of all of it is tested by picture at two scales |
| G4 | M | after G1, G2, L20 | **The shell of the desktop.** Taskbar, launcher that lists installed programs, switching windows, notifications, wallpaper, keyboard shortcuts, dragging files between programs. Settings in a file that is read again when it changes |
| G5 | M | after L20 | **A command shell.** Pipes, redirection, background jobs, history, completion, scripts. Done when pipelines of the programs in `tools/unix/` print the same as under `sh`, on Linux and, with K16, on OMG OS |
| G6 | M | after G2 | **Terminal.** A terminal emulator on `pty_spawn` with colours, scrolling back, selection and resizing. Done when `tools/nano.omg` works in it |
| G7 | M | after G2 | **Files.** Folders, copy, move, delete to a bin, search, and opening a file with the right program |
| G8 | M | after G2 | **System monitor and log viewer.** Reads `/proc`, so it works on Linux today and on OMG OS with K19 |
| G9 | M | after G2 | **Text editor** for people and for programmers: large files, undo, search and replace, colours for OMG, the compiler's messages at the line, run and build |
| G10 | S | after G2, G3 | **Picture viewer and calculator** |
| G11 | M | after G2 | **Settings.** Screen, theme, scale, keyboard, date, sound; network with K24, users with K21 |
| G12 | M | taken, needs L21 | **The sound server.** Answers the PulseAudio commands that the runtime sends, mixes several programs, volume for each. Done when the sound checks of `tests/video.sh` pass against it |

## Installing

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| I1 | M | after K16 | **How the system is laid out and started.** `/bin`, `/etc`, `/home`, `/var/log`; a first program that starts the services named in `/etc` and starts them again when they stop. Decision record first |
| I2 | L | after K6, K18, K20, I1 | **The installer.** Partitions a disk (GPT, with an EFI partition), copies the system, makes it start with BIOS and UEFI, asks for a name, a password and a time zone. As text first, then with the toolkit. Done when CI installs onto an empty disk in QEMU and starts from that disk alone |
| I3 | M | after I2 | **Updates that can be undone.** Two copies of the system: an update writes the one not in use and starts it once. Signed. Also the way to repair a system that does not start. Done when a broken update, and one cut off half way, both end in the old system running |
| I4 | M | after L16, G2 | **Installing programs**: packages from a list, with a window for it |

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T2 | S | taken, #143 | **A fuzzing suite.** Damage real programs and check that the compiler answers with a SyntaxError and never a traceback or a hang. The audit did 47,000 cases in 45 seconds on two cores. A fixed seed in CI, a random one by hand |
| T3 | S | taken, #143 | **Sanitizers.** The corpus through C under AddressSanitizer and UndefinedBehaviorSanitizer. Clean today apart from leaks, so start with those off (L3) |
| T5 | M | blocked by L1 and L2's pull request | **Watch the speed.** Run `benchmarks/run.sh` in CI on the pull request and on main in the same job, and report what moved by more than a tenth |
| T6 | M | taken | **Versioned releases.** There are no tags. A workflow that builds `omg`, `omg.exe`, the extension and the OS image from a tag, with checksums and the matching part of the changelog |
| T8 | M | taken, #146 | **Check the cryptography** in `tools/browser` against the Wycheproof vectors, and write down which parts take time that depends on secrets |
| T9 | S | open | **Say which hardware works.** A page of machines, filled in only by people who tried them. Needs someone with a machine |
