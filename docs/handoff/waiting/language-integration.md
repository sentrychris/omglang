# The language: joining, the toolchain, and the way to main

State of 30 December 2026, 02:45 UTC. This page is about the place where all changes to `src/` came together and `bin/` was built. What each part does stands in the pages of the parts; how the waiting parts were
joined and tested stands in [language-stacks.md](language-stacks.md).

## Branch and base

Everything is on **`claude/project-thread-19ak05`**, head `f3f1376bc`. The head is only a knot that keeps older states reachable. **Work on its first parent, `b887db070`:**

    git fetch origin claude/project-thread-19ak05
    git switch -c language b887db070

| Commit | What it is | Commits |
| --- | --- | --- |
| `6fd380193` | "language step 2" as it was handed over. A newer copy, 1a52ea904, is on branch `claude/joined-step-2-17985920981467` | |
| `665de8651` | **language-13, step 3 for main**: 41 commits on 6fd380193, `bin/` last | 41 |
| `886f2a24c` | **step-4, step 4 for main**: generators, tasks, `defer`, interfaces, Windows and macOS, on language-13. Its last commit is one word in tools/pkg, behind `bin/` | 78 |
| `e06b63b92` | language-14, the base that the other threads worked on. Nearly the same files as step-4, on an older history | |
| `b12af757f` | "stack-9": all that waited, on language-14. Also the head of `claude/project-thread-d51aev` | 279 |
| **`b887db070`** | **the newest state: stack-9 with four commits of mine and a fresh `bin/`** | 5 |

The four commits on stack-9:
- `08c6119ec` a wrong result in machine code, repaired: a small proc (ADR 109) that was called in a nested proc read a variable of the proc around it instead of the one of the file. In no release.
- `13890223f` the compiler makes jumps short on lists of numbers: building omg took 2.95 s of processor time and takes 2.61 s. The bytecode of 233 test programs and examples and the built omg were the same, byte for byte.
- `22bdc3636` a test for generators in tasks. `0fe211ff0` tests/fuzz/long.sh writes more kinds of programs.

None of this is on `main` (`be2ef4775` when this was written).

## What passed (Linux x86-64 if nothing else is said)

- **language-13:** conformance on all ways, spec, syntax, types, lsp, docs, manual, kept, repl, driver, builtins, regression, kinds, memory, cycles: 2,588 checks. fuzz 17 of 17. The suites of 68 programs, about 4,350 checks.
- **language-14:** sanitize 238 of 238; 3,440 random programs; `npm test` in vscode/ 33 of 33; the conformance corpus as ARM programs in QEMU 172 of 172 and as Windows programs in Wine 169 of 172 (long_paths, open_files
  and replaced_files need a real Windows).
- **step-4:** spec, syntax, types, lsp, kinds, ffi, process, builtins and regression passed; pkg 367 of 368, that one is repaired in 886f2a24c and its checks of the modules passed again (368 of 368). cycles and fuzz: see
  below. **conformance and the other suites were cut off** and have not run on it; they passed on language-13, and on what waits above it as far as language-stacks.md says.
- **stack-8 with the first of my commits:** the corpus as ARM programs 203 of 203, as Windows programs 200 of 203 (the same three); 2,760 random programs, two failed: one is repaired in 08c6119ec, the
  other is number 1 below.
- **b887db070:** `scripts/check-bin.sh` (byte for byte); the 206 programs of tests/conformance give the right output in machine code and interpreted; 60 random programs, one failed, number 4 below. **No suite has run on it.**

## Broken or open

1. **Traceback without its first line** in machine code, since the stacks above language-14 (right in step-4, and right with `--vm`). It says `in f` and leaves out `in <top-level>`:

   ```omg
   ;;;omg
   proc f() {
       yield 1
       panic("user 5")
   }
   defer for v in f() { emit v }
   ```

2. **cycles**, "and what coroutines hold (VM)" on step-4: `at_once` keeps 1.5 to 2 MB with `--vm`. It fails each time. tests/regression/standing_memory.omg shows it; the same on the newest state. Not looked into: a real leak or
   room that the interpreter keeps.
3. **fuzz** on step-4 was ended after 900 s without a check: `fuzz corpus` does not end with tests/conformance/tasks.omg, because the reference of the fuzzer does not know tasks there. The repair is in stack-9 (the commits
   "fuzz: the reference knows tasks" and "fuzz: programs with tasks go through the reference again"). The smallest one is `dd38a3f2e`
   (the reference leaves programs with tasks to the other ways). Put it into step 4 before that goes to main.
4. One random program where all ways agree and the reference of the fuzzer expects something else (`caught UndefinedIdentError`, got `-4`; a generator of an imported file). Nobody knows yet who is right:
   `omg tests/fuzz/fuzz.omg programs --seed 1798600000000 --count 60 --cases 12 --with operators,generators,keys,names --ways vm,built,js --omg bin/omg --dir /tmp/f`
5. Mistakes that are planted to see whether the fuzzer finds them (tests/fuzz/mistakes.txt), on language-14: `cell-counts` was not found in 446 programs, `kinds-row` not in 884, `into-place` once in 633. The generator writes
   too little of what they need. Seven others were found in 2 to 8 seconds each.
6. What [language-stacks.md](language-stacks.md) lists as known to be wrong holds here as well.

**Not run on any joined state above main:** a real Windows, real ARM, Macs.

## How to rebuild bin/

`bin/omg` builds the next `bin/omg`. No C compiler is needed.

    for i in 1 2 3; do scripts/build.sh; sha256sum bin/omg bin/omg.exe; done    # until the sums repeat
    scripts/check-bin.sh                                                        # or --since BASE before a pull request
    git add bin && git commit -m "bin: rebuild with ..."                        # a commit of its own, the last one

## Traps

- `src/` may use only what the checked-in `bin/omg` knows. After a change to a runtime (src/runtime) build omg twice before you test: the first one still carries the old runtime.
- When two branches both have a new `bin/`, take either, build again, and check. Never join those files.
- A test that expects `[a, 1]` fails since ADR 103 for that alone: texts in lists have quotes now.
- Do not start old toolchains on giant ranges without `ulimit -v`; before language-13 `alloc xs := 0..n` could take all memory. Do not run tests that hand bad paths to `files.remove_tree` with a toolchain from before 0.2.0's
  last repairs (PR 158): an empty path meant the root of the disk. `time_set` and `clock_adjust` only in QEMU.
- `CFLAGS=-O0 tests/run.sh ...` makes everything that goes through a C compiler several times faster. Not for tests of speed. On four processors two suites at once are right; more make checks of time fail.
- A changed line of `src/` can be one of tests/fuzz/mistakes.txt; `fuzz` says "fit the toolchain" then.
- `calendar`, "a thousand rules of which nobody finds the end", fails only when its suite runs on overloaded processors.
- A new builtin also has its name in tools/pkg/reach.omg, or omg-pkg counts it as able to do anything. The suite pkg says so.
- **std/http with handlers in tasks (ADR 122) is on its own branch and stays off `main` until the review of std/http has passed.** See [https-review.md](https-review.md).

## Not joined yet

Branches on GitHub are named in the page of each part. The bundles lay in a folder that is not in the repository.

| Bundle | What | Where to look |
| --- | --- | --- |
| newcomer-18 | `omg --check` names lines that do nothing (ADR 126) | [learning.md](learning.md) |
| memory-1 | collecting rings without long pauses (ADR 110), begun | [memory.md](memory.md) |
| debugger-14 | the debugger in generators and tasks: the parts for src/ are joined, three small commits for tests on OMG OS are not | [debugger.md](debugger.md), [errors-and-language-server.md](errors-and-language-server.md) |
| (no bundle) | small methods and objects without the runtime (ADR 132) | [speed.md](speed.md) |
| (no bundle) | steps 2 and 3 of patterns, `enum` (ADR 87) | [language-features.md](language-features.md) |
| (no bundle) | HTTP/2 (ADR 125), handlers in tasks (ADR 122) | [http2.md](http2.md), [http-and-tls.md](http-and-tls.md) |
| (no bundle) | std/keys and std/jwt (ADR 131), type parameters (ADR 75, step 4), C that compiles quickly (ADR 127) | [cryptography.md](cryptography.md), [types.md](types.md), [building-through-c.md](building-through-c.md) |

Joined in stack-9, their bundles are done with: cases-13, crypto-1, crypto-1b, crypto-2, std-1 to std-3-on-8, std-mail-on-8, std-charset, std-net-1, sqlite-tasks-2, tasks-repair-1, names-13, errors-12, numbers-19, small-1, equal-5,
library-input-2 and 3, newcomer-16 and 17, json-range-1, lsp-docs-1, conformance-quick-2, check-calls.

## Next step

1. Pull request 218 first, then language step 2, then step 3 (**language-13**), then **step-4**. Steps 2 and 3 have newer copies: [joining.md](joining.md). Each keeps to 100 commits, with `bin/` rebuilt in its last one. After a merge: `git rebase --onto NEWHEAD OLDHEAD`,
   then rebuild and check `bin/`.
2. On `b887db070`: `CFLAGS=-O0 tests/run.sh language`, repair what it finds, then the programs, then Windows, ARM and one Mac. Cut it into steps for main at the places that language-stacks.md names.
3. Then the commit that brings the whole repository into the one style of `omg --fmt` (about 394 files). Made fresh, when nothing else waits, or everybody has conflicts.
4. Before a release: 100,000 random programs with `tests/fuzz/long.sh MINUTES` (docs/production.md asks for them).

An idea that was asked about and not answered: keep the finished machine code of a program in the user's cache folder, as Go does, so that `omg FILE` with std/tls starts in 0.01 s in place of 0.76 s. It is sound if omg, every
file that was read, every place that was looked at before one was found, the options and the shown path are part of the key, if folder and file belong to the user and nobody else can write there, and if files are put in place by
a rename. It needs a decision record first.

## Lines for CHANGELOG that are not in the repository yet

**Step 3 (language-13). Can break a program:** texts inside lists, dicts and objects are shown in quotes, `["a", 1]` (ADR 103); an object made with a wrong number of values is a SyntaxError before the program runs (ADR 107);
a source file that is not UTF-8 is a SyntaxError with its line; `"text" |> raise()` in an `except` raises that text.
**Added:** `omg --fmt` writes the one style (ADR 104); `omg --check` tells when a proc that promises a result can end without `return`; hints for `if x return y`, loops as in C and names that a module does not have;
tests/fuzz/long.sh; files with a byte order mark or line ends of Windows are read everywhere.
**Repaired:** a range with more numbers than there is memory for is a SystemError.Limit; a program nested too deeply is told with its file and line; 4,000 `? :` behind each other become JavaScript in 0.26 s (124 s);
`omg --build prog.omg prog.omg` refuses to go over its source; `omg --check` took `v.y ?? "x"` for a mistake.
**BACKLOG:** L56 and L78 are done. New: files imported in both branches of an `if`, each importing the next in the same way, multiply the program (ADR 108; 18 files deep make 126 MB of bytecode; no known program does it).

**Step 4 (step-4). Added:** generators (ADR 84), std/tasks and what waits in tasks (ADR 76), `{[key]: value}`, interfaces and `is` with a type (ADR 75), files that are open can be replaced on Windows, long paths there.
**Better:** `omg --check` of programs with dicts that hold each other took 52 s and takes 0.13 s. A small program grew from 46,448 to 50,944 bytes.

The lines for the stacks above are in language-stacks.md.
