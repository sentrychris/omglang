# The standard library, besides networking (L63)

State of 2026-12-30, 02:30 UTC. What belongs into CHANGELOG, STATUS and BACKLOG, and the rules for names of
parameters, stand in [std-library-records.md](std-library-records.md).

## Branch

`claude/project-thread-5ng7ki` = 2c9649486 on GitHub. It stands on **stack-8** (628b2f819), the joined state of all changes to
the language that waited for main on 2026-12-30 at 00:38 UTC, so its history holds those too. Mine are the last 19 commits:

- `628b2f819..f9e5fd42c`, 18 commits: finished. The joining thread was told of the first 17, and may have them in a newer stack.
- `2c9649486`, the last one: `std/postgres`, **in progress. Leave it out of main** until the list below is done.

No commit touches `src/`. `bin/` was not rebuilt: run `scripts/build.sh` twice before any test.

## Done

- In stack-8 already: `std/` crypto (first part), unicode, html, template, sqlite, errors, io, csv, process, log, ini, config,
  text, xml, and the suite `library`. Decisions 77, 78, 101, 102.
- In the 18 commits: `std/tar` (decision 124: unpacking never writes outside of its folder), `tasks.with_value` and `value_of`,
  `std/sqlite` in programs with many tasks (a transaction belongs to its task; with WAL reading waits for nobody), Base64 for
  addresses, and repairs in template, config, ini, xml, csv, io and log.

## What passed

- Linux x86-64, on stack-8: `library` in all five ways, `manual`, `docs`, `spec`. What failed first was repaired and run again alone.
  `syntax` failed 1 of 312 and `types` two checks, all from stack-8 itself; its thread said that they are repaired in a newer one.
- Real ARM: `library process` passed (run 52649454181).
- Real Windows: `library manual` failed 5 of 142 (run 52649450318). Four are `sqlite_tasks`, whose test removed a file that was still
  open. f9e5fd42c repairs that; it passes on Linux and **was not run on Windows again**. The fifth is `std/charset and Python agree`:
  all 59 sets give 0 answers there. Not looked into; the charset module is not from this part.
- Real programs with SQLite, on an older base: 38,361 of 38,361 writes beside slow downloads, `kill -9` four times without a loss.

Not run: an Intel Mac (run 52649458211 was still waiting), Macs with ARM, and `conformance` on this base.

## std/postgres: what is there and what is missing

`std/postgres.omg` is the database with its pool, `std/postgres/connection.omg` one connection, and `wire`, `values` and `login` the
protocol. Tests: `tests/library/postgres_test.omg` (a played server, 118 of 118 in machine code only), `postgres/real.omg` and
`postgres/pool.omg` (a real server; `postgres.sh` starts one for `real.omg`).

1. **`pool.omg` is not reliable.** Of six runs against PostgreSQL 16 four passed, one hung until it was stopped after 60 s, and one had
   `db.last_error` as `none` after the server had ended a connection. Neither cause is known. For the second, look at what
   happens when the connection is reset before the server's last message was read.
2. `real.omg` had 72 of 73. The check at its end expects NetError.Closed twice, but the pool connects again now: change the check.
3. Encrypted connections were never tried with a real server, nor client certificates or SCRAM-SHA-256-PLUS. `tests/tls/pki` has
   certificates that fit.
4. Not run on the interpreter, through C, on Windows or on ARM. Speed not measured.
5. Missing: its place in `tools/doc/std.toml` (group "Databases"), its page in `docs/std`, its name in `CC_STD` in `src/compiler.omg`,
   `pool.omg` in `postgres.sh`, and the pool in decision 78.

How it is meant to work stands in the comments at the top of `std/postgres.omg`: a statement borrows a connection, a transaction and
`each` keep theirs for the task and the groups that it opens, and a cancelled task asks the server to stop its statement.

## Traps

- Programs take the library from `bin/std/`, not from `std/`. Copy changed files there to test, but never `ui.omg`, and do not commit
  that by itself.
- `except _` does not catch a cancelled task. Clean up in `finally`, with a flag that says whether all went well.
- `total += call_that_waits()` in several tasks loses values: the old total is read before the wait.
- A list with texts prints them in quotes (decision 103), and `none` prints as the word (115).
- `waiting(ms)` of a connection can come back early, and says nothing about messages that were read already.
- `json.stringify` writes U+FFFD for bytes that are no UTF-8.

## Next

1. Run `library` on real Windows for f9e5fd42c.
2. Finish `std/postgres` by the list above.
3. Then, by how many programs need it: `std/zip` on `std/deflate` with the calls of `std/tar` (old code in `tools/lib/zip.omg`),
   `.tar.gz` through `std/gzip`, a request's number in each line of `std/log` through `tasks.value_of`, objects with `to_data()` as
   values in `std/sqlite`, reading numbers in other bases (`str.to_int("ff", none, 16)`), watching files.
4. The names of parameters, before a release has arguments with names: see the records.
