# HTTP/2 for std/http and std/fetch

State of 2026-12-30. Works, switched off by default, not joined to `main`, with one known fault (below).

## Branch and base

- Branch `claude/project-thread-q6z2r8`, head `c97392588`, all pushed. The seven commits on top are this work.
- Base `95d199b41`: a draft of the web server whose handlers run as tasks. That draft is in this branch, 421 commits
  ahead of `main` as a whole. `claude/project-thread-j5kgmy` has since been put on a newer base (head `7c0c9da9`), so move
  only the seven: `git rebase --onto NEWBASE 95d199b41 claude/project-thread-q6z2r8`. Expect conflicts in
  `std/http/loop.omg`.
- `bin/` is not rebuilt in the branch. Run `scripts/build.sh` before testing, because programs import `bin/std`.
- The first commit (`be1797f6`, `src/compiler.omg`) stands alone: checking that a value is an object of a class no
  longer makes a list each time. That was 15 to 19 percent of a server's time in a profile.
- The last commit ("WIP: a visitor who leaves while answers wait") belongs into the ones for `std/http` and the tests.

## What is there

- `std/http/two/`: `huffman.omg` and `hpack.omg` (RFC 7541), `engine.omg` (RFC 9113, both sides, no network, with
  limits against floods), `serving.omg` (between the engine and `std/http/loop.omg`).
- `std/fetch/two.omg`: the client. Requests of several tasks to one server share a connection.
- For programs: the option `http2` (`false` is usual, `true`, `"plain"` for HTTP/2 without TLS) in `http.server` and
  `fetch`, `max_open_requests_per_connection`, and `version` in requests and answers. Handlers do not change.
- Decision record 125 (still "proposed"), the manual, `docs/std`, `docs/handoff/library-network.md`, and the suite
  `tests/run.sh http2`.

## What passed, and on which state

The whole suite `http2` has not been run on the last commit. On Linux x86-64:

| Check | Result | Ran on |
| --- | --- | --- |
| Visitors who leave in the middle or send damaged frames (`noise.omg`) | 40,000 plain and 6,000 with TLS: nobody held up, nothing left behind, 84 to 87 MB | last commit |
| 27 attacks (`attacks.omg`) | all right, at most 28 MB | before the repair in the last commit |
| Node as a client, plain (`client.js`) | 14 of 14 | last commit |
| Suites `server`, `http`, `websocket`, `types`, `manual`, `docs` | passed | before that repair |
| h2spec | 145 of 145 with TLS; 144 of 145 plain (a broken preface is answered as HTTP/1.1) | before the 4 MiB limit below |
| curl, Go, Node, Chromium, nghttp2 as clients, Go as a server, stopping while 60 clients ask | passed | before the 4 MiB limit |
| Suites `fetch` and `tls` | passed | before the 4 MiB limit |

On GitHub, commit `190a3b8d` (one before the last): Windows passed, where only the parts without separate servers run.
Linux on ARM: 24 of 26. macOS on Intel: 18 of 21. The failures are the two faults below.

## Broken

1. **A small request waits behind a large answer.** `tests/http2/client.js` says "an urgent one overtakes" is wrong,
   on ARM and macOS, plain and with TLS. On Linux x86-64 it passes, also on the last commit, so it depends on the
   speed of the machine. Probable cause, from reading the code and not proven: `Carrier.work` in `serving.omg` starts no handler while more than
   4 MiB (`_HEAVY`) of answers are in memory for a connection, and one answer of 30 MB is enough for that. The limit is there
   because a client can ask for a hundred large answers and take none. It should hold handlers back only
   when the client takes nothing, or always let a few small ones through.
2. **`attacks.omg` stops on macOS**: `tests/http2.sh` gives it a process id, and it then reads `/proc`. Pass the id on Linux only.

## Not tested

- nginx and nghttpd as servers for `std/fetch`; `app.omg` and `ask.omg` on the interpreter and through C; valgrind; macOS on
  ARM; hours of running. Nobody but its author has reviewed it.
- Two tasks that write on one `tls.Connection` at the same time, or one that answers a key update while another
  writes, could mix records. Seen while reading, not tried.

## Speed

Processor time of the server for one request of 13 bytes, 10 connections, best of two runs on a busy machine with 4 cores: HTTP/1.1
24 µs, HTTP/2 35 µs (one at a time) and 29 µs (100 at a time); with TLS 41, 55 and 36 µs. A 5 MB answer without TLS: 4.5 ms and 5.9 ms.
Measured just before the last commit for the small ones.

## Traps

- To test a change in `std/` without a full build: copy it to `bin/std/`, but not `std/ui.omg`, and never commit that.
- The server shares its port with an older copy that still runs, so half of the connections go to the old one. Look for
  leftovers first.
- `serving.omg` has copies of five constants of `loop.omg`, because imports may not go round in a circle. `same.omg` compares them.
- A closed connection could stay in the loop's list `dirty`, and the server then ran in a circle for ever. That is what the last
  commit repairs. Whoever sends for a connection has to look at its state first.
- `tests/http2.sh` skips what is not installed (h2spec, h2load, Go, Node, Playwright), so read its output.

## Next steps

1. Repair the two faults, then run `tests/run.sh http2 server http websocket fetch tls` and h2spec again.
2. Move the seven commits to the newest base, squash the last one, rebuild `bin/` in a commit of its own.
3. Hand over the commit for `src/compiler.omg` by itself.
4. Set decision 125 to accepted. Turn `http2` on by default only in a later version, as the manual says.
