# The language: everything that waits, as one branch

State of 30 December 2026, 02:35 UTC.

**Branch `claude/project-thread-d51aev`, head `b12af757f`** (791 commits on `main` = 96a466c9a, 0.3.1). The last commit is the rebuilt `bin/`; `scripts/check-bin.sh` passes, byte for byte. A fresh clone of the branch works
without building anything. It is called "stack-9" below. No pull request is open for it.

It stands on "language-14" (`e06b63b92`), the integrator's last joined state, which is in the branch too. What was put on that, 278 commits and the rebuilt `bin/`, each part on the one before:

| Up to | Commits | What it holds |
| --- | --- | --- |
| `23e04fddc` (5a) | 33 | Arguments with names (ADR 86), "out of memory" says where, the debugger in generators and tasks, quicker conformance tests |
| `619f752b1` (5) | 60 | Standard library: io, log, config, decimal (111), yaml (113), uuid, charset (121), `to_data()` (114), builtins that wrap at 64 bits (101); library with bad input; `omg --doc` (117) |
| `f5959b83c` (6) | 39 | Stricter rules (ADR 105, 106, 115, 116), `--check` names what will go away, small procs without a call (109), hints |
| `177e80751` (7) | 84 | std/fetch, http, websocket, tls, net, deflate, zlib, gzip, zstd (ADR 79) |
| `dc21e7950` (8) | 20 | `system_authorities()` (ADR 120), fast std/crypto (ADR 123) |
| `4ade16fe0` (9) | 42 | Tests and conditions in `case` (ADR 87, step 1), curves and RSA in std/crypto, std/mail and std/smtp (119), std/tar (124), std/sqlite with tasks, repairs of std/tasks |

## What was tested (Linux x86-64 only)

- **language-14 without its last repairs:** all suites of the language, about 6,700 checks; everything that failed was explained or is repaired in 5a.
- **5a, before the debugger's commits:** syntax, types, conformance, driver, fmt, pkg, debugger, memory, cycles, docs, manual, repl, kinds, ffi, regression, builtins, process, fuzz, raw, gdb, kept, macos: no failure.
  `spec` and `lsp` were still running. With the debugger's commits: debugger, gdb, driver, syntax, docs, lsp passed; `spec` did not finish.
- **8, an earlier state:** process, regression, tls, server, net, kinds passed.
- **The head:** the 205 programs of `tests/conformance` give the right output in machine code. `omg --check` has nothing to say about src/ and std/. 29 random programs with cases passed (before the last twelve commits).
  A full run was begun and stopped after five minutes with no failure. **So the head as a whole is not tested**: not on the interpreter, through C or as JavaScript, though the authors tested their parts there.

**Not run on any joined state:** Windows, ARM, Macs, the suites of programs (browser, ssh, wifi, mail, sheet, pdf, archives, git), `sanitize` above language-14, `npm test` in vscode/, OMG OS.

## Known to be wrong

- Suite `kept`, one failure: `crypto.sha256` and `crypto.hmac_sha256` give Bytes and gave List; `items` of `workers.map` has to be a List and was `Proc | Dict`. Either change it back, or write the reason into
  `tests/kept/names-changed.txt`.
- `omg-lsp` says "function 'pow' expects 2 arguments" of `pow(2)` where a block that never runs declares its own `proc pow(x)`. The compiler is right.
- Suite `driver`, one failure to expect: `tests/driver.sh:704` wants the old first line of std/crypto from `omg --doc checksum`. It says "Secrets kept, checksums, and proof that ..." now.
- `bin/omg` has grown from 8.8 to 11.1 MB. Nobody has looked why.

## What waits outside the branch

Not joined; look at the branch and the page of each part: hints and "lines that do nothing" (ADR 126, newcomer-18), collecting rings without long pauses (ADR 110, memory-1), patterns and `enum` (ADR 87, steps 2 and 3),
type parameters (ADR 75, step 4), handlers of std/http in tasks (ADR 122), HTTP/2 (ADR 125), std/keys and std/jwt (ADR 131), C that compiles quickly (ADR 127), three small commits for the debugger's tests on OMG OS.

## Next step

1. On the head: `CFLAGS=-O0 tests/run.sh language` (30 suites), and repair what it finds. Then `tests/run.sh programs`: the stacks change programs in tools/, `tests/run.sh` and `tests/lib.sh`, so the smaller set of ADR 94
   is not enough.
2. `scripts/try.sh` for Windows and ARM, once, then an Intel Mac.
3. Bring it to `main` in pieces of at most 100 commits (GitHub refuses to rebase more), after the pull requests that are open. `bin/` changes in the last commit of each piece: `scripts/build.sh` until its bytes repeat.
   The ids in the table are where to cut.

Rules that cost time: build omg twice before testing a change of a runtime; `docs/std` is made with `bin/omg tools/doc/omg-doc.omg --out docs/std --contents tools/doc/std.toml std/*.omg`; start suites in the foreground
(the test of Ctrl-C fails with `&`).

## Lines for CHANGELOG that are not written yet

**New:** generators (`yield`); `{[name]: value}`; std/tasks, and std/workers with crews and copies; interfaces, and `is` with a type; arguments with names; tests and conditions in `case`; std/fetch, http, websocket, tls, net,
deflate, zlib, gzip and zstd; std/crypto encrypts and keeps passwords; std/io, log, config, decimal, yaml, uuid, charset, mail, smtp and tar; `system_authorities()`; `omg --check` names what will go away;
`omg --test --timeout`; the debugger steps into generators and tasks; "out of memory" says where; at the top level `alloc` may name the same variable in separate blocks.

**Better:** small procs cost no call in machine code; SHA-256 1,369 MB a second (was 88); a first answer over HTTPS in 0.25 ms with a P-256 key (was 1.0); files on Windows can be replaced while they are open, and paths may be
longer than 260 characters; short waits on Windows take as long as they say; starting a program no longer takes longer with much memory in use.

**Can break a program:**
- A text is no number: `"5" * 3`, `-"5"` and `sqrt("4")` are TypeErrors, as are `int(none)` and `float(none)`. `0 ** -1` is a ZeroDivisionError, `(-8) ** 0.5` a ValueError.
- `return`, `break` and `continue` cannot lead out of a `finally`.
- After `alloc length := ...`, `length(x)` calls the variable. A proc called `raise`, `panic` or `traceback` is what is called.
- On Linux and macOS `\` and `C:` are letters of a name for std/path.
- `omg --test`: a test that calls `exit` has failed; one that takes longer than ten minutes is stopped.
- Handles of connections are never used twice and can be large numbers. `proc f(b := b)` inside a proc that has a `b` is a SyntaxError.
- `"..%.." % x` with the text written out is a SyntaxError. Errors call a proc without a name `<proc>`.
- `import "std/crypto/sha2"` and the like, which were parts, are gone.

**STATUS:** the sentence "Nobody outside of the project has reviewed the cryptography" has to stay.
