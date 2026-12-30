# Types for whole programs (L61 of the backlog, ADR 75)

State of 2026-12-30, 02:40 UTC. Steps 1 to 3 (names for types, types of procs, types in patterns and `for`, fields of classes, interfaces and
`is`) are joined in the newest base of the language. Step 4 (type parameters) and `Generator<T>` are written and **not joined yet**.

## Where it is

- Branch `claude/project-thread-2meng9` on GitHub. What is to be joined are the twelve commits **`628b2f819..c803175a8`**, linear, without `bin/`.
- They stand on `628b2f819`, the state of "stack-8" (branch `claude/project-thread-d51aev`) at 00:40 UTC. That branch may be newer now.
- The top commit of the branch only keeps earlier states reachable. Leave it out: `git cherry-pick 628b2f819..c803175a8`, or
  `git rebase --onto NEWBASE 628b2f819 c803175a8`.
- After joining: `scripts/build.sh` twice (the toolchain builds itself with the old one first), then `bin/` in a commit of its own.

| Commit | What it does |
| --- | --- |
| `039223c78` | `proc first<T>(items: [T]): T`, `class Box<T>`, `interface Gives<T>`, `type Pair<A, B> := ...`, bounds `<T: Shape>`; docs/spec, conformance case `type_params` |
| `35aea2c3c` | the same for `omg --check` (src/types.omg), and what is known of something made just there |
| `200a8de84` | `omg --fmt`: types in angle brackets |
| `c9f2dd82e` | the language server |
| `f0846fe9d` | the manual, ADR 75 |
| `3fa4b85fb` | `fuzz programs --params 1`: random programs with type parameters, every second one with a mistake that `--check` has to find |
| `dd631f155` | arguments with names (ADR 86) say what type parameters stand for |
| `c83f7f31e` | `omg --doc`: names with type parameters |
| `8172c8f97` | one line that omg-lsp needs to build on `628b2f819`. A newer stack has it already; then this commit is empty |
| `11a2272a9` | `Generator<T>`: what a generator yields, for `--check` and the language server |
| `03518fb0b`, `c803175a8` | a wrong type in `cc_find_places()` that `--check` found; an expected text after ADR 115 |

No new bytecode and nothing in the runtimes: type parameters are not there while a program runs.

## What passed

**Step 4 alone, on the older base `6c6937e8d`** (commit `d37152b4f`), Linux x86-64: conformance, regression, syntax, types, spec, repl, docs, manual, builtins,
kinds, ffi, memory, cycles, raw, driver, fmt, lsp, fuzz, process, scripts, install, apps, tools, zones, db, http, debugger, kept, pkg, gdb, web, release and
parity. Three checks failed, all faults of that base: one random program (seed 6) and two old expected texts in `driver`. Some of these ran before the last two
repairs of `--check`; after them types, fmt, memory, fuzz, lsp and driver ran again. On real Windows and ARM at GitHub (run 52646022327: conformance, syntax, types,
fuzz, lsp, repl, spec; before the formatter's commit and those repairs) 1 of 2,269 failed on each, seed 6 again.
`--check` over all 2,863 programs of the repository says nothing new about any that runs well (compared before those two repairs).

**On the state to be joined** (`c803175a8`) only this, Linux x86-64: it builds itself, the marked mistakes of `tests/types` are found, `--check src/omg.omg` has nothing
to say, `type_params` is right in machine code and on the interpreter, omg-lsp builds, and `omg --doc` was tried by hand.

## Not tested, or broken

- **No whole suite has run on `c803175a8`.** Run first: `types syntax spec conformance lsp fmt docs manual fuzz driver repl`. Never run for step 4: long, bench, rebuild.
- `tests/types/generators.omg`, line 23: `w * i` with a text is a mistake since ADR 106, and the file has no mark for it, so `types` fails there. The hints thread's
  next set (newcomer-18/19) has the repair; else write `# \`*\` does not work for String and Int` behind the line.
- `Generator<T>`: tried by hand, with its marks and with random programs on the interpreter only, and 1,952 checks of the language server on the older base.
- Windows, ARM and Macs with `c803175a8`: never. Macs with step 4: never.
- `--check` misses about 1 of 1,500 mistakes put into random programs with type parameters. It stays silent there; it is not wrong.

## Traps

- **`--check` may never be wrong about a line that runs well.** What nobody says of a type parameter is `Any`, never "nothing".
- Only kind, class and the names of an interface are tested while a program runs. Items, values, what procs take and give, and type parameters are promises that only `--check` tests.
- In src/types.omg a type is `[kinds, classes, items, values, says]`, then its written text, then what it holds when it was made just there. A variable drops that last part (`in_a_new_one`,
  `out_of_a_new_one`): others may store something else into it later.
- An expression may be read twice in one round only when it is a name or dotted names (`can_be_read_again`): procs without names are numbered in the order they are read.
- With arguments that have names, go through `places_of()`, never by position.
- `class`, `interface`, `type` and `proc` have more parts in the syntax tree when they have type parameters. The line is always the last part: `stmt[-1]`.
- The fuzzer has its own compiled copy of src/types.omg and src/flow.omg. Build it again after changing them.
- New syntax must not be used in `src/` or `tools/lsp` before the checked-in `bin/` knows it.

## Next steps

1. Put the twelve commits on the newest stack, run the suites above, then Windows and ARM.
2. A mistake inside the library should name the line of the call first. Now `list.sort(dicts)` is reported as `std/list.omg, line 568`. Not begun, only designed: src/flow.omg reads a proc
   once for all of its callers, so for each finding inside `std/` it has to read that proc again with the values of one call alone, and name the call only if the same finding comes up.
   Otherwise a call that runs well would be blamed.
3. A limit of steps for the whole of `--check`, so that no program can keep it busy for minutes.
4. `wrong()` in src/flow.omg says the same line twice when more kinds arrive later ("Int | String has no field", then "Int | String | List has no field").
5. A hint for `type B := {a: Int}`: a dict with certain names is an interface.
6. Exact types for the standard library (`list.map<A, B>(items: [A], f: proc(A): B): [B]`), and a guide to types.

## For the records

- CHANGELOG, New: "Type parameters: `proc first<T>(items: [T]): T`, `class Box<T>`, `interface` and `type` with them, and bounds as in `<T: Shape>`. `omg --check` works out what they stand
  for; while a program runs they cost nothing." and "`Generator<T>` says what a generator yields."
- STATUS: types cover type parameters and generators. Missing: exact types in std/.
- BACKLOG: L61: all four steps are written; the next steps above are what is left.
