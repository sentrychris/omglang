# What waits on branches

State of 30 December 2026, 03:00 UTC, when all work stopped and the project was handed over. About thirty agents had been
working on the language at once. Each pushed what it had and wrote a page: what is there, what was tested and
what was not, what is broken, what comes next. **Everything here is on GitHub, and none of it is on `main`,** unless a page
says so. The pages of the [parts](../README.md) describe `main`; these describe what is not there yet.

The pages were written between 02:25 and 02:50 UTC, each by whoever did the work, and they were not checked by somebody
else. Where two pages differ about a commit, believe git.

## How the branches fit together

```text
main  be2ef4775   0.3.1, and pull requests 214 and 215
 |
 +- pull request 218   bd1f8f538    99 commits   the last of OMG OS, the browser and the programs
     |
     +- step 2         8f657bc61   100 commits   language: operators, types of fields, omg --cover, the specification
         |
         +- step 3     5ceb09a2b    39 commits   language: one style for omg --fmt, texts in lists in quotes, hints
                                                 (language-13 = 665de8651 is the same on an older step 2)
             .
             . the same work again, joined further on older commits
             .
             step 4        886f2a24c    78 commits on language-13: generators, tasks, defer, interfaces
             language-14   e06b63b92    nearly the same files as step 4, on older commits. The stacks stand on this one
             stack-8       628b2f819    on that: the standard library with HTTP and TLS, stricter rules
             stack-9       b12af757f    on that: cases, curves and RSA, mail, tar
             the newest    b887db070    on that: 4 commits and a fresh bin/
                 |
                 +- about fifteen branches with one subject each, most of them on stack-8 (the table below)
```

**`b887db070` is the newest state of the whole project in one place.** It has all that pull request 218 and steps 2 and 3
have, but for a handful of late repairs (compared by the subjects of the commits: the last three of 218, the newest pair of
step 3, "Windows: what is not there is NotFound", and "An action for GitHub that puts omg on the PATH"). Its `bin/` was
checked byte for byte. No whole suite has run on it.

## What to do, in order of value

1. **[Pull request 218](https://github.com/sentrychris/omglang/pull/218)** ([joining.md](joining.md)). It **was left
   open**: at 02:52 UTC 25 of the 31 jobs of its second run on GitHub (`bd1f8f538`) were green, none was red, and six (Macs, Linux,
   one on Windows) had not ended. What it lacks: `git rebase` on `main`, which has these pages since, a run that is green on that version, and
   then the merge. Take "waits: " out of its title. One failure on Windows in the first run is not explained. Everything else stands on it.
2. **Step 2, then step 3** ([joining.md](joining.md)), each as a pull request of its own. For step 2 look at Windows first:
   three checks are open there.
3. **Step 4 and the stacks** ([language-integration.md](language-integration.md), [language-stacks.md](language-stacks.md)). Run the
   suites of the language on `b887db070` and repair what they show, then bring it to `main` in pieces of at most 100
   commits. The pages name the places to cut, and what is known to be wrong. What users get from it: generators, tasks,
   named arguments, HTTP, TLS, WebSockets, mail, YAML, decimals and more in `std/`.
4. **The review of HTTPS** ([https-review.md](https-review.md)). Handlers of `std/http` that may wait
   ([http-and-tls.md](http-and-tls.md)) are the thing that programs at work miss most, and they must not be released
   before the repairs 4 to 15 are checked.
5. **The branches of one subject**, most useful first: [concurrency.md](concurrency.md) (memory that servers keep is given back there),
   [errors-and-language-server.md](errors-and-language-server.md),
   [memory.md](memory.md), [cryptography.md](cryptography.md), [learning.md](learning.md),
   [building-through-c.md](building-through-c.md), [types.md](types.md), [speed.md](speed.md),
   [language-features.md](language-features.md), [equal-systems.md](equal-systems.md), [std-library.md](std-library.md),
   [logging-settings-decimals.md](logging-settings-decimals.md), [http2.md](http2.md), [ci-and-tests.md](ci-and-tests.md).
6. **What OMG lacks for production**, ranked by programs of the kind that people run at work: [production-gaps.md](production-gaps.md).
   It is the best list of what to do after all this is joined.
7. OMG OS, the browser and the programs rest since 29 December, by the owner's wish: [browser.md](browser.md), and the
   backlog. One exception, which the owner asked for that evening: [a code editor in OMG at the level of VS Code](code-editor.md).

If you would rather not take the steps one by one: the files of `b887db070` can go to `main` in one piece, at the price of
the history. **Not as they are:** that state lacks what is named above, it would put old versions of these pages back, and no suite has
run on it. So pick those commits on top, keep `main`'s documents, build `bin/` again and run every suite first. It is
the owner's choice, since the rule so far is a linear history of small commits.

## Never merge these as they are

- **The newest commit of most `claude/project-thread-...` branches is a knot**: a merge that only keeps older states
  reachable and changes no file. Take the commit that the table names. Git believes that all that hangs on a knot was
  merged already, so rebase or cherry-pick, and do not `git merge`.
- `claude/project-thread-fzynyf` (browser): **its newest commit must not be merged at all**; it would drop five lines of work
  without a word ([browser.md](browser.md)).
- `1fe20c4d1` on `claude/project-thread-hhhti3` **crashes a test**: a program can end in the middle ([speed.md](speed.md)).
- `2c9649486`, the last commit of `claude/project-thread-5ng7ki`: **`std/postgres` is unfinished**.
- `258a390e6`, third parent of the tip of `claude/project-thread-vbjbok`: **fails on a real Windows**.
- `4c32d743a` on `claude/project-thread-afch99`: `std/image`, only begun.
- `claude/project-thread-npzmbu` takes the smaller code editor of pull request 218 away, which has syntax colours and a debugger; the
  new one has neither yet ([code-editor.md](code-editor.md)).
- **`std/http`, `std/tls`, `std/websocket`, `std/fetch` and `std/crypto` must not be released** before the repairs of the review are checked.
- When you join: never merge `bin/`. Take one side, run `scripts/build.sh` until the bytes repeat, and commit `bin/` by itself.

## Every branch with work that is not on main

The column "Lacks" says how many of the commits are not in `b887db070` yet (compared by their subjects): once that state is on `main`,
these are what is left to bring there. Most branches also hold all of stack-8 (`628b2f819`), so their difference to `main` looks
huge. Linux means x86-64.

| Branch `claude/...` | Take | Lacks | What it holds | Tested | Not tested, or broken | Page |
| --- | --- | --- | --- | --- | --- | --- |
| `project-thread-abcpic` | `bd1f8f538` | the last 3 | Pull request 218: word processor, spreadsheet, calendar, code editor, reading scans, Bluetooth, disks of Macs, television films | All suites of programs and OMG OS on Linux; first run on GitHub 26 of 33 jobs, the rest repaired | The repairs on GitHub; real hardware | [joining](joining.md) |
| `language-step-2-179859856613211` | `8f657bc61` | 2 | Step 2 of the language | Linux: 37 suites, 67 programs. ARM (older state) | Windows: 32 checks were red, three have no repair. macOS | [joining](joining.md) |
| `language-step-3-179859856613211` | `5ceb09a2b` | the newest 4 | Step 3 of the language | Linux | Windows, ARM, macOS | [joining](joining.md) |
| `project-thread-19ak05` | `b887db070` |  | The newest state of the language with all steps and stacks | 206 test programs in two ways, `bin/` byte for byte | Every suite; every other system | [language-integration](language-integration.md) |
| `project-thread-d51aev` | `b12af757f` | none | Stack-9, below the one before | Its parts, on Linux | As a whole | [language-stacks](language-stacks.md) |
| `project-thread-vbjbok` | `1d1e2a241` | all 18 | Tasks: many connections, names looked up beside other work, `tasks.background()`, `workers.ready()` | `tasks_test` in all ways on Linux; most of it on ARM and Windows before a rebase | Whole suites on this state; three failures on an Intel Mac | [concurrency](concurrency.md) |
| `project-thread-pchjq3` | `628b2f819..bcd51e91` | none | Nine repairs in tasks, and random programs of tasks: joined, nothing to do | Linux | Windows, macOS | [compiler-mistakes](compiler-mistakes.md) |
| `project-thread-yryzwm` | `fefa441db`, and three commits to pick | ADR 133, `--cover` | A traceback keeps the line of `return f(x)` (ADR 133); formatter; `--cover` on Windows | Parts, on Linux | The change to `return` only in part | [errors-and-language-server](errors-and-language-server.md) |
| `project-thread-kesg8v` | commits in its page | none of the last three | The debugger in generators and tasks, tests on OMG OS | Linux; the first form on all systems | See the page | [debugger](debugger.md) |
| `project-thread-47h38w` | `628b2f819..8646f387b`, `23bf7a3a0` | all 5 | Values in circles are freed in steps of a few ms (ADR 110) | Windows and Linux, nearly all | One test fails 8 of 12 times on the interpreter; macOS | [memory](memory.md) |
| `project-thread-hhhti3` | up to `4ae23bcc8`, and `8e6d4ed4a` | all 5 | Small methods and objects without calls (ADR 132) | The first three commits, on three systems | `1fe20c4d1` is broken | [speed](speed.md) |
| `project-thread-3tb750` | `628b2f81..d926ff3c` | all 8 | Programs through C are built five times faster (ADR 127) | Linux | Windows, macOS | [building-through-c](building-through-c.md) |
| `project-thread-2meng9` | `628b2f819..c803175a8` | all 12 | Type parameters, `Generator<T>` | Linux | See the page | [types](types.md) |
| `project-thread-hc33qs` | `628b2f819..64b6e955c` | 4 of 9 (patterns) | Tests and conditions in `case` (finished, also in stack-9); patterns (ADR 87) | Parts | Patterns are half done, `enum` is not begun | [language-features](language-features.md) |
| `project-thread-b88h5f` | three commits, and `handoff/patches/` | 2 of 3, and the patch | The specification (in stack-8 already); memory that runs out can be caught (ADR 129), as a patch | Linux | Half done | [language-rules](language-rules.md) |
| `project-thread-3wuirn` | `628b2f81..9c858738` | all 7 | `--check` names lines that do nothing (ADR 126), recipes, better hints | Linux | Windows, macOS | [learning](learning.md) |
| `project-thread-ydlzhs` | only `tests/input/` | the tests | Tests of `std/` with broken and huge input; the repairs are in stack-8 | Linux, ARM, Windows | tar, zip, http | [library-input](library-input.md) |
| `project-thread-5ng7ki` | `628b2f819..f9e5fd42c` | 1 of 18, and postgres | `std/tar`, SQLite with tasks, repairs in `std/` | Linux, ARM | One repair for Windows; `std/postgres` is unfinished | [std-library](std-library.md), [records](std-library-records.md) |
| `project-thread-afch99` | `628b2f819..b08aa5c46` | 5 of 12 | `std/mail`, `std/smtp`, `std/charset`, YAML and decimals | Linux | See the page | [logging-settings-decimals](logging-settings-decimals.md) |
| `project-thread-j5kgmy` | `628b2f819..ac4dbd42e` | 16 of 20 | HTTP server whose handlers may wait (ADR 122), repairs after the review | Linux; the older part on Windows, ARM, macOS | ADR 122 on other systems; the check of the repairs | [http-and-tls](http-and-tls.md) |
| `project-thread-gqqul5` | the last 20 commits | 6 of 20 (keys, jwt) | `std/keys`, `std/jwt` (ADR 131), curves and RSA (in stack-9 already) | Linux, partly ARM in QEMU | Windows, macOS; a review from outside | [cryptography](cryptography.md) |
| `project-thread-q6z2r8` | the last 7 commits | all 7 | HTTP/2 (ADR 125), switched off by default | Linux, before the last commit | One known fault; stands on an old draft of the server | [http2](http2.md) |
| `project-thread-bc7jgm` | `tests/crypto-review/` | all | Tests of the review of TLS and HTTP | | | [https-review](https-review.md) |
| `project-thread-6ihrld` | commits in its page | all 7, and 2 of 3 | Sharp windows, `--icon`, `NAME.app` (ADR 128); installers and an action for GitHub | Linux and real Windows, before a rebase | macOS | [equal-systems](equal-systems.md) |
| `project-thread-5erojj` | the first commit on stack-9 | all | The suite `work`: programs as at work, 92 checks; long runs and load tests | Linux; older form on Windows, ARM, macOS | | [production-gaps](production-gaps.md) |
| `project-thread-z7b0ji` | 4 commits on stack-9 | all 4 | Tests that take less time, `scripts/wine.sh`, a newer `scripts/try.sh` | Three of four on Windows | ARM, macOS | [ci-and-tests](ci-and-tests.md) |
| `project-thread-fzynyf` | five lines, in its page | all | Browser: `BigInt`, `Intl`, IndexedDB, `Worker`, HTTP/2, container queries | Each line by itself | Together, and with 218 | [browser](browser.md) |
| `project-thread-npzmbu` | its head, on an older 218 | all 98 | A code editor in OMG that works as VS Code does (`tools/code`, G73, ADR 112): editing, windows, language servers, git, search, terminal, extensions | 46 of 50 parts of its suite in one run on Linux, two repaired since | No syntax colours and no debugger yet; two parts fail; every other system | [code-editor](code-editor.md) |
| `project-thread-e5yw0n` | `74ea13b23` | all | Presentations (G68): read, drawn, `.pptx` written; no window yet | Its own tests on Linux | | [its guide](https://github.com/sentrychris/omglang/blob/claude/project-thread-e5yw0n/tools/apps/slides/README.md) |
| `spelling-179859856613211` | the last 2 commits | both | Checking of spelling (G70, ADR 73): reads Hunspell's dictionaries, finds what was probably meant. No window, no tests | 666,643 words in 40 languages beside Hunspell: 257 answers differ | The suite `writer` after it | [spelling](spelling.md) |
| `project-thread-2auooj` | its head | all | `Intl` for scripts, an older attempt; the browser's branch above has a newer one | | | [browser](browser.md) |
| `project-thread-s1obz4` | `dbc3a6214` | 1 | One line for the website's tools; the rest is in 218 | | | [website](website.md) |
| `project-thread-mxjy9a`, `net-workbench-17982891247877` | not for `main` | all | Scripts that the browser, films, commands, emulators, kernel and network were compared with others by | | | in `tests/workbench/` |

The page about [packages](packages.md) has no branch: that work is on `main`, and one step waits for the owner.

**Older copies.** All other branches called `claude/...` are what pull requests were made of, or trials. On 30 December the
subjects of their commits were compared with `main`, 218 and the branches above: what was missing were beginnings
("wip"), records and rebuilt `bin/`. `claude/joined-step-2-17985920981467` is an older step 2. Ten branches of November
(`zla6gu`, `wqevzj`, `qfpb93`, `gpszvg`, `gjga52`, `e4rae0`, `b6l73d`, `85y5si`, `2c7p4i`, `0wfcn7`) are in `main` or hold first
forms of what `main` has. **`codex/...` belong to the owner's other agent** and were left alone. Nothing was deleted.

*Not checked:* 21 bundles of commits from 26 to 30 December, which lay beside the repository, could not be opened, as what they stood on was gone.
By their names they are work that was joined long ago.

## Numbers that are taken

Decision records are written on branches before they reach `main`, so the numbers there have gaps. **Next free: decision
135; items L82, K67, D9, G74, I14, T44, P3.** Given to work on branches: decisions 73 (spelling), 75 to 80, 82 to 84, 86 to 89
and 99 to 134 but for those that you see in [docs/adr](../../adr/README.md); items L54 to L81. New instructions of the
bytecode: 47 to 51, 58, 59 the joined language, 60 to 69 generators and patterns, 70 to 74 tasks, 75 to 79 types, 80 to 84 speed.

## How it was worked, if you go on with several agents

- One agent alone changed `src/` on `main` and built `bin/`. The others gave it commits without `bin/`.
- Each took one subject and one branch, and wrote down what it had run and what not. One read, one joined, one merged.
- **It went too wide at the end**: work was finished faster than it could be joined and tested, which is why so much waits
  here. Fewer branches at once, each on `main` before the next, would have been quicker.
