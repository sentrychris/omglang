# Rules of the language, promises about stability, memory that runs out (L68)

State of 2026-12-30, 02:30 UTC. The rules are finished and joined with the language. The work on memory that runs out (ADR 129) is **half finished and not joined**.

## Where it is

- Branch `claude/project-thread-b88h5f` on GitHub. Its files are the finished work on its older base, without a new `bin/`.
- The finished work (called `numbers-19`) is already in `claude/project-thread-d51aev`, the branch with all that waits for the language ("stack-8"). Take it from there.
- Three small commits came later. Pick them from this branch if they are missing: `5c8db23ce` (docs: a proc called raise or panic),
  `e9115c5ed` (what tests/os-boot expects since ADR 93 and 103), `8976bd508` (docs: omg-lsp on macOS).
- `handoff/patches/` on this branch holds two patches that are **not applied**:
  - `memory-2-on-c1ab83dde.patch`: ADR 129. `git checkout c1ab83dde` (it is in `claude/project-thread-47h38w`), then `git am`. That was tried and works.
  - `security-1.patch`: `SECURITY.md`. Apply it only when private vulnerability reporting is switched on in the repository's settings (it was off at 02:25 UTC), because the file sends people there.

## What is done

- `docs/spec/`: the rules, each with a name and an example. The suite `spec` runs each example on the interpreter, in machine code, through C and as JavaScript.
- `docs/production.md`: what production grade means, where OMG stands, the gaps in order, and what should change before 1.0.
- ADR 83 (what stays), 93 (kinds of errors with parts), 103 and 115 (how values are shown), 105 (own names go before builtins), 106 (what became an error), 116 (`alloc` in separate blocks).
- `tests/kept` (programs and names of older releases go on working) and `tests/long` (a server under load, and memory, disk and connections that end).
- When 1.0 comes, and for how long older versions get repairs, is for the owner of the project to decide.

## ADR 129: what works in the patch

When no memory is left, a program in machine code or on the interpreter gets `SystemError.Limit`. It can catch that and go on. 1 MiB is kept aside for this.
What fails half way (a list, dict, object, text, coroutine, file or folder) leaves nothing behind.

All of this ran on Linux x86-64 only:

| Check | Result |
| --- | --- |
| A program that uses up 400 MB in eight ways, three rounds: in memory, on the interpreter, built | 24 of 24 errors caught in each |
| 58 pieces of work, each request for memory refused once, with two sizes of blocks (`tests/memory/refused.omg`) | nothing wrong |
| 158 of the language's tests with single requests refused, 11 choices, both sizes | no crash, nothing lost |
| `conformance` | 1 of 1,651 fails: `tests/places/memory.omg` still expects "out of memory" |
| `memory cycles regression` | 2 of 114 fail, see below |

The two failures:
- "159 programs of the language's tests, built" names `time_set`. The checked runtime in `tests/memory/checked.omg` uses this builtin to say which request to refuse, so the test of `time_set` cannot pass there.
  That is my reading; nobody has confirmed it. Use another way in, or leave that program out.
- "and what coroutines hold (VM)": `at_once: kept 16712 KB`. **Not looked into.** It may be a real fault of the patch.

## Untested or missing

- **C and JavaScript: nothing is written.** In C the program still ends with "out of memory".
- Not run on the patch: `kept`, `long`, `builtins`, `sanitize`, the compiler itself with refused requests, Windows, ARM and macOS (their runtime files are changed, too).
- Speed, start time and memory were not measured.
- Not adapted: `tests/places/memory.omg` and its `compare.omg`, `tests/long/limits.omg` ("takes all"), `[memory.out]` and `[memory.asked]` in `docs/spec/11-memory.md`,
  `docs/spec/13-differences.md`, `docs/production.md`, the row in `docs/adr/README.md`.
- `tests/memory/refused/` holds helpers with the paths of one machine. They belong into `tests/memory.sh` in a proper form.

Results of `numbers-19` elsewhere:
- Windows: 2,170 of 2,188 pass. The 18 failures belong to things that the later Windows work repairs, and to `stdlib_regex` through C.
- Intel Mac: 1,831 of 1,883. 45 of the failures are C without `_XOPEN_SOURCE`, repaired in later work. `local_test`, `confine_test` and `console_test` fail, too.
- OMG OS suites on Linux: 7 of 2,409 failed. Four expectations were out of date; they are corrected in `e9115c5ed` and passed when run again. "No line was waited for in vain" passed again as well.
  Still failing in our container: `used_two` (it counts page faults differently) and a test that needs the headers of an ARM compiler.
  `ulinux`, "a child waits for it", failed once in a later run under load and was not looked into.

## Traps

- A change to the runtime needs `omg` built twice before testing. `bin/` goes in a commit of its own.
- The patch stands on an older form of ADR 110. The finished one changed the same procs in `core.omg` and `omg_rt.h`, so expect conflicts there.
- In `core.omg` a proc ending in `_try` returns 0 when there is no memory; the one without raises. Whoever has half built something calls `_try`, tidies up and then raises.
- An error must need no memory of its own: `rt_calls` and `rt_trail` lie in the first block for this reason.
- `tests/memory/often.awk` finds places in `core.omg` by their text. A changed line there breaks `cycles`.
- Never rebuild or check out `bin/` in a folder where tests are running.
- Start tests about signals in the foreground: with `&` in a shell, Ctrl-C is ignored and they fail.
- Logs of tests count as binary for `grep`: use `grep -a`.

## Next step

1. Put the patch on the newest state of the language, build twice, and look at `at_once` in the test of coroutines.
2. Write the C part in `src/runtime/omg_rt.h`. Plan: keep one block aside; when `malloc` fails for something small, free that block, remember it, and raise at the next safe place
   (`OMG_STACK_CHECK`, `OMG_MAY_SEARCH`, operations on texts); raise at once for large requests where nothing is half done. `omg_nodes_grow`, `omg_frames_more`, `omg_err_put` and `omg_block_open` must not raise in the middle.
3. JavaScript: a text or list that is too long becomes `SystemError.Limit`.
4. Then the rules, the expectations, the measurements and the other systems.

Also open: about 35 parameters in `std/` should get better names before 1.0, because they stay from then on (ADR 86). The script is `rename_parameters.py`, printed at the end of [std-library-records.md](std-library-records.md) in this folder; run it in one commit when the work on `std/` is joined.
