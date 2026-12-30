# Tests and GitHub's machines

State of 30 December 2026, 02:45 UTC. Pull requests 214 and 215 are on `main`.
Decisions: [ADR 57](../../adr/0057-files-are-tested-once.md) (files are tested once),
[ADR 94](../../adr/0094-the-language-is-tested-first.md) (a change to the language is tested first with what it can break).

## How it works

- **`tests/run.sh language | programs | everything | SUITE...`**; `--list`, `--part K/N`, `--group`. `BESIDE` suites run side by side, `ALONE` suites after them. A new suite goes into one of these, a suite for a program also into
  `PROGRAMS`, and into `tests/seconds.txt` if it takes more than ten seconds (this file shares suites among machines).
- `OMG_TEST_LONG=2` shows each check that took two seconds, `OMG_TEST_TIMES=FILE` all suites.
- `conformance`, `builtins`, `ffi` and `regression` call the C compiler with `-O0`. `OMG_TEST_C=full` keeps `-O3`; CI does that on Linux x86-64 and macOS on ARM.
- **`ci.yml` asks `scripts/ci-systems.sh` what to run**, by the names of the changed files:
  - `language` (only src/, bin/, std/, docs/, examples/, tests of the language, omg-lsp, omg-pkg): the language's suites on Linux, Windows, ARM and macOS, programs on Linux only, OMG OS starts. The rest runs on main right after the merge.
  - `some`: only pages, or only OMG OS. `all`: everything else, also workflows, `tests/run.sh`, `tests/lib.sh`, `scripts/ci-*`. So keep those out of a pull request for the language.
  - The owner allowed `language` on 29 December 2026 and nothing looser. If main turns red after such a merge, the repair goes before every other merge. **No pull request has gone this way yet**; none has turned main red.
- A run that passes leaves an artifact `tested-LEVEL-TREE`. The same files are not tested again, also not on main after the merge. `release.yml` refuses a tag without a green full run of its commit.
- `again.yml` starts jobs again that got no machine ("not acquired by Runner": there was no Mac; nothing failed).

## Trying a branch on Windows, ARM or macOS, without a pull request

Push it, then:

```sh
scripts/try.sh conformance ffi                 # Windows and Linux on ARM
scripts/try.sh --on "windows" kinds            # linux, windows, windows-arm, arm, intel-mac, mac
scripts/try.sh --read [RUN]                    # how far it is, and what failed
```

- The workflow is taken from `main`; `OMG_TRY_REF=BRANCH` takes it from another branch. `try.sh`, `ci-try.sh` and `try.yml` belong together. Newer ones than main's (several lines, Windows starts at once) are on the branch below. There, until they are on main:
  `OMG_TRY_REF=claude/project-thread-z7b0ji scripts/try.sh ...`
- GitHub gives 20 machines at a time, at most 5 Macs, all free for a public repository (labels with `-large` cost money). Tries wait in lines by themselves. Intel Macs come in minutes, `mac` can take an hour. Ask for the suites you need, not for all.
- For ARM and Macs the first job checks out the *head* of the branch a little later: do not push again until it is done.
- A file `hold` beside `try.sh` ("SECONDS-SINCE-1970 why") holds tries back until then, while something urgent needs the machines; `--now` asks all the same.
- `scripts/wine.sh PROGRAM.exe` (on the branch below) runs a Windows program on Linux under Wine. It is no real Windows.

## Open work

**Branch `claude/project-thread-z7b0ji`, head `486fe59f7`, base `claude/project-thread-d51aev` = `b12af757f`** (the state of the language that waits, see language-stacks.md). Four commits; src/ is as in the base, and its bin/ fits:

| Commit | What |
| --- | --- |
| `528612d37` | `syntax` starts 2,500 programs in place of 7,800 |
| `e260b7496` | `tests/seconds.txt`: how long the suites take now |
| `206ecabfb` | gcc on Windows reads the system's headers once (`quick.h.gch`) |
| `486fe59f7` | `scripts/wine.sh` |

`syntax` and `scripts` pass there on Linux (422 checks). What came before them is in the base already: `tests/run_many.omg` starts hundreds of programs from one OMG program (starting one from bash on Windows takes 0.2 to 0.7 s), and
`tests/quick.h` with `$QUICK_C_FLAGS` keeps `gcc -O0` from translating 680 procs that nobody calls.

Measured: `conformance` on Windows 208 s in place of 627, `cycles` and `memory` 121 s together (their two longest checks took 258 and 154 s); `conformance` on Linux 78 s in place of 119.

## Tested, and not

- The first three of the four commits ran on GitHub's Windows on an older base (run 52646841138: conformance, cycles, builtins, regression, ffi, syntax, fuzz): 21 of 2,069 checks failed, all with causes known before: kinds of errors of files
  (`new_file`, `system_errors`), five programs through C (`files_save`, `folder`, `no_name`, `stdlib_regex` and those two), the shared library in `ffi` (`SystemError.NotFound`), and `fuzz`, which did not know ADR 107 and 108 yet.
  Whether the base's repairs end them has not been tried on Windows.
- **`quick.h.gch` breaks nothing there, but no gain is proven, and the log does not say whether gcc took it:** conformance took 239 s and regression 268 s in that run, 208 and 161 s in the run without it, which had other suites beside them. Compare once with the same suites, and drop the commit if
  nothing is gained.
- ARM: conformance, types, cycles, memory, builtins, regression passed with the first five commits (now in the base). Not with the four above.
- macOS: nothing of `run_many` and `quick.h` has run there. `kinds` has not run on an Intel Mac.
- Windows on ARM and Intel Macs are only in `try.yml`, not in `ci.yml`.

## Tests that fail by chance or on one system

- Twenty failed tries of 29 December were read: none had failed by chance. Look for a cause first; a check that fails every time on one system is not slow.
- *Cause not found:* `mail`, "somebody at the window", on ARM: once (36 runs elsewhere passed). Windows part 1/3 of pull request 214's first run never ended; since then a suite that stands still for 15 minutes is ended and named
  (in the base above, not on main).
- *Windows:* `kill PID; wait PID` sometimes never ends: use `stop_program` of `tests/lib.sh`. In `PATH` use `in_path`. A folder has a short and a long name (`RUNNER~1`).
- *macOS:* bash 3.2 has no `wait -n` (use `wait_for_one`) and no extglob in `[[ ]]`; shared memory is 4 MB for all, 8 pieces each. `od -c` puts other spaces: use `-tx1`.
- *Linux on GitHub:* tests run as an ordinary user, SIGPIPE is ignored, `mkdir` is not atomic (claim names with `set -C`), fonts are others (`OMG_FONTS=tools/draw/fonts`), machines differ by a factor of two. Count silence, not total time.
- *Desktop and QEMU:* wait for what is there after a key, never for what was there before it. Five keys a second. When the computer stands still for 0.3 s, QEMU's USB leaves packets out: such parts run alone and get three tries.
- *Your own computer:* after `git checkout` of another base build twice (`scripts/build.sh && scripts/build.sh`), or dozens of checks fail because bin/ is older than std/. Do not edit `tests/run.sh` while it runs. Read logs with `grep -a`.
- `kill`, ports, clocks and kernel states: look until it is so, for some seconds. Ports for tests: 10000 to 32767.

## Next steps

1. When the base goes to main, take the four commits with it. They change `tests/run.sh` and `tests/lib.sh`, so that pull request runs everything.
2. Before that, one try each: `scripts/try.sh --on "windows arm" language`, then `--on intel-mac conformance cycles memory kinds`.
3. Watch the first pull request that runs `language` only, and the full run on main after it.
4. Later: Windows on ARM and an Intel Mac in `ci.yml`; `driver` (151 s), `spec` (290 s) and `process` (286 s) are the slowest suites on Windows now.
