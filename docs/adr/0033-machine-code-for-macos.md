# 33. Machine code for macOS, through the system's own library

2026-12-26. Accepted.

## Context

With [ADR 32](0032-machine-code-for-arm.md) `omg` writes instructions for the
processors of Apple's computers, but on macOS everything still went through a C
compiler: the first `omg` was made from generated C, `omg foo.omg` interpreted,
and the job in CI that tests it took half an hour, most of it in clang, on the
machines that are hardest to get.

Three things are different from Linux there. The kernel starts no file without
a signature. It has no interface that programs may count on: the numbers of its
calls change, and only `libSystem`, the library in front of it, is promised to
stay. And memory cannot be writable and executable at the same time.

## Decision

`omg --build --target macos-arm64` works on every system and needs nothing.

- `macho.omg` writes the file: three segments, a table that the system's loader
  fills with the addresses of the functions of `libSystem` that the program
  calls, and an "ad hoc" signature (SHA-256 of each page, and nobody's name),
  which is what Apple's own linker puts on a program that nobody has signed.
- The runtime for Linux is the runtime for macOS. `linux.omg` goes on asking for
  `os_sys3(SYS_OPENAT, ...)`. For macOS the back end turns that into a call of the
  proc `mac_openat`, before anything is put in place of its call. `macos.omg`
  has one such proc for each call; it asks `libSystem` and translates what is
  laid out in another way: file information, terminals, socket addresses.
- Numbers of errors, signals and flags are constants with a value for each
  system (`CONSTANTS`), as those of ARM are.
- What macOS has no counterpart for is made of what it has. Signals that a
  program counts come by a handler of ours that writes to a pipe, where Linux
  has a descriptor for them.
- `omg foo.omg` writes the code to memory, then makes it executable.

A missing `mac_` proc is an error when a program is built that could reach it,
not a wrong call when it runs.

## Why this way

- **Calling the kernel directly**, as on Linux, works today and may stop with any
  update. Go did it for years and gave it up in 2018 for that reason.
- **A `macos.omg` with all `os_*` procs of its own**, as `windows.omg` is, would be
  2,000 lines that say what `linux.omg` says. macOS is a Unix: of the 95 procs in
  `macos.omg` 43 are one line that has another name for the same.
- **A signature by `codesign`** needs a Mac to build on.

## What follows

- `omg` for macOS is not checked in. A release has it, CI writes it on Linux, and
  so does any `omg`.
- A program that a browser has downloaded has to be let through by hand
  (`xattr -d com.apple.quarantine`), because the signature names nobody. That
  would take an account with Apple.
- Macs with Intel's processors go through C as before. The back end has their
  instructions; nobody has asked for them, and Apple no longer makes them.
- `--debug` and raw programs are for Linux only. Windows and sound are not
  there: `window_open` and `audio_open` raise an error that can be caught.

## Tested

On Linux in a stand-in for macOS (`tests/macos/machrun.c`): it loads the file
as dyld would, and has about 100 functions of `libSystem` with the numbers and
layouts of macOS's headers. The language's tests, those of programs that start
others, and `omg` building itself run in it. It cannot say whether macOS likes
the file.

The job on macOS in CI does that: it runs every suite on a real Mac with one of
Apple's processors. The first time, on 2026-12-26, 1,718 of 1,720 checks passed.
The two others were things that the stand-in had not known: macOS forgets the
size of a new terminal when nobody has opened its other end yet, and a link has
permissions of its own there. The stand-in does the same now. The job takes 11
minutes; when everything was compiled as C it took 17 to 41.
