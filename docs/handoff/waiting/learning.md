# Learning OMG: the guide, the examples, `--doc`, `--check` and what errors say (L60, L74)

State of 2026-12-30, 02:30 UTC. All of it works on Linux x86-64. **The last seven commits are not joined with the rest of the language yet.**

## Where it is

- Branch `claude/project-thread-3wuirn` on GitHub, head `ba1716d8`. What is to be joined are the seven commits **`628b2f81..9c858738`**, linear, without `bin/`.
- They stand on `628b2f81`, the head of `claude/project-thread-d51aev` ("stack-8", all that waits for the language).
- The last commit of the branch only keeps an earlier state reachable and changes no file. Leave it out: `git rebase --onto NEWBASE 628b2f81 9c858738`.
- Everything older from this part (guide pages 1 to 14, ADR 74, 97, 99, 103, 117) is in stack-8 already.
- After joining: `scripts/build.sh` twice, and `bin/` in a commit of its own. The `bin/` on the branch is older than its `src/`.

| Commit | What it does |
| --- | --- |
| `edd9d334` | `omg --check` and editors name lines that do nothing: a forgotten `return`, `f` for `f()`, `list.sort(xs)` whose result nobody takes (ADR 126, `src/idle.omg`). The exit code stays 0 |
| `c6266107` | A call with a wrong number of values shows how it is written, also for one's own procs and classes; more answers for people from other languages |
| `1572dac0` | `omg --check` takes several files and folders. Before, it read the first name and was silent about the rest |
| `50ec8433` | A line that begins with `or` or `\|>`, `if e is NetError`, `shop.close` without `()` |
| `b207b301` | Hints know the newer modules: `import "requests"` leads to std/fetch, `yaml.load` to `yaml.parse`. It also repairs tests of stack-8 |
| `a4b3bbfd` | `docs/guide/recipes.md`: twenty short tested programs for common jobs |
| `9c858738` | `int("42\n")` says that blanks are in the way, the same on all four back ends |

## What passed (Linux x86-64, `CFLAGS=-O0`)

- At `9c858738`: syntax 319 of 319, manual and docs 12 of 12.
- At `b207b301` or a little before it: conformance 2,077 of 2,080; builtins, regression and debugger 205 of 205; driver 268 of 268; names 138, repl 50, fmt 4.
- An older state, before stack-8 (`e3d5e742`), on GitHub: ARM passed; Windows 619 of 623, the four were about `omg --cover` and are repaired in language-14.

## What failed, or was not run

Failures that stack-8 has without these commits (the first two were tried on `628b2f81` itself):

- conformance, `fail/generator_deep`: its three traceback checks. The traceback names other procs than the expected file.
- library, `decimal_test.omg:38`: the variable `same` has the name of a builtin, and a call takes the variable now (ADR 105). Giving the variable another name should do; not tried.
- types and lsp: `tools/lsp/analysis.omg:1088` needs `allocate(name, "", false)`; `tools/sheet/csv.omg` imports a file that is gone; `std/yaml.omg` 558 and 1079; outdated calls in `csv_test.omg`. The joining work says these are repaired in
  its newer stacks (branch `claude/project-thread-afch99`), which was not checked here.
- kept: `crypto.sha256` and `crypto.hmac_sha256` give Bytes and gave List, and `workers.map` wants a List first. Either change them back or say why in `tests/kept/names-changed.txt`.

Not run on these seven commits: Windows, ARM, macOS, fuzz, sanitize. `9c858738` changes the runtimes, and conformance, builtins and debugger did not run after it. The suites library, types and spec were cut off by a time limit on this base.

## Next steps

1. Put the seven commits on the newest joined state, build twice, run conformance, builtins, types, lsp, library, spec and fuzz, then Windows and ARM with `scripts/try.sh`.
2. For the changelog: `omg --check` for several files and folders; lines that do nothing (ADR 126); how a call is written; the recipes; "destructuring length mismatch" says both numbers. For `STATUS.md`: `omg --check`.
3. Tell whoever keeps the website: page 12 of the guide is `14-where-next.md` now, pages 9, 10, 12, 13 and the recipes are new.
4. Ideas, not begun: reading a number to another base (`int("ff", 16)` has no counterpart in std/); a mistake inside std/ reported at the line of the program that calls it; `csv.stringify` with dicts pointing to `stringify_dicts`.

## Where things are

- `docs/std/` is made from the comments in `std/`, never by hand: `bin/omg tools/doc/omg-doc.omg --out docs/std --contents tools/doc/std.toml std/*.omg`.
- One page of the guide alone: `bin/omg tools/doc/omg-doc.omg --test docs/guide/recipes.md`. `tests/run.sh manual` runs them all.
- What `omg --doc` and editors say about builtins and keywords: `src/words.omg`.
- Hints: syntax in `src/diagnostics.omg` (`hint_for`); names in `src/compiler.omg` (`CC_OTHER_*`, `CC_IN_STD`, `CC_LIST_WAYS` and so on). Tests: `tests/fixtures/hints.txt`, two lines for each. Gaps are found by writing small programs as somebody
  from Python, Go or JavaScript would, and reading what `omg` says.

## Traps

- A proc or module that a table of hints calls missing makes `tests/run.sh syntax` fail once it exists: take it out of the table.
- What `omg --check` ends with 1 for must fail when it runs (`fuzz --ways check` relies on it). What is only suspicious is a note with exit code 0.
- Do not run `omg --fmt` over `src/compiler.omg`, `vm.omg`, `types.omg` and `flow.omg`: it changes lines that have nothing to do with yours.
- std/ is read from `bin/std`: build again, or copy the file there, after a change.
- The website reads the marks `<!-- omg: part -->` in the guide: keep their words.
- Examples in pages write files only into `files.temp_dir()`, because readers type them in.
