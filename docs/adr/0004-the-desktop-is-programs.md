# 4. The desktop is ordinary programs that speak what OMG programs already speak

2026-12-25. Accepted. Built, on Linux and on OMG OS in QEMU
([`tools/desktop/`](../../tools/desktop/README.md)). The desktop inside
the kernel, which it replaces, is still there (K11 in the
[backlog](../../BACKLOG.md)).

## Context

The desktop of OMG OS is 7,000 lines of raw-mode OMG inside the kernel.
Its applications are procs of the same program, so a fault in one of
them can stop all the others, and nobody can add one without building a
kernel.

Meanwhile the programs in `tools/` already open windows and play sound:
the web browser, the video player, OMG-DOOM, the Game Boy emulator.
Built for Linux, they do it without any library. The runtime
(`src/runtime/x64/linux.omg`) connects to a socket and speaks two
protocols itself: X11 for windows, 14 kinds of request, and
PulseAudio's for sound, 6 commands. [ADR 2](0002-programs-on-omg-os.md)
left open how windows and sound should work on OMG OS.

## Decision

1. **The window server is an ordinary OMG program**, compiled like any
   other, with no raw mode. It answers the part of X11 that the runtime
   uses. A sound server does the same for the PulseAudio part.
2. **It is written and tested on Linux first.** There it runs inside a
   window, or with no window at all for tests, which compare pictures.
   Applications connect to it as they would to any X server, through
   `DISPLAY`.
3. **On OMG OS it reads and writes files**: one for the screen, one for
   the keyboard and mouse. The kernel offers those, sockets, and a way
   to start programs, and knows nothing about windows.
4. **What the protocol lacks is added the way other X11 desktops do it**,
   with properties on windows. We make up nothing of our own that an
   existing convention covers.
5. The desktop inside the kernel stays until this can replace it, gets
   no new features, and is then removed.

## Evidence

Before the decision, a server of 140 lines was enough to show windows
of OMG-DOOM and the web browser, both unchanged. Pictures of 800 × 600
arrived and were copied to the screen at 691 a second; the same client
reached 657 with Xvfb, the X server written in C (4 processors, no KVM,
one client, `DISPLAY` over TCP). So a server in plain OMG is fast enough,
and copying through a socket does not need a shortcut through shared
memory yet.

## Why not something else

- **System calls for windows.** The runtime would need a second way of
  opening a window, no program could be tried on Linux, and the window
  manager would stay in the kernel.
- **A protocol of our own.** Freer, and it could start smaller than X11.
  But the runtime would have to speak both, the server could not be
  tried with other programs, and the programs we have would need
  building again.
- **Porting an X server.** Hundreds of thousands of lines of C, and not
  ours.

## Consequences

- Most of the desktop does not wait for the kernel. The server, a
  toolkit and the applications can be written now, by several threads
  at once, and are useful on Linux too.
- The kernel has to offer sockets, `poll`, and starting programs with
  Linux's conventions (K16, K17), and the screen, keyboard and mouse as
  files (K18).
- We claim only the requests that OMG programs make. Other people's X11
  programs are not expected to work.
- X11 lets any program watch the keyboard and read the screen. OMG
  programs have no request for that, so the server refuses them. Pictures
  of the screen are for the one program that has the key Print, the shell,
  and only as the screen was when the user pressed it.
- The runtime can open one window for each program. Dialogs and menus
  are drawn inside it until that changes (L19).
