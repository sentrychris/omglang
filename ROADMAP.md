# Roadmap

Where OMG and OMG OS are going, as milestones that can be checked.
[STATUS.md](STATUS.md) says where they stand and
[BACKLOG.md](BACKLOG.md) holds the next pieces of work.

**The goal.** OMG is a fast, self-hosting language for systems and
applications. OMG OS is a desktop operating system that people can
install and use, written in OMG and running programs written in OMG.

**What decides the order.** The language and the OS meet in one place:
today OMG OS cannot run a program that `omg` built. Everything from the
file manager to the web browser waits for that, and much of what the OS
lacks already exists as OMG programs in `tools/`: an HTTP server, TLS, a
browser, a database, an editor, a video player. So the shortest way to a
useful OS is to make those programs run on it, not to write smaller
copies of them inside the kernel.

## Milestones

### 1. Solid ground

Trust what is there before building on it.

- Every CI job passes on main, and stays that way.
- Programs do not leak: class instances, and C builds.
- The compiler is fuzzed and the C runtime runs under sanitizers in CI.
- OMG OS boots in QEMU on every pull request.

*Items: L22, L24. Done: L1 to L5, T1 to T3, K0, K3.*

### 2. OMG programs run on OMG OS

- A fault ends one program, not the machine.
- The kernel loads what `omg --build` writes and runs it in user mode.
- Files have folders and any size, and survive losing power.
- **Done when** the programs in `tools/unix/`, built on Linux without
  changes, run from the OMG OS terminal.

*Items: K5, K7, L10. Done: K1, K2.*

### 3. OMG OS builds itself

- `omg` runs on OMG OS and builds programs that run there.
- The small interpreter inside the kernel is gone.
- **Done when** OMG OS builds its own disk image and the image boots.

*Items: K14, L12.*

### 4. A desktop made of programs

- A window server, a toolkit and applications, all ordinary OMG
  programs. They speak the protocols that OMG programs already speak on
  Linux, so they are written and tested there first, and do not wait for
  the kernel ([decision](docs/adr/0004-the-desktop-is-programs.md)).
- The kernel offers starting programs, sockets, and devices as files.
- The desktop inside the kernel is gone.
- **Done when** closing, crashing or replacing any application leaves
  the rest of the desktop running, on OMG OS.

*Items: G5 to G15, L25, L26, K11, K16 to K19. Done: the window server, the
drawing library, the toolkit, the shell, the text editor, L19 to L21.*

### 5. On the network

- A network card, IP, DHCP, DNS and TCP.
- **Done when** the web browser of `tools/browser/` opens an HTTPS page
  on OMG OS, and another machine opens a page that OMG OS serves.

*Items: K9, K24, T10 to T12. Done: T8.*

### 6. Real machines

- UEFI, SATA and NVMe disks, USB input, every core, all the memory.
- **Done when** someone has booted it on hardware and written down which.

*Items: K6, K8, K10, K15, K22, K23, K25, T9. Done: K4, K13. The drivers do
not wait for milestone 2.*

### 7. Something people can install

- An installer, users, settings, packages, updates that can be undone.
- Versioned releases of the language and the OS from one tag.

*Items: I2 to I4, K20, K21, L16, T6. Done: I1.*

## The language, alongside

These serve every milestone and wait for none.

| Theme | Now | Next | Later |
| ----- | --- | ---- | ----- |
| Correct | Fuzzing and sanitizers in every run | Memory after a caught error (L22) | |
| Helpful | One error at a time, with a line number | Columns and several errors (L8), profiler and debug information (L15) | A language server in OMG that shares the compiler's front end |
| Safe | Names checked before running | Optional types (L9) | Back ends that use them |
| Low level | Raw mode with offsets by hand | Named layouts (L10) | One language from kernel to application |
| Fast | Built programs are; `omg foo.omg` is not | Run built by default (L12), better loops (L14) | More than one core (L11) |
| Shared | 17 modules | Packages (L16) | |

## Not planned

- A machine-code back end for ARM or macOS. The C route covers them.
- New features in `rust/`. It is the seed for rebuilding from source
  alone.
