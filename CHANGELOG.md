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

- Numbers are read from text the same way on every back end. C builds
  refused very small and very large ones, which kept the macOS CI job
  red from 2026-12-07 on, and took text such as `" 1.5"` and `"0x10"`
  that the others refuse (#138).
- OMG-DOOM: a door no longer closes on an enemy, and the light of a
  keycard goes when the card is taken (#139).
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
