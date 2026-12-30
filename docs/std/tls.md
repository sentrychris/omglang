<!-- Made from std/tls.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/tls

Connections that nobody on the way can read or change (TLS 1.3 and 1.2).

**Nobody outside of the project has reviewed this TLS or the cryptography in it.** They are
written in OMG and compared with OpenSSL, Go and collections of test vectors, which finds
mistakes and proves nothing. Where a break would be very costly, put a proxy with
a reviewed TLS (nginx, HAProxy, Caddy) in front of a server.

```omg
import "std/tls" as tls

alloc c := tls.connect("example.org", 443)
try {
    c.write("GET / HTTP/1.0\r\nHost: example.org\r\n\r\n")
    emit bytes_to_string(c.read())
} finally { c.close() }
```

A server has a certificate and its key. It takes connections of [std/net](net.md) and starts TLS
on each:

```omg
alloc settings := tls.server({cert: "site.pem", key: "site.key"})
alloc l := net.listen(8443)
loop true {
    alloc below := l.accept()
    try {
        alloc c := settings.start(below)
        c.write("hello\n")
        c.close()
    } except e: NetError { emit e } finally { below.close() }
}
```

The certificate of a server has to lead to an authority that is believed, has to be good today,
and has to be for the name that was asked for. There is no option to do without that. For servers
of one's own there is the option `ca`: the certificate of one's own authority.

Whatever is wrong with the other side, and whatever was changed on the way, is a `NetError.Tls`.
So is a connection that ends without the good-bye of TLS: something may be missing then. The
other parts of `NetError` are those of std/net. JavaScript has no such connections.

`client(host, options)` and `server(options).engine()` give the engine alone, which knows no
network, for programs that have many connections at once: `std/tls/engine.omg` says how.

| | |
| --- | --- |
| [`Connection`](#connection) | A connection with TLS on top of another one. |
| [`Connection.read`](#connectionread) | The bytes that have come, as soon as there are any, and at most so many. |
| [`Connection.write`](#connectionwrite) | Sends all of a text or of bytes. |
| [`Connection.finish`](#connectionfinish) | Says that nothing more will be written. |
| [`Connection.waiting`](#connectionwaiting) | Whether `read` has an answer without waiting: something has come, or the end. |
| [`Connection.close`](#connectionclose) | Ends it, and the connection below as well. |
| [`client`](#client) | The engine of a client for the server `host`, with the options of `connect`, for programs that move the bytes themselves. |
| [`start`](#start) | TLS on top of a connection that is there already, with the options of `connect`. |
| [`connect`](#connect) | A connection to a port of a host, once it is secure. |
| [`Server`](#server) | What a server needs for all its connections, with the files read. |
| [`Server.engine`](#serverengine) | The engine for one client, for programs that move the bytes themselves. |
| [`Server.over`](#serverover) | The connection for an engine whose handshake is done, on top of the one that its bytes came from. |
| [`Server.start`](#serverstart) | The secure connection to a client that came. |
| [`server`](#server-1) | The settings of a server. |
| [`self_signed`](#self_signed) | A certificate for these names and addresses, and its key, to try things out with. |

## Connection

```omg
tls.Connection(bottom, engine, host: String)
```

A connection with TLS on top of another one. `connect` and `start` make them.

It has what a connection of [std/net](net.md) has, `timeout_ms` and `deadline` among it, and also
`info`, a dict with what the two sides agreed on:

| Name | What it is |
| --- | --- |
| `version` | `"TLS 1.3"` or `"TLS 1.2"` |
| `cipher` | its name in the rules of TLS |
| `protocol` | the one that both can talk (ALPN), or `none` |
| `certificate` | that of the other side, in DER, or `none` for a client that shows none |
| `resumed` | whether a ticket of a connection before made it quicker. `certificate` is the one that was shown then |
| `host` | for a server: the name that the client asked for, or `""` |

## Connection.read

```omg
read(most: Int := 65536): Bytes
```

The bytes that have come, as soon as there are any, and at most so many. None at all means
that the other side has said good-bye.

## Connection.write

```omg
write(data: String | List)
```

Sends all of a text or of bytes.

## Connection.finish

```omg
finish()
```

Says that nothing more will be written. What the other side still has to say can be read.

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

Ends it, and the connection below as well. Doing it again does no harm.

## client

```omg
tls.client(host: String, options: Dict := {}): clients.Client
```

The engine of a client for the server `host`, with the options of `connect`, for programs that
move the bytes themselves.

## start

```omg
tls.start(c, host: String, options: Dict := {}): Connection
```

TLS on top of a connection that is there already, with the options of `connect`. When this
fails, the connection below is still open and has to be closed by whoever made it. After that,
closing the new one closes both.

## connect

```omg
tls.connect(host: String, port: Int, options: Dict := {}): Connection
```

A connection to a port of a host, once it is secure.

| Option | What it is |
| --- | --- |
| `ca`, `trust` | which authorities are believed: `std/tls/trust.omg` says more |
| `protocols` | what we want to talk (ALPN), the best first: `["h2", "http/1.1"]` |
| `cert`, `key` | who we are, for servers that ask: PEM files, or their text |
| `versions` | `["TLS 1.3", "TLS 1.2"]`, or one of them |
| `timeout_ms`, `deadline` | as in std/net. The whole handshake has to be done in `timeout_ms` as well |

## Server

```omg
tls.Server(options: Dict)
```

What a server needs for all its connections, with the files read. `server` makes it, once.
`trouble` is `none`, or says why the newest files of its certificates are not in use: they cannot be
read or do not fit together.

## Server.engine

```omg
engine(): servers.Server
```

The engine for one client, for programs that move the bytes themselves.

## Server.over

```omg
over(c, engine): Connection
```

The connection for an engine whose handshake is done, on top of the one that its bytes came from. For
programs that moved the bytes themselves so far.

## Server.start

```omg
start(c): Connection
```

The secure connection to a client that came. When this fails, the connection below is still
open and has to be closed by whoever made it.

## server

```omg
tls.server(options: Dict): Server
```

The settings of a server.

| Option | What it is |
| --- | --- |
| `cert`, `key` | its certificate, with those that lead to its authority behind it, and its key: PEM files, or their text |
| `names` | more of them, `[{cert: ..., key: ...}, ...]`. Each client gets the one for the name it asks for, and the first one if there is none |
| `protocols` | what it can talk (ALPN), the best first |
| `client_ca` | the authority whose certificates visitors have to show |
| `versions` | `["TLS 1.3", "TLS 1.2"]`, or one of them |

Take a certificate with an ECDSA key, P-256, where you can choose (`certbot` does so by itself). The
server signs once for each client that comes. With an RSA key of 2048 bits that takes about five times as
long, and with 4096 bits thirty times, so that few strangers can keep a server busy.

The files are looked at again every 5 seconds, when a client comes. So a renewed certificate is
used without a new start. Until its files are whole and fit together, the old one stays.

## self_signed

```omg
tls.self_signed(names: [String] := ["localhost", "127.0.0.1", "::1"], days: Int := 365): Dict
```

A certificate for these names and addresses, and its key, to try things out with. Nobody but
itself has signed it, so no client believes it unless it is told to, with one of the options
`ca: me.cert` or `trust: me.fingerprint`. A browser warns of it.

```omg
alloc me := tls.self_signed(["localhost"])
dict_keys(me)                              # ["cert", "key", "fingerprint"]
alloc settings := tls.server({cert: me.cert, key: me.key})

alloc c := tls.connect("localhost", 8443, {ca: me.cert})
```
