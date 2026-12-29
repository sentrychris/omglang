# OMG

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

[![CodeQL](https://github.com/sentrychris/omglang/actions/workflows/codeql.yml/badge.svg)](https://github.com/sentrychris/omglang/actions/workflows/codeql.yml)
[![CI](https://github.com/sentrychris/omglang/actions/workflows/ci.yml/badge.svg)](https://github.com/sentrychris/omglang/actions/workflows/ci.yml)

OMG is a small programming language that is easy to read, comes as one file, and makes programs
that are one file as well. Its compiler, its library and everything else in here are written in
OMG itself, down to the machine code.

```omg
;;;omg
import "std/list" as list
import "std/str" as str

alloc text := "The cat and the dog, and the bird"

# The words that are in it most often
proc common(text, n) {
    alloc counts := text |> str.lower |> str.replace(",", "") |> str.words |> list.tally
    return list.sort_on(dict_keys(counts), proc(word) { return -counts[word] })[:n]
}

for i, word in common(text, 2) { emit f"{i + 1}. {word}" }
```

```output
1. the
2. and
```

**[Learn OMG](docs/guide/README.md)**: a guide from the first line to a program with a window.
In the [playground](https://versyx.digital/omglang/playground/) you can try OMG in your
browser, without installing anything.

## Get it

One line gets the newest release, for you alone. On Linux and macOS, in a terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.sh | sh
```

On Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/sentrychris/omglang/main/scripts/install.ps1 | iex
```

[Installing](docs/01-quickstart.md#installing) says what that does, how it is undone, and which
packages there are. For the newest source, `omg` is in this repository, ready to run on Linux and
Windows (x86-64), and needs nothing else:

```sh
git clone https://github.com/sentrychris/omglang
cd omglang
bin/omg examples/hello_world.omg        # Windows: bin\omg.exe examples\hello_world.omg
```

[First steps](docs/guide/01-first-steps.md) begins the guide, and
[the quickstart](docs/01-quickstart.md) has every system and command.

```sh
omg hello.omg                 # run a program
omg                           # try things out, line by line
omg --check hello.omg         # find mistakes without running it
omg --build hello.omg hello   # make an executable, of about 40 KB, that needs nothing to run
omg --help                    # the rest: format, test, measure, JavaScript, C, ...
```

`--target windows-x64`, `windows-arm64`, `linux-x64`, `linux-arm64`, `macos-arm64` or `macos-x64` builds for
another system than your own, from any of them.

## What it is like

- **Few rules.** `alloc x := 1` makes a name, and `x := 2` changes it, so a misspelled name is
  an error and not a new variable. Procs, classes, `for`, `match`, comprehensions, `f"{x:>8}"`,
  `a ?? b`, `x |> f`, errors with kinds: [the language on one page](docs/03-language-tour.md).
- **Errors that help.** The line, what is wrong with it, and what was probably meant. Types are
  yours to write or to leave out. `omg --check` finds wrong ones in both cases.
- **A library that is there.** Texts, dates, files, JSON, CSV, TOML, regular expressions, the
  command line, other programs, windows with buttons:
  [every module](docs/std/README.md), and [160 functions](docs/built-in-functions.md) that need
  no import. For more there are [packages](docs/13-packages.md).
- **Fast enough to write the rest in.** Programs become machine code before they start, in
  milliseconds. [Measurements](benchmarks/README.md).
- **Tested.** Each example in the guide and in the pages of the library is run by the tests, and
  so is the language, as machine code, on the interpreter, through C and as JavaScript.

What it lacks and how far each part is stands in [STATUS](STATUS.md), plainly.

## Editors

[`vscode/`](vscode/README.md) is an extension for VS Code: colours, completion, errors while you
type, documentation, and going to where something is declared. It is not in the marketplace yet;
its page says how to install it from here. For Neovim, Emacs, Helix and others there is
[a language server](tools/lsp/README.md).

## Systems

|                                              | Linux x86-64, ARM | Windows x86-64 | macOS |
| -------------------------------------------- | :---: | :---: | :-----: |
| `omg` ready to run after a clone             | ✓ (`bin/omg`); for ARM [make it](docs/01-quickstart.md#linux-on-arm) with one command | ✓ (`bin\omg.exe`) | [make it](docs/01-quickstart.md#macos) with one command |
| Run programs, REPL, `-e`, `--fmt`, `--test`, `--check`, `--compile`, `--emit-c`, `--emit-js` | ✓ | ✓ | ✓ |
| `omg --build` (make an executable)           | ✓, nothing needed | ✓, nothing needed | ✓, nothing needed |
| Build for the other system (`--target`)      | ✓ | ✓ | ✓ |
| Raw-mode keyboard input (`stdin_set_raw`, `stdin_read_key`), so the games run | ✓ | ✓ | ✓ |
| Pseudo-terminals (`pty_*`) | ✓ | ✓, from Windows 10 1809 on | ✓ |
| Native C FFI (`ffi_*`, `std/ffi`)            | ✓, with the C library of the system | ✓ (`bin\omg.exe`, `--build`, `--target c`) | ✓ |

CI builds and tests all three, on Linux and Windows on machines that have no compiler
installed. On other systems OMG goes [through C](docs/01-quickstart.md#other-systems).
[Windows](docs/08-windows.md) has a page of its own.

## Written in OMG

Programs to read, to run and to take apart:

| | |
| --- | --- |
| [`examples/`](examples) | To read and to change: [a report of a web server's log](examples/access_log.omg), [a web site out of Markdown](examples/site.omg), [a window](examples/habits.omg), [a maze](examples/maze_solver.omg), [prime numbers](examples/prime_sieve.omg), [classes](examples/oop_shapes.omg), [a spinning donut](examples/donut.omg), and [games for the terminal](examples/games/README.md) |
| [`tools/unix/`](tools/README.md) | About 120 commands such as `grep`, `sort` and `find` |
| [`tools/lib/http.omg`](docs/09-http-server.md) | A web server |
| [`tools/db/`](tools/db/README.md) | A small SQL database |
| [`tools/video/`](docs/10-video.md) | A video player with its decoders |
| [`tools/browser/`](docs/11-browser.md) | A web browser with its own JavaScript engine |
| [`tools/apps/`](tools/apps/README.md) | An editor, a word processor, a spreadsheet, a terminal, ... |
| [`tools/os/`](tools/os/README.md) | **OMG OS**, an operating system for PCs from the boot sector to the desktop, that runs the same programs as Linux does. Nearly all of it was only seen running in QEMU; [one laptop](docs/handoff/disks-and-devices.md#the-first-laptop) runs it, installed on its disk |
| [`tools/doom/`](tools/doom/README.md), [`tools/omgcraft/`](tools/omgcraft/README.md) | Games in 3D, the second for Windows only |
| [`tools/pulse/`](tools/pulse/README.md) | A framework for web applications |
| [`tools/omggpt/`](tools/omggpt/README.md) | A small language model, trained and run |

## How it is made

`omg` is written in OMG, and so is all that a built program carries with it: memory, texts,
numbers, files, sockets, down to the calls of the system. It writes machine code and the files of
Linux, Windows and macOS itself. So when `omg` builds itself, nothing but OMG is running, and
nothing but OMG is in the result:

```sh
bin/omg  --build src/omg.omg bin/omg2    # omg builds its own source, in a few seconds
bin/omg2 --build src/omg.omg bin/omg3    # and what it built does it again
cmp bin/omg2 bin/omg3                    # the same file, byte for byte
```

`scripts/check-bin.sh` compares what is in `bin/` with its source, on your computer. It all began
with a runtime in Rust, which is still in [`rust/`](rust/README.md), frozen.

It is not large, which makes it a good place to learn how languages work:
[the parts on one page](docs/toolchain.md), [the architecture](docs/02-architecture.md),
[from source to executable](docs/04-pipeline.md), and
[how to add something](docs/05-extending.md).

After a change in `src/`, `scripts/build.sh` rebuilds `omg` (on Windows `scripts\build.ps1`),
and `tests/run.sh` runs [the tests](tests/README.md). [The manual](docs/README.md) has the rest.
Coding agents start with [AGENTS.md](AGENTS.md).

## License

[MIT](LICENSE), for all that was written for OMG. What comes from others is not under that
licence, but under its own, which lies beside it: the fonts, words of some languages, test
data, [the files of MediaTek and Intel for Wi-Fi chips](tools/wifi/firmware/README.md)
([MediaTek's licence](tools/wifi/firmware/mt7601u-LICENSE.txt),
[Intel's](tools/wifi/firmware/iwlwifi-LICENSE.txt)), [Intel's file for Bluetooth](tools/bluetooth/firmware/README.md)
([its licence](tools/bluetooth/firmware/ibt-LICENSE.txt)), and
[the networks that read scans](tools/ocr/models/README.md), which come from Tesseract
([Apache License 2.0](tools/ocr/models/LICENSE.txt)).

The AV1 decoder was written for OMG, but the MIT licence says nothing about the patents of
those who made AV1. They let everybody use them under
[a licence of theirs](tools/video/AV1-PATENTS.txt), whose text has to go with every program
that has this decoder in it. [The video guide](docs/10-video.md#patents) says what is known
about the other formats.

Educational project, not intended for production use.

<!-- {% endraw %} -->
