# HTTP, TLS, WebSockets and compression in std/

State of 2026-12-30, 02:40 UTC. Work stopped here on purpose; everything is committed. Item L64, decisions 79 and 122.

## Branch and base

- Branch `claude/project-thread-j5kgmy`, head `ac4dbd42e`, on GitHub. **Not on main, no pull request.** None of it is in 0.3.1.
- The last 20 commits are this work's newest. They stand on `628b2f819` ("stack-8"): everything that was waiting for the language,
  joined by another agent, with the first version of this library in it (up to `c8e2b506f`). So the branch carries all of stack-8, and
  main lacks some 750 commits of it. main has three commits that the branch lacks (0.3.1).
- **`bin/` is not rebuilt.** Run `scripts/build.sh` twice before trying or testing anything: programs import `bin/std`, and the
  second build is made with the new compiler. When joining, commit `bin/` in a commit of its own.

| Commits | What |
| --- | --- |
| `3c4196d9d` to `7c0c9da98` (7) | Repairs after a safety review of the first version |
| `cfb1098f4` to `150aa83c8` (4) | Decision 122: handlers run in tasks and may wait, answers in pieces, WebSockets at the server's port, leaving in order |
| `41dd8b5ea` to `966ad5927` (4) | From the library's author: `tasks.with_value`, and a transaction of `std/sqlite` belongs to one task. Needed as soon as handlers can wait |
| `a42b3c3b2` to `ac4dbd42e` (5) | Fair turns for TLS handshakes, `hosts` for `websocket.accept`, decision record, `examples/chat.omg` on the new server, `http.current()` |

For whoever takes it over: `docs/handoff/library-network.md` (where things are, rules, traps), `docs/09-http-server.md`, `docs/std/`.

## What passed

| State | Where | Result |
| --- | --- | --- |
| `7c0c9da98` | Linux x86-64 | server, http, trust, tls, websocket, fetch, archives, manual, docs, browser (482), mail (60): all passed. syntax: 1 of 312 failed, see below |
| `7c0c9da98` | GitHub, Windows and Linux on ARM | server, tls, http, trust, fetch, websocket: passed (run 52648645732) |
| `c8e2b506f`, on the older base | GitHub, Intel Mac | server, websocket, fetch, http: passed (run 52642617878) |
| `d89635950` with the last pages | Linux x86-64 | server, http, websocket, tls, trust, fetch, manual, docs: passed. syntax 1 of 312, library 7 of 144 failed, see below |
| `ac4dbd42e` (head) | Linux x86-64 | only docs and the two programs `tests/server/waiting.omg` and `running.omg`, in machine code |

Measured, 60 strangers that begin with TLS again and again (RSA 2,048): a request on an open connection takes 25 ms, 732 before.

## Failing tests, from the base and not from this work

- syntax, "the library does not have what they say is called otherwise": the hints still list `crypto.hash`, `crypto.hmac`, `io` and
  `text`, which the library has by now.
- library, `std/decimal` (5 times): `decimal_test.omg` line 38 calls `same`, and finds a Dict there. Probably decision 105; not looked into.
- library, `std/io` ("the pipes of a program") and `std/unicode` ("every character as in Python"): the tests expect that `none` is shown
  as nothing. Since decision 115 it is the word `none`. The expected texts have to change.

## Not tested

- Handlers that wait (decision 122) on real Windows, ARM and macOS. The first thing to run.
- conformance, sanitize, standalone, fuzz, ssh, git, unix, wifi, pkg and OMG OS on the newest base.
- All 15 findings of the review have a repair, but **the reviewer has not checked those from number 4 on**. Do not release before
  somebody has. See the page about the review.
- **Nobody outside of the project has reviewed the cryptography.** The manual says so; leave that in until somebody has.
- IPv6, public web sites from end to end (the container had a proxy that ends TLS), months of running.
- The mail suite failed once in "the postman fetches, sends, and does without a network" (`none is not a number`), on the older base.
  36 further runs on the new base were fine. The cause is not known.

## Traps

- After a change in `std/`, copy it to `bin/std/` to test (without `ui.omg`), and do not commit that copy.
- The branch `claude/project-thread-gqqul5` (cryptography) changes `std/tls/x509.omg` and moves files such as `der.omg` out of `std/tls`. `7c0c9da98`
  here changes `der.omg` and `x509.omg` too (stricter reading of certificates). Keep both when joining.
- The branch `claude/project-thread-q6z2r8` (HTTP/2) stands on an old draft of this work. `std/http/loop.omg` has changed since:
  jobs have a third part (an answer that only has to be given), the log has a task of its own, and sent pieces are let go in `_gone`.
- `tcp_poll` and `tcp_accept` raise a ValueError when somebody has closed the handle; for the server that means to leave.
- Go 1.24 to 1.26 need `GODEBUG=tlsmlkem=1` in `tests/tls.sh`. Ports of the suites: fetch 21001 on, tls 22000 on, server 23000 on, websocket 24010 on.

## Next step

1. Join stack-8 with main, repair the failing tests above, and run all suites on Linux, Windows, ARM and a Mac.
2. Have the repairs checked again with the review's tests, then join decision 122.
3. Join the cryptography, then HTTP/2, on top.
4. Small things: `std/http` should call `workers.ready()` just before it accepts for the first time, once `std/workers` has it (without it a new
   version of a running server is given up after 30 seconds); `system_authorities()` in `std/tls/trust.omg` for Windows and macOS; keys
   of tickets shared by the copies of a server; bodies of requests in pieces.

## For the records

- CHANGELOG, added: handlers of `std/http` may wait, answers in pieces, WebSockets at the server's port, `http.current()`, the option `hosts` of `websocket.accept`.
- CHANGELOG, better: whoever begins with TLS again and again keeps nobody waiting. Certificates that break the rules of their format are refused.
- STATUS: not above 3 for the network until the review's repairs are checked and Windows, ARM and Macs have run decision 122.
- BACKLOG: L64 stays open for the steps above.
