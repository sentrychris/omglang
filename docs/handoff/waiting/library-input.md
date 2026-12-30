# std/ with broken, huge and unusual input

State of 2026-12-30, 02:30 UTC. The aim: the modules of `std/` stay correct and quick whatever they are given.

## Where the work is

| Branch on GitHub | What |
| --- | --- |
| `claude/project-thread-d51aev` (628b2f819, "stack-8") | the newest state of the language that all 16 commits of this part are joined into. **Go on from here**, not from the branch below |
| `claude/project-thread-ydlzhs` (2ee71aa92) | the same first 15 commits on an older base. New on it is only `tests/input/`: `git checkout origin/claude/project-thread-ydlzhs -- tests/input` brings it to any branch |
| `claude/project-thread-afch99` | `std/mail`, `std/smtp`, `std/charset` with the repairs of what was found here |

None of it is on `main` (96a466c9a, 0.3.1) yet.

## Done

- Repaired, with a test for each in `tests/conformance/stdlib_input.omg` and `stdlib_time.omg`: json, toml, url, path, time, zones, regex, str, files, list, math, cli, term. `std/zones` has the history of all places since 1970, made by `tools/lib/make_zones.omg`. `json.parse` refuses a number too large for a Float.
- Tried, and what was found given to who wrote them: csv, bytes, process, html, io, xml, unicode, template, text, ini, config, log, yaml, decimal, uuid, sqlite, crypto, charset, mail, smtp. set, heap, dict and random: nothing found.

## What passed

- Linux x86-64: 1,612 checks of the suites that these modules touch, all ways to run.
- Real ARM (GitHub), the first 15 commits, `conformance` and `builtins`: all. Real Windows, the same: 1,668 of 1,684; the 16 others are not from these commits (kinds of file errors, a stack too small for std/regex in a coroutine through C), and their repairs were handed over apart.
- mail and smtp after their repair: 360,000 damaged mails, 20,000 mails from hostile fields, 10,000 connections to servers that answer anything, on Linux as machine code.

## Not tried

- The 16th commit (json, too large a number) on Windows and ARM. mail and smtp after the repair: with hostile sizes (`mail_sizes.omg`), and by this part in other ways to run than machine code.
- errors, test, tasks, http, tls, websocket, tar, zip with this kind of input.
- Whether the authors of xml, ini, template, config and log have repaired all that was sent to them. Run their programs in `tests/input/new-modules/newest/` again; what they print shows it.

## How to go on

`tests/input/README.md` says which program tries which module and against which other library. After a change to a module run its program with a new seed. The scripts `ways.sh` and `four.sh` have paths of an old container at the top. Next: the modules under "not tried", then the ones above again.

## Decisions to keep

- json and toml refuse text that is no UTF-8 when they read, and write U+FFFD when they write. Both allow 128 levels.
- An error repeats 40 to 80 characters of the input, no more.
- regex: with `(?i)` s and k do not match U+017F and U+212A, other than in Go.
- toml keeps infinity, for which it has a word; json has none and refuses it.

## Traps

- A text `"__class__"` in a module of `std/` makes `omg --check` careful with all objects of each program that imports it.
- JavaScript cannot hold bytes that are no UTF-8 in a text: such tests need their own way there.
- No "C:" and no backslash in a test of std/path in `tests/conformance`: they mean something else on Windows. They go into `path_ways` in `tests/builtins.sh`.
- `b[i + 1]` needs a look at the length first. A text built with `x := x + y` in a loop is copied each time.
- What takes 1 s as machine code can take more than a minute on the interpreter. Run hostile sizes with `ulimit -v` and `timeout`.
- Copying `std/` into `bin/std/` by hand: leave out `ui.omg`, or many suites fail.
- New release of the time zone database: run `make_zones.omg` again (needs tzdata and tzdata-legacy).
