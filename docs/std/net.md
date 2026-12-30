<!-- Made from std/net.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/net

Connections to other programs, on this computer and on others (TCP).

```omg
import "std/net" as net

alloc c := net.connect("example.org", 7000)
try {
    c.write("hello\n")
    emit bytes_to_string(c.read())
} finally { c.close() }
```

The other side waits for whoever comes. This one talks to one after the other:

```omg
alloc l := net.listen(7000)
loop true {
    alloc c := l.accept()
    try { c.write("hello " + c.peer + "\n") } except e: NetError { emit e } finally { c.close() }
}
```

What is sent arrives in the same order, but not in the same pieces: two writes can be one read,
and one write several reads. A protocol has to say where a message ends. For web servers there is
[std/fetch](fetch.md).

What goes wrong is a `NetError` that names the address. Its parts are for what a program may
want to answer in another way: `NetError.Timeout`, `NetError.Refused` (nobody listens there),
`NetError.NotFound` (no such host), `NetError.Unreachable`, `NetError.Closed` (the other end is
gone) and `NetError.Busy` (somebody else listens at this port).

A connection stays open until it is closed or the program ends, also when nothing refers to it
any more: close it in a `finally`. JavaScript has no such connections, so there every call is a
RuntimeError.

| | |
| --- | --- |
| [`Connection`](#connection) | A connection. |
| [`Connection.read`](#connectionread) | The bytes that have come, as soon as there are any, and at most so many. |
| [`Connection.write`](#connectionwrite) | Sends all of a text or of bytes. |
| [`Connection.finish`](#connectionfinish) | Says that nothing more will be written: the other side reads the end. |
| [`Connection.waiting`](#connectionwaiting) | Whether `read` has an answer without waiting: something has come, or the end. |
| [`Connection.close`](#connectionclose) | Ends it for both directions. |
| [`connect`](#connect) | A connection to a port of a host. |
| [`Listener`](#listener) | Waits for connections at a port. |
| [`Listener.accept`](#listeneraccept) | The next connection. |
| [`Listener.close`](#listenerclose) | Ends it. |
| [`listen`](#listen) | Waits for connections at a port. |
| [`pair`](#pair) | Two connections, `[a, b]`: what is written to one is read from the other. |

## Connection

```omg
net.Connection(handle, host, port, options)
```

A connection. `connect`, `accept` and `pair` make them.

| Field | What it is |
| --- | --- |
| `timeout_ms` | how long the other side may be silent in one `read` or `write` before that is a NetError.Timeout: 30000 if nobody says something else, `none` for ever |
| `deadline` | a moment of `clock_ms()` from which on every call is a NetError.Timeout, or `none` |
| `host`, `port` | where it was asked to go |
| `peer` | the address at the other end, with its port |
| `handle` | for the built-in functions such as `tcp_local`; `none` once it is closed |

The first two can be changed at any time. Whatever has them and `read`, `write` and `close` can
stand for a connection.

## Connection.read

```omg
read(most: Int := 65536): Bytes
```

The bytes that have come, as soon as there are any, and at most so many. None at all means
that the other side has nothing more to say.

```omg
alloc [a, b] := net.pair()
a.write("hello")
a.finish()
bytes_to_string(b.read())              # "hello"
length(b.read())                       # 0
```

## Connection.write

```omg
write(data: String | List)
```

Sends all of a text or of bytes. It waits when the other side does not read.

## Connection.finish

```omg
finish()
```

Says that nothing more will be written: the other side reads the end. What it still has to
say can be read here.

## Connection.waiting

```omg
waiting(ms: Int := 0): Bool
```

Whether `read` has an answer without waiting: something has come, or the end. With `ms` it
waits so long for that, and can come back earlier; below 0 it waits for ever.

## Connection.close

```omg
close()
```

Ends it for both directions. Closing twice does no harm.

## connect

```omg
net.connect(host: String, port: Int, options: Dict := {}): Connection
```

A connection to a port of a host. The host is a name, an IPv4 or an IPv6 address, or
`"unix:/path"` for a socket that is a file on this computer (its port does not matter). When a
name has several addresses they are tried in turn.

```omg
alloc c := net.connect("example.org", 7000, {timeout_ms: 5000})
```

| Option | Usually | What it says |
| --- | --- | --- |
| `timeout_ms` | 30000 | how long it may take to connect, and then how long the other side may be silent |
| `deadline` | `none` | a moment of `clock_ms()` by which everything has to be done |

Looking up the name is not counted: the system has its own limit for that, about 20 seconds.

## Listener

```omg
net.Listener(handle, host, port, options)
```

Waits for connections at a port. `listen` makes it. Its fields are `host`, `port` and `handle`.

## Listener.accept

```omg
accept(ms: Int? := none): Connection
```

The next connection. It waits for ever, or at most `ms` milliseconds; then it is a
NetError.Timeout.

## Listener.close

```omg
close()
```

Ends it. The connections that came stay open.

## listen

```omg
net.listen(port: Int, options: Dict := {}): Listener
```

Waits for connections at a port. With the port 0 the system chooses one, and `port` of the
result says which.

```omg
alloc l := net.listen(0)
alloc c := net.connect("127.0.0.1", l.port)
c.write("hello")
bytes_to_string(l.accept().read())         # "hello"
```

| Option | Usually | What it says |
| --- | --- | --- |
| `host` | `"127.0.0.1"` | who can connect: only programs on this computer. `"0.0.0.0"` is for everybody who reaches this computer by IPv4, `"::"` by IPv6 or IPv4, and `"unix:/path"` is a socket that is a file |
| `timeout_ms` | 30000 | the `timeout_ms` of the connections that come |

## pair

```omg
net.pair(): [Connection]
```

Two connections, `[a, b]`: what is written to one is read from the other. For tests, and to
talk to a copy of the program that `fork` makes. Not in programs built through C on Windows.

```omg
alloc [a, b] := net.pair()
a.write("ping")
bytes_to_string(b.read())                  # "ping"
```
