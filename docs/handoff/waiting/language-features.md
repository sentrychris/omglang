# Language features: generators, operators, named arguments, patterns, enums (item L65)

State on 2026-12-30, 02:30 UTC. Work was stopped in the middle of patterns.

## Where it is

Branch `claude/project-thread-hc33qs`, last real commit `64b6e955c` (the head is a merge that changes
no file). It stands on `stack-8` (628b2f819), a collection of everything that waited for the language,
which itself stands on `language-14` (e06b63b92). None of these three is in main (0.3.1, 96a466c9a).
The nine commits of this work are `628b2f819..64b6e955c`:

| Commits | What | State |
| --- | --- | --- |
| 320c869b1 to 1e92e1c1a (5) | ADR 87 step 1: `case < 0`, `case in 1..9`, `case is Circle if ok` | finished |
| 4c51a1a0a to 64b6e955c (4, "wip") | ADR 87 step 2: patterns | works, not finished |

`bin/` on the branch is older than `src/`: it knows neither. Build omg from the branch before you test
(`scripts/build.sh`), and run that build once more, because changes of the runtime need two rounds.

In the base already, from this work: `defer` (ADR 85), operators and texts of objects (80), generators
(84), `{[key]: value}`, arguments with names (86).

## Patterns: what works

    alloc {name, age as years} := person
    alloc [first, *rest] := xs
    for {name, age: Int} in people { ... }
    match m {
        case alloc ["move", x, y] if x > 0 { ... }
        case alloc {kind: "circle", radius: Float} { ... }
    }

Compiler, `--check`, formatter, hints for wrong programs, language server, colours of VS Code, `docs/spec`
and the other pages are written. Two cases of one `match` may use the same names, also at the top level.

## What was run (Linux x86-64 only)

- Step 1, on its earlier base (names-13, not stack-8): conformance 1,810 of 1,810; ffi, regression, builtins,
  kinds, rebuild 211 of 211; 303 random programs and 24 more through C, none failed. After the move to
  stack-8 another thread reported that it builds and that conformance and 29 random programs are right.
- Step 2: `tests/conformance/patterns.omg` and `patterns_case.omg` are right on the interpreter, machine code
  for x86-64 and (in QEMU) ARM, C and JavaScript. After the very last commit only the interpreter and x86-64
  were tried again.
- Before the last commit: language server, `lsp_test --only asked`, 1,921 of 1,921 (one check, "import-cycle",
  failed once while the machine was busy and passed on the next run); VS Code's tests 33 of 33; formatter passed.

## What fails or was not run

- `tests/run.sh syntax types`, before the last commit: 6 of 351 failed.
  - Mine, in new tests: "a type nobody declares" and "a pattern without alloc" in `tests/syntax.sh`. The
    messages looked right by eye; the cause was not looked for (one program gives two errors, for `a` and `b`).
  - Mine: `tests/types/patterns.omg` line 36 is reported ("Int | List has no field 'x'") and carries no
    comment that says so. Add the comment, or decide that it is too strict.
  - Cause not known, not compared with a clean stack-8: `tests/types/generators.omg` line 23 is reported and
    not expected; `--check` reports `std/yaml.omg` lines 558 and 1079; the list of names that the
    library calls otherwise has `crypto.hash`, `crypto.hmac` and lines `io` and `text`; `tools/sheet`
    imports `tools/lib/charset.omg`, which is not there.
- `tests/run.sh spec`: only "cases, the standard library and the toolchain" failed, because `std/ui.omg` did
  not find `../tools/draw/canvas.omg` beside my build folder. Not run again since.
- Never run with patterns: the whole suites conformance, ffi, regression, lsp, docs, manual, fuzz; the
  sanitizer; real Windows, ARM or Macs. A run on real Windows of an earlier state, with arguments with names
  only, was started (GitHub run 52642558182); I have not read its result.
- **The random programs know no patterns yet** (`tests/fuzz`: print, reference, generate, shrink).

## Next steps

1. Repair the tests above, then teach the fuzzer patterns (`--with patterns`) and run some hundred programs
   on `vm,built,js,check,fmt` and a few through `c`.
2. Run the suites, then divide the four wip commits: compiler with spec and conformance, `--check`, formatter
   and hints, language server and colours, fuzzer. `bin/` goes in a commit of its own.
3. ADR 87 step 3, `enum Color { RED, GREEN }`, and a report of `--check` when a `match` without `else` leaves
   members out. Nothing of it is written; the design is in `docs/adr/0087-patterns-and-enums.md`.
4. Not begun: clearer errors for `"-" * 40` and `0 < n < 10`; big integers and maps with any key (number 89
   is set aside); a page on what OMG does not take from other languages (88); files inside a built
   program (needs a decision record first).

## Traps

- Behind `:` in a pattern a plain name is a type, `{at: LIMIT}` does not compare. Since the last commit it is
  a TypeError at run time when the name holds no class, as `x is LIMIT` is. In a union (`L | A`) it still
  fits nothing and says nothing. The last commit has no test of its own.
- `src/` and `tools/lsp` are built with the checked-in `bin/omg`: use no new syntax there before `bin/` knows it.
- New syntax touches: compiler and its walkers, types.omg, flow.omg, tools/lsp/tree.omg (same errors at the same
  places), colours in vscode, format.omg, the fuzzer, tests/spec/grammar.omg, docs/spec, tests/places/cases.omg,
  tests/fixtures/hints.txt.
- In a program with a `yield` each `for` is compiled twice, for a generator and for everything else.
- `yield`, `defer` and `type` are words only where a statement begins.
- `tests/run.sh spec` builds with -O3; `CFLAGS=-O0` in front makes it much shorter.
