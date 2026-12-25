# Changelog

What changed, newest first. There are no releases yet (T6 in the
[backlog](BACKLOG.md)), so entries are grouped by the month they reached
`main`. Until 2026-11 only the larger changes are listed; the pull
requests have the rest.

## Unreleased

### Added

- Engineering records: [STATUS](STATUS.md), [ROADMAP](ROADMAP.md),
  [BACKLOG](BACKLOG.md), [ARCHITECTURE](ARCHITECTURE.md), this file,
  [decision records](docs/adr/README.md) and
  [engineering notes](docs/engineering/README.md).
- [`benchmarks/`](benchmarks/README.md): one command that measures the
  language on every back end, the toolchain, and how long OMG OS takes
  to boot.
- A `docs` test suite: links, headings, and template tags that would
  stop the website from building.
- OMG OS boots in QEMU on every pull request. The kernel's self-test
  ends with a verdict, and the suite types commands, reboots, and breaks
  the scheduler on purpose to show that it can fail (#137).
- The tests of OMG-Craft, OMG-GPT and Pulse run in CI, and OMG-DOOM has
  some (#139).
- [`tools/desktop/`](tools/desktop/README.md): a window server written in
  OMG. It shows the windows of OMG programs side by side, unchanged, with
  frames, four keyboard layouts and a clipboard, in a window on Linux or
  driven by a script with no screen. The first part of a desktop made of
  programs ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)).
- The window server shows itself on a bare screen too, on OMG OS and
  with Linux's `/dev/fb0`.
- [The shell of the desktop](tools/desktop/README.md#the-shell): a bar, a
  launcher that finds installed programs, a background, messages from
  programs, a light and a dark theme, settings in one file.
- [A window for the settings](tools/apps/settings/README.md) of the
  desktop and of OMG OS's network, and window frames that follow theme
  and scale.
- `tools/lib/clock.omg`: the date and the time where the user is, with
  the time zones of the world built in.
- [`tools/ui/`](tools/ui/README.md): a toolkit for programs with a
  window, from buttons to dialogs, and a text editor made with it.
- [`tools/init/`](tools/init/README.md): the first program of OMG OS,
  which starts all others, and
  [how the system is laid out](docs/adr/0005-layout-and-start.md).
- [`tools/draw/`](tools/draw/README.md): one drawing library for every
  program with a window, with kerning, smooth shapes, shadows, pointers,
  and fonts that come with OMG (#147).
- Programs can start others and talk to them (`process_start`,
  `std/process`), use sockets that are a file on this machine, and have
  up to 64 windows (#151).
- OMG OS runs programs built with `omg`, unchanged, in user mode (#149),
  and has drivers for NVMe disks (#150) and the e1000 network card (#148).
- [A fuzzer](tests/fuzz/README.md) for the compiler and the back ends,
  and the C runtime under sanitizers in CI (#143).
- [Releases](docs/agents/releasing.md) from a tag, and a comparison of
  speed on pull requests that change the toolchain (#152).
- OMG OS protects its memory, and a fault ends one task instead of the
  machine (#142).
- OMG OS finds SATA disks, and so has files on QEMU's `q35` board (#141).
- The browser's cryptography is checked against 5,117 questions of
  Project Wycheproof (#146).
- Raw mode has what a kernel needs, and
  [a guide for programs of your own](docs/12-raw-mode.md) (#145).
- `scripts/check-bin.sh`, and so CI, fails when `bin/std` is not a copy
  of `std/`.

### Changed

- The tests run side by side: a full run takes about four minutes on
  four processors, down from more than ten.
- CI leaves macOS out of pull requests that only touch pages, OMG OS,
  benchmarks or the editor extension. `main` is always tested on all
  three systems, and a run there is no longer cut short by the next
  merge.

### Fixed

- Objects of classes with methods are given back, and strings in C
  builds: 100,000 rounds of three objects kept 105 MB, now under 1 MB
  (#151).
- Eleven differences between the back ends that the fuzzer found, and a
  crash on text that is not UTF-8 (#151).
- Numbers are read from text the same way on every back end. C builds
  refused very small and very large ones, which kept the macOS CI job
  red from 2026-12-07 on, and took text such as `" 1.5"` and `"0x10"`
  that the others refuse (#138).
- OMG-DOOM: a door no longer closes on an enemy, and the light of a
  keycard goes when the card is taken (#139).
- Large dicts are fast in C builds, which compared each key with all the
  others (#145).
- The browser refuses certificate chains that `openssl` refuses too: an
  authority that may not sign, limits to certain names, signatures in
  forms that the standards do not allow (#146).
- OMG OS refuses to save a file that does not fit, instead of saving a
  part of it (#142).
- OMG OS no longer gives up on a disk that takes a second to write out
  its cache, which lost the file being saved.
- The website builds again. It had failed since 2026-12-08, when a page
  mentioned a template tag that the site's own template engine tried to
  run. Four pages had also lost their double braces.

### Removed

- `omgcraft.exe`, `omgos.img` and `omgos.vhd` from the repository root.
  They are built files, and the images no longer matched the kernel.
  `bin/omg tools/os/build_os.omg omgos` makes the images again.

## 2026-12

### Language and toolchain

- Classes with inheritance, `super`, `static`, `is` and callable objects.
- Ranges, `in`, `?:`, `??`, `|>`, `**`, comprehensions, destructuring,
  spread, stepped slices, `match`, `finally`, bare `return`.
- `omg --fmt`, `omg --test`, `omg -e`; a peephole optimiser and constant
  folding.
- Floats are computed in SSE2 registers on x86-64. The C back end works
  out types over the whole program and keeps plain numbers unboxed.
- A standard library of 17 modules, imported as `"std/..."`.
- Calling C from OMG without `libffi`, callbacks included.
- Bare-metal output from the x86-64 back end.

### Programs

- OMG OS: a kernel, a desktop and ten applications that boot from a disk
  image written entirely by an OMG program. An edition for the web, and
  one for the RG35XXSP handheld.
- An emulator for Game Boy, Game Boy Color and Game Boy Advance.
- OMG-DOOM, OMG-Craft, OMG-GPT, and the Pulse web framework.

## 2026-11

- A web browser with its own JavaScript engine and TLS (#135).
- Byte lists and `bytes_copy` (#134).
- A video player: windows, sound, MP4, H.264 and AAC (#132).
- The VS Code extension rewritten around a port of the compiler's front
  end (#131).
- An HTTP server that serves many connections at once (#130).

## 2026-05

- Floats (#120), tracebacks and the second bytecode format (#128), one
  `omg` command (#126), a SQL database (#127).
