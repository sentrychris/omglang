# Finding and repairing mistakes in the language (L53)

State of 2026-12-30, 02:30 UTC. Everything found so far is repaired, apart from the open points below.
The last nine commits are finished and tested on Linux, **not joined with the rest of the language yet**.

## Where it is

- Branch `claude/project-thread-pchjq3` on GitHub. To be joined: the nine commits **`628b2f81..bcd51e91`**, linear, without `bin/`.
- They stand on `628b2f81`, the head of `claude/project-thread-d51aev` ("stack-8", all that waits for the language).
- The two commits after them are not for main: `26fb0dd0` holds scripts in `handoff-tools/compiler-mistakes` (with a README),
  and the last one only keeps an earlier state reachable.
- To join: `git cherry-pick 628b2f81..bcd51e91`, `scripts/build.sh` twice, `bin/` in a commit of its own.
- The fourteen sets of repairs from before are in stack-8 already: wrong results of one back end beside the others, programs that did
  not build, memory that a caught error kept, errors that named the wrong thing, `omg --fmt`, the interactive mode, and the fuzzer itself.

| Commit | What it does |
| --- | --- |
| `156a1f6a` | `sleep_ms(0)` in a task lets the others go on (all back ends, spec) |
| `2c69af15` | A time limit ends a task that only pauses, too |
| `2eab38c2` | A `CancelledError` that nobody asked for is not lost |
| `9dbc8b8a` | A very long time to wait holds nobody up |
| `0c87b1ce` | A sleep is not ended early by another task |
| `0be28e80` | Who asks a channel `more()` need not take the value |
| `5dd5f2bd` | `send()` returns when the value was taken |
| `aab98f54` | The reference interpreter of the fuzzer knows tasks |
| `bcd51e91` | `tests/fuzz/tasks.omg`: random programs of tasks, with the rules they must keep in `tasks_rules.txt` |

## What passed, on stack-8 with these commits, Linux x86-64

- `spec`, `manual`, `docs`, `builtins`: 174 of 174. `process`, `http`: 182 of 182. `fuzz`: 23 of 23.
- The conformance case for tasks: the same output from machine code, checked memory, `--vm`, JavaScript, and C with the address
  and undefined sanitizers. As an ARM program in QEMU on an older base only.
- 440 random programs of tasks (400 with checked memory, 40 on `--vm` and as JavaScript), and 1,676 on an older base: no rule broken.
- Ten mistakes put into `std/tasks` on purpose: 60 programs find eight of them, 300 find all ten.
- **Not run on stack-8:** the whole `conformance` suite, `memory`, `sanitize`, `types`, `lsp`. On the older base `memory` passed, and `conformance` with the first four commits.
  Nothing here has run on real Windows, macOS or ARM.

## How mistakes are found

1. **The fuzzer**, `tests/fuzz` (README there): random programs, a reference interpreter that says what they must print, and every way to
   run them against it. `fuzz programs --ways built,js,vm,c,arm,check,fmt --seed N --count N`; `corpus` runs the conformance cases through
   the reference; `shrink` makes a failing program small.
2. **Every new piece of syntax gets its own kind of programs.** That found something nearly every time; more of the old programs hardly
   ever did. Teach `reference.omg` the feature, then write a generator beside `typed.omg`, `coroutines.omg`, `imports.omg`, `tasks.omg`.
   Where the reference cannot follow, compare two forms that mean the same (`match` beside `if`), or keep a small model in Python.
3. **Checked memory**: `cp -r bin DIR; bash tests/memory/apply.sh DIR/x64`. Exit code 99 is a value lost or freed twice.
   Through C: `--cc "gcc -O0 -w -fsanitize=address"`, with `ASAN_OPTIONS=detect_leaks=0` when there are coroutines.
4. **Mistakes planted on purpose** (`tests/fuzz/mistakes.txt`) say whether the programs would notice anything at all.
5. Real programs of the repository changed a little, examples of the documentation run in every way, and the compiler compiled in a
   changed form, which has to give the same `omg`.

Good places to look: what the compiler or a runtime notes for later (change the order of imports, change a class while the program runs,
compile two programs in one process), names called like nodes of the syntax tree (`block`, `try`), and errors on the way through C.

Traps: remove `DIR` before `cp -r bin DIR`, or the old compiler is tested. Look for "Error" in the output of `build.sh`, not at its last
line. One worktree for each suite. Random programs must not depend on the clock. JavaScript differs in the last digit of `sin`, `cos`, `tan`
and `**`, which is documented.

## Known and open

- **`match` with tests in its cases (ADR 87)**, on the branch of the language features, half examined: 243 random programs, 84,564 runs,
  each `match` beside the same as `if`; no difference in machine code with checked memory, `--vm`, JavaScript and after `--fmt`.
  Not run through C. **`--check` does not always say the same of both forms**: mostly the `if` form says more, but seeds 53/10
  and 58/3 are complaints about the `match` form alone, and nobody has looked at whether they are right (`match/chk.py`).
- Not attacked yet: patterns and enums (the later steps of ADR 87), type parameters, big integers (ADR 89), `std/decimal`, and running
  out of memory inside `finally`, coroutines and C libraries (ADR 129).
- The random programs of tasks leave out `serve()`, sockets, processes and `fork()`.
- `console_test (VM)`, "more than fits into the pipe between", fails when other suites run beside it: its limit is 20 s. Alone it passed 4 of 4.
- `docs/production.md` wants a number of random programs without a difference, counted on the state that is released. Not done.
- Noted on the first day and not looked at again: `--emit-js` takes 2.5 s for 1,000 `? :` in a row and grows with the third power.
- Never tried: random programs on Windows and macOS, runs of many hours, the generated JavaScript in Firefox and Safari.

## Next step

1. Join the nine commits, build, run `tests/run.sh conformance memory fuzz process`.
2. Look at the two complaints of `--check` about `match`, then run `match/many.sh` with `c`.
3. Write programs for patterns and type parameters before those reach main.
