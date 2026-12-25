# Architecture

How OMG and OMG OS fit together, and the principles behind them. The
details have pages of their own, linked below; this one is the map.

## The whole

```
 programs        tools/ and examples/        browser, HTTP server, database, player, editor, ...
                          │
 language        std/ ────┤                  17 modules, plain OMG
                          │
 toolchain       src/omg.omg                 one program, written in OMG
                   compiler ─► bytecode ─┬─► VM            runs it now
                                         ├─► x86-64        ELF, PE, or a bare image
                                         ├─► C             other systems
                                         └─► JavaScript    browsers and node
                          │
 runtimes        x64/*.omg (raw-mode OMG)    omg_rt.h     omg_rt.js
                          │
 systems         Linux, Windows     macOS, ARM (through C)     OMG OS (tools/os/)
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
it. It is what makes OMG a systems language, and its weakest part today:
structures are offsets added by hand (L10 in the
[backlog](BACKLOG.md)).

## OMG OS as it is

One program in kernel mode, in one address space.

```
 desktop loop (task 0)    window manager + ten applications + small OMG interpreter
 two background tasks     clock, system monitor
 kernel                   scheduler, heap, pages, OMGFS
 drivers                  PS/2, ATA PIO, VESA frame buffer, SB16, PIT, RTC, PCI scan
 boot                     two stages from the BIOS, written as bytes by build_os.omg
```

Two things follow from that shape. A program built with `omg` cannot run
on it, and an application that is slow holds up the whole desktop. A
fault ends only the task that made it: address 0 is not mapped, and no
page is both writable and executable. That protects from mistakes and
not from hostile code, since all of it runs in kernel mode.

All of the memory is mapped once more in the lower half of the address
space, from entry 128 of the topmost page table on, because raw mode
compares signed numbers. Drivers wait on numbered channels: 16 to 31 are
the network's, 32 to 47 the disks'.

## OMG OS as it is going to be

```
 user mode      terminal   editor   files   browser   omg ...   each a program built with omg
                    │ system calls, Linux numbers      │ window server, over messages
 kernel         processes, address spaces, files, sockets, windows and input
 drivers        AHCI, NVMe, virtio, USB, network, frame buffer
 boot           BIOS and UEFI, one image
```

The step between the two pictures is
[decision 2](docs/adr/0002-programs-on-omg-os.md), and the order of the
work is in the [roadmap](ROADMAP.md).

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
