# Building programs through C, faster (L24 of the backlog, ADR 127)

State of 2026-12-30, 02:30 UTC. Finished and tested on Linux, **not joined with the rest of the language yet**.

## Where it is

- Branch `claude/project-thread-3tb750` on GitHub. What is to be joined are the eight commits **`628b2f81..d926ff3c`**, linear, without `bin/`.
- They stand on `628b2f81`, the head of `claude/project-thread-d51aev` when this was written ("stack-8", all that waits for the language).
- The last commit of the branch only keeps an earlier state reachable and changes no file. Leave it out:
  `git cherry-pick 628b2f81..d926ff3c`, or `git rebase --onto NEWBASE 628b2f81 d926ff3c`.
- After joining: `scripts/build.sh` twice, and `bin/` in a commit of its own.

| Commit | What it does |
| --- | --- |
| `549990e4` | An operation looks at a variable's value where it is, with no count to add and take back |
| `01035327` | A proc with a `try` is two functions, so the one that works has no `setjmp`; closures have typed variables |
| `968b5a53` | Lists and dicts of constants are data; the top level has typed variables |
| `7f1332dc` | Calls take fewer steps; one counter for the frames of a traceback instead of two |
| `c4b5dd00` | Classes, procs and constants of the top level are data too |
| `e789d0be` | gcc works on one program with all processors (`-flto=auto`), from 700,000 bytes of C on, where a small program shows first that it can. Not on Windows, not with `-O0` |
| `62725130` | The manual and ADR 127 |
| `d926ff3c` | What is made from a table says its line when no memory is left |

## What it brings

gcc 13 `-O3`, 4 processors:

| Program | Before | Now | Measured on |
| --- | --- | --- | --- |
| `tests/work/keep.omg` (260 lines, on `claude/project-thread-5erojj`) | 47 s | 8.7 s (20.8 s with one processor) | an older base |
| `examples/flashcards.omg` | 26 s | 4.6 s | the state before `stack-8` |
| `src/omg.omg` | 785 s, with another compilation beside it | 84 to 93 s (343 s with one processor on the older base) | both |

Programs built this way are not slower: the 14 in `benchmarks/runtime` take 92 % of the time of before on average, none more than 2 % longer
(measured on the state before `stack-8`). None of these times was measured again on `stack-8`.

## What passed, on `stack-8` with these commits, Linux x86-64

- `memory`, `cycles`, `builtins`, `regression`, `kinds`, `parity`, `ffi`, `driver`: all but one check. `sanitize`: 271 of 271.
- All 202 conformance cases built through C with clang `-O3`.
- `conformance`: 2,077 of 2,080.
- `fuzz`, `spec`, `docs`, `manual`, `fmt` and `bench` pass. `types` has two failures, `syntax` one, and `lsp` does not build.
- C was built with `-O0 -DOMG_CHECK_FRAMES` there, which ends a program whose count of frames does not come out even.

**What failed there does not come from these commits:**
- `conformance`: the traceback of `generator_deep` lacks two lines in machine code (three ways). Through C it is right. The same number of lines comes out without these commits.
- `driver`: `--doc` looks for an older headline of `std/crypto`.
- `types`: `std/yaml.omg` lines 558 and 1079, "can end without a return" (the same without these commits), and `tests/types/generators.omg`
  (not looked at further; `--check` does not go through the C back end).
- `syntax`: hints name `crypto.hash`, `crypto.hmac`, `io` and `text`, which the library does not have under these names.
- `lsp`: `tools/lsp/analysis.omg` line 1088 calls `allocate` with two values where it takes three, so the language server does not build (the same without these commits).

On the state before `stack-8` all 25 suites for the language passed, with all 159 cases of then at `-O3` with gcc and clang, and six suites on Linux on ARM.

## Not tested, or open

- **Windows, ARM and macOS with `stack-8`: not run.** `scripts/try.sh` does that.
- **Windows, the state before `stack-8`: 19 of 2,055 checks failed.** Most are kinds of file errors, which later commits of the stack are about; that they are gone has not been checked.
  Two have not been explained, and nobody has looked if they fail without these commits:
  `stdlib_regex` through C stops before its last four lines, and the suite `ffi` fails at "compiled C shared library".
- **Mac with Intel, the state before `stack-8`: 3 of 402 failed,** and `conformance` was ended after 1,500 seconds. `no_room` was ended by the system in machine code and in the interpreter;
  the test of coroutines in `cycles` was not built through C. `70990111`, which is in the stack, is about building such programs on macOS.
- Not run on `stack-8`: gcc `-O3` over all cases, the seven programs of `tests/work` through C (72 of 72 on an older base).
- `-flto=auto` was tried with gcc 13 on Linux only. clang gets no such option.
- `scripts/release.sh`, `scripts/check-release.sh` and `scripts/install.sh` still say `cc -O3 -w omg.c`. With gcc, `-flto=auto` would make that several times faster.
- Several C files for one program would help clang as well. Not begun; ADR 127 says what stands against it.

## Traps

- The time of gcc grows faster than the length of one function. Measure lines and branches of the largest functions, not of the file. `-O2` takes as long as `-O3`.
- A new kind of slot in `emit_body_fast` has to say in `val_of`, `drop_of` and `mat_to_val` who holds the value.
- What the top level does to make a proc or class, and cannot fail, belongs into `setup_runs` as well, or it is written out as C again.
- The number of arguments of a call also carries which names they have: `be.arg_count(said)` in the compiler, `said & 65535` in `omg_rt.h`.
- All ends for want of memory go through `omg_no_memory()`. Three in the stack still use `fprintf` and `exit` (lines 4003, 4847 and 11976 of `omg_rt.h`), one of them in `omg_bound_call()`.
- Compare speed only between two toolchains with the same `std/`: SHA-256 was written in OMG before and is a builtin now, which looks like a gain of eight times.
- `omg` built through C builds through C itself unless `--target linux-x64` is given.

## Next step

1. Run `scripts/try.sh conformance ffi cycles` for Windows on the joined state, and look at `stdlib_regex` and `ffi` there. If they fail, try the same without these eight commits.
2. Join the commits, rebuild `bin/`, and note in the records: L24 is done. For the changelog: "Programs are built through C several times faster."
