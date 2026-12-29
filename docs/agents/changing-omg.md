# Changing the language or the toolchain

Rules, checklists and commands for agents who improve OMG itself. How
the parts work is in [toolchain.md](toolchain.md). The worked examples
with code for each step are in
[`docs/05-extending.md`](../05-extending.md); this page is the
checklist that goes with them.

## Before you start

- `bin/omg` must run (`bin/omg --version`). If it does not, nothing
  else works; see [Bootstrapping](#bootstrapping-from-nothing).
- `scripts/check-bin.sh` tells you whether `bin/` was built from the
  `src/` you have: it builds both binaries again and compares the bytes.
- Decide which kind of change it is: a program in `tools/` or
  `examples/` (no lockstep, no rebuild), a fix inside one back end or
  runtime, a new builtin, a new opcode, or new syntax.

## The lockstep rule

There is one compiler and four things that execute its output: the VM,
the x86-64 back end with its runtime, the C back end with `omg_rt.h`,
and the JS back end with `omg_rt.js`. A change to what programs can do
lands in all four in one change, with a test that runs on all four.

### A new builtin

1. `src/compiler.omg`: add the name to `cc_builtins`, and to
   `cc_builtin_counts` unless it takes exactly one argument. A call with
   a count that is not in that table compiles to a TypeError.
2. `src/runtime/x64/builtins.omg`: a raw-mode proc `bi_<name>` (or
   `bi_<name>_<argc>` per argument count when it is overloaded), **and**
   an `rt_bi_add("<name>", bi_<name>, argc)` line in `rt_bi_init`.
   Without that line the VM (`omg --vm f.omg`) cannot reach it. If it needs
   the system, add `os_*` procs to both `linux.omg` and `windows.omg`; a new system call in
   `linux.omg` also needs its number for ARM (`SYSCALLS` in `arm64.omg`) and a proc
   in `macos.omg`. One that is needed for what `process_confine()` leaves a program
   (open files, memory, clocks, ending) goes into its lists as well: `os_confine` in
   `linux.omg` and `omg_confine` in `omg_rt.h`.
3. `src/runtime/omg_rt.h`: the C function, **and** its entry in
   `omg_call_builtin`; then a case in `emit_builtin` in
   `src/backends/native-c.omg`.
4. `src/runtime/omg_rt.js`: the function and its entry in the builtin
   table; then its number of arguments in `JS_BUILTINS` in
   `src/backends/native-js.omg`. If its last argument may be left
   out, add the name to `_omg_builtins_spare` too. If it cannot work in
   JavaScript, make it raise a clear RuntimeError there.
5. Nothing in `native-x64.omg` (it finds `bi_<name>` by name) or
   `vm.omg` (it uses `call_builtin`).
6. Up to five arguments are wired through every route, `call_builtin`
   included.
7. `src/types.omg`: what it takes and gives, in `BUILTINS`, for
   `omg --check`, and a right call of it in `tests/types/tables.omg`. A
   builtin that is not in the table may take and give anything. One in the
   table that keeps what it is given, or gives it back, has to be said in
   `builtin()` of `src/flow.omg` as well.
8. `src/backends/kinds.omg`: `BUILTINS` if it always gives the same kind,
   `READERS` if it keeps nothing of what it is given. Without either it is
   taken to do anything, which is right but slower. One that calls a proc
   it is given must be said there, as `ffi_callback` is. One during which
   other procs of the program can run belongs in `RUNS_PROCS` of
   `backend.omg`, and never in `MG_LOOKING` of `native-x64.omg`. A `bi_*`
   proc may not store into its parameters: the caller gives them back.
9. `omg --doc` and the editors: an entry in `src/words.omg` (part of omg, so build it
   again), with an example that runs, and the name in the builtin list of
   `vscode/syntaxes/omg.tmLanguage.json`. The `lsp` suite fails until both
   match `cc_builtins`, and until the example prints what it says.
10. Docs: a line in [the built-in functions](../built-in-functions.md), the page that
   people read (the `manual` suite fails until it has the name), the exact rules in
   [language.md](language.md), and for one that calculates or changes values a rule in
   [the specification](../spec/12-builtins.md).
11. A test: a line in a `tests/conformance/*.omg` program and its
   `.expected` (or a new pair). Builtins that touch processes, files or
   sockets also get a check in `tests/builtins.sh`.
12. One that waits for something, or that shows a program its connections,
   signals or own path: a case in `done` and its name in `WATCHED` in
   `tools/debugger/guest.omg`. Otherwise a program that waits there cannot
   be stopped by the debugger with the interpreter.

**A private one**, for the library alone, has a name that begins with `_omg_`
and stands in `cc_private_builtins` in place of `cc_builtins`. It needs
no line in the pages for people, the specification and the editors (9 and 10), and
only `std/` and its tests call it. Whatever works on a secret
there takes the same steps for each: no `if`, no place in a list and no
`/` or `%` depends on it, in none of the four runtimes
([ADR 123](../adr/0123-secrets-in-constant-steps.md)).

### A new opcode

1. `OP_<NAME>` with the next free number (58 is the first free one) in
   the tables of `src/compiler.omg`, `src/vm.omg` and
   `src/bytecode.omg`. `tests/driver.sh` fails if they disagree.
2. `compiler.omg`: emit it, and give it a case in `encode_instr`.
3. `vm.omg`: `step_inner`, `decode_one`, `OPNAME_TO_INT`.
4. `bytecode.omg`: `decode_one`. `omg.omg`: `disasm_op_name`.
5. `native-x64.omg`: `pp_depths` (its stack effect, or the back end
   refuses the program) and `mg_body`; `rw_body` too if the runtime's
   own source will use it.
6. `native-c.omg`: `emit_c_for_instr` and `stack_need`.
   `backend.omg`: `STACK_EFFECTS`. `native-js.omg`: `push_value` if it
   leaves a value and does nothing else, else `write_instruction`.
   `kinds.omg`: `PLAIN` or a case in `body()`. Without one nothing is known
   of a program that has it, and all of it gets slower.
7. If the file format changes, bump `BC_VERSION` in all three tables.
8. Prefer lowering a new construct to existing opcodes; it touches one
   file instead of nine.

### New syntax

`src/compiler.omg` only (lexer, parser, code generator), lowered to
existing opcodes where possible. The syntax goes into
[the grammar](../spec/grammar.md) and what it means into [the rules](../spec/README.md);
the `spec` suite compares both with the toolchain. A node has the place of the token that an
error in it would be about (`tok_place`, with a case in
`tests/places/cases.omg`). Then the language server
(`tools/lsp/tree.omg`, also `lexer.omg` or `analysis.omg`; the `lsp` suite
compares it with the compiler), the editor grammar in
`vscode/syntaxes/`, the docs ([language.md](language.md), `docs/03-language-tour.md`, and
[the guide](../guide/README.md) when everybody needs it), and conformance cases, including a
`tests/syntax.sh` check if it adds a new syntax error. Words that people
bring from other languages get a hint in `src/diagnostics.omg`.

### Shared code

Name resolution for generated code lives once, in
`src/backends/backend.omg`; reading `.omgb` for the back ends lives
once, in `src/bytecode.omg`. Change them there only.

## The bootstrap rule

`scripts/build.sh` builds the new `omg` with the `omg` already in
`bin/`. So the toolchain's own source (`src/*.omg`, `src/backends/`,
`src/runtime/x64/`, `src/browser/`) may only use what the checked-in
binary understands.

- Adding a feature and using it inside `src/` takes two commits: add
  it, rebuild, commit `src/` and `bin/`; then use it.
- Making the compiler *emit* a new opcode for constructs `src/` already
  uses is the same: first teach the VM and back ends, rebuild, commit;
  then switch the compiler over.
- `src/compiler.omg` keeps its own stricter rules: no `import`, no
  `try`, no nested procs, no negative slice bounds.
- The machine code runtime is raw mode: no lists, dicts, builtins, closures,
  `emit` or `try` there (see
  [toolchain.md](toolchain.md#the-machine-code-runtime-srcruntimex64)). New
  structures get a [`__layout`](../12-raw-mode.md#layouts).
- A new intrinsic of raw mode goes into `RW_INTRINSICS` and
  `rw_intrinsic` (`native-x64.omg`), into `raw_rt.h` as `i__name`, or into
  `NOT_HERE` (`raw-c.omg`) if C cannot have it, and into the tables of
  [the manual](../12-raw-mode.md#intrinsics). If it is an instruction, ARM
  needs one too: `rw_intrinsic_arm`, or `RW_ONLY_X64`.
- An instruction that `native-x64.omg` did not use before is a new `x_*` proc,
  and one of the same name in `arm64.omg`. Bytes that are written in any other
  way are found out by `finish()` there.
- A new system call needs its number for ARM in `SYSCALLS` (`arm64.omg`), and a
  look at whether its structs and flags are the same there.

## Rust is frozen

`rust/` is the original Rust runtime. Since the toolchain became self
hosting it is frozen: not built or tested by CI, not part of the
lockstep, never given new features. Do not edit it. It is kept so OMG
can be rebuilt from source alone: build it with `cargo build --release
--manifest-path rust/Cargo.toml`, delete `bin/omg` and `bin/omg.exe`,
run `scripts/build.sh` (it says "Bootstrapping from the Rust
runtime"). That only works while `src/` stays within the language the
Rust front end knows; past that point, bootstrap at an older commit and
walk forward. `rust/README.md` has the recipe; `tests/smoke.sh` is its
own check, run by hand.

## Build, test, commit

```sh
scripts/build.sh                 # about 6 s: stage 1, then the installed omg and omg.exe
bin/omg /tmp/try.omg             # try the change
tests/run.sh conformance syntax  # the suites closest to your change first
tests/run.sh                     # everything, before you commit
scripts/check-bin.sh             # bin/ matches src/
```

For a change meant to make something faster, or one that might make
something slower, copy `bin/` first and compare the two toolchains:
`bin/omg benchmarks/run.omg --against /tmp/before/omg`
([`benchmarks/README.md`](../../benchmarks/README.md)). Put the numbers
in the pull request. The Speed workflow compares `bin/` with the one on
`main` there too, and warns about what got more than a tenth slower or
larger: read it before you merge.

Suites, run as `tests/run.sh NAME...`. A full run takes about ten
minutes on four processors: suites run beside each other, except
`conformance`, `parity`, `bench` and `rebuild`, which run after the rest
because the first two use every processor themselves, `bench` measures,
and `rebuild` replaces `bin/omg`. Put a new suite in one of the two lists in `tests/run.sh`.
`tests/run.sh language` runs those for the language, `std/` and the toolchain, `tests/run.sh programs`
the others. A suite for a new program also goes into the list `PROGRAMS` there.

| Suite | Checks |
| ----- | ------ |
| `builtins` | process, file, stdin and socket builtins, interpreted and built |
| `driver` | every `omg` mode, opcode tables agree |
| `repl` | the REPL |
| `syntax` | bad programs give a SyntaxError, exit 1, no output file; what is shown of the source; line and column of each instruction |
| `regression` | specific old bugs |
| `kept` | programs of released versions print what they printed, but for those listed with a reason ([ADR 83](../adr/0083-what-stays.md)) |
| `spec` | the rules of the language in `docs/spec`, every example in four ways, and the grammar against the parser |
| `long` | a server under load does not grow, and a program gets over it when files, disk or memory run out |
| `cycles`, `memory` | the runtime of machine code: values that hold each other are freed, nothing is used after it was freed, nothing is left at the end |
| `tools` | the programs in `tools/`, interpreted and built |
| `http` | the HTTP server library against real requests |
| `db` | omgdb results and its file format |
| `video` | H.264/AAC decoders against ffmpeg checksums; window and sound when Xvfb / PulseAudio exist |
| `browser` | the web browser's parts, offline; the JavaScript engine against Node's output |
| `apps` | OMG-DOOM, OMG-Craft, OMG-GPT and Pulse: each one's own `_test.omg`, built |
| `process` | `process_start` and its options, `std/process`, sockets that are a file, `tcp_poll` with pipes and files |
| `raw` | raw mode: programs with no runtime, also through C and on 64-bit ARM, privileged instruction bytes, interrupt stubs |
| `draw` | the drawing library: kerning against HarfBuzz, letters against FreeType, one picture on every back end |
| `os` | OMG-OS builds, and its disk images are laid out as they should be |
| `os-boot`, `os-net` | OMG-OS in an emulated machine, alone and on a network (needs `qemu-system-x86_64`) |
| `ui` | the toolkit: widgets driven by events with no window, pictures of the gallery at two scales, a random user |
| `edit` | the text editor: files, colours, finding, drafts, running programs, a random user, its window |
| `fmt` | the formatter: what it makes of what, programs with other spaces come out the same |
| `lsp` | the language server: what an editor asks for, the protocol, problems compared with the compiler on broken files, random typing, the text about every builtin, no false alarm in any program of the repository |
| `debugger` | `omg-debug` with both engines, machine code and the interpreter: written-down sessions, an editor, programs at random gone through line by line. Notices a change to the layout of values, the names of the runtime, or how `vm.omg` calls procs and handles errors |
| `code` | the code editor with the language server, the debugger and git behind it |
| `term` | the terminal: compared with tmux, keys, pictures, `nano.omg` in it, a random program and user, its window |
| `settings` | the settings window: every page, the files it writes, the table of time zones |
| `zones` | `std/time` where a computer's time zone comes from: `TZ`, damaged and made-up zone files, a computer with none; the names in the table against the system's |
| `desktop` | the window server, driven by a script, with no screen; what it answers to a program that speaks the protocol itself; random requests; a made-up screen, mouse and keyboard (Linux only) |
| `init` | the first program of OMG OS (`tools/init`) with a directory of its own: order, crashes, the `service` command, logs, nonsense requests (Linux only) |
| `power` | batteries, mains, lids, buttons and sleep (`tools/power`): the machine language in a computer's tables, a made-up notebook, damaged tables |
| `crash` | reports of crashes (`tools/crash`): what the kernel has left is kept once, old reports go; programs that a signal has ended: why, and who had called whom |
| `wifi` | wireless networks (`tools/wifi`): ciphers, joining and staying in networks among access points that are programs, the service and its command |
| `bluetooth` | keyboards, mice and headphones on Bluetooth (`tools/bluetooth`): 40 situations with imitated adapters and devices, damaged messages, an adapter that needs its file from Intel, the service and its command |
| `files` | the file manager: random jobs that must lose nothing, the bin, undo, search, opening files, a random user, its window |
| `monitor` | the system monitor and the log viewer: a made-up `/proc`, logs that change, a random user, their windows |
| `pictures` | the picture viewer: scaling, damaged files, its helper process, a random user, its window |
| `curves` | P-256, P-384, P-521 and RSA in `std/tls`: against slower numbers, OpenSSL and themselves on every back end, and that the steps do not depend on secrets |
| `trust` | certificates and keys in `std/tls` (`trust.omg`, `identity.omg`): files as people have them, chains made by chance with the verdicts of Go, damage at every byte, keys of OpenSSL in every form |
| `archives` | tar, zip, gzip, bzip2, xz and Zstandard: archives of other programs, trees at random there and back, archives made to do harm, damage at every byte |
| `pack` | `std/deflate`, `std/zlib`, `std/gzip`, `std/zstd` against zlib, libzstd, the commands `gzip` and `zstd`, and node: both ways, in pieces, damaged data |
| `calculator` | the calculator: sums and functions against Python, its keys, a random user, sums as arguments |
| `sheet` | the spreadsheet: formulas against LibreOffice and mpmath, what people do with a book and its undo, files there and back, damaged ones, every entry of its menus, a random user |
| `keep` | `tools/lib/keep.omg`: a store cut off, damaged, and shared by several programs at once |
| `library` | the modules of `std/`, each with its own program in `tests/library/`, in every way to run it; some beside another program that does the same |
| `web` | the browser bundles, loaded as the site loads them (needs node) |
| `macos` | machine code for macOS on Linux: the corpus, `tests/process` and `omg` itself in a stand-in for macOS (needs `gcc-aarch64-linux-gnu` and `qemu-user`); on a Mac the signature |
| `scripts` | the rule for what a pull request is tested with; the runner's way of running tests side by side; the compile cache of the macOS job |
| `docs` | links, headings and template tags in the Markdown pages |
| `release` | the notes of a release, taken out of the changelog |
| `conformance` | the corpus on the VM, x64, C and JS; x64-only strictness checks |
| `fuzz` | damaged programs through the compiler, random programs every way, from fixed seeds. [`tests/fuzz/README.md`](../../tests/fuzz/README.md) |
| `parity` | compiler compiled vs interpreted, examples every way |
| `bench` | the benchmark programs still give the right answers (times are not judged); a comparison of two toolchains notices which one is slow |
| `rebuild` | the toolchain rebuilds itself twice and gets the same one |

`tests/run.sh sanitize` is not part of a whole run. It puts the corpus,
the examples and random programs through C with AddressSanitizer and
UndefinedBehaviorSanitizer: run it after a change to `omg_rt.h` or
`native-c.omg`. CI does, on Linux.

After a change to `src/runtime/x64/` or to what machine code keeps and drops,
let random programs run with the runtime that looks after its memory as well:
[`tests/fuzz/README.md`](../../tests/fuzz/README.md#with-a-runtime-that-looks-after-its-memory).

If the `fuzz` suite says that something in `tests/fuzz/known/` is fixed,
delete the file it names, in the change that fixed it. A change to what
programs mean needs the same change in `tests/fuzz/reference.omg`.

`tests/standalone.sh` (not in `run.sh`) checks the toolchain with no
compiler installed. Checks that need `node` or a C compiler are skipped
when those are missing; say so when you report results. Suites use
fixed ports (19876 to 19882): do not run two copies at once.

### The conformance corpus

- `tests/conformance/NAME.omg` must exit 0 and print exactly
  `NAME.expected`.
- `tests/conformance/fail/NAME.omg` has a `# expect: Kind` line, must
  print `NAME.expected` and then die with that error kind. An optional
  `NAME.traceback` lists the `File "...", line N, column M, in PROC` frames it
  must show, and `  ... N more calls ...` where it leaves some out (leave
  the file out when tail calls are involved).
- Only error kinds are compared, never wording.
- Where an error is belongs to the language: `tests/places/errors.omg` has
  small programs that fail at a letter that is marked in them, and every
  back end has to name that line and column. New syntax that can fail at run
  time gets a case there, and one in `tests/places/cases.omg` for the places
  of its instructions.
- The driver is `tests/conformance/check.sh`, sourced by
  `tests/conformance.sh`. Write `.expected` by hand from what the
  program must print, not by copying a run.

### Committing

- `bin/` is generated and committed: `bin/omg`, `bin/omg.exe`,
  `bin/x64/*.omg`, `bin/omg_rt.h`, `bin/omg_rt.js`,
  `bin/SOURCES.sha256`, `bin/SOURCES-windows.sha256`. Commit it in its
  own commit after the source commit (`bin: rebuild with ...`). CI's
  `check-bin.sh` fails on a stale stamp. Comment-only changes to
  `src/` still change the stamp.
- The binaries are the same bytes whoever builds them, on whichever system
  ([ADR 39](../adr/0039-binaries-anybody-can-check.md)), and each has to be
  what the one before it makes of the source:
  `scripts/check-bin.sh --since origin/main` goes through your commits as CI
  does. So nothing that the compiler or a back end writes may depend on the
  folder, the time, the system or an address. In a pull request with several
  commits that change `bin/`, each holds what its own `src/` gives.
- The web bundles are never committed. After a change that affects
  them, the product site is refreshed by the maintainer with
  `scripts/update-site.sh` (the site lives in another repository).
- Commit messages: a subject with an optional area prefix (`tests:`,
  `browser:`, `x64:`, `docs:`), a body that says why.

## CI (`.github/workflows/ci.yml`)

| Job | What it does |
| --- | ------------ |
| `seed-c` | writes `omg` for ARM and for macOS, and `omg.c`, the seed for all other systems |
| `binaries` | builds each `bin/` since `main` with the one before it, and compares the bytes |
| `native` (ubuntu on x86-64 and ARM, macos, windows) | `check-bin.sh`; on macOS tries the `omg` that `cc` makes of `omg.c`; rebuilds with `build.sh` (and `build.ps1` on Windows); runs `tests/run.sh` |
| `standalone-linux`, `standalone-windows` | `tests/standalone.sh` with every compiler removed from `PATH` |
| `editor` | the VS Code extension: the grammar, the suite `lsp` against the server in it, and the package |

On macOS `cc` is `scripts/cc-cache/cc`: a C file that has been compiled
before, with the same options, compiler and system, is not compiled
again. Pull requests start with what earlier runs compiled; runs on main
start from nothing. To see on Linux what a change does on a system without
machine code, build `omg` with `scripts/build.sh --target c` (and do not
commit it), with clang as `cc`, and run `tests/run.sh`.

A pull request that touches only the language, `std/`, pages and their tests runs the suites for the language on every
system, those for programs on Linux, and OMG OS. `main` runs the rest right after the merge
([ADR 94](../adr/0094-the-language-is-tested-first.md)). So keep a change to the language and one to a program apart; the
rules are in `scripts/ci-systems.sh`.

No job installs Rust. `codeql.yml` scans the code, Rust included; leave
it alone.

### Trying a branch on Windows, ARM and macOS

Before a pull request, with your commits on a branch on GitHub (`bin/` need not be built):

```sh
scripts/try.sh                       # the suites for the language, on Windows and ARM
scripts/try.sh --on windows kinds    # one suite on one system (linux, windows, windows-arm, arm, intel-mac, mac)
scripts/try.sh --read                # how it is getting on, and what failed
```

All tries share a few machines, because pull requests need them too, and there are least Macs. So name the
suites that you need. `intel-mac` is easier to get than `mac`, which is for machine code on ARM.

## Testing Windows and other systems from Linux

- `bin/omg --build f.omg f.exe --target windows-x64` cross-builds.
  Run it with Wine (`apt-get install -y wine`, then
  `WINEDEBUG=-all wine f.exe`). `tests/lib.sh` honours `OMG_NATIVE`, so
  a wrapper that runs `bin/omg.exe` under Wine can drive most suites.
- Machine code for macOS: `tests/run.sh macos`, and for one program
  `tests/macos/machrun.c`, which says how it is used.
- C on macOS or clang: `bin/omg --emit-c f.omg f.c` and
  `clang -O1 -w -I bin f.c -o f -lm` reproduces most macOS-only C
  failures (stack limits, clang strictness).
- A window without a screen: `Xvfb :99 -screen 0 1280x900x24 &` and
  `DISPLAY=:99`. More in [big-programs.md](big-programs.md).
- Keys, on Linux, macOS and a real Windows: `tests/process/console_test.omg` types them
  into programs that have a terminal of their own. In Wine that cannot work.
- Wine 9 can stop with "free(): invalid pointer" before the program starts when the
  environment is large: `env -i HOME="$HOME" PATH="$PATH" wine f.exe`.

## Bootstrapping from nothing

- Linux or Windows x86-64: the checked-in `bin/omg` / `bin/omg.exe`
  are the seed. Never commit a `bin/` that cannot rebuild the `src/`
  next to it.
- Other systems: on Linux, `bin/omg --emit-c src/omg.omg omg.c`; on
  the target, `cc -O3 -w omg.c -o bin/omg -lm`, then
  `scripts/build.sh` (it goes through C on systems the x64 back end
  does not cover). Such a binary is for that machine only; never
  commit it.
- From source alone: the frozen Rust runtime ([above](#rust-is-frozen)).
