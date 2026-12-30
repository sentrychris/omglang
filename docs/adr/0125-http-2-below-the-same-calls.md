# 125. HTTP/2 below the same calls

2026-12-29. Proposed.

## Context

`std/http` and `std/fetch` speak HTTP/1.1 ([decision 79](0079-the-network-in-the-library.md)). There one connection has
one answer at a time: a page with fifty pictures opens six connections and waits, a service that asks
another one for many small things opens a connection for each at the same time, and each costs a handshake of
TLS. HTTP/2 ([RFC 9113](https://www.rfc-editor.org/rfc/rfc9113)) has many requests on one connection and sends headers
that come again as one byte. gRPC needs it.

It also brought a row of attacks of its own, in which a few bytes of a client make much work for a server: streams that
are opened and taken back at once (CVE-2023-44487), or that the server itself is led to end
(CVE-2025-8671), headers without an end (CVE-2024-27316), and floods of pings, settings and empty frames (CVE-2019-9511 to
9518). Nearly every server had them.

## Decision

**A program does not change.** Handlers, `fetch.get` and all the others are what they were. The two sides agree in the
handshake of TLS (ALPN) which protocol they talk, and one that does not know HTTP/2 gets HTTP/1.1.

What a program can see:

| Where | What |
| ----- | ---- |
| `http.server({http2: ...})` | `true`: visitors by HTTPS that can talk HTTP/2 do. `false`: never. `"plain"`: also without TLS, with those who begin with it and do not ask ("prior knowledge"), for a server behind a proxy |
| `http.server({max_open_requests_per_connection: 100})` | how many requests one connection of HTTP/2 may have at the same time |
| `req.version` | `"2"`, beside `"1.1"` and `"1.0"`. The manual says that more may come |
| `fetch.get(url, {http2: ...})` | the same three. `"plain"` counts as `true` for `https://`, and for `http://` says that the server is known to talk it |
| `answer.version` | which it was: `"2"`, `"1.1"` or `"1.0"`, and later maybe others |
| `answer.reason` | HTTP/2 does not send the words; they are the usual ones for the status |

The other options count for HTTP/2 as well, each for one request where it was for one request:
`max_header_bytes`, `max_body_bytes`, `header_timeout_ms`, `body_timeout_ms`, `write_timeout_ms`,
`handler_timeout_ms`. `idle_timeout_ms`, `max_connections` and `max_requests_per_connection` are about the connection. After the last request
the server says so and answers those that are already on their way, so none is lost.

Headers that are about one connection (`Connection`, `Keep-Alive`, `Transfer-Encoding`, `Upgrade`) do not exist in
HTTP/2. From an answer or a request of the program they are left out; from the other side they are an error, as the RFC wants it. WebSockets
stay on HTTP/1.1, which browsers ask for by themselves.

**The usual value of `http2` is `false` at first, and will be `true`.** The manual says so from the beginning, so that nobody
relies on the other. It changes in a version of its own, after this one has been used.

**There is one engine for both sides**, `std/http/two/engine.omg`, that knows no network, as in std/tls and
std/websocket. A request on a server is one of its loop's connections, whose bytes go to the engine in place of a
socket. So routes, hooks, files, packing, the log and all limits exist once.

**The limits are in it from the start.**

- A request that was taken back counts among the hundred until its handler has really ended. One whose handler has
  not begun never runs.
- What costs the other side little and us more has a price, and a connection has a purse that fills again with
  time and with every answer that is taken: 200 requests taken back at once and as many each second, more only
  beside requests that are answered. Pings, settings, empty frames and headers in crumbs pay as well. Whoever has nothing left is
  thrown out with ENHANCE_YOUR_CALM.
- Headers are counted unpacked, with 32 bytes for each, and packed, over all their frames.
- Who does not read what we send is not read from either.
- Of bodies that are on their way each may bring 16 KB. More is allowed to as many at a time as fit in twice
  `max_body_bytes`, the oldest first.
- Of an answer in pieces at most 64 KB wait for a visitor who does not take them; then `out.write` waits. And while 4 MiB of
  answers are in memory that a connection has not taken, no other handler begins for it.

A program cannot see these numbers, and they may grow with any version. They get smaller only as a
repair of security, as [decision 79](0079-the-network-in-the-library.md) says of all limits.

## Why not something else

- **A module of its own, `std/http2`.** Then every program would have to choose, and most would choose wrong.
- **On from the first day.** h2spec, the attacks above and clients of others (curl, nghttp2, Go, Node, Chromium) have
  been tried against it, but nobody has used it for a month. A fault in it would then hit servers whose owners never asked for it.
- **Also without TLS by itself.** A server that is reached through a proxy could then be talked to in a protocol that the
  proxy does not check. Whoever needs it says so. `Upgrade: h2c` is not there at all: RFC 9113 took it out.
- **Server push.** Browsers have removed it. A client here refuses it.
- **The tree of priorities** of the first HTTP/2. RFC 9113 took it out. The header `priority` (RFC 9218), which browsers send, is
  heard.

## Consequences

- A small server without TLS compiles the engine as well: how much longer that takes is measured and stands in
  [the handoff page](../handoff/library-network.md).
- A client that asks a server for many things at once needs tasks ([decision 76](0076-tasks.md)): then they share one connection.
- What comes behind a body (trailers) is read and dropped, as with HTTP/1.1. gRPC needs it, and gets it from the engine.
- HTTP/3 is another protocol on UDP and has nothing of this but the names.
