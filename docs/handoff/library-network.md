# The network in the library

`std/net`, `std/fetch`, `std/http`, `std/websocket`, `std/tls`, and `std/deflate`, `zlib`, `gzip` and `zstd`. Why
they are as they are: [ADR 79](../adr/0079-the-network-in-the-library.md). State: complete, on
connections that hold up the whole program while they wait. The browser, mail, git, ssh, curl, wget
and the packages use the same code.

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
| `std/http/two/` | HTTP/2 for both sides ([ADR 125](../adr/0125-http-2-below-the-same-calls.md)): `hpack.omg` and `huffman.omg` pack headers, `engine.omg` is a connection without a network, `serving.omg` is the server's side of it below `loop.omg`. The side of a client is `std/fetch/two.omg` |
| `std/websocket/engine.omg` | Frames, without a network |
| `tools/lib/http.omg`, `inflate.omg`, `tools/browser/tls.omg` and others | Only hand on the old names |

Suites: `pack`, `curves`, `trust`, `tls`, `fetch`, `http`, `http2`, `server`, `websocket`, and the cases `std_*` in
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
- `std/tls/trust.omg` with its list of names costs 0.7 seconds of compiling, `std/fetch` 0.3 to 0.5. A program
  with TLS has 2.8 MB.
- Through C the curves take minutes with `-O3`. The tests use `-O0` or leave it out.
- A list of bytes made by a program is a list of numbers until `to_bytes`: slow, and other code.

## What it does not do

- HTTP/3, early data of TLS 1.3, coming back in TLS 1.2, asking the authority about a certificate
  on the way (OCSP is read when the server sends it).
- TLS 1.2 without "extended master secret" is accepted. Every fault of a certificate sends alert 42. The
  keys of tickets are for one process.
- 512 connections that send half a request can fill a server for 10 seconds
  (`max_connections`, `header_timeout_ms`).

## What nobody has tried

- IPv6, except addresses in tests. Months of running.
- Public web sites from end to end: the container it was written in has a proxy that ends TLS
  itself.
- **A review of the cryptography by somebody from outside.**

## What comes next

1. Tasks ([ADR 76](../adr/0076-tasks.md)): one task for each visitor, a handler that may wait, and
   WebSockets at the port of the server.
2. HTTP/2 as the usual thing: `http2` in `loop.omg` and `fetch.omg` is `false` until it has been used for a while, and
   both pages of the manual say that it will change.
3. The multiplication with two halves as a builtin (ADR 101) in `fields/`, and what else makes TLS faster.
