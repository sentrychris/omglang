# What OMG lacks for production

State of 30 December 2026, 02:50 UTC, when the work stopped. Programs of the kind that people run at work were written as somebody from
outside would write them, with the manual and `std/` alone, and then run for long, under load and with crashes. What was missing or wrong is
here, ranked. Nothing in `src/` or `std/` was changed for it.

## Branch and base

- Branch `claude/project-thread-5erojj`, head 5d43c7b1, on `claude/project-thread-d51aev` = b12af757f ("stack-9", all that waits for the language, with
  a `bin/` that fits). No pull request, not on main.
- **To be joined: the first commit on that base**, "tests: programs of the kind that people run at work". It adds `tests/work/` and the suite `work`
  (`tests/run.sh work`, 25 s), and changes nothing else but the lists of suites. The second commit is the folder `docs/engineering/production`,
  which can come along. The last one is a merge that changes no file: it keeps the older states of the branch (f43e47118..b89ba32ad, the suite without
  HTTPS, and three tries for GitHub) in reach. Leave it out, and take none of those.

| In the folder | What |
| --- | --- |
| `small/` | the smallest program for each finding, with what it should do in its first lines |
| `next/` | harder tests: a version changed eight times under load, payments with crashes, mail, PostgreSQL, Redis, a server that misbehaves. `next/README.md` |
| `tools/` | the load generator (Go), the gateway, and the scripts of the long runs. Paths in them are those of the machine they ran on |
| `after-upgrade.sh` | `after-upgrade.sh RELEASE OMG`: checks all programs of an older release with a newer omg |

## What is missing, ranked

"The joined branch" is `claude/project-thread-d51aev`. "Not tried" means that only its author has tested it.

| # | What is missing or wrong | Shown by | State |
| - | --- | --- | --- |
| 1 | Memory of small values of one size is never used for another size nor given back: a service needs the sum of all peaks it ever had. The same rounds end at 560 MB, through C at 132, Python 67, Node 312 | `small/19` | open. Next step of the work on memory (`claude/project-thread-47h38w`) |
| 2 | A program whose values hold each other in circles stands still for up to 0.8 s (300,000 sessions) or 1.3 s (1.2 million), and takes 3.5 times the memory | `small/09` | written on `claude/project-thread-47h38w`: 7 ms at the most by its own figures. Not tried with my programs |
| 3 | New connections over HTTPS: 149 a second with an RSA key and 711 with P-256 on one processor (Go at least 578 and 1,073) | `tools/load` with `-fresh` against `std/http` | curves and RSA in the runtime are in the joined branch: 1.1 and 0.25 ms for a first answer by its own figures. Not measured again |
| 4 | A program can neither check nor make a signature: no "log in with Google" (RS256, ES256), no webhooks signed with Ed25519, no login as a service account | `small/24` | written on `claude/project-thread-gqqul5` (`std/keys`, `std/jwt`, ADR 131). Not tried |
| 5 | The server of the joined branch runs one handler after the other: one that asks a database or another service holds up all visitors | `next/renew.omg`, `next/pay` | written on `claude/project-thread-j5kgmy` (ADR 122) and tried here (below). Read its page and the one of the HTTPS review before it is joined |
| 6 | A service whose handlers call others needs memory for as long as the time limit of a call is, not as long as the call takes, about 1.7 kB for each: 338 MB after 180,000 calls with a limit of 60 s, 20 MB with 0.1 s | `small/33` | repaired on `claude/project-thread-vbjbok` (e54444a15), tried: 23.6 MB, and it stays there. **Not in the joined branch** |
| 7 | At a change of version the old copies leave when the new ones have been started, not when they can answer: a copy that opens a database first lets all visitors wait, up to 1.2 s seen | `small/28` | `workers.ready()` is on `claude/project-thread-vbjbok`. On `claude/project-thread-j5kgmy` I found no call of it in `std/http`, and that is needed too |
| 8 | No finished client for PostgreSQL, none for MySQL and Redis. A query that was given up goes on in the server with its locks (first draft) | `next/pay/pgpay.omg`, `small/30`, `next/redis` | `std/postgres` with a pool and TLS is in progress on `claude/project-thread-5ng7ki` (last commit). Only the first draft was tried |
| 9 | A slow query, a large file or a long calculation holds up all others in the same process: a query of 0.95 s kept `/health` waiting as long. The way out is several copies (`workers.copies`) | `next/pay` | a limit that is known and documented, nobody works on it |
| 10 | A client that many tasks share over one connection (Redis, HTTP/2, AMQP) cannot be written well: a task that gives up leaves its answer to the next one, and a shield against that takes the time limit away | `small/31`, `next/redis` | `tasks.background` and `tasks.Promise` are on `claude/project-thread-vbjbok`. Not tried |
| 11 | A built program cannot carry files: pages, styles and SQL have to lie beside it | `tests/work/board` | open, needs a decision record first |
| 12 | Building through C, the way for systems without machine code, takes 17 to 67 s at -O1 and 44 to 86 s at -O3 for programs of 200 lines | `--build tests/work/keep.omg --target c` | written on `claude/project-thread-3tb750` (ADR 127). Not tried |
| 13 | `return f(...)` takes its proc out of the traceback, so the lines where a mistake would be found are missing in the log of a service. It is documented as a quirk, but about one return in five has this form | `small/32` | open. Reusing the frame only where a proc can come back to itself would be enough |
| 14 | `--check` tells a wrong order for `heap.nlargest` and the like in five lines of the library, not at the call | `next/search.omg` | open |
| 15 | Decimals beyond JSON, YAML and TOML: `std/sqlite`, csv and templates do not take them, and there is no `{price:>10}` | `tests/work/bills.omg` | open |
| 16 | Lines of a file, rows of a table and of a query cannot be gone through with `for`, only with callbacks or `next()` |  | open. Generators are in the joined branch, the library does not use them for this yet |
| 17 | A program that uses HTTPS takes 0.4 to 0.6 s to begin with `omg FILE`, since `std/tls` is made into machine code each time. A built one begins in 1 ms | `import "std/tls"` | open |

## What to do next

1. Join e54444a15 (row 6), and the server on tasks (row 5) after its review.
2. Try what is written and not tried: rows 2, 3, 4, 7, 8, 10 and 12, with the programs named there.
3. Run `tests/run.sh work` on Windows, ARM and Macs again on the joined branch. The figures below are from older joins.

## What was proved

The suite `work`, newest form with 92 checks, everything over HTTPS:

| Where | State | Result |
| --- | --- | --- |
| Linux x86-64 | the joined branch, b12af757f | 92 of 92 |
| Linux x86-64 | the same modules on language-14, with the server on tasks | 92 of 92 |
| GitHub: Windows, ARM Linux | cd26825f6 (runs 52644263359, 52644268218) | passed |
| GitHub: macOS on Intel and on ARM | cd26825f6 (runs 52644273381, 52644277421) | passed |

Long runs, Linux x86-64, 4 processors, load generator on the same machine:

- 105 minutes over HTTP: 945,000 orders, each delivered once although 104,930 attempts were refused. No request failed. The server stayed at 8.4 MB.
- Over HTTPS, planned for 105 minutes, **cut off after about 95** when the machine was stopped: 564,753 deliveries at the last look, none twice.
  The server never needed more than 12 MB. The database is whole. The load generator had not written its totals, so whether a request failed is not known.
- The gateway on the server with tasks, planned for 60 minutes, **cut off after about 55**: memory went up in steps from 70.6 to 76.7 MB in the last 40.
  Row 6 is probably the reason. It has not been run again with the repair.

After that, on states with the server on tasks:

- Eight changes of version under load: none of 57,220 orders failed.
- Payments inside of a transaction, three copies, 200 visitors, four times kill -9: 7,147 orders and 3,772 notes were promised, and all are there.
- Writes beside three slow downloads: 38,361 of 38,361 with three copies. Before the repair 867 of 2,000 failed.
- 2,000 bills by mail through a server that hangs up and swallows answers, four times kill -9: none arrived twice, none is marked as sent that did
  not arrive. 87 are marked as "unsure", for a person to look at.
- Of the 1,680 programs of release 0.3.0, language-14 refuses 39, for real mistakes in them. They were only checked, not run.

Not done: a real Windows or Mac for longer than the suite takes, load on ARM, more than one machine.

What was repaired before, with the branch of each repair, and everything else that held, stands in
`docs/engineering/production/README.md` on the branch above.

## Traps

- After changing `std/` or `src/`: `scripts/build.sh` twice, or programs still get the old `bin/std`.
- The server on tasks needs `std/sqlite` with a transaction for each task (it is in the joined branch), or writes that were promised are lost.
- SQLite of some Windows versions is older than 3.35 and has no RETURNING. Wine has none at all: put the sqlite3.dll of sqlite.org beside the programs.
- A test with `kill -9` has to show that something was killed. `setsid ./server & echo $!` can write down the wrong number, and then nothing is.
- A program that sends things and is killed before it has written down how far it is sends them again, and is right to do so.
- `small/18` takes all memory on purpose. It limits itself with `ulimit -v`; keep that.
- Each run of the suite needs a new, empty folder. `tests/run.sh work` takes care of it.
