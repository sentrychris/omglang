# Architecture

How OMG and OMG OS fit together, and the principles behind them. The
details have pages of their own, linked below; this one is the map.

## The whole

```
 programs        tools/ and examples/        browser, HTTP server, database, player, editor, ...
                          │
 language        std/ ────┤                  22 modules, plain OMG
                          │
 toolchain       src/omg.omg                 one program, written in OMG
                   compiler ─► bytecode ─┬─► machine code  runs it now; for Linux, Windows, macOS, or a bare image
                                         ├─► VM            the REPL, and processors that are neither x86-64 nor ARM
                                         ├─► C             other systems
                                         └─► JavaScript    browsers and node
                          │
 runtimes        x64/*.omg (raw-mode OMG)    omg_rt.h     omg_rt.js
                          │
 systems         Linux, Windows, macOS     others (through C)     OMG OS (tools/os/)
```

Everything above the last line is OMG, except the two runtimes for C and
JavaScript. OMG OS is built by the same back end that builds programs:
`generate_bare` in `src/backends/native-x64.omg` turns the raw-mode
kernel into an image without an operating system under it.

| To read about | Go to |
| ------------- | ----- |
| the toolchain, for people | [docs/02-architecture.md](docs/02-architecture.md), [docs/04-pipeline.md](docs/04-pipeline.md) |
| the toolchain, for those changing it | [docs/agents/toolchain.md](docs/agents/toolchain.md) |
| the runtimes | [docs/06-runtime.md](docs/06-runtime.md) |
| OMG OS, with its memory and disk maps | [tools/os/README.md](tools/os/README.md) |
| the large programs | [docs/agents/big-programs.md](docs/agents/big-programs.md) |
| why things are as they are | [docs/adr/](docs/adr/README.md) |

## Two kinds of OMG

**Managed** OMG is the language people write: dynamic values, reference
counting, checked arithmetic, tracebacks.

**Raw mode** is the same syntax with every value one 64-bit word, no
runtime underneath, and names such as `__peek64` and `__outb` for memory
and hardware. The x86-64 runtime and the OMG OS kernel are written in
it. It is what makes OMG a systems language.
[Layouts](docs/adr/0008-layouts-in-raw-mode.md) give the places in a
structure names and sizes; older code adds offsets by hand.

## OMG OS

```
 user mode      browser  editor  files  terminal  settings ...    each a program built with omg
                    │ X11 and PulseAudio over local sockets, as on Linux
                omg-desktop (windows)   soundd (sound)   omg-shell (bar, launcher)
                    │                        │
                omg-login ── passwords, `admin`, who may do what
                    │
                init ── services in /etc and /usr/lib, as TOML
 ───────────────────┼──────────────────────────── Linux's system calls, with Linux's numbers
 kernel         processes, signals, memory, OMGFS and FAT, terminals, sockets, TCP/IP, /proc, /dev
 drivers        IDE, SATA, NVMe, USB, PS/2, network cards, HD Audio, SB16, frame buffer, ACPI
 boot           BIOS and UEFI, one image; 64-bit ARM on one handheld
```

- **Linux's calls, with Linux's numbers.** One back end serves both
  systems, a program is written and tested on Linux, and where the kernel
  differs from Linux the test fails.
  ([Decision 2](docs/adr/0002-programs-on-omg-os.md).)
- **The desktop is programs** that speak the protocols which OMG programs
  spoke on Linux already
  ([decision 4](docs/adr/0004-the-desktop-is-programs.md)). A program that
  crashes leaves the others running.
- **No program gets more rights than who started it.** There is no setuid
  bit. What needs root is asked of `omg-login`, over a socket that only
  the person who is logged in can open
  ([decision 10](docs/adr/0010-users-and-logging-in.md)).
- **Where things are** is written down in
  [decision 5](docs/adr/0005-layout-and-start.md), and on an installed
  disk in [decision 9](docs/adr/0009-an-installed-disk.md).

- **What can be a program is one.** Wi-Fi, the time, names, printing, the disks of
  other systems, folders of other computers, power and crash reports are
  programs that the kernel gives devices or FUSE to
  ([decisions 30](docs/adr/0030-filesystems-as-programs.md),
  [31](docs/adr/0031-folders-of-other-computers.md),
  [37](docs/adr/0037-wifi-as-a-program.md)). What reads messages from strangers
  has few rights or none.

The kernel itself shows only a console, for as long as no program has the
screen ([its guide](tools/os/README.md#the-console)).

For whoever works on the kernel: all of the memory is mapped once more in
the lower half of the address space, from entry 128 of the topmost page
table on, because raw mode compares signed numbers. Drivers wait on
numbered channels: 16 to 31 are the network's, 32 to 47 the disks'.

## Principles

1. **OMG all the way down.** Tools, runtimes, kernel and applications
   are written in OMG. Outside code is a last resort, and never a
   dependency of `bin/omg`.
2. **A clone is enough.** On Linux and Windows x86-64 nothing has to be
   installed, and `bin/omg` rebuilds itself to the same bytes.
3. **One meaning.** A program gives the same answer on every back end.
   Where it cannot, [known issues](docs/agents/known-issues.md) says so.
   A change to the language lands everywhere at once, with a test.
4. **When the OS finds a gap in the language, fix the language.** The
   kernel does not get workarounds that the next kernel file has to
   copy.
5. **Move programs, do not copy them.** What OMG OS lacks mostly exists
   in `tools/`. Make it run there.
6. **Say what was tested.** A claim about speed comes with a benchmark,
   one about hardware with the machine, and a rating with evidence that
   someone else can repeat.
