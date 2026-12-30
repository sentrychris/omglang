# Roadmap

Where OMG and OMG OS are going, as milestones that can be checked.
[STATUS.md](STATUS.md) says where they stand and
[BACKLOG.md](BACKLOG.md) holds the next pieces of work.

**The goal.** OMG is a fast, self-hosting language for systems and
applications. OMG OS is a desktop operating system that people can
install and use, written in OMG and running programs written in OMG.

**The language comes first since 29 December 2026.** All work goes into
making OMG fit for production: [milestone 8](#8-a-language-for-production).
OMG OS, the browser and the programs in `tools/` stay as they are, get
repairs, and are what the language is tested with.

**What decided the order before.** OMG OS runs what `omg` builds for Linux,
unchanged, and much of what a system needs exists as OMG programs in
`tools/`: an HTTP server, TLS, a browser, a database, an editor, a video
player. So the shortest way to a useful OS is to make those programs run
well on it, not to write smaller copies of them inside the kernel. What
is left between here and a system that somebody can use every day is real
hardware, a review of its security, and people who use it.

## Milestones

### 1. Solid ground

Trust what is there before building on it.

- Every CI job passes on main, and stays that way.
- Programs do not leak: class instances, and C builds.
- The compiler is fuzzed and the C runtime runs under sanitizers in CI.
- OMG OS boots in QEMU on every pull request.

*Reached. Left over: L24.*

### 2. OMG programs run on OMG OS (reached)

- A fault ends one program, not the machine.
- The kernel loads what `omg --build` writes and runs it in user mode.
- Files have folders and any size, and survive losing power.
- **Done when** the programs in `tools/unix/`, built on Linux without
  changes, run from the OMG OS terminal.

*Done with K1, K2, K5, K7, K14, K16 and L10. The suite `os-system`
runs the commands of `tools/unix/` in the shell of OMG OS.*

### 3. OMG OS builds itself

- `omg` runs on OMG OS and builds programs that run there.
- The small interpreter inside the kernel is gone.
- **Done when** OMG OS builds its own disk image and the image boots.

*Done with K11, K14, K26 and L12. The suite `os-self` does it.*

### 4. A desktop made of programs

- A window server, a toolkit and applications, all ordinary OMG
  programs. They speak the protocols that OMG programs already speak on
  Linux, so they are written and tested there first, and do not wait for
  the kernel ([decision](docs/adr/0004-the-desktop-is-programs.md)).
- The kernel offers starting programs, sockets, and devices as files.
- The desktop inside the kernel is gone.
- **Done when** closing, crashing or replacing any application leaves
  the rest of the desktop running, on OMG OS.

*Reached. The old desktop is out of the kernel (K11). Done: the window
server, the drawing library, the toolkit, the shell, sound, the
applications and commands, 19 languages including English, a screen
reader, printing, documents and films. See the [desktop backlog](BACKLOG.md#desktop)
for the work left on these.*

### 5. On the network (reached in QEMU)

- A network card, IP, DHCP, DNS and TCP.
- **Done when** the web browser of `tools/browser/` opens an HTTPS page
  on OMG OS, and another machine opens a page that OMG OS serves.

*The [network suite](tests/os-net.sh) does both. The browser on OMG OS
opens a local HTTPS page, runs its script and refuses the same page from
an untrusted server. Linux reads files from the web server on OMG OS.
This tests the browser without a window. A page runs with no rights
(T28). Real network cards (K27) are still ahead.*

### 6. Real machines

- UEFI, SATA and NVMe disks, USB input, every core, all the memory.
- **Done when** someone has booted it on hardware and written down which.

*Items: T9, K27, K48, D2, D3. Done: K4, K6, K8, K10, K13, K15, K22, K23, K25,
K44, K47, seen in QEMU. [One laptop](docs/handoff/disks-and-devices.md#the-first-laptop)
has run it from [a stick](tools/os/stick/README.md), with its touchpad and its
Wi-Fi, and has it installed on its disk now. T9 needs people with other
machines. One handheld with an ARM processor has run it
([handheld](docs/handoff/handheld.md)).*

### 7. Something people can install

- An installer, users, settings, packages, updates that can be undone.
- Encrypted disks, and a file system whose format stays as it is.
- Versioned releases of the language and the OS from one tag.
- **Done when** somebody who does not know the project has installed it
  from a published file, kept data on it, and updated it.

*Items: I9, K29. Done: I1 to I8, I10 to I12, K20, K21, K31, L16, T6: 0.2.0 is the
first release. Nobody who does not know the project has installed it yet.*

### 8. A language for production

What somebody needs who bets a program of their own on OMG.

- What the language promises is written down, what may change and when,
  and a test for each sentence of it (L68).
- The compiler is right: programs made at random do the same on all four
  back ends, for weeks without a find (L53). It is fast, and so is what it
  makes (L52).
- Types reach everything that has a name: fields, procs, lists of
  something, interfaces (L61).
- Programs do several things at once, on one processor and on all, and can
  stop them again (L62).
- The standard library has what servers and tools need: HTTP and TLS (L64),
  databases, logging and what goes with them (L63).
- Packages come from a public place, and nobody can change one unseen (L66).
- Windows, macOS and ARM are as good as Linux on x86-64, tested on real
  machines (L67, L33).
- A debugger and a language server that people use in the editor they
  have (L51, L57).
- Somebody learns it in an afternoon, from its own guide (L60).
- **Done when** somebody who does not know the project has written a
  program from the documentation alone, with packages and tests, others use
  it, and it went from one version of OMG to the next without a change.

## Where the language stands, by theme

| Theme | Now | Next | Later |
| ----- | --- | ---- | ----- |
| Correct | Fuzzing and sanitizers in CI. Machine code and C give back memory after caught errors in the `memory` suite | | |
| Helpful | Several errors at once with their lines and columns, a [guide](docs/guide/README.md), a profiler, `omg --test` and `omg --cover`, debug information on Linux, Windows and macOS, one [language server](tools/lsp/README.md) for all editors, a [debugger](tools/debugger/README.md) on every system | Better first steps (L60) | |
| Safe | Optional types, also in `std/`; names, and kinds of values through the whole program, checked before running; types for fields; a [specification](docs/spec/README.md) that is tested; `bin/` that anybody can check | Generics, interfaces (L61) | |
| Low level | Raw mode with named layouts | The kernel uses them throughout | One language from kernel to application |
| Fast | `omg foo.omg` runs machine code, on x86-64 and 64-bit ARM; programs without what they do not use; the compiler knows what variables hold; work on all processors | | |
| Shared | 26 modules, packages also from Git, installing with one line | HTTP, TLS, databases, logging in `std/` (L63, L64); a public list of packages (L66) | |

## Not planned

- Holding back small writes to files in the x86-64 runtime. Measured: a
  million of them take 0.4 seconds, and what is held back is lost when a
  program is killed.
- Machine code for Macs from Intel's time, and for Windows on ARM. The C
  route covers them.
- New features in `rust/`. It is the seed for rebuilding from source
  alone.
