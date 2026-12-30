# AGENTS.md: working in the OMG repository

This file is for coding agents (Claude Code, Codex, Copilot and the
like). Read it before you change anything. The human manual is
[`docs/`](docs/README.md); the pages written for you are in
[`docs/agents/`](docs/agents/), listed at the bottom.

**Taking over the project?** Start with [`docs/HANDOFF.md`](docs/HANDOFF.md):
where everything stood on 2026-12-26, which branches wait, and what only a
person can do.

## Starting work

The project runs on its own: agents choose the work, do it, and carry on.
Nobody has to approve a design or a plan.

1. Read [`STATUS.md`](STATUS.md) for what works and how well, and
   [`BACKLOG.md`](BACKLOG.md) for what to do next. Check open pull
   requests: an item may be taken. [`docs/HANDOFF.md`](docs/HANDOFF.md)
   has what cost others the most time, and a page for each part.
2. Take the first open item in a lane that no other thread is in. The
   lanes and their rules are at the top of the backlog.
3. Build it and test it. Change your item's line in the backlog and the
   page of your part in [`docs/handoff/`](docs/handoff/README.md) with
   it. Add a [decision record](docs/adr/README.md) when later work has
   to live with your choice.
4. Open a pull request when it is finished, not before: every push takes
   twenty machines for a quarter of an hour. Before that, `scripts/try.sh`
   tests a branch on Windows, ARM and macOS. Say in its description what
   changed for the changelog and the ratings in `STATUS.md`.
5. **Pull requests go in by their number, lowest first.** When yours is
   the lowest open one, rebase it on main, and merge it once somebody
   has read it and CI is green on that version. Take the next free number
   for a decision record at this last rebase. If it is the lowest and has
   to wait, put `waits: ` before its title, and the next one may pass.
   Then take the next item.
6. A pull request that touches only the language (`src/`, `bin/`, `std/`,
   `docs/` and their tests) runs fewer tests before the merge, and `main`
   runs the rest right after it ([ADR 94](docs/adr/0094-the-language-is-tested-first.md)).
   So keep changes to the language and to programs apart. **When `main`
   is red, merge nothing but the repair.**

Never claim more than you tested. Ask a person only for what an agent
cannot do: secrets, money, accounts, real hardware, and steps outside
the repository that cannot be undone. When something blocks you, write it
in the backlog and take another item.

## What OMG is

OMG is a small, dynamically typed language made for fun and for
learning how languages are put together. Its whole toolchain is
written in OMG: a compiler to bytecode, a bytecode VM, and three back
ends (machine code for x86-64 and 64-bit ARM, C, JavaScript). One program,
[`src/omg.omg`](src/omg.omg), holds all of it. It is checked in already
built as `bin/omg` (Linux x86-64) and `bin/omg.exe` (Windows x86-64),
and it rebuilds itself in a few seconds with no C compiler and no Rust.

The language is not Python, JavaScript or Go, even where it looks like
them. Do not guess its syntax: read
[`docs/agents/language.md`](docs/agents/language.md) first. The most
common mistakes are listed in
[`docs/agents/pitfalls.md`](docs/agents/pitfalls.md).

```omg
;;;omg
proc greet(name) {
    return "Hello, " + name
}

alloc names := ["Ada", "Linus"]
for n in names {
    emit greet(n)
}
```

## Commands

Run them from the repository root. Nothing needs installing on Linux
or Windows x86-64.

```sh
bin/omg foo.omg [args...]           # compile to machine code in memory and run
bin/omg --vm foo.omg [args...]      # run on the bytecode interpreter
bin/omg --profile foo.omg [args...] # run, and say which procs and lines took the time
bin/omg --cover foo.omg [args...]   # run, and say which statements never ran (also --test --cover)
bin/omg --doc list.sort_on          # what a builtin, a keyword, a module or a proc does; --doc sort looks for a word
bin/omg                             # REPL
bin/omg --build foo.omg foo         # native executable (ELF here)
bin/omg --build foo.omg foo.exe --target windows-x64
bin/omg --build foo.omg foo --target linux-arm64
bin/omg --build foo.omg foo --target c   # through cc
bin/omg --build --debug foo.omg foo # with debug information, for gdb (Linux, Windows) and perf
bin/omg --build --raw foo.omg foo   # a raw-mode program (docs/12-raw-mode.md)
bin/omg --emit-c foo.omg foo.c      # C source
bin/omg --emit-js foo.omg foo.js    # JavaScript (node foo.js)
bin/omg --compile foo.omg foo.omgb  # bytecode only
bin/omg --disasm foo.omg            # bytecode listing

scripts/build.sh                    # rebuild bin/ after changing src/ (about 6 s)
scripts/check-bin.sh                # is bin/ what src/ gives, byte for byte? (6 s)
tests/run.sh                        # every suite (about 10 minutes)
tests/run.sh conformance syntax     # chosen suites
tests/standalone.sh                 # the toolchain with no compilers installed
benchmarks/run.sh                   # a page of figures: speed, sizes, OMG OS (40 s)
bin/omg benchmarks/run.omg          # programs, and one toolchain against another
```

On Windows use `bin\omg.exe`; `bin/omg` is the Linux file.

## Rules that are easy to break

1. **`rust/` is frozen.** It is the historical Rust runtime, kept only
   to bootstrap from scratch. Do not edit it, build it in CI, or add
   features to it. Language changes go into `src/` only.
   ([details](docs/agents/changing-omg.md#rust-is-frozen))
2. **Lockstep.** One compiler, four things that run its output: the VM
   (`src/vm.omg`), the machine code back end and its runtime, the C back end
   and `omg_rt.h`, the JS back end and `omg_rt.js`. A new builtin or
   opcode lands in all of them in the same change, with a conformance
   test. ([checklists](docs/agents/changing-omg.md#the-lockstep-rule))
3. **Bootstrap.** `bin/omg` builds the next `bin/omg`, so the
   toolchain's own source (`src/`) may only use features the checked-in
   binary already understands. Add a feature, rebuild, commit `bin/`;
   only then use it inside `src/`.
4. **`bin/` is generated and committed.** After any change under
   `src/`, run `scripts/build.sh` and commit `bin/` in a commit of its
   own. CI builds it again and compares the bytes
   ([ADR 39](docs/adr/0039-binaries-anybody-can-check.md)). Never commit
   a `bin/` that cannot rebuild the `src/` beside it.
5. **Tests compare error kinds, never wording.** The text after
   `ValueError:` differs between back ends on purpose.
6. **The VS Code extension (`vscode/`) knows nothing about OMG** but the
   colours in its grammar. All the rest is `tools/lsp`, which it carries as
   JavaScript, and `tools/debugger`
   ([ADR 91](docs/adr/0091-one-language-server.md)). A new builtin goes into
   `src/words.omg` and the grammar ([below](docs/agents/changing-omg.md#a-new-builtin)).
7. **Not to bring back:** the `omgc`, `omgcc` and `omgjs` binaries,
   `package.sh`, the `omglang-native` repository, committed web
   bundles. Their jobs are `omg --compile`, `--emit-c`, `--emit-js` and
   `scripts/build-web.sh`.

## Repository map

| Path | What it is |
| ---- | ---------- |
| `src/omg.omg` | The `omg` command: driver, REPL, `--build` and friends |
| `src/compiler.omg` | Lexer, parser, code generator, `.omgb` writer. One file, no imports, no `try`, no closures, by design |
| `src/vm.omg` | The bytecode interpreter behind `omg --vm`, the REPL and every system without x86-64 code |
| `src/diagnostics.omg` | Shows a syntax error with its line, a marker and a hint, and finds the ones after it |
| `src/format.omg` | The one style of OMG: `omg --fmt`, the language server and `tools/dev/omg-fmt.omg` ([ADR 104](docs/adr/0104-one-way-to-write-a-program.md)) |
| `src/types.omg` | Finds wrong kinds of values for `omg --check`, from types that are written and from what is stored where |
| `src/flow.omg` | The same for the whole program: follows every value from the line that makes it to those that use it |
| `src/outdated.omg` | What a program uses that will go away, for `omg --check` |
| `src/idle.omg` | Lines that do nothing (a value alone, `list.sort(xs)`), for `omg --check` |
| `src/profile.omg` | Watches a program for `omg --profile` and writes the report |
| `src/cover.omg` | Adds up which statements ran for `omg --cover` and writes the report |
| `src/doc.omg`, `src/words.omg` | What `omg --doc` says: reads the comments of modules (for `docs/std` too); the words about builtins, keywords and operators, which the language server shows as well |
| `src/bytecode.omg` | Reads `.omgb` back in for the back ends and `--disasm` |
| `src/backends/` | `native-x64.omg` (machine code, ELF and PE writers) with `arm64.omg` (its instructions for ARM), `native-c.omg`, `native-js.omg`, `raw-c.omg` (raw mode as C, for other processors), `backend.omg` (shared scope analysis), `needed.omg` (leaves out the procs that nothing can reach), `asks.omg` (leaves out the questions if an operator meets an object), `kinds.omg` (what variables and lists can hold, for certain), `sources.omg` (which lists hold bytes, a guess), `homes.omg` (which variables of raw mode get a register), `inline.omg` (small procs of raw mode without a call), `small.omg` (small procs of ordinary programs without a call), `rows.omg` (rows of tests as one jump), `digests.omg` and `ciphers.omg` with `kernels.omg` (the inner loops of `std/crypto`), `dwarf.omg` (debug information) |
| `src/runtime/` | What a built program carries: `x64/*.omg` (runtime in raw-mode OMG), `omg_rt.h`, `omg_rt.js`, `raw_rt.h` (raw mode through C) |
| `src/browser/` | Entry points of the two web bundles (playground, explorer) |
| `bin/` | The built toolchain and installed runtime copies. Generated |
| `std/` | The standard library, plain OMG. `build.sh` copies it to `bin/std/` |
| `scripts/` | `build.sh` / `build.ps1`, `check-bin.sh`, `sources-hash.sh`, `build-web.sh`, `update-site.sh`, `release.sh` and `check-release.sh`, `gdb-omg.py` (OMG's values in gdb) |
| `tests/` | Bash suites, the conformance corpus, fixtures. See `tests/README.md` |
| `examples/` | Small programs, `games/` (terminal games) |
| `tools/os/` | OMG OS: kernel and drivers in raw mode, builder, installer |
| `tools/desktop/`, `tools/ui/`, `tools/draw/`, `tools/apps/`, `tools/speech/`, `tools/typing/` | Its desktop: window server, shell, sound server, screen reader; the toolkit; the drawing library; the applications; the voice; Chinese, Japanese and Korean from the keyboard |
| `tools/init/`, `tools/login/`, `tools/shell/`, `tools/unix/`, `tools/backup/`, `tools/power/` | Its first program, users and passwords, the command shell, commands, backups, batteries and lids |
| `tools/sheet/` | Books of sheets: cells, 497 functions, undo, `.xlsx`, `.ods` and `.csv`, for the spreadsheet in `tools/apps/sheets/` |
| `tools/lsp/`, `tools/debugger/` | For who writes programs in OMG: the language server and the debugger, for editors and as commands |
| `tools/usb/` | Files of cameras and phones on USB |
| `tools/camera/` | Webcams: the driver as a program, the command `camera` and the window |
| `tools/touchpad/` | Touchpads of notebooks on I2C, as a program: the controller, HID over I2C, what fingers mean |
| `tools/bluetooth/` | Keyboards and mice on Bluetooth, as a program: the adapter, HCI, pairing, HID |
| `tools/wifi/` | Wireless networks, as a program: the adapter, 802.11, WPA2 and WPA3 |
| `tools/` | Other large programs in OMG: HTTP server, SQL database, video player, readers for music files (`tools/audio`), web browser with its own JavaScript engine and TLS, the `nano` editor |
| `docs/` | The human manual, numbered `01` to `12`; `docs/spec/` the rules of the language, `docs/adr/` decisions, `docs/engineering/` dated notes |
| `benchmarks/` | Two runners, 14 programs and a set of micro-benchmarks, and results worth keeping |
| `ROADMAP.md`, `BACKLOG.md`, `STATUS.md`, `ARCHITECTURE.md`, `CHANGELOG.md` | The [engineering records](docs/adr/0001-engineering-records.md) |
| `rust/` | Frozen Rust runtime. Do not touch |
| `vscode/` | VS Code extension: the colours, the themes, and what starts the language server and the debugger (TypeScript) |
| `web/` | Two pages that forward to the playground on the product site |

## Read next

| You want to... | Read |
| -------------- | ---- |
| learn the language exactly (syntax, values, every builtin) | [docs/agents/language.md](docs/agents/language.md) |
| avoid the traps that catch everyone | [docs/agents/pitfalls.md](docs/agents/pitfalls.md) |
| write a program in OMG: idioms, modules, building, testing it | [docs/agents/writing-programs.md](docs/agents/writing-programs.md) |
| understand the compiler, bytecode, VM, back ends and runtimes | [docs/agents/toolchain.md](docs/agents/toolchain.md) |
| change the language or the toolchain, and test it | [docs/agents/changing-omg.md](docs/agents/changing-omg.md) |
| work on the big programs in `tools/` | [docs/agents/big-programs.md](docs/agents/big-programs.md) |
| know how the language and OMG OS fit together | [ARCHITECTURE.md](ARCHITECTURE.md) |
| know what is broken or differs between back ends | [docs/agents/known-issues.md](docs/agents/known-issues.md) |
| make a release, or change how one is made | [docs/agents/releasing.md](docs/agents/releasing.md) |

## Delivering work

- Commit style: an imperative or descriptive subject with an optional
  `area:` prefix (`tests:`, `browser:`, `docs:`, `bin:`), and a body
  that says why. Regenerated `bin/` goes in its own commit, usually
  `bin: rebuild with <what>`.
- Main's history is linear. Rebase, do not merge.
- Behaviour changes need a test, normally a case in
  `tests/conformance/` that runs on every back end. A change to the
  language changes its rule in `docs/spec/`, with the example, too.
- When you change something these pages describe, update the page in
  the same change.
- **Agent Dashboard activity logging:** Follow
  [`.agents/rules/activity-logging.md`](.agents/rules/activity-logging.md)
  and log task lifecycle events, subagent delegations, and named build/test
  checks via `node scripts/activity-log.mjs` into the gitignored
  `agent-activity/` folder (project `omglang`, source `antigravity`). Never
  log raw prompts, transcripts, or secrets, and never commit `agent-activity/`.
