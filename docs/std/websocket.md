<!-- Made from std/websocket.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/websocket

Connections over which both sides send messages at any time, as web pages have them (WebSockets, RFC 6455).

```omg
import "std/websocket" as websocket

alloc w := websocket.connect("wss://example.org/news")
w.send("hello")
loop true {
    alloc message := w.receive()
    if message == none { break }           # the other side has closed
    emit message
}
w.close()
```

A text arrives as a String and bytes as Bytes, each whole and in order. The other side of a chat
or a game is [answer](#answer) in a server on [std/http](http.md), or [accept](#accept) for a
connection of your own.

The usual end is `none` from `receive`. What goes wrong is a `NetError` with the address:
`NetError.Closed` when the connection is lost, `NetError.Http` when the other side does not
answer as a WebSocket or breaks the rules, and those of [std/net](net.md) and std/tls when
there is no connection.

While `receive` waits it asks a silent other side now and then whether it is still there, so
that a connection that is dead does not look like one where nothing happens.

Messages are packed on the way when both sides can. Do not send a secret and something that a
stranger chose in one message: its length then says something about the secret. The option
`compressed: false` leaves packing out.

JavaScript has no connections here: only [Engine](#engine) and [handshake](#handshake) work
there.

| | |
| --- | --- |
| [`Engine`](#engine) | The protocol alone, without a connection: it takes the bytes that came and gives the bytes to send. |
| [`Socket`](#socket) | A WebSocket that is open. |
| [`Socket.receive`](#socketreceive) | The next message: a String or Bytes, or `none` when the other side has closed; `code` and `reason` then say why. |
| [`Socket.send`](#socketsend) | Sends a message: a String as a text, a list of numbers as bytes. |
| [`Socket.ping`](#socketping) | Asks the other side whether it is there. |
| [`Socket.close`](#socketclose) | Ends it. |
| [`connect`](#connect) | Opens a WebSocket at an address that begins with ws:// or wss://, which is the one over TLS. |
| [`handshake`](#handshake) | Says whether a request may become a WebSocket, and what to answer: the server's side of the beginning without a connection, for servers that read requests themselves. |
| [`answer`](#answer) | The answer of a server on [std/http](http.md) to a request for a WebSocket. |
| [`accept`](#accept) | The server's side: makes a WebSocket of a connection that came. |

## Engine

```omg
websocket.Engine(is_client: Bool, options: Dict := {})
```

The protocol alone, without a connection: it takes the bytes that came and gives the bytes to
send. [connect](#connect) and [accept](#accept) use it; take it for a server with its own loop, or
for a connection of another kind. `is_client` says which side this is.

```omg
alloc a := websocket.Engine(true)
alloc b := websocket.Engine(false)
a.send("hello")
a.send(to_bytes([1, 2]))
b.feed(a.take())                           # ["hello", to_bytes([1, 2])]
a.close(1000, "done")
b.feed(a.take())                           # []
[b.ended, b.code, b.reason]                # [true, 1000, "done"]
```

| Call | What it does |
| --- | --- |
| `feed(bytes)` | takes what came, in pieces of any size, and gives a list of the messages that are complete now: Strings and Bytes |
| `take()` | gives the bytes that have to be sent now, which can be none. Ask after each of the other calls, after `feed` as well: pings are answered by themselves |
| `send(message)` | sends a String as a text, and a list of numbers as bytes |
| `send_piece(piece, last)` | sends a part of a message; `last` says that it was the last one |
| `ping()` | asks the other side whether it is there. Its answer is no message, but shows that something comes |
| `close(code, reason)` | says that this is the end, 1000 and `""` when nothing is given. Messages can still come until `ended` |
| `end()` | says that nothing more comes from the network: a NetError.Closed when the other side has not closed before |

| Field | What it is |
| --- | --- |
| `ended` | nothing more comes: the other side has closed, or what it sent broke the rules. Once `take` has nothing left the connection can go |
| `code`, `reason` | why it ended, as for a [Socket](#socket); 0 before the end |

| Option | Usually | What it says |
| --- | --- | --- |
| `most` | 16 MiB | how many bytes a message may have, unpacked |
| `deflate` | `none` | what was agreed on about packing: `{reach, keeps}`, how far back we may copy from, and whether the other side copies from earlier messages |

What breaks the rules, or is larger than `most`, is a NetError.Http in `feed`, after the messages
before it were given; what `take` gives then tells the other side. The opening is not part of
this, see [handshake](#handshake).

## Socket

```omg
websocket.Socket(c, engine: engines.Engine, options: Dict, name: String, place: String, early: Bytes)
```

A WebSocket that is open. [connect](#connect) and [accept](#accept) make it.

| Field | What it is |
| --- | --- |
| `protocol` | the one of the `protocols` that both sides know, or `none` |
| `code`, `reason` | why it ended: `1000` is the usual end, `1001` a page that was left, `1005` that the other side did not say, `1006` a connection that was lost; 0 before the end |
| `request` | with `accept`, what was asked for: `{method, path, headers}` |
| `peer` | the address at the other end |

With tasks one can wait in `receive` while others `send`.

## Socket.receive

```omg
receive(ms: Int? := none)
```

The next message: a String or Bytes, or `none` when the other side has closed; `code` and
`reason` then say why. It waits for ever, or at most `ms` milliseconds: then it is a
NetError.Timeout, and a message can still come later.

## Socket.send

```omg
send(message: String | List | Proc)
```

Sends a message: a String as a text, a list of numbers as bytes. What is too large for the memory
can be a proc that gives the next piece each time, and an empty one at the end. It waits when
the other side does not read.

```omg
w.send("hello")
w.send(files.read_bytes("cat.png"))
w.send(proc() { return file_read(f, 65536) })
```

## Socket.ping

```omg
ping()
```

Asks the other side whether it is there. `receive` does that by itself when nothing comes.

## Socket.close

```omg
close(code: Int := 1000, reason: String := "")
```

Ends it. The other side gets the code and the reason, at most 123 bytes; 1000 is the usual end,
and programs have the codes from 4000 to 4999 for themselves. This waits up to 3 seconds
for the other side to say the same. What it had sent before is lost. Closing twice does no
harm.

## connect

```omg
websocket.connect(address: String, options: Dict := {}): Socket
```

Opens a WebSocket at an address that begins with ws:// or wss://, which is the one over TLS.

```omg
alloc w := websocket.connect("wss://example.org/chat", {protocols: ["chat"], headers: {authorization: "Bearer " + key}})
```

| Option | Usually | What it says |
| --- | --- | --- |
| `protocols` | `[]` | names for what the messages mean, the best first. The server takes one of them, or it is a NetError.Http |
| `headers` | `{}` | `{name: value}` for the first request, a cookie for instance |
| `origin` | none is sent | the page that this comes from, for servers that ask |
| `user`, `password` | | for servers that ask for a name and a password (Basic). They can also stand in the address |
| `timeout_ms` | 30000 | how long it may take until it is open, and then how long the other side may take to read, or to answer a ping |
| `ping_ms` | 20000 | after so much silence `receive` asks whether the other side is there; `none`: never |
| `most` | 16 MiB | how many bytes a message may have, unpacked |
| `compressed` | `true` | whether messages may be packed |
| `proxy`, `tls` | | as in [std/fetch](fetch.md) |
| `connect` | | a proc(host, port) that gives a connection, in place of `net.connect` |

A redirect is not followed, as in browsers: the error names where it leads.

## handshake

```omg
websocket.handshake(request: Dict, options: Dict := {}): Dict
```

Says whether a request may become a WebSocket, and what to answer: the server's side of the
beginning without a connection, for servers that read requests themselves.

```omg
alloc h := websocket.handshake({method: "GET", path: "/", headers: {
    host: "example.org", upgrade: "websocket", connection: "Upgrade", origin: "https://example.org",
    "sec-websocket-key": "dGhlIHNhbXBsZSBub25jZQ==", "sec-websocket-version": "13"
}})
[h.ok, h.status, h.engine.ended]           # [true, 101, false]
websocket.handshake({method: "GET", version: "1.0", headers: {}}).status   # 505
```

`request` is `{method, headers}`, with the names of the headers in small letters, and what came
several times joined with ", ". When it has a `version` as well, that must be "1.1". The answer
has the fields `ok`, `status`, `reply` (the bytes that have to be sent either way), `why` (a text
when it is not `ok`), `protocol`, and `engine`, an [Engine](#engine) for all that comes behind
the request. The options are those of [accept](#accept).

## answer

```omg
websocket.answer(req: Dict, work: Proc, options: Dict := {}): Dict
```

The answer of a server on [std/http](http.md) to a request for a WebSocket. When all is well, the
connection becomes one, and `work` gets the [Socket](#socket); when `work` ends, it is closed.

```omg
app.get("/live", proc(req) {
    return websocket.answer(req, proc(w) {
        loop true {
            alloc message := w.receive()
            if message == none { break }
            w.send("You said: " + message)
        }
    })
})
```

Each has a task of its own, so `work` may wait as long as it likes, and send to others. Hooks of
`before` run first, as for each request. A request that is none for a WebSocket, or
from a page of another site, gets the answer that says so, and `work` does not run. A visitor who
has gone is a NetError.Closed in `work`; you need not catch it. When the server stops, the
other side gets the code 1001, and `work` ends where it waits, with a CancelledError. The options
are those of [accept](#accept).

The server has to run with `app.listen()`.

## accept

```omg
websocket.accept(c, request: Dict? := none, options: Dict := {}): Socket
```

The server's side: makes a WebSocket of a connection that came.

```omg
alloc l := net.listen(8080)
loop true {
    alloc c := l.accept()
    try {
        alloc w := websocket.accept(c)
        loop true {
            alloc message := w.receive()
            if message == none { break }
            w.send(message)
        }
    } except e: NetError { emit e } finally { c.close() }
}
```

It reads the request from the connection. Who has read it already gives it as `request`:
`{method, path, headers}`, with the names of the headers in small letters; nothing behind the
request may have been read. A request that is none for a WebSocket gets an answer that says
so, the connection is closed, and it is a NetError.Http.

| Option | Usually | What it says |
| --- | --- | --- |
| `origins` | the server itself | from which web pages one may come: `["https://example.org"]`, or `["*"]` for all |
| `hosts` | every name | the names that this server goes by: `["example.org"]`. Who asks for another one gets a 421 |
| `protocols` | `[]` | names for what the messages mean that this side knows, the best first |
| `timeout_ms`, `ping_ms`, `most`, `compressed` | | as for [connect](#connect) |

Leave `origins` alone unless pages from elsewhere have to come. Any page that somebody looks at can
open a WebSocket to any server, and the browser sends the cookies for that server along. If
all origins were welcome, such a page could speak in the name of whoever is logged in here. Programs
that are no browser send no origin, and are let in.

A program that serves only its own computer or network says `hosts: ["localhost", "127.0.0.1"]`,
or whatever it is called there. Otherwise a page from outside can give its own name the address of this
computer. For the browser it then belongs to this server, and `origins` lets it in.
