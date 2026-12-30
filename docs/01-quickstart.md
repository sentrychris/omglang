# 01 · Quickstart

OMG on every system, and its commands. If you have never used OMG, begin with
[first steps](guide/01-first-steps.md) in the guide and come back when you need more.

## Installing

On Linux and macOS:

```sh
curl -fsSL https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.sh | sh
```

On Windows 10 and 11, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.ps1 | iex
```

Both take the archive for your computer from the newest
[release](https://github.com/sentrychris/omglang/releases), compare it with its checksum, and
need no administrator. `omg` is on the PATH of every terminal that you open afterwards. The same
line again gets a newer version.

| | Linux and macOS | Windows |
| --- | --- | --- |
| Where it goes | `~/.omg`, and a link in `~/.local/bin` | `%LOCALAPPDATA%\Programs\omg` |
| The PATH | one line in the file of your shell, if `~/.local/bin` is not on it | the one of your user |
| Another version | `... \| sh -s -- --version 0.2.0` | `& ([scriptblock]::Create((irm ADDRESS))) -Version 0.2.0` |
| Take it away | `... \| sh -s -- --uninstall` | `& ([scriptblock]::Create((irm ADDRESS))) -Uninstall` |

[The](../scripts/install.sh) [scripts](../scripts/install.ps1) say at their top what else
they can do. Releases after 0.3.0 also have packages for Linux, which put `omg` into
`/usr/bin` for everybody on the computer:

```sh
sudo apt install ./omglang_VERSION_amd64.deb        # Debian, Ubuntu
sudo dnf install ./omglang-VERSION.x86_64.rpm       # Fedora, openSUSE (zypper)
```

## From the repository

On Linux and Windows (x86-64) nothing has to be there. A native `omg` is checked into
`bin/` (`bin/omg` and `bin\omg.exe`), and it is the whole toolchain. It
runs programs, builds them into executables and rebuilds itself, with
no C compiler, no linker and no other language installed.

On Windows the commands on this page are `bin\omg.exe ...`.
[08-windows.md](08-windows.md) has the Windows specifics.

On Linux on 64-bit ARM and on Macs nothing is needed
either, but their `omg` is not in `bin/`: see [Linux on ARM](#linux-on-arm) and
[macOS](#macos). On other systems OMG goes through C, so you need a C compiler
(`cc`): see [Other systems](#other-systems).

## Rebuilding the toolchain

You only need this after changing something under `src/`:

```sh
scripts/build.sh          # Windows PowerShell: scripts\build.ps1
```

It prints three steps: pick the `omg` that does the building (the one
in `bin/`), install the runtime files next to it, and build. The build
is `omg --build src/omg.omg`, run twice so that what ends up in `bin/`
is the new source built by itself. It takes a few seconds. On Linux it
writes `bin/omg.exe` as well, because `omg` can write a Windows
executable from anywhere.

## Hello world

```sh
cat > hello.omg <<'EOF'
;;;omg
emit "hello, world"
EOF

bin/omg hello.omg
# → hello, world
```

The `;;;omg` line at the top is the source-type marker. It's optional but
conventional — the lexer strips it if present.

## Three ways to run a program

```sh
omg foo.omg               # Compile and run (one-shot)
omg foo.omgb              # Run precompiled bytecode
omg --build foo.omg foo   # Build a standalone executable
./foo                     # Run it directly
```

(`omg` here is `bin/omg`. See [README.md](README.md#conventions-in-these-docs).)

| Mode      | What happens                              | Output         | When to use            |
| --------- | ----------------------------------------- | -------------- | ---------------------- |
| `omg -e 'emit 2 ** 10'` | Evaluate an inline snippet          | runs           | quick one-liners       |
| `omg --check foo.omg` | Static-check names, module calls and kinds of values (no run) | diagnostics | catch typos and wrong types before running |
| `omg --fmt [--check] foo.omg` | Format source files, or all in a folder; `-` formats stdin (`--check` exits 1 on diff) | formatted `.omg` | keep code tidy / CI |
| `omg --doc list.sort_on` | Say what a builtin, a keyword, a module or a proc does | text | when you do not know a name or what it takes |
| `omg --test [path...]` | Run the procs `test_*` of `*_test.omg` files | pass/fail summary | run tests |
| `omg --cover foo.omg` | The same, and say which statements never ran | report on stderr | find what no test looks at |
| `omg foo.omg`  | Compile + run in-process (no temp files)      | runs   | dev loop               |
| `omg --compile foo.omg foo.omgb` | Save bytecode             | `.omgb` file   | distribute portable bc |
| `omg --build foo.omg foo`        | Full AOT                  | native executable | ship a binary       |

## A bigger example

<!-- omg: not on a page -->
```omg
;;;omg

# A small calculator. Usage: foo <a> <op> <b>
proc calc(a, op, b) {
    if op == "+"  { return a + b }
    if op == "-"  { return a - b }
    if op == "*"  { return a * b }
    if op == "/"  { return a / b }
    if op == "**" { return a ** b }
    panic(f"unknown operator: {op}")
}

if length(args) < 4 {
    emit f"usage: {args[0]} <a> <op> <b>"
} else {
    alloc r := calc(int(args[1]), args[2], int(args[3]))
    emit f"{args[1]} {args[2]} {args[3]} = {r}"
}
```

```sh
omg --build calc.omg calc
./calc 7 + 5
# → 7 + 5 = 12
./calc 2 '**' 10        # quote ** so the shell doesn't glob it
# → 2 ** 10 = 1024
```

The resulting `calc` is about 60 KB and depends on nothing: on Linux
it is a static ELF file that talks to the kernel directly, on Windows
a `.exe` that needs only `kernel32.dll`. Copy it to another machine
and it runs. (A program that loads [shared libraries](built-in-functions.md#libraries-written-in-c)
with `ffi_open` needs them, and the C library, where it runs.)

## Building for the other system

`--target` picks what `--build` writes. Any `omg` can write for either
system:

```sh
omg --build calc.omg calc --target windows-x64   # writes calc.exe, even on Linux
omg --build calc.omg calc --target linux-x64     # writes an ELF, even on Windows
omg --build calc.omg calc --target c             # through a C compiler instead
```

Without `--target` you get a program for the system you are on.
`--target c` generates C and hands it to `cc` (GCC or Clang from
MinGW-w64 on Windows). It is how OMG reaches systems the machine-code
back end does not cover, and a second opinion on it where it does.
`CC` names another compiler and `CFLAGS` more options for it, behind the
`-O3` it always gets: `CC=clang CFLAGS="-O1 -g" omg --build calc.omg calc --target c`. With
`-O0` procs that call each other at their end without limit run out of stack.

## Standard library imports

The [standard library](std/README.md) comes with OMG. Import
any module with `import "std/<name>" as <alias>` (the `.omg` suffix is
optional):

```omg
;;;omg
import "std/json" as json
import "std/crypto" as crypto

alloc digest := "hello" |> crypto.sha256_hex
emit {msg: "hello", sha256: digest[:16]} |> json.pretty(2)
```

## Cheat sheet

```sh
# Evaluate an inline snippet
omg -e 'emit [x ** 2 for x in 1..=5]'

# Check without running (fields, kinds of values, numbers of arguments)
omg --check foo.omg

# Format source files (add --check to verify without modifying)
omg --fmt foo.omg
omg --fmt --check foo.omg

# What does it do? Also `help NAME` in the interactive mode
omg --doc length
omg --doc list                       # what is in std/list
omg --doc list.sort_on
omg --doc shapes.omg area            # what the comment in a file of yours says
omg --doc sort                       # everything whose name has "sort" in it

# Run the tests: each proc in a *_test.omg file whose name begins with test_
omg --test [path...]
omg --test --only share [path...]    # those with "share" in their names
omg --test --cover [path...]         # and say which statements no test ran
omg --test --timeout 5 [path...]     # stop a test that takes longer than 5 seconds (600)

# Run without building
omg foo.omg [args...]

# Build an executable (for this system, or name another)
omg --build foo.omg [out_name]
omg --build foo.omg [out_name] --target windows-x64     # or windows-arm64, linux-x64, linux-arm64, macos-arm64, macos-x64
omg --build --many list out     # several programs in one file (below)

# Just compile to bytecode (skip execution)
omg --compile foo.omg foo.omgb

# Emit C or JavaScript source
omg --emit-c  foo.omg foo.c
omg --emit-js foo.omg foo.js

# Disassemble bytecode or .omg source
omg --disasm foo.omgb
omg --disasm foo.omg

# Rebuild the native toolchain (after you've changed compiler.omg etc.)
scripts/build.sh
```

### Several programs in one file

Every executable has all that its program imports in it. Ten programs that share a
large library have it ten times. `omg --build --many LIST OUT` builds them
into one file that has it once. The list has the name of a program and its source on each
line, by its path from where the list is:

```
# what the desktop has
calculator  apps/calculator.omg
files       apps/files/files.omg
```

The file is the program whose name it was started with, so each gets a link:

```
omg --build --many programs.list desktop
ln -s desktop calculator
./calculator 1 + 1
./desktop calculator 1 + 1      # without a link: the name comes first
```

`args[0]` is that name, and everything else is as in an executable of its own. Only
the files that the program imports run at its start, each after those
that it imports itself, and once. Two things differ. An `import` in a block or a proc is
carried out before the statement at the top level that it is in, whether the program gets
to it or not, and a `try` around it does not catch what goes wrong in that file. And two
files that do not import each other may run in another order than when the program is
built by itself. Both matter only for files that do something when they are
imported, other than giving names to values. `--target` and `--debug` work as always.

## Linux on ARM

A Raspberry Pi with a 64-bit system, an ARM server, a phone or a handheld
with Linux: `omg` writes machine code for them as well. Take
`omg-VERSION-linux-arm64.tar.gz` of a release, or make one on any computer
where `omg` runs and copy it over:

```sh
bin/omg --build src/omg.omg omg-arm64 --target linux-arm64
```

There it goes to `bin/omg`, and does all that it does on x86-64:
`scripts/build.sh` rebuilds it, with nothing else installed. The kernel may
have pages of 4, 16 or 64 KB.

## Windows on ARM

A laptop with a Snapdragon processor, or Windows in a virtual machine on a Mac: `omg.exe` for x86-64 runs
there, because Windows translates it. One for the processor itself starts sooner and is faster. The line at the
top of this page installs that one, `omg-VERSION-windows-arm64.zip` of a release has it, and any `omg` makes it:

```sh
bin/omg --build src/omg.omg omg-arm64.exe --target windows-arm64
```

## macOS

On a Mac it is the same: take `omg-VERSION-macos-arm64.tar.gz` of a release for one of
Apple's processors (M1 and later, macOS 11 or later), `omg-VERSION-macos-x64.tar.gz` for
one of Intel's (macOS 10.15 or later), or make one wherever `omg` runs.

```sh
bin/omg --build src/omg.omg omg-mac --target macos-arm64     # or macos-x64
```

As `bin/omg` it does all that it does on Linux, and `scripts/build.sh` rebuilds
it. No Xcode and no C compiler are needed. What
it builds is signed as Apple's linker signs a program, without a name, and
runs on any such Mac. A Mac with an Apple processor also runs what was built
for Intel's, through Rosetta.

A program with a window becomes one for the Finder and the Dock, with a picture of its own, when its name ends in `.app`:

```sh
omg --build --window --icon game.png game.omg Game.app       # elsewhere with --target macos-arm64
```

`Game.app` is a folder that macOS shows as one thing. The picture is a square PNG of 256, 512 or 1024 pixels, or an
`.icns`. Files that the program needs go into `Game.app/Contents/Resources` *before* it is built, because the signature covers
them; it finds them there from `executable_path()`, which is `Game.app/Contents/MacOS/Game`, and not in the
folder it starts in, which is `/`. `Contents/Info.plist` has its version and what else the system wants to
know: change what you like and build again, and `omg` leaves it as it is. When you make it on Windows for a Mac, pack
it with a program that keeps the right to run a file (`tar` in WSL does, a `.zip` from Explorer does not).

macOS stops a program without a name that a *browser* has downloaded, `omg`
from a release as well (not what the line at the top of this page installs). This tells it
that you want this one:

```sh
xattr -d com.apple.quarantine bin/omg
```

It is the same for an `.app` that you give to others (`xattr -dr com.apple.quarantine Game.app`, or *Open Anyway* in the
settings under *Privacy & Security* after the first try). Only a maker who has an account with Apple can do away with that.

## Other systems

The machine-code back end covers Linux, macOS and Windows on x86-64 and 64-bit
ARM. Anywhere else `omg` is built through C, and `--build`
there goes through the C compiler too. You need a first `omg` to start
from, and there are two ways to get one.

**From generated C.** On any machine where `omg` runs, write the
toolchain out as one C file, copy it over, and compile it:

```sh
bin/omg --emit-c src/omg.omg omg.c       # on Linux or Windows
cc -O3 -w omg.c -o bin/omg -lm           # on the other system
scripts/build.sh                         # from now on it rebuilds itself
```

The second line takes about a quarter of an hour with gcc 13. With `-O1` it
is done in a third of the time, and `omg` is about a tenth slower.

The file has no dependencies beyond the C library. CI tries exactly
this on macOS, and keeps the `omg.c` it wrote as an artifact
(`omg-c`) of every run.

**From the Rust seed.** `rust/` holds the runtime OMG started from. It
is frozen (see [rust/README.md](../rust/README.md)), but for as long
as the toolchain's own source stays within the language it knew, it
still builds it:

```sh
cargo build --release --manifest-path rust/Cargo.toml
scripts/build.sh
```

A binary built on one of these systems, on ARM or on a Mac is for that machine.
Don't commit it back over the checked-in Linux one.

## Where to go next

- New to OMG as a **language**? → [the guide](guide/README.md), or [all of it on one page](03-language-tour.md)
- Want to know **how this all works**? → [02-architecture.md](02-architecture.md)
- Something **broke**? → [07-debugging.md](07-debugging.md)
