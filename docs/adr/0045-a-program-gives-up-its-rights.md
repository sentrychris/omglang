# 45. A program gives up all its rights at once, or none

Accepted, December 2026.

## Context

The browser reads pages, pictures, fonts and films that strangers have made. A mistake in one of
those readers should not hand over the user's files. Each window is a program of its own already
([ADR 41](0041-a-window-is-a-program.md)), but with all the rights of its user. Linux and OMG OS
let a program give up system calls (seccomp), macOS has a sandbox, and Windows wants most of it
to be said before a program starts.

Such a filter is written in numbers of system calls. Which ones a program of OMG needs is up to
its runtime and not to the program: a list of bytes that grows needs `mremap`, a clock may
or may not need a call.

## Decision

**One builtin without options**, `process_confine()`. After it the program can use the files, pipes
and sockets that it has open, have memory, look at the clock, sleep, and end. It can open
nothing, call nobody, start nothing and send no signals to others, and it can never go back.
All else is an ordinary error (EPERM, a ValueError), so that a program can say what went wrong,
and does not vanish.

**The list is in the runtime**, beside the code that needs the calls: `os_confine` in
[linux.omg](../../src/runtime/x64/linux.omg) and `omg_confine` in
[omg_rt.h](../../src/runtime/omg_rt.h). It says what is allowed. A call that nobody thought of
is refused.

**Memory that can be run cannot be had any more** on Linux and OMG OS, neither new nor by
changing what is there.

**It is never pretended.** A system that cannot do it gives a ValueError and takes nothing away. On
Windows that is always so.

## Why not something else

- **A list of what is allowed, given by the program.** It would have to know what the runtime calls
  on each system, and that changes with each version.
- **Several levels** ("with files", "with the network"). Nobody needs one yet. A program that wants more keeps
  another that has the rights, and asks it over a pipe. Files that it is handed on a local socket
  (`local_receive`) are not among what is allowed either; that can be added when something
  needs it.
- **Ending the program at the first forbidden call.** Safer by a little against somebody who tries
  things out, and much harder to use: `file_exists` of a font that is not needed would
  end a page.
- **Namespaces and other users** (`unshare`, `setuid`). They need root, or a system that lets users have them,
  and still leave the whole kernel to call.

## Consequences

- What a program needs must be open or read before: the time zone, fonts, certificates.
- **A runtime that begins to use another system call after its start must add it to both lists.** A
  test runs what is allowed and what is not on every way to run a program
  ([confine_test.omg](../../tests/process/confine_test.omg)), and once in OMG OS.
- The kernel looks at every call. On Linux 6.18 a million `file_seek` took 97 to 103 ms instead of 88 to
  94, and 300,000 `file_read` of 100 bytes 60 ms instead of 53: 6 to 20 ns a call. Linux and OMG OS
  both remember which numbers are always allowed. On OMG OS it has not been measured.
- macOS has one set of rules that comes near ("pure-computation"), which Apple calls deprecated and
  uses itself. It says nothing about memory that can be run. On GitHub's Mac it also left accepting
  at a socket that listens already, a new pair of sockets, opening a folder (nothing in it could
  be opened or listed), the space on a disk and the program's own limits.
