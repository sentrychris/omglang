# The network in the library

`std/net`, `std/fetch`, `std/http`, `std/websocket`, `std/tls`, and `std/deflate`, `zlib`, `gzip` and `zstd`. Why
they are as they are: [ADR 79](../adr/0079-the-network-in-the-library.md), and
[ADR 122](../adr/0122-handlers-may-wait.md) for handlers that wait. State: complete. In a task every wait lets
the others go on. The browser, mail, git, ssh, curl, wget and the packages use the same code. Another agent, who had not
written it, attacked all of it on 2026-12-29 and 30; what was found is repaired.

## Where it is

| | |
| --- | --- |
| `std/NAME.omg` | What programs see. Its comments are the page in [`docs/std/`](../std/README.md) |
| `std/NAME/` | Parts. Nothing is promised about them, but others in the repository import some |
| `std/net.omg` | Every wait is in `_wait`, and every new connection in `_dial` |
| `std/tls/engine.omg`, `client.omg`, `server.omg` | TLS without a network: bytes in, bytes out |
| `std/tls/trust.omg` | Whom to believe: authorities, names, revoked certificates |
| `std/tls/numbers.omg`, `fields/`, `p256.omg` and so on | Curves and RSA. `fields/` is written by `tools/dev/mkfields.omg` |
| `std/fetch/wire.omg` | HTTP from the side of a client, `std/http/reading.omg` and `loop.omg` from that of a server |
| `Loop` in `std/http/loop.omg` | The server. `turn` is one turn of it, `serve` all of them with tasks. `_dispatch` makes a job of a request, `_start_hand` and `_work_off` give the jobs to tasks, `_work_for` does one, `_give_away` hands a connection to a WebSocket |
| `std/websocket/engine.omg` | Frames, without a network. `opening.omg` the request before them |
| `tools/lib/http.omg`, `inflate.omg`, `tools/browser/tls.omg` and others | Only hand on the old names |

Suites: `pack`, `curves`, `trust`, `tls`, `fetch`, `http`, `server`, `websocket`, and the cases `std_*` in
`conformance`. Most compare with another program (OpenSSL, Go, Node, Python, curl, Chromium) and
leave that part out where it is not installed.

## Rules

- What comes from outside is never believed: whatever grows has a limit, and what could be read in two
  ways is an error. Damage at random belongs to every test of something that reads.
- A secret may not decide about a branch, an index or the time. `tests/curves.sh` counts the
  instructions with valgrind, on Linux x86-64.
- A new cipher, version or authority may come with any release. A limit gets smaller only as a repair of
  security. Both go into the changelog.
- The parts of `std/tls` for the mathematics may not import anything that programs without TLS then carry.

## Traps

- `bin/std` is what programs import, and only `scripts/build.sh` copies it. Copy `std/` there by hand to
  test, and do not commit that.
- `tcp_poll` and `tcp_accept` raise a ValueError for a handle that somebody has closed. For the server that means: leave
  (`_leave`), because `std/workers` closes the listening socket of a version that is to go.
- What a handler writes while the loop sleeps in `tcp_poll` needs `_ring`, or it goes out only at the next event.
- With the option `log` as a proc, that proc runs in a task (`_write_lines`), not where `log` is called.
- Tests that open thousands of connections run out of ports on macOS. Windows waits up to 16 ms in each short poll, and two seconds
  for a connection that is refused.
- Go 1.24 to 1.26 leave X25519MLKEM768 out in a program without go.mod, unless `GODEBUG=tlsmlkem=1`.
- `std/tls/trust.omg` with its list of names costs 0.7 seconds of compiling, `std/fetch` 0.3 to 0.5. A program
  with TLS has 2.8 MB.
- Through C the curves take minutes with `-O3`. The tests use `-O0` or leave it out.
- A list of bytes made by a program is a list of numbers until `to_bytes`: slow, and other code.

## What it does not do

- HTTP/2, HTTP/3, early data of TLS 1.3, coming back in TLS 1.2, asking the authority about a certificate
  on the way (OCSP is read when the server sends it).
- TLS 1.2 without "extended master secret" is accepted, a server of 1.2 that does not say that it starts over safely (RFC 5746) is not.
  Every fault of a certificate sends alert 42. The
  keys of tickets are for one process.
- 512 connections that send half a request can fill a server for 10 seconds
  (`max_connections`, `header_timeout_ms`).

## What nobody has tried

- IPv6, except addresses in tests. Months of running.
- Public web sites from end to end: the container it was written in has a proxy that ends TLS
  itself.
- **A review of the cryptography by somebody from outside.**

## What comes next

1. HTTP/2, for both sides, below the same calls (ADR 125).
2. Keys of tickets that the copies of a server share, so that a visitor can come back to any of them.
3. Bodies of requests in pieces: now all of one is in memory before the handler runs (`max_body_bytes`).
4. The certificates that Windows and macOS trust, `system_authorities()` (ADR 120), in `std/tls/trust.omg`.
