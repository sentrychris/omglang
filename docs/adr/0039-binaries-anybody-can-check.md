# 39. Built programs are the same everywhere, and `bin/` can be checked

2026-12-26. Accepted.

## Context

`bin/omg` and `bin/omg.exe` are in git, so that a clone works with nothing
installed. Everybody who uses OMG runs them, and nobody can read them. What CI
knew was a hash of the source in a file beside them, which `build.sh` writes and
anybody else can write as well. That catches forgetting to rebuild. It does not
catch a binary that is not from the source.

Comparing the bytes was not possible: every executable held the whole paths of
its source files, for tracebacks. So `omg` differed from one folder to the next,
and a program that somebody passed on told others the name of their folders,
and with it often their own.

## Decision

**What is made for later names its files from the program's own.** `--build`,
`--compile`, `--emit-c` and `--emit-js` write `main.omg`, `parts/one.omg`,
`../shared/two.omg`, and `std/json.omg` for the standard library. Nothing else
in the output depends on where or when it is made. `omg main.omg` runs a program
where it lies and still shows whole paths, and `--debug` keeps them, because a
debugger has to find the files.

**The bytes are compared.** `scripts/check-bin.sh` builds both binaries again
and compares them with those in `bin/`. The suite `rebuild` does it on every
system that CI has: Windows, macOS and ARM have to write the same two files.

**From one binary to the next.** A compiler can be made to put a copy of
itself in place of what the source says, and then building it again proves
nothing (Ken Thompson, *Reflections on Trusting Trust*, 1984). So for each pull
request CI goes on from the binaries on `main`: each commit that changes `bin/`
has to hold what the binaries before it make of its source. What comes in, comes
in through the source, which can be read. `tests/scripts.sh` has such a binary,
which passes the plain comparison and is found by this one.

## What this does not say

That the binaries were good when this began. For that one needs an `omg` that
does not come from them. The frozen Rust runtime was that once and does not know
today's language any more. What there is: `omg` through a C compiler and `omg`
in Node, each made from the same source and running nothing of the machine code
in `bin/`, write the same two files. Their C and JavaScript come from `bin/omg`,
but as text that can be read.

## Why not something else

- **An option for relative names**, as `-ffile-prefix-map` of C compilers.
  Everybody who does not know it goes on passing on their paths.
- **Names from the current directory.** Then the same program differs by
  where the command was typed.
- **No binaries in git.** A clone would need a download, and that would be a
  binary nobody has compared either.
- **Signatures.** They say who made a file, not from what.

## Consequences

- `scripts/build.sh` changes nothing in `bin/` when the source has not changed.
- A traceback of a built program is for somebody with the source. In a
  terminal it can only be clicked in the program's folder.
- Whatever goes into the output has to be the same on every system: no order
  that depends on addresses, no time, no difference between back ends in how a
  number is worked out while compiling.
