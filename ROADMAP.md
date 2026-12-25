# Roadmap

Where OMG and OMG OS are going, as milestones that can be checked.
[STATUS.md](STATUS.md) says where they stand and
[BACKLOG.md](BACKLOG.md) holds the next pieces of work.

**The goal.** OMG is a fast, self-hosting language for systems and
applications. OMG OS is a desktop operating system that people can
install and use, written in OMG and running programs written in OMG.

**What decides the order.** OMG OS runs what `omg` builds for Linux,
unchanged, and much of what a system needs exists as OMG programs in
`tools/`: an HTTP server, TLS, a browser, a database, an editor, a video
player. So the shortest way to a useful OS is to make those programs run
well on it, not to write smaller copies of them inside the kernel. What
is left between here and a system that somebody can use every day is real
hardware, a review of its security, a file system that stays as it is,
and a first release.

## Milestones

### 1. Solid ground

Trust what is there before building on it.

- Every CI job passes on main, and stays that way.
- Programs do not leak: class instances, and C builds.
- The compiler is fuzzed and the C runtime runs under sanitizers in CI.
- OMG OS boots in QEMU on every pull request.

*Reached. Left over: L22, L24.*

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

*Items: K11. Done: K14, K26, L12. The last point is reached: the suite
`os-self` does it. The small interpreter is still there.*

### 4. A desktop made of programs

- A window server, a toolkit and applications, all ordinary OMG
  programs. They speak the protocols that OMG programs already speak on
  Linux, so they are written and tested there first, and do not wait for
  the kernel ([decision](docs/adr/0004-the-desktop-is-programs.md)).
- The kernel offers starting programs, sockets, and devices as files.
- The desktop inside the kernel is gone.
- **Done when** closing, crashing or replacing any application leaves
  the rest of the desktop running, on OMG OS.

*Reached, except for the last of the old desktop (K11). Done: the window
server, the drawing library, the toolkit, the shell, sound, the
applications and commands (G1 to G17, G21). It goes on with G18 to G26.*

### 5. On the network

- A network card, IP, DHCP, DNS and TCP.
- **Done when** the web browser of `tools/browser/` opens an HTTPS page
  on OMG OS, and another machine opens a page that OMG OS serves.

*Items: K27, K37 to K39, T15. Done: K9, K24, K32, T8, T10 to T14. The second half is
reached: a test reads pages that OMG OS serves. The first was not tried.*

### 6. Real machines

- UEFI, SATA and NVMe disks, USB input, every core, all the memory.
- **Done when** someone has booted it on hardware and written down which.

*Items: K27, K33, T9. Done: K4, K6, K8, K10, K13, K15, K22, K23, K25, all of it
seen in QEMU only. T9 needs a person with a machine.*

### 7. Something people can install

- An installer, users, settings, packages, updates that can be undone.
- Encrypted disks, and a file system whose format stays as it is.
- Versioned releases of the language and the OS from one tag.
- **Done when** somebody who does not know the project has installed it
  from a published file, kept data on it, and updated it.

*Items: K31 (before anything is released), I3, I4, I6 to I9, K29, L16, T6.
Done: I1, I2, I5, K20, K21.*

## The language, alongside

These serve every milestone and wait for none.

| Theme | Now | Next | Later |
| ----- | --- | ---- | ----- |
| Correct | Fuzzing and sanitizers in every run; nothing stays in memory that nobody holds | Memory after a caught error in C builds (L22) | |
| Helpful | Several errors at once with their lines, a profiler, debug information on Linux | Debug information on Windows (L33) | A language server in OMG that shares the compiler's front end |
| Safe | Optional types; names and kinds of values checked before running | Types in the toolchain and `std/` (L37) | |
| Low level | Raw mode with named layouts | The kernel uses them throughout | One language from kernel to application |
| Fast | `omg foo.omg` runs machine code; loops keep their variables in registers; work on all processors | What that left over (L29), smaller programs (L35) | |
| Shared | 20 modules | Packages (L16) | |

## Not planned

- Holding back small writes to files in the x86-64 runtime. Measured: a
  million of them take 0.4 seconds, and what is held back is lost when a
  program is killed.
- A machine-code back end for ARM or macOS. The C route covers them.
- New features in `rust/`. It is the seed for rebuilding from source
  alone.
