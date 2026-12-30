# What OMG lacks for production

State of 30 December 2026, 02:50 UTC, when the work stopped. Programs of the kind that people run at work were written as somebody from
outside would write them, with the manual and `std/` alone, and then run for long, under load and with crashes. What was missing or wrong is
here, ranked. Nothing in `src/` or `std/` was changed for it.

## Branch and base

- Branch `claude/project-thread-5erojj`, on `claude/project-thread-d51aev` = b12af757f ("stack-9", all that waits for the language, with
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

## Repaired, and tried here

Commits are named as they were when they were tried, with the last part of the branch `claude/project-thread-...`. Most are in the joined branch, there with other ids. Not in it:
bc372343d, e54444a15, ca8fd98ac, 95d199b41 (the last two are cfb1098f4 to 150aa83c8 on j5kgmy). Paths beginning with `next/work` are `tests/work` now.

| What it was | Shown by | Where, and what was tried |
| --- | --- | --- |
| No std/log, std/config: every program wrote its own | tests/work/shop/lib | 5ng7ki (e85d1594c): the shop uses both, `work` passes, 170,000 lines of JSON a second into a file |
| process.run with a time limit left running what the program had started | small/13 | 5ng7ki (9b6d04676): with `group: true` nothing is left |
| Tables larger than the memory could not be read | small/07 | 5ng7ki (d7210cb13): 500,000 rows in 3.2 s and 13 MB |
| Dates with names of months were read slowly | small/06 | ydlzhs (0f61411fd): 100,000 in 294 ms in place of 841 |
| No more than 4,096 open connections, pipes and terminals together | 9,000 listeners for events | vbjbok (bc372343d): 180,000 of 180,000 messages |
| `omg --fmt` repaired indentation only | a file as careless people write it | format-1 (f00429b3c): the whole style, the program does the same afterwards; long lines stay long |
| No numbers with exact decimals | next/bills.omg | afch99 (566c073f5): 100,000 bills equal to those of Python's decimal, 4.4 s against 1.7 to 2.5 s |
| Text that is no UTF-8 went through JSON into the database and out again | small/01 | ydlzhs (0f61411fd): json.parse refuses it with line and column |
| std/log ended the program when nobody read its lines any more, and joined a line to half of another after a full disk | small/15, small/16 | 5ng7ki (73de20eb8): the program goes on, the half line stands alone |
| std/config could not say what the values of a table with free names are, and showed the secrets in it | small/17 | 5ng7ki (73de20eb8): `config.value("table", {of: "text", secret: true})`, the shop uses it |
| `omg --build` could not replace a program that runs | `omg --build a.omg a` while ./a runs | language-11 (eb260fa0a) |
| std/path took a backslash for a separator on Linux and macOS: a backup left such files out | small/12 | newcomer-14: found and copied, in the test of the backup now |
| `omg --test`: exit(0) in a test turned failed tests into passed ones; a test that never ends stopped everything without a word | small/20 | newcomer-14: both fail and are named, `--timeout` |
| No short way to write to the error output, no hints for eprint, crypto.hex, time.now | | newcomer-14: cli.warn, and the hints |
| `{[name]: 1}` was an error | small/05 | hc33qs (41eb2791f) |
| No HTTPS for services and for calls to others | tests/work | j5kgmy (81a47c285): the shop, its worker, the web application and the log shipper over HTTPS, `work` 84 of 84, Chromium, curl and Go as clients |
| A service that was stopped dropped requests that had arrived | small/02 | j5kgmy (81a47c285): both are answered |
| Errors of a handler were logged without file and line | small/08 | j5kgmy (81a47c285): the whole way, with columns |
| The HTTP server read no forms with files, had no cookies, logged slow requests as "0ms", hid errors with `log: false` | tests/work/board | j5kgmy (81a47c285): my own code for forms is gone |
| On Windows and in a browser dates of the past were wrong in 73 of 597 zones | next/zones-run.omg | ydlzhs (f8fe47064): 120,000 answers without zone files, none differs from 1970 on |
| `math.log` gave the hint log2; heap.nlargest took no order of one's own | next/search.omg | newcomer-15: the hint is right, `heap.nlargest(xs, k, key)` |
| JSON refused a Decimal, and amounts went through a Float | next/bills.omg | std-2 (fbb423e54): written as text, `json.parse(text, {numbers: decimal.of})` keeps 21 digits |
| A server did not notice that its certificate was renewed, and would have shown an expired one after 90 days | small/23 | j5kgmy (2e36465e8): replaced three times under load, 89,921 requests, none failed; the log says when new files are of no use |
| Large answers over HTTPS held up everybody else | small/22 | j5kgmy (2e36465e8): 1.9 ms beside four downloads in place of 117 |
| One slow request held up all others, and one service used one processor | next/renew.omg | j5kgmy (ca8fd98ac) with vbjbok (f20039441): 400 visitors wait 200 ms each for another server, /health answers in 0.34 ms; three copies give 70,800 answers a second. The database: see the last rows here |
| A new version of a service could not take over from the old one | small/14, next/renew.omg | vbjbok (f20039441), `workers.copies` with `renew`: three changes, 53,100 requests, none failed; a version that cannot begin leaves the old one in place. With std/http: see the last rows here |
| A page with live updates needed a second port | live page | j5kgmy (ca8fd98ac): 1,000 watchers, 5,000 messages a second, Chromium, at the port of the server |
| A copy made by fork() could not be waited for | small/03 | vbjbok (f20039441) |
| A program with a database could be neither profiled nor tried in the REPL | small/04 | 5ng7ki (std/sqlite on the VM): `--profile`, `--vm` and the REPL give its rows |
| workers.count() did not see the limit of a container | cpu.cfs_quota_us | vbjbok (f20039441): half a processor gives 1, one and a half 2 |
| No text in old character sets | next/work/shop/import.omg | afch99 (484388ae1), std/charset: 500,000 rows in windows-1252, all equal to what Python reads, 3.4 s |
| `omg --check` took 55 s for the shop, minutes for others | small/26 | afch99 (484388ae1) and check-calls (3c8794aa5), either alone: 0.85 s |
| Handlers that share a database lost what they were told was written | small/27, small/10, small/11, next/pay | 5ng7ki (59a151efb): a transaction belongs to its task. 200 visitors, payments that wait in the transaction and fail or hang, five times kill -9, three copies: every answer fits the database |
| std/http took no listener from std/workers, and orders were lost on connections that closed | next/renew.omg, renew.sh | j5kgmy (95d199b41): eight changes in 12 s, 57,220 orders, none failed |
| SHA-256, AES and ChaCha20 were slow: a login took 1.2 s, files over HTTPS went out at 56 to 100 MB a second | next/work/board | gqqul5 (b20f48c18, with 7f5376ea4 for std/tls): a login takes 73 ms, files 540 MB a second with ChaCha20 and 1,347 with AES |
| No procs for passwords, nothing to encrypt with | next/work/board | gqqul5 (b20f48c18): `password_hash`, `password_check`, `encrypt`, `decrypt`; Python agrees with what is kept |
| "out of memory" did not say where | small/18 | errors-12 (d89dbe801): the traceback, also through methods and with --vm |
| --check missed a result that is not returned behind `try`, and took a range for Bytes | | language-12 (9eaa9c8d3), stack-4 |
| A slow download of a list (`db.each`) in a service with several copies took that copy's writes away: 867 of 2,000 failed | small/29, next/pay/exp.omg | 5ng7ki (d0a740c3b, sqlite-tasks-2): 38,361 of 38,361 went through beside three slow visitors, the exports are right; payments with three copies and four times kill -9 fit |
| std/csv read a file that is no UTF-8 without a word: 500,000 rows of an Excel table went into the database broken | small/25, next/work/shop/import.omg | 5ng7ki (db8df40e2, std-3): an error that names the line; with charset.Reader all 500,000 equal to what Python reads, 3.3 s |

## What held

29 December 2026, Linux x86-64, 4 processors, load generator on the same machine:

- **Long run**: the service with SQLite, a worker of three copies and a receiver that refused every tenth call, for 105 minutes: 945,000 orders,
  1,890,000 lists over a new connection each, 630,000 pages. No request failed, all orders are stored, the stock is exact, each was
  delivered once although 104,930 attempts were refused. Half of the orders took under 4.9 ms, 99 of 100 under 19, the longest 0.56 s. The server stayed at 8.4 MB,
  the workers at 6.8. 
- The wider suite (82 checks: also bills in decimals, links of a site, tests of the store) passes on GitHub's Windows and ARM (runs
  52633427060, 52633432450) with language-11 and the library's branches.
- HTTPS (std/tls, one processor): 31,560 small answers a second over open connections, 58,460 without encryption, 5 MB of memory.
- YAML of others: all 11,919 files on a machine with Go, the Google Cloud tools, pandoc and so on: 11,902 give the same values as PyYAML, 11 are refused by
  both, in 6 std/yaml follows version 1.2 and PyYAML does not; 0.66 s, PyYAML with libyaml 1.58.
- XML of others (std/xml, 5ng7ki bb2e2736d): 7,994 files, 7,661 the same tree as Python's ElementTree, 182 refused by both, 150 refused for
  their alphabet, one without the default values that its DTD gives to attributes (told).
- **The newest join** (as in the head of this page): the suite of next/work, everything over HTTPS, passes 92 of 92 on Linux x86-64, and
  the new rules of numbers-18 refuse none of these programs.
- **GitHub's machines**: the suite over HTTPS (f679b86e5, 84 checks) passes on Windows and on ARM Linux (runs 52641059509, 52641064103). The first
  version of it (39cd6a75d, 35 checks, without HTTPS) passes on macOS with Intel and with ARM (run 52620276974). The newest
  join (cd26825f6, 92 checks) passes on Windows, ARM Linux and both Macs.
- A queue worker with tasks, one process: 3,000 deliveries over HTTPS to a receiver that takes 200 ms and refuses every tenth: 15.1 s with 50 at
  once, 4.5 s and 25 MB with 500, none twice, all signatures right.
- The payment service on PostgreSQL 16 (draft of std/postgres, a pool of 20 connections): 200 visitors, 36,000 requests in 12 s, every answer fits the
  database; two crashes of PostgreSQL under load: it goes on by itself, one order whose COMMIT was on its way was told as failed and is there.
- **All of the library that is ready, on language-14** : the suite of next/work 92 of 92, `tests/run.sh tls fetch websocket http server` 192 of 192,
  `library` 144 of 144 (Linux x86-64). Of the 1,680 programs of release 0.3.0 it refuses 39, as language-11 did.
- Bills by mail (std/mail, std/smtp, templates; next/letters): 2,000 through a server that refuses, hangs up and swallows its answers, four times kill -9: none
  arrived twice, none is marked as sent that did not arrive, all contents as they were meant.
- A gateway that asks three services for each answer (server on tasks): 6,374 answers a second; services that hang give a partial answer within
  0.54 s, 17,767 of 17,767; 2,000 visitors who leave in the middle leave nothing behind; 146 MB after 400 visitors at once, and it stays there.
- Eight changes of version in 12 s under load, 4,200 requests over new connections: none failed. With 95d199b41 none over kept-open ones either: 57,220 of 57,220.
- Service: 63,000 answers a second to /health, 38,000 of one row from SQLite, 2,900 orders written (a transaction of
  four statements each, with the worker beside it).
- Disk full: 500 for each order, then right again when there was space; the database whole.
- Five times kill -9 while 8 clients wrote: 12,271 orders were promised, 12,276 in the database, the stock fits.
- 2,512 clients that say nothing: 2,000 are let in (the limit that was set), 408 after 10 s; another client waited 7 s until it was let in, then 1 ms.
- 40 files at most: it waits without using the processor, and goes on when there are some.
- Broken bodies: 900,000 open brackets, 20 digits, 1e400, lone surrogates: 400, in under 100 ms.
- Import: 500,000 rows in 4.2 s and 13 MB (Python with csv and sqlite3: 2.6 s, 17 MB), the same rows in the end.
- Log tool: 400,000 lines in 8.2 s, 13 MB (Python: 3.5 s), the same numbers.
- --check found 11 of 13 usual mistakes that can be known.
- Shipping log lines: 76,415 lines written to a file that was renamed 5 times and cut 5 times, 3 restarts (some with kill -9), a
  receiver that refused 17 of 107 requests: every line arrived once. (A file that is renamed while the shipper is down would lose
  its last lines; that is the program, not OMG.)
- A million sessions in memory: 8,000 reads and 3,000 changes a second, half of them under 0.45 ms, the longest 23 ms (15 s; longer runs meet the pauses above).
- Tasks (unfinished std/tasks): 20,000 deliveries by 3,000 tasks to a slow receiver in 3.0 s, all arrived; 30,000 waiting tasks in
  192 MB; a server in tasks answered 80,871 requests a second; one HTTP client shared by 50 tasks mixed up no answers, also after
  50 calls that were cut off.
- Through C (at -O1): the same suite, 64 of 64 checks. As JavaScript: the tool for logs and the backup tool give the same results
  as in machine code; SQLite is not there, and the error says so.
- Finding out why a program hangs: `gdb -p` on a program that was built as usual names the procs, with `--debug` the lines too.
- The newest language and library (language-11 = eb260fa0a, with 5ng7ki 73de20eb8, ydlzhs, afch99, j5kgmy): the suite `work` passes, 74 of 74, with
  the shop on std/log and std/config; the service is as fast as before.
- Windows programs in Wine 9 (not a real Windows), with sqlite3.dll of sqlite.org beside them: the suite `work` passes, 74 of 74.
  Nothing on Windows can ask a program to end (docs/08-windows.md says so), so a service there is always ended in the middle.
- Windows and ARM Linux, on GitHub's machines: the suite `work` passes with 024feae4a, all seven programs, 74 checks, on Windows
  with the SQLite that Windows brings.
- Backup tool: 100,016 files (996 MB) copied with their SHA-256 in 13.7 s, the next copy with hard links in 2.7 s, checked in
  7.8 s. Compared file by file with Python: contents, rights, times and links equal, also names that are no UTF-8, with line
  ends, 255 letters long; one was missing (the backslash, above). A closed pipe, Ctrl-C and a full disk end it as they should.
- Web application with logins, uploads and search (tests/work/board), with Chromium and with 13 broken or hostile forms: no script
  of a stranger ran, no form of another page did anything, nothing ended in a 500, 5 MB up and down equal.
- A built program in an empty root folder, as in an empty container: 2.4 MB, runs, knows its time zones, can listen, copy itself and
  end with a traceback, also as a user without rights. One with SQLite needs the library of the system beside it (not tried there).
- Runner of jobs (unfinished std/tasks and std/process): 306 programs, 8 at a time, in 3.2 s, with 65 MB of output from one of
  them, one that cannot be started and one that takes too long; no zombies.
- Packages (omg-pkg, a source of my own over http): publish, add, update without surprises, two packages that need different
  versions (told, with who needs what), `fetch --locked` in a clone, offline, a package changed by hand and an archive changed
  on the server (both noticed): all as the page says. There is no public source yet.
- 9,000 open connections that are told about events (runtime of bc372343d): 180,000 of 180,000 messages arrived, half after 41 ms,
  the last after 84 ms, 28 MB.
- A report over 400,000 events (86 MB of JSON, time zones, groups, CSV): 3.7 s and 13 MB (Python 3.0 s, 16 MB), the same file.
- db.backup while the service wrote 3,100 orders a second: five copies in 14 to 19 ms each, all whole, orders and stock fit.
- Handlers, timers and hooks of the HTTP server that raise, recurse without end, answer nothing or never: 500 or 503, a line in the
  log, and the server goes on; 300 MB in one answer.
- The web application for 36 s with 2,800 files of 10 bytes to 5 MB put up, read and mostly removed by 4 people at once: all equal,
  memory 15 to 22 MB.
- Under a steady load memory does not grow: 5 rounds of 2,000 requests that each make 500 texts and keep one, 7.9 to 8.0 MB.
- Tests of one's own with `omg --test --cover`: five tests of the shop's store with SQLite in 0.3 s, failures with values and place.
- After an upgrade: the 1,680 programs of release 0.3.0 in tools/, examples/ and benchmarks/ (with the browser and OMG OS) checked with
  language-11: 39 are refused that 0.3.0 took, all for real mistakes in them: two names declared twice at the top level (one of them
  in a file that 35 programs of the browser use; the changelog says so), a parameter that hid a module, and a list given in place of a dict.
  Not run, only checked. `after-upgrade.sh` beside this file does it for any release.
- A program that finds broken links (std/html, url, fetch) walked through 7,472 pages with 117,723 links, half of them written badly on
  purpose, in 3.5 s and 19 MB: its list is the same, byte for byte, as that of a script in Chromium.
- Dates: 120,000 random questions in all 599 time zones, 1900 to 2100, compared with Python's zoneinfo: no difference (Linux, with the
  zone files of the system), in 0.33 s.
- A search over 60,000 texts (3.1 million words, BM25): the same results as in Python, 2.0 s and 106 MB against 2.9 s and 130 MB.
- Reading settings again on SIGHUP: `signal_action("HUP", "count")` and `signals_seen()`, in machine code, through C and with --vm.
- The bills, the dates and the search give the same results with --vm and as JavaScript; the bills through C too (8.4 s in place of 4.4).
- Generators (hc33qs 41eb2791f): 300,000 lines through three of them in 0.26 s (Python 0.29 s, callbacks 0.17 s), the same results in all ways
  to run them; a loop that stops early closes the file, an error names every generator on the way.
- std/fetch against a server that misbehaves in 40 ways (cut answers, wrong lengths, chunks and gzip, 50 MB in 50 kB, endless headers and
  bodies, redirects in a circle and to a file, one byte every 50 ms): an answer or a NetError that says what was wrong each time, never later than
  the limits, 57 MB at most, and the next request is right.
