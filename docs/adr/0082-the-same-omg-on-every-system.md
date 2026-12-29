# 82. The same OMG on every system

2026-12-29. Accepted; the parts under *Decision* are built.

## Context

OMG began on Linux x86-64. Windows, macOS and ARM came later, each with gaps that somebody meets who
downloads OMG there: nothing installs it, Macs with Intel's processors need a C compiler for every
program, a program on Windows cannot give another one a terminal, and nobody had ever tested what
a person types there. When that could be tested, an é came as two wrong letters.

## Decision

**A program does the same on every system, or says in its page why not.** Where systems differ, the
runtime makes up for it, not the program. A difference that stays is written down in
[08-windows.md](../08-windows.md) or [known-issues.md](../agents/known-issues.md) and raises an error
that can be caught. What that means for what programs can see now:

- *Terminals.* `pty_spawn`, `pty_read`, `pty_write`, `pty_resize`, `pty_close` and `process_start` with
  `pty` work on Windows with its pseudo consoles, which came with Windows 10 1809 (October 2018). The runtime
  asks for them when they are needed, so a program starts on older versions too, and `pty_spawn` raises
  `ProcessError.Unsupported` there. What is read is what Windows makes of the program's output: the same
  screen, not the same bytes. When the program has ended, the terminal does too, as on Unix.
- *Typed letters* are UTF-8 on every system: `stdin_readline`, `stdin_read_key` and what reads handle 0.
- *Enter* is `"\n"` (10) for `stdin_read_key` in raw mode everywhere. It was `"\r"` (13) on Windows. Programs that
  took both go on working. The other keys with a number of their own are the same everywhere as well: Ctrl-C
  is 3, Ctrl-D 4, Ctrl-Z 26, Tab 9 and Backspace 127, and none of them ends or stops the program in raw mode.
  Outside of it Ctrl-C ends the program (or is counted by `interrupted()`), and the end of the input is Ctrl-D, on Windows
  Ctrl-Z and Enter.
- *Ctrl-C has a name on Windows too*: `signals_seen()` says `"INT"` when `interrupted()` has counted one.
- *A program in a terminal of its own hears Ctrl-C* also when the one that started it does not. Windows would
  hand that on.
- *`executable_path()`* is the file at the end of a link on every system, so a program finds what lies
  beside it when it was started through one.
- *`omg --build --window`* makes a program that lives in its window. Windows opens a terminal for every other one that
  is started with a double click. Such a program has no terminal and no output, so what it says when an error ends it
  comes in a box, and the helpers it starts with streams of their own get no terminal either. Everywhere else it is an
  ordinary program, so the same line builds it on every system.
- *`macos-x64`* and *`windows-arm64`* are targets of `--build` like the others, and the ones that are meant on such
  machines. Windows on ARM runs programs for x86-64 as well, and so does a new Mac: an `omg` for x86-64 goes on
  building those there. The installers and packages take the one for the processor.

**One line installs it.** `scripts/install.sh` and `scripts/install.ps1` take the archive of the newest
release, compare it with its checksum and put it into the home of the user, without an administrator.
They undo all they did. People get them from `main`, so they are repaired without a release.

**Packages are made from the archives of a release**, never built separately: the same bytes of `omg` in
the archive, the `.deb`, the `.rpm`, and what winget, Homebrew, Scoop and Arch Linux fetch. The package is
called `omglang`, because `omg` alone is too short to be free everywhere, and the command `omg`. Nobody but the maintainer
publishes them.

## Why not something else

- **Leave the terminal's bytes to the program.** Older Windows programs write to the console by function calls
  and not by bytes. Windows' own translation is the only one that has them all.
- **Give Enter as 13 on Unix too.** Terminals send 13, but Unix turns it into 10 unless a program asks it not to,
  and every program written so far compares with `"\n"`.
- **One program that installs, for all systems** (as `rustup` does). It would have to be signed for Windows
  and macOS, and it would be one more thing to keep up to date. A script can be read before it is run.
- **An installer with windows for Windows** (`.msi`). It needs a certificate, or Windows warns of it. That costs money each
  year; it can still come.
- **Homebrew's and Debian's own collections.** They build from source and start from a compiler that they
  have. OMG is built with OMG. The way through C (`omg.c`) would do, later.

- **Tell from the program that it has a window** and leave its terminal away without being asked. A program that opens
  a window only for `--show`, or that says how far it is while the window is open, would lose its output
  without a word.

## Consequences

- A change to a runtime is ready when its tests pass on Linux, Windows and macOS, on x86-64 and on ARM.
  `tests/process/console_test.omg` types on all of them. Wine cannot do that, so it is a machine at GitHub that
  shows it.
- A release has more files, and the release run installs each with the programs that people use.
- Windows warns of programs that nobody has signed when a browser has downloaded them, and macOS stops them.
  What the installers fetch is not marked that way. Certificates for both cost money and are the maintainer's
  to decide.
- Open: letters that are typed with two keys (´ and e) in a window on macOS and on Linux, and what needs an account
  or a certificate.
