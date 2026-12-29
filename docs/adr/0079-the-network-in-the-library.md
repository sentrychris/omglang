# 79. HTTP, TLS, WebSockets and compression are in the standard library

2026-12-29. Accepted.

## Context

A program that wants to fetch something, or answer over HTTPS, finds TCP in the
builtins and nothing above it. The parts exist, inside OMG's own programs: an HTTP
server (`tools/lib/http.omg`), TLS with certificates (in the browser, used by mail,
git, curl and wget as well), three HTTP clients that each know something the others
do not, and gzip. A release does not bring `tools/`, so nobody else can use them.

## Decision

These modules are in `std/`. A program pays for what it imports: a server without
TLS does not compile the certificates of the world.

| Module | What |
| ------ | ---- |
| `std/net` | Connections: `connect`, `listen`, `read`, `write`, `close`, a limit on silence and a deadline |
| `std/tls` | The same on top of any connection: `tls.connect`, `tls.start(c, host, options)`, `tls.server({cert, key})` |
| `std/fetch` | The HTTP client: `fetch.get(url)`, `fetch.post(url, {json: value})`, `fetch.open` for large answers, `fetch.Client` with settings of its own |
| `std/http` | The HTTP server, with the calls that `tools/lib/http.omg` has |
| `std/websocket` | WebSockets, for both sides |
| `std/deflate`, `std/zlib`, `std/gzip`, `std/zstd` | `pack`, `unpack`, and `Packer` and `Unpacker` for pieces: the same four in each |

**The code moves, it is not written again.** What the browser, ssh and mail use lies in
`std/` afterwards, and the old files hand on the names. There is one TLS, not two.
A folder `std/tls/` holds the parts of `std/tls`: programs import only the module,
and nothing is promised about the parts.

**Protocols know nothing of sockets.** TLS and WebSockets are objects that take the
bytes that came and give the bytes to send. They can be tested byte for byte
without a network, and they do not care who waits. Around them is code that waits, with
every wait in one proc of `std/net`. When OMG has tasks
(decision 76), that proc is what lets others go on.

**Safe without being asked.**

- Certificates are checked, and the name in them. There is no switch that turns this
  off for a whole program. `ca` names a file with other authorities, `trust` the
  SHA-256 of one certificate that is believed although nobody vouches for it.
- The authorities are those of the system where it keeps a list as a file (Linux, macOS),
  because that is kept up to date, and Mozilla's list as of the build elsewhere.
  `SSL_CERT_FILE` names another one.
- TLS 1.3 and 1.2, only with a fresh key for each connection and ciphers that notice
  changes. No 0-RTT: what is sent with it can be sent again by others.
- Everything has a limit that a program can change: 30 seconds of silence, 10 redirects,
  answers in memory of 64 MiB, packed ones counted unpacked, and on the server what
  `docs/09-http-server.md` lists. A password or cookie does not follow a redirect to another host.
- Errors are parts of `NetError` ([decision 93](0093-kinds-of-errors-have-parts.md)) and name the
  address: `NetError.Timeout` for silence and deadlines, `NetError.Tls` for certificates and everything
  else about TLS, `NetError.Http` for an answer that is no HTTP or breaks a limit. An answer such as 404 is an
  answer, not an error.
- Ciphers, versions of TLS and authorities may change in every release. A limit gets smaller only
  as a repair of security. Both are named in the changelog.

## What the cryptography was compared with

Nobody outside of this project has reviewed it, and the manual says so at the top. What
moves was compared with the 7,352 questions of Project Wycheproof that concern it, the
vectors of the RFCs, OpenSSL (handshakes, chains, revoked certificates) and a server that
lies ([docs/11-browser.md](../11-browser.md#https)). Those tests go on to run against the
moved code. New is the side of the server, which is compared with
OpenSSL, Go, curl and Chromium. AES looks things up in tables at places that depend on the key;
ChaCha20-Poly1305 does not and is asked for first. Who cannot accept that puts a proxy in front.

## Why not something else

- **The system's TLS** (OpenSSL, Schannel). Reviewed and fast. But every built program
  would need a C library where it runs, a static program would be impossible, and there
  are three interfaces for as many systems. `std/ffi` can call them for whoever wants that.
- **Client and server in one module.** `http.get(url)` is what people write first. Then each
  small server would take six times as long to compile: 170 ms in place of 27.
- **HTTP/2 and 3.** Every server speaks HTTP/1.1. gRPC needs HTTP/2; it can come as another engine
  below the same calls.
- **Callbacks for each connection**, as the server has inside today. Code that waits can be read
  from top to bottom, and tasks make it cheap.

## Consequences

- The names above are promises from the first release that has them.
- WebSockets on the server come with tasks. Until then the server keeps its loop, and a handler that
  computes for a second holds up the others.
- In JavaScript there is no TCP: compression, TLS as an engine and `std/websocket` work there, the rest
  raises a RuntimeError.
- The list of authorities ages in a built program on Windows. A release brings a new one.
