# What each part is for

OMG has one language, one bytecode format, and several things that can
produce or run that bytecode. This page says what each of them is, why
it exists, and which one you want. It is the map; the other docs are
the territory.

## The short version

```
                 ┌─────────────┐
   foo.omg ────► │  compiler   │ ────► bytecode (.omgb) ────► one of:
                 └─────────────┘
                                         run it now      the x86-64 back end, in memory
                                                         (or the VM)
                                         make a program  the x86-64 back end
                                                         (or the C back end, then `cc`)
                                         make a web page the JS back end
```

- There is **one command**, `omg`. It is written in OMG, and it is the
  whole toolchain: compiler, VM and back ends in one executable.
- There is **one bytecode format**. Everything downstream of the
  compiler reads the same `.omgb`.
- There are **three back ends**: machine code, C and
  JavaScript. They are libraries inside `omg`, not separate tools.
- Nothing else is involved. On Linux (x86-64, 64-bit ARM), Windows
  (x86-64) and macOS (64-bit ARM) `omg` writes executables itself, its own included: no C compiler, no linker, no
  other language.

## What `omg` needs

|                                   | Linux, macOS (x86-64 and ARM), Windows (x86-64) | others        |
| --------------------------------- | ------------------------------ | --------------------------- |
| Where it is                       | `bin/omg`, `bin\omg.exe`, checked in; for ARM and macOS made by any of them or from a release | built once from generated C (see below) |
| Run a program (as machine code, on the VM where there is none), REPL, `--check`, `--compile`, `--disasm`, `--emit-c`, `--emit-js` | nothing | nothing |
| `--build` (native executable)     | nothing                        | a C compiler (`cc`)         |
| Rebuild `omg` itself              | nothing                        | a C compiler (`cc`)         |

The machine-code back end covers Linux, macOS and Windows on x86-64 and 64-bit
ARM. Any `omg` can write for each of them with `--target linux-x64`, `linux-arm64`,
`windows-x64`, `windows-arm64`, `macos-arm64` or `macos-x64`, whatever system it runs on. `--target c` goes
through C instead, and is the default wherever the machine-code back
end has nothing to offer. [08-windows.md](08-windows.md) has the
Windows details and the short list of things that behave differently
there; [01-quickstart.md](01-quickstart.md#other-systems) has the
steps for other systems.

## How `omg` builds itself

`omg` is an OMG program (`src/omg.omg`), so it builds itself the way
it builds anything:

```sh
omg --build src/omg.omg bin/omg
```

That is the whole of `scripts/build.sh` (and of `scripts/build.ps1`,
the same thing for PowerShell), run twice so that the binary left in
`bin/` is the new source built by itself. It takes a few seconds. A
third pass writes the same bytes, and the tests check that it does.

Where the build has to go through C, it is two commands:

```sh
omg --emit-c src/omg.omg omg.c    # the toolchain compiles itself to C
cc -O3 omg.c -o omg -lm           # and a C compiler does the rest
```

## Where it came from: the Rust seed

A compiler written in OMG cannot compile itself until something else
has compiled it once. That something was a runtime written in Rust,
which lives in `rust/`. It is **frozen**: it stays in the repository
at the last state where it matched the language, CI no longer builds
it, and nothing in daily use touches it. It is kept for two reasons:

- It is the proof that OMG can be rebuilt from source alone. The
  frozen Rust runtime builds the `omg` of its commit, and each `omg`
  builds the next.
- It is a route onto a system where there is no `omg` yet and no
  other machine to generate C on.

New language features are not added to it. From the freeze on, the
checked-in binaries are the seed: every `omg` is built by the one
before it. [rust/README.md](../rust/README.md) says exactly where it
was frozen and how to bootstrap from it.

## The parts

Everything is in `src/`:

| File            | What it is                                  | Used by |
| --------------- | ------------------------------------------- | ------- |
| `omg.omg`       | The `omg` command. Imports everything below and decides what to do with its arguments. | becomes `bin/omg` |
| `compiler.omg`  | Source text to bytecode: lexer, parser, static checker (`--check`), code generator (lowering modern syntax to existing opcodes and safe top-level import calls directly to `CALL`/`TCALL`), and a linear-time (~11× faster) `.omgb` writer. One file, no imports, so it can be embedded anywhere. | `omg.omg`, both web drivers |
| `vm.omg`        | Runs bytecode. This is what `omg foo.omg` uses. | `omg.omg`, both web drivers |
| `bytecode.omg`  | Reads a `.omgb` file back into instructions. | `omg.omg` |
| `backends/native-x64.omg` | The machine-code back end: bytecode to x86-64, wrapped as an ELF file (Linux) or a PE file (Windows). Encoder, code generator and linker in one. | `omg.omg` (`--build`) |
| `backends/native-c.omg`  | The C back end: bytecode to one C file. | `omg.omg` (`--build --target c`, `--emit-c`), the explorer |
| `backends/raw-c.omg` | [Raw mode](12-raw-mode.md#through-c-for-other-processors) as C, for processors without a machine-code back end. What constants and layouts mean it asks `native-x64.omg`. | `omg.omg` (`--raw` with `--target c` or `--emit-c`) |
| `backends/native-js.omg` | The JS back end: bytecode to one JavaScript file. | `omg.omg` (`--emit-js`), the explorer |
| `backends/backend.omg`   | What the back ends have in common: working out, for every name in every proc, whether it is a parameter, a local, captured from an enclosing proc, or a global. | all three back ends |
| `backends/needed.omg`    | Leaves out the procs that nothing in a program can reach, and puts what a name of an import stands for in place of the name. | `omg.omg` (`--build`, `--emit-c`, `--emit-js`, and before it runs a program as machine code) |
| `backends/arm64.omg`     | The instructions `native-x64.omg` works with, for 64-bit ARM. | `native-x64.omg` |
| `backends/homes.omg`     | Which variables of a raw-mode proc live in registers. | `native-x64.omg` |
| `backends/inline.omg`    | Puts small raw-mode procs in place of their calls. | `native-x64.omg` |
| `backends/small.omg`     | Puts the code of small procs of ordinary programs in place of their calls. | `native-x64.omg` |
| `backends/digests.omg`, `backends/ciphers.omg` | The inner loops of digests and ciphers as machine code, each for x86-64 and ARM from one description where that is possible. | `native-x64.omg` |
| `backends/numbers.omg`   | Products, sums and differences modulo a large number as machine code, for public keys. | `native-x64.omg` |
| `backends/kernels.omg`   | What `digests.omg` and `ciphers.omg` write their instructions with. It gives registers to the values of long rows of steps. | `digests.omg`, `ciphers.omg` |
| `backends/rows.omg`      | Finds rows and trees of tests of one variable that can be one jump. | `kinds.omg`, `inline.omg`, `native-x64.omg` |
| `backends/kinds.omg`     | What the variables, lists and results of a program can hold, worked out from all of it at once, and which lists never change their length. | `native-x64.omg`, `native-c.omg` |
| `runtime/x64/*.omg` | The runtime for machine code, written in OMG: values, memory, NUL-safe UTF-8 strings, full Unicode `chr`/`ascii`, checked 64-bit integer math, floats, builtins (including `list_pop`, `list_truncate`, `dict_delete`, `str_find`, `list_join`), errors and `try`/`except` frame-unwind cleanup (`core`, `float`, `builtins`), one file per system for talking to it (`linux`, `windows`, and `macos` behind `linux`), and logarithms, powers and angles for ARM, which has no instructions for them (`elementary`). Compiled into every executable `--build` writes. | everything `native-x64.omg` produces |
| `runtime/omg_rt.h`  | The same job in C (including length-tracked NUL-safe `OmgStr`, checked 64-bit overflow, and full Unicode `chr`/`ascii`). Pasted at the top of every generated C file. | everything `native-c.omg` produces |
| `runtime/raw_rt.h` | The intrinsics of raw mode in C, for x86-64 and 64-bit ARM, without a C library. | everything `raw-c.omg` produces |
| `runtime/omg_rt.js` | The same job for JavaScript. | everything `native-js.omg` produces |
| `browser/omg-web.omg` | The playground's driver: compiler + VM, for the browser. | `omg-web.js`, on the site |
| `browser/omg-explorer.omg` | The compiler explorer's driver: compiler + VM + the C and JS back ends, so the page can show every stage. | `omg-explorer.js`, on the site |

The runtime files are also installed next to the binary (`bin/x64/`,
`bin/omg_rt.h`, `bin/raw_rt.h`, `bin/omg_rt.js`), because `omg` reads them from the
folder it lives in when it generates a program.

## Do we need three back ends?

**Machine code: yes.** It is what makes OMG stand on its own. It is how the
toolchain becomes a program without anyone else's compiler, and it is
what `omg --build` uses for your programs.

**C: yes, for reach and as a check.** It is the route to every system
the machine-code back end does not cover, and where both
exist the tests build every program both ways and compare.

**JS: yes, for the browser.** The playground and the compiler explorer
are the OMG compiler and VM put through the JS back end
([the browser builds](#the-browser-builds)). Nothing else depends on
it, so it costs nothing when you are not using it.

**`vm.omg`: yes.** It runs a program without building it first, and it
is the REPL.

## How many ways can a program run?

Four, and they are all the same bytecode underneath:

| # | How                                        | What executes the program |
| - | ------------------------------------------ | ------------------------- |
| 1 | `omg foo.omg`                              | `vm.omg`, itself compiled to machine code |
| 2 | `omg --build foo.omg` then `./foo`         | your program, compiled to machine code |
| 3 | `omg --build foo.omg --target c` then `./foo` | your program, compiled to C and then by `cc` |
| 4 | `omg --emit-js foo.omg foo.js` then `node foo.js` | your program, as JavaScript |

In daily use you will meet 1 and 2. Number 3 is what 2 means on
systems without the machine-code back end, and 4 exists for the web.
The conformance corpus in `tests/conformance/` runs on all four and
requires the same output.

## The browser builds

OMG runs in a browser as the compiler and the VM themselves, put
through the JS back end. `scripts/build-web.sh` makes three files, in
`build/web/`:

| File | What it is |
| ---- | ---------- |
| `omg-web.js` (about 2.4 MB) | `src/browser/omg-web.omg`: the compiler, the VM and a driver that takes the program's text from `args[1]` in place of reading a file. Runs a program. |
| `omg-explorer.js` (about 4 MB) | `src/browser/omg-explorer.omg`: the same plus the C and JS back ends. Prints the tokens, the AST, the bytecode, the C and the JavaScript for a program, each after a marker line, and then runs it. The x86-64 back end is not in it. |
| `omg-rt.js` | A copy of `src/runtime/omg_rt.js`, so that a page can put it in front of the JavaScript the explorer printed and run that too. |

```
the text in the editor
        │
        ▼
omg-web.js  (compiler.omg + vm.omg + driver, all as JavaScript)
        │
        ├── compile_source → bytecode
        ├── vm.run on that bytecode
        ▼
emit → the page's output pane
```

None of this is checked in, and there is no page for it here. The
page is the [playground](https://versyx.digital/omglang/playground/)
on the site, which is kept in another repository. After a change under
`src/`:

```sh
scripts/build.sh                 # the toolchain itself
scripts/update-site.sh           # the three files, built, tested, copied into the site
```

A playground used to be served from `web/` here, by GitHub Pages.
What is left in that folder is two pages that forward its old
addresses, shared programs included, to the playground on the site.

`update-site.sh` takes the site's folder as its argument (or from
`OMG_SITE`; the default is `../rowles-portfolio/public/omglang`), and
only writes the three files. Committing and deploying the site is done
there.

The two repositories meet at five lines. A bundle is a script that
reads its input from `let` lines at the top of `omg_rt.js`: `args`,
`_omg_write`, `_omg_print_raw`, `_omg_exit` and `_omg_fs`. The page
rewrites exactly those lines to read from an object of its own, and
runs the result as the body of a function, once per run, so every run
starts clean. Change one of the five and the playground stops loading.
`tests/web-bundles.mjs` holds a copy of the site's list and fails
first, and `update-site.sh` runs the same test through the site's own
loader before it copies anything.

## What has to stay in step

A few things are written more than once on purpose, and each has a
check that fails when they drift:

| Written more than once | Checked by |
| ---------------------- | ---------- |
| Builtins and value semantics: `vm.omg`, `runtime/x64/`, `omg_rt.h`, `omg_rt.js` | the conformance corpus (every program states what it must print, and runs every way), `tests/builtins.sh`, `tests/parity.sh` |
| Opcode numbers and the format version: the tables in `compiler.omg`, `vm.omg` and `bytecode.omg` | `tests/driver.sh` compares the three tables line for line, and `omg --disasm` against a fixed listing |
| The compiler against itself: `omg` compiling `compiler.omg`, and that compiler (run from source) compiling it again, must give the same bytes | `tests/parity.sh` |
| The checked-in `bin/omg` and `bin/omg.exe` against their sources, byte for byte | `scripts/check-bin.sh`, in CI on Linux; `tests/rebuild.sh` with what each other system writes; `scripts/check-bin.sh --since COMMIT` from an older binary on ([ADR 39](adr/0039-binaries-anybody-can-check.md)) |
| The browser bundles against the page that loads them, which is in another repository | `tests/web.sh` loads and runs them the way the site does; `scripts/update-site.sh` does it with the site's own loader before it copies anything |
| The toolchain against itself: rebuilding `omg` twice must give the same file | `tests/rebuild.sh`, `tests/standalone.sh` |

[`docs/05-extending.md`](05-extending.md) walks through
changing each of these.

## Where to read next

- New to the language: the [README](../README.md) tour.
- How `omg foo.omg` runs, step by step: [compilation-pipeline.md](compilation-pipeline.md).
- The manual, page by page: [README.md](README.md).
- The frozen Rust runtime: [rust/README.md](../rust/README.md).
