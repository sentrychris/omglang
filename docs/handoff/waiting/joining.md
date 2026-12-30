# The last joined branches: pull request 218, and the language's steps 2 and 3

State of 30 December 2026, 02:45 UTC. Finished work of many threads was joined here into branches that go to `main` one after the other. Pull requests 214 and 215 are on
`main` (`be2ef4775`). What waits, in the order in which it goes to `main`:

| | Head | Base | Commits | State |
| --- | --- | --- | --- | --- |
| [Pull request 218](https://github.com/sentrychris/omglang/pull/218): the last of OMG OS, the browser and the programs | `bd1f8f538`, branch `claude/project-thread-abcpic` | `be2ef4775` (`main`) | 99 | its second run on GitHub began at 02:36 UTC |
| Step 2 of the language | `8f657bc61`, branch `claude/language-step-2-179859856613211` | `bd1f8f538` (218) | 100 | no pull request yet |
| Step 3 of the language | `5ceb09a2b`, branch `claude/language-step-3-179859856613211` | `8f657bc61` (step 2) | 39 | no pull request yet |
| Step 4 and all that waits above it | [language-integration.md](language-integration.md), [language-stacks.md](language-stacks.md) | an older state of step 3 | | not tested as a whole |

In every branch `bin/` is what the source gives, byte for byte (`scripts/check-bin.sh --since BASE`). GitHub refuses to merge more than 100 commits by rebase, so none of them may grow.

`claude/joined-step-2-17985920981467` is an older copy of step 2.

**When one is merged, its commits get new ids.** The next one follows with `git rebase --onto NEWMAIN OLDBASE BRANCH`; no file changes by that. The same files are not tested twice
(ADR 57), so such a rebase is green in minutes.

## Pull request 218

- **What it holds** stands in its description: word processor, spreadsheet, calendar, OMG Code, `ocr`, Bluetooth, disks of Macs, frames and limits of the browser, films. `src/`, `std/` and `bin/` are not changed.
- **Passed on Linux:** all suites of programs and of OMG OS (in QEMU). **First run on GitHub** (`f0ff04c2d`): 26 jobs green, 7 red. The last commit, "tests: what failed on GitHub's machines before the last
  of OMG OS went to main", repairs all of it but one point. Tried again on Linux: `bluetooth` as an ordinary user 106 of 106, `os-net` 1,396 of 1,396, `scripts`, the changed browser pages.
- **Not explained:** suite `documents` on Windows, "places, ways, ... a random user". It failed once in one run. The window that it shows is probably that of the random user (`tests/documents/documents_test.omg`,
  `test_random`), whose steps depend on how fast the reader beside it answers. With the same seed (700 steps, seed 7) it passed six times beside each other on Linux and once under Wine. The first line
  of the message was cut off; the suite prints it now. If it is red again, begin with that line.
- **Next step:** merge it when every check is green. Then the last commit is the final OMG OS: the installer image and the handheld's image are to be built from it. The handheld's kernel has
  changed, so its card has to be written once more.
- **Nobody has tried** a real Bluetooth adapter or device, a Wi-Fi card newer than Intel's 9461, a disk of a Mac that is in use, or a real scanner.

## Step 2 of the language

- **What it holds:** operators for classes (ADR 80), types of fields (ADR 75, step 2), kinds of errors of the system (ADR 93), coroutines below tasks and generators (ADR 76, step 1), `omg --test` for procs
  (ADR 99), `omg --cover` (ADR 100), installers and packages, Windows on ARM, `docs/spec`, `docs/production.md`. Changelog, status and backlog are written.
- **Read** by three readers besides the authors; the nine points that they called necessary are repaired.
- **Passed on Linux** (x86-64), some of it a few commits before the head: 37 suites of the language, 67 programs, and of OMG OS `os-check`, `os-self`, `os-system`, `os-arm`, `os-processors` and the parts of `os-boot`
  that depend on the toolchain. On the head without its last word: `conformance`, `builtins`, `ui`, `ffi`, `docs`, `syntax`, `reader`, `calendar`.
- **Not run on it:** `os-install`, `os-net`, `os-unix`, `os-backup`, `os-ssh`, `os-sticks`, `os-stick`; `os-develop` since its repair (the authors ran it: 12 of 12); macOS.
- **On GitHub** an older state (`deae0c020`, run 52646480559): Linux on ARM green. **Windows: 32 checks red.** What became of them:

  | Red on Windows | State |
  | --- | --- |
  | `new_file`, `system_errors`, `files_save`, `folder`, `no_name`, on several ways, and "compiled C shared library" in `ffi` | kinds of errors. Repaired in "Windows: what is not there is NotFound, and other kinds as everywhere". **Not run on Windows since** |
  | `--cover`, four checks: long paths instead of names | probably the short name of the temporary folder, repaired in `tests/lib.sh`. Not run since |
  | "bash can run each line of conformance" | a line that a merge had left, taken out |
  | `console_test` through C, after "a program that is not there" | **open** |
  | lldb with programs for macOS, six checks: it prints nothing | **open**; perhaps lldb on Windows cannot do it, then the check belongs on Linux and macOS only |
  | `stdlib_regex` through C: the last four lines are missing | **open** |

- **Next step:** `scripts/try.sh --on windows` on its branch, repair the open points, then a pull request on `main`. It touches programs in `tools/`, so GitHub runs everything.
- What can break a program is in the changelog under "Unreleased".

## Step 3 of the language

- **What it holds:** texts in lists are shown in quotes (ADR 103), `omg --fmt` writes one style (ADR 104), a wrong number of values for a class is an error before the program runs (ADR 107), `--check` tells when a result
  can be missing, ranges that are too long are an error that can be caught, hints. It is the integrator's "language-13" (`665de8651`) on the newest step 2, with a last pair of commits: the repairs of
  what two readers found, and `bin/`.
- **Passed on Linux:** `conformance` 1,659 of 1,659, `types`, `fmt`, `driver`, `debugger`, `lsp`, `builtins`. The integrator ran the other suites of the language and 68 programs on `665de8651`. **Nothing on Windows, ARM or macOS.**
- **Written, not done:** the changelog has its entries, but `STATUS.md` and `BACKLOG.md` do not: L78 is done, so is L56 (large programs on macOS, commit `8f1e92c51`; strike it out). A new small item for the
  backlog: files that are imported in both branches of an `if`, each importing the next one in the same way, multiply the program (18 files deep: 126 MB of bytecode).
- **Without a test of its own:** the repair of `omg-lsp` for texts over several lines in files with line ends of Windows (`tools/lsp/answers.omg`, `line_edits`), `omg --build a.omg /dev/stdout | ...`, and `--fmt` with a
  link that leads back. The last two were tried by hand.

### Known, and left

- `omg --check` still says "can end without a return" where no one can get: a static method that always raises, `if true { return x }`, `loop 1 == 1`.
- A long range that is kept as a list is slower: 100 million numbers took 0.65 s and take 1.48 s, as JavaScript 3.2 s and 9.6 s.
- The error of a range that is too long names `list_repeat` and half of the length.
- `omg --fmt`: when it is killed between emptying a file and writing it, the file is empty (`rewrite` in `src/omg.omg`). Writing beside it and renaming, with the rights kept, would repair that. A link `*.omg`
  that leads nowhere stops the whole folder.
- `omg --build` protects the program itself from being overwritten, but not a module that it imports.

### Next step

1. Pull request on `main` after step 2.
2. Step 4 (`886f2a24c`) stands on `665de8651`. Bring it here with `git rebase --onto 5ceb09a2b 665de8651 886f2a24c`. The Windows repairs of step 2 come from there, so commits with the same content are left out or have to be
   skipped. For `bin/` take either side, run `scripts/build.sh` until the bytes repeat, and check.

## Rules that cost time to learn

- One push to a pull request starts about 30 machines. Collect all repairs, then push once.
- Read a branch before joining it, and try it with somebody else's programs: most faults were found by readers and not by the authors' tests.
- A suite that is green as root can fail for an ordinary user; run `bluetooth`, `files` and `packages` once with `setpriv --reuid=65534 --regid=65534 --clear-groups`.
- Under load a limit of time in a test is wrong sooner or later. Wait for what should happen, not for a number of seconds.
- `git rebase` changes files for a moment even when nothing differs at the end. Do not rebase in a folder where a suite runs; use a second worktree.
