# 09 — The web server

[`std/http`](std/http.md) is a server for HTTP/1.1 and HTTP/2 written in OMG. A program imports it, says which
proc answers for which path, and calls `listen()`. It is one process with one loop: a client that is
slow holds up nobody else, a handler that waits for something neither, and a thousand open
connections take a few megabytes. The same code runs on Linux, macOS and Windows, interpreted or built.

This page goes through it once. [Its reference](std/http.md) has every call and every option.
A first program that uses it, step by step, is in [the guide](guide/README.md).

- [A server with routes](#a-server-with-routes)
- [Requests and answers](#requests-and-answers)
- [When something is wrong](#when-something-is-wrong)
- [Forms and what is sent with them](#forms-and-what-is-sent-with-them)
- [Files](#files)
- [Handlers that wait](#handlers-that-wait)
- [Answers in pieces](#answers-in-pieces)
- [WebSockets](#websockets)
- [Answering later](#answering-later)
- [Before and after the routes](#before-and-after-the-routes)
- [HTTPS](#https)
- [HTTP/2](#http2)
- [Packed answers](#packed-answers)
- [On the open internet](#on-the-open-internet)
- [Stopping](#stopping)
- [The log](#the-log)
- [What it does with the protocol](#what-it-does-with-the-protocol)
- [How fast it is](#how-fast-it-is)
- [Several processors](#several-processors)
- [The builtins underneath](#the-builtins-underneath)
- [What it does not do](#what-it-does-not-do)

## A server with routes

<!-- file: notes.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/http" as http

alloc notes := {}
alloc app := http.server({port: 8080})

app.get("/", proc(req) { return http.text(200, f"{length(notes)} notes\n") })
app.get("/notes/:name", proc(req) {
    if req.params.name not in notes { return http.error_page(404) }
    return http.json(200, notes[req.params.name])
})
app.put("/notes/:name", proc(req) {
    notes[req.params.name] := http.body_json(req)
    return http.empty(204)
})
app.listen()
```

<!-- omg: goes on -->
```console
$ omg notes.omg
http: listening on http://127.0.0.1:8080
```

```console
$ curl -s -X PUT -d '{"text": "buy milk"}' http://127.0.0.1:8080/notes/today
$ curl -s http://127.0.0.1:8080/notes/today
{"text":"buy milk"}
$ curl -s http://127.0.0.1:8080/
1 notes
```

A handler takes a request and returns an answer. In a pattern `:name` stands for one part of the
path, and `*name` at the end for all that is left, slashes included; `req.params` has what stood
there, decoded. Routes are tried in the order in which they were added.

- A path that no route has is a 404. `app.not_found(handler)` makes another page of it.
- A path that has routes, but not for this method, is a 405 with the header `Allow`.
- HEAD is answered by the route for GET, without the body. OPTIONS gets the header `Allow`.

`127.0.0.1` is this computer, and nobody else can reach the server. The option
`host: "0.0.0.0"` lets others in, and `"::"` those with IPv6 as well.

Handlers change places only where one of them [waits](#handlers-that-wait). That makes a server simple
to write, because no two of them ever change a variable at the same time. It also means that one
that computes for a second holds up everybody for that second.

## Requests and answers

| Of a request | |
| --- | --- |
| `req.method`, `req.path` | `"GET"` and `"/a b"`: the path is decoded and has no `.` or `..` in it |
| `req.params`, `req.query` | what the pattern caught, and what stands behind the `?`, as dicts |
| `req.host`, `req.peer` | the name that the client asked for, and the address of the client |
| `http.header(req, "User-Agent")` | a header, `""` when it was not sent |
| `http.body_json(req)` | the value that was sent as JSON |
| `http.form(req)`, `http.cookies(req)` | the fields of a form, the cookies: dicts |
| `http.body_text(req)`, `req.body` | the body as text, or as bytes |
| `http.get(req.query, "page", "1")` | a value of a dict, or another when it is not there |

| An answer | |
| --- | --- |
| `http.text(status, text)`, `http.html(status, text)` | text, or a page |
| `http.json(status, value)` | any value, as JSON |
| `http.bytes(status, type, bytes)` | bytes, with their content type |
| `http.redirect(status, address)` | "it is over there", 303 after a form |
| `http.empty(204)`, `http.error_page(404, "no such link")` | nothing, or the small page for an error |
| `http.send_file(req, path)` | a file |
| `http.response(status, headers, body)` | just what you say |

An answer is a dict, `{status: ..., headers: ..., body: ...}`, and can be changed like any other. A
header with a list as its value is sent several times. `http.set_cookie` puts a cookie into an answer
and gives the answer back:

```omg
;;;omg
import "std/http" as http

alloc r := http.set_cookie(http.text(200, "welcome back\n"), "sid", "31", {max_age: 3600})
emit r.headers["Set-Cookie"]    # sid=31; Path=/; Max-Age=3600; HttpOnly; SameSite=Lax
```

So scripts of the page do not see it, and other sites cannot send it along with what they make a
browser do. On a site with HTTPS say `secure: true` as well; all options are
[in the reference](std/http.md#set_cookie).

The server adds `Date`, `Server`, `Content-Length` and what the connection needs.

**Text of strangers in a page** has to go through `http.html_escape`, or it can bring a script with
it. In a header nothing has to be done: a line break in one is an error, and `http.redirect` spells
what cannot stand in an address.

## When something is wrong

A handler that raises `BadRequest` tells the client: it is a 400 with that text, as plain text.
`http.body_json` raises it as well, when the body is no JSON, and so does `http.body_text` when it is no
UTF-8. Any other error is a mistake of the program: it is written to the error output with the lines
it went through, the client gets a 500 that says nothing about it, and the next request is served
as usual.

<!-- file: add.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/http" as http

alloc app := http.server({port: 8080})
app.post("/add", proc(req) {
    alloc given := http.body_json(req)
    if type_of(given) != type_of([]) { raise("BadRequest", "send a list of numbers") }
    alloc sum := 0
    for n in given { sum += n }
    return http.json(200, sum)
})
app.listen()
```

<!-- omg: goes on -->
```console
$ omg add.omg
http: listening on http://127.0.0.1:8080
```

```console
$ curl -s -d '[1, 2.5]' http://127.0.0.1:8080/add
3.5
$ curl -s -d '{}' http://127.0.0.1:8080/add
send a list of numbers
$ curl -s -d '[1, ' http://127.0.0.1:8080/add
the body is no JSON
$ curl -s -o /dev/null -w '%{http_code}' -d '[null]' http://127.0.0.1:8080/add
500
```

The last one is an error in `add.omg` itself, which says:

```
http: POST /add failed: TypeError: Cannot add a number and none
  File "add.omg", line 9, column 27, in __anon_1
    for n in given { sum += n }
                         ^^
```

`app.on_error(proc(req, err) { ... })` is told about both kinds, and may give another answer.
`traceback()` in it gives these lines.

## Forms and what is sent with them

`http.form(req)` has the fields of a form as a dict, and `http.form_all(req)` all values of each, for
boxes to tick. Files come with a form that says `enctype="multipart/form-data"`, and
`http.files(req)` has them:

<!-- file: pictures.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/files" as files
import "std/http" as http
import "std/random" as random

alloc app := http.server({port: 8080, max_body_bytes: 20_000_000})
app.get("/", proc(req) {
    return http.html(200, "<form method=post action=/add enctype=multipart/form-data><input name=title><input type=file name=picture><button>Send</button></form>")
})
app.post("/add", proc(req) {
    alloc title := http.get(http.form(req), "title", "")
    alloc kept := 0
    for file in http.files(req) {
        if not (file.type in ["image/jpeg", "image/png"]) { raise("BadRequest", "only JPEG and PNG, please") }
        make_dir("pictures")
        files.save(f"pictures/{random.token()}", file.body)
        kept += 1
    }
    return http.text(200, f"{title}: {kept} kept\n")
})
app.listen()
```

<!-- omg: goes on -->
```console
$ omg pictures.omg
http: listening on http://127.0.0.1:8080
```

```console
$ printf 'not really one' > cat.png
$ curl -s -F title=Cat -F picture=@cat.png http://127.0.0.1:8080/add
Cat: 1 kept
$ curl -s -F picture=@pictures.omg http://127.0.0.1:8080/add
only JPEG and PNG, please
```

The name of a file and its type are what the sender says, so the program above gives it a name of its
own. The whole request is in memory while it is read: `max_body_bytes` is the limit, and the usual
megabyte is little for pictures.

## Files

<!-- omg: part -->
```omg
app.files("/", "public")
app.files("/films", "films", {listing: true, cache_control: "max-age=3600"})
app.get("/report", proc(req) { return http.send_file(req, "reports/latest.pdf") })
```

`app.files(prefix, folder)` gives out what is in a folder: `index.html` for the folder itself, and with
`listing: true` a list where there is none. Browsers ask each time whether a file is still the
same and get a short 304 when it is; `cache_control` changes that. Parts of files (`Range`) are what
lets a browser jump about in a film. A large file is read piece by piece, never as a whole.

Nothing leads out of the folder, however the path is written, except links that lie in it. Names
that begin with a dot are not given out, and neither are names that mean something else on Windows
(`NUL`, `a.txt.`, `a:b`), so that a program behaves the same everywhere. `http.send_file` takes any
path: do not put into it what a stranger has sent.

Without writing a program, `omg tools/site/http_server.omg FOLDER PORT` in this repository serves a
folder.

## Handlers that wait

A handler may wait: for another server, for a program, for the time. The others go on meanwhile.

<!-- file: weather.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/fetch" as fetch
import "std/http" as http
import "std/tasks" as tasks

alloc app := http.server({port: 8080})
app.get("/temperature/:town", proc(req) {
    sleep_ms(200)                    # the thermometer is slow
    return http.text(200, f"{length(req.params.town)}")
})
app.get("/warmest", proc(req) {
    alloc towns := ["Rome", "Reykjavik", "Lima"]
    alloc all := tasks.map(towns, proc(town) { return int(fetch.get(f"http://127.0.0.1:8080/temperature/{town}").text()) })
    return http.json(200, {warmest: towns[1], degrees: all})
})
app.listen()
```

<!-- omg: goes on -->
```console
$ omg weather.omg
http: listening on http://127.0.0.1:8080
```

```console
$ curl -s http://127.0.0.1:8080/warmest
{"warmest":"Reykjavik","degrees":[4,9,4]}
```

That takes 200 milliseconds and not 600: `tasks.map` asks for all three at once, and this server answers
three requests of its own while the handler of `/warmest` waits for them.

`listen()` makes a task of [`std/tasks`](std/tasks.md) of each request. What waits is `sleep_ms`, connections
([`std/net`](std/net.md), [`std/fetch`](std/fetch.md) and all that is built on them), programs that are
started, `tasks.Channel` and `tasks.Lock`. Computing, files and SQLite do not wait: they hold up everybody for as long as they take, which for a
query that finds its row by a key is some microseconds.

- **What two handlers share** can change while one of them waits, and at no other time. Between
  reading a counter and writing it back there must be no waiting, or a `tasks.Lock` around both.
- **The time is up** after `handler_timeout_ms` (a minute): the visitor gets a 503, and the handler ends
  where it waits, with a `CancelledError`, so its `finally` and `defer` still run.
- **A visitor who has gone** ends the handler as well, once the connection is known to be broken. Who has only
  said that nothing more will come still gets the answer.
- **An error** in a handler ends that request, and no other.

## Answers in pieces

What is too large for the memory, or comes bit by bit, goes out while it is made:

<!-- file: countdown.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/http" as http

alloc app := http.server({port: 8080})
app.get("/countdown", proc(req) {
    return http.stream(200, {"Content-Type": "text/plain"}, proc(out) {
        for n in [3, 2, 1] {
            out.write(f"{n}\n")
            sleep_ms(100)
        }
    })
})
app.listen()
```

<!-- omg: goes on -->
```console
$ omg countdown.omg
http: listening on http://127.0.0.1:8080
```

```console
$ curl -sN http://127.0.0.1:8080/countdown
3
2
1
```

`out.write` takes a text or bytes. It waits when the visitor reads more slowly than you write, so an
answer of many gigabytes needs no more memory than a small one. When the visitor has gone it is a
`NetError.Closed`, which you need not catch. If something else goes wrong in the middle, the answer has begun and no 500 can
follow: the connection is closed without the end of the answer, so that the client sees that something is
missing.

## WebSockets

A [WebSocket](std/websocket.md) begins as a request, so it has a path, goes through `before`, and has the
port of the server, also with HTTPS:

<!-- file: echo.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/http" as http
import "std/websocket" as websocket

alloc everybody := []
alloc app := http.server({port: 8080})
app.get("/", proc(req) { return http.html(200, "<!doctype html><title>Chat</title> ...") })
app.get("/chat", proc(req) {
    return websocket.answer(req, proc(w) {
        append(everybody, w)
        defer everybody := [x for x in everybody if x != w]
        loop true {
            alloc message := w.receive()
            if message == none { break }           # the visitor has closed it
            for x in everybody { x.send(message) }
        }
    })
})
app.listen()
```

The proc has the connection for as long as it runs, and when it returns the WebSocket is closed. It
is at home in a task of its own, so `receive` waits and holds up nobody. A web page of another site
may not open one (403), unless the option `origins` says so. [`examples/chat.omg`](../examples/chat.omg)
is the whole chat, with its page.

For a proc that only sends, `send` notices as well when the visitor has closed.

## Answering later

`http.pending()` says that the answer comes from somewhere else in the program, which gives it to
`app.respond(req, answer)`. In the same way `http.stream` without a proc begins an answer whose
pieces come from `app.send`, until `app.finish`. Timers do something later (`app.timer(ms, work)`) or
again and again (`app.every(ms, work)`), until `app.cancel(id)`.

<!-- file: later.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/http" as http

alloc waiting := []
alloc app := http.server({port: 8080})
app.get("/news", proc(req) {
    append(waiting, req)
    return http.pending()
})
app.post("/news", proc(req) {
    for one in waiting { app.respond(one, http.text(200, http.body_text(req))) }
    waiting := []
    return http.empty(204)
})
app.listen()
```

`respond`, `send` and `finish` return `false` when nobody waits any more: the client has gone, or it
waited for longer than `handler_timeout_ms` and got a 503. Who sends faster than the client reads
fills the memory; `app.backlog(req)` says how many bytes are still waiting.

A program that has something else to do between requests drives the loop itself. There are no tasks
then, and a handler that waits holds up everybody:

<!-- omg: part -->
```omg
app.start()
loop app.poll(100) {       # serve for up to 100 ms, then come back
    look_at_the_queue()
}
```

## Before and after the routes

<!-- omg: part -->
```omg
app.before(proc(req) {
    if http.header(req, "X-Api-Key") != key { return http.text(401, "no\n") }
})
app.after(proc(req, res) {
    res.headers["X-Frame-Options"] := "DENY"
    return res
})
```

What `before` returns is the answer, if it is one; with anything else the request goes on to the
routes. `after` sees every answer on its way out, also those that the server makes itself.

## HTTPS

<!-- omg: part -->
```omg
import "std/http" as http
import "std/tls" as tls

alloc app := http.server({
    host: "0.0.0.0", port: 443,
    tls: tls.server({cert: "fullchain.pem", key: "privkey.pem"})
})
```

When the files change, new visitors get the new certificate after at most five seconds. Files that do
not fit together are told on standard error, and the old certificate stays. To try HTTPS out there is `tls.self_signed(["localhost"])`, which makes a certificate and its key at once:

<!-- file: secure.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/files" as files
import "std/http" as http
import "std/tls" as tls

alloc me := tls.self_signed(["localhost"])
files.save("test.pem", me.cert)                  # for those who shall believe it
alloc app := http.server({port: 8443, tls: tls.server({cert: me.cert, key: me.key})})
app.get("/", proc(req) { return http.text(200, f"{req.tls.version}\n") })
app.listen()
```

<!-- omg: goes on -->
```console
$ omg secure.omg
http: listening on https://127.0.0.1:8443
```

```console
$ curl -s --cacert test.pem https://localhost:8443/
TLS 1.3
```

**Nobody outside of the project has reviewed this TLS**: what that means stands at the top of
[std/tls](std/tls.md). A proxy such as nginx or Caddy in front can do HTTPS as well, and then the
server stays on `127.0.0.1`.

`req.secure` is true then, and `req.tls` says which version and cipher it is. Who comes to this port
with plain HTTP gets a 400 that says so. A server that also wants to send people from
port 80 to 443 is a second one, whose only route is a redirect.

## HTTP/2

<!-- omg: part -->
```omg
alloc app := http.server({port: 443, tls: tls.server({cert: "fullchain.pem", key: "privkey.pem"}), http2: true})
```

A visitor who can talk HTTP/2 does so then, which both sides find out while the connection begins, and all
others get HTTP/1.1. Handlers, limits and the log stay as they are; `req.version` is `"2"`. With HTTP/2 a browser
sends all requests of a page over one connection at the same time, and a small one does not wait for a large one in front of it. Up to 100 may
be open on a connection (`max_open_requests_per_connection`).

Without TLS there is no such moment to find out. `http2: "plain"` also takes those who begin with HTTP/2 without
asking: a proxy that is told to, another service with `fetch.get(url, {http2: "plain"})`, or
`curl --http2-prior-knowledge`. The same port goes on talking HTTP/1.1. Browsers talk HTTP/2 by HTTPS only.

If the option is left out, a server talks HTTP/1.1 only. A later version of OMG will change that, so say
`http2: false` if yours has to.

## Packed answers

<!-- file: packed.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/gzip" as gzip
import "std/http" as http
import "std/zstd" as zstd

alloc app := http.server({port: 8080, compress: {zstd: zstd, gzip: gzip}})
app.get("/numbers", proc(req) { return http.json(200, [n for n in 0..10000]) })
app.listen()
```

<!-- omg: goes on -->
```console
$ omg packed.omg
http: listening on http://127.0.0.1:8080
```

```console
$ curl -s http://127.0.0.1:8080/numbers | wc -c | tr -d ' '
48891
$ curl -s --compressed http://127.0.0.1:8080/numbers | wc -c | tr -d ' '
48891
$ curl -sI -H 'Accept-Encoding: gzip' http://127.0.0.1:8080/numbers | grep -i encoding | tr -d '\r'
Vary: Accept-Encoding
Content-Encoding: gzip
```

The option names the modules that pack, so a program that does not want it does not carry them. What a
client can unpack it says itself. Answers below 1000 bytes stay as they are, and so do pictures and
films, which are packed already, parts of files, and answers with a `Content-Encoding` of their own.
Each piece of a stream goes out at once, packed.

Leave it off, or say `compress: false` in the answer, for pages that hold a secret and also
repeat something of the request. Whoever can make a visitor's browser ask for such a page again
and again, and sees on the way how long the answers are, can guess the secret letter by letter,
because a right guess packs better. This is called BREACH, and HTTPS does not help against it.

## On the open internet

These limits are there from the start; all of them are [options](std/http.md#server).

| Against | |
| --- | --- |
| clients that say nothing, or a byte a minute | times for the head of a request (10 seconds), its body (30), an answer that is not taken (30), and a connection without a request (15) |
| many connections | 512 at once, and a quarter of them for one address. When all are taken, the one that has been idle for longest makes room |
| large requests | 16 KiB of headers and 100 of them (431), 1 MiB of body (413) |
| floods of HTTP/2: requests that are taken back at once, headers without an end, pings and settings by the thousand | each has a price, and who has used up what there is for a second is sent away. A request that was taken back counts among the 100 until its handler has ended, and who does not take the answers gets no more of them made |
| requests that two servers read in two ways | two lengths, a length and chunks, blanks before a colon, folded headers, chunks with other line ends and the like are a 400, and the connection is closed |
| web pages that talk to a server on your own computer through a name of theirs | `hosts: ["localhost", "127.0.0.1"]`: requests for other names are a 421 |

Behind a proxy on another machine everybody comes from one address, that of the proxy: `req.peer` is
the proxy then, and `max_connections_per_address` has to be as large as `max_connections`. The log
says when connections of one address are turned away.

What a server may use at most is `max_connections` times `max_body_bytes`: with the usual options
that is 512 MiB, if as many addresses as it takes send bodies at the same time. With HTTP/2 a connection
may have two of the largest bodies on their way and 16 KB of each of its other requests, so it is up to four times as much,
and where that is too much, a smaller `max_connections` or `max_open_requests_per_connection` helps.

## Stopping

Ctrl-C, SIGTERM or `app.stop()` end a server in good order: nobody new comes in, connections
without a request are closed after half a second, in which one more is still answered, and requests that have come in, also those
that nobody has looked at yet, have 10 seconds (`shutdown_timeout_ms`, or `app.stop(ms)`) to be answered. The other side of a
WebSocket is told that the server goes away. Handlers that are still waiting after that time end there, with a
CancelledError. Then `app.listen()` returns, so that the program can save what it has to.
A second Ctrl-C, or a second `stop()`, ends it at once. A handler that calls `app.stop()` still gets
its own answer out.

A new version of the program can take over while the old one runs, without losing a request or turning
anybody away:

<!-- omg: part -->
```omg
alloc app := http.server({listener: workers.listen("0.0.0.0", 8080)})
app.start()
workers.copies(proc(i) { app.listen() }, none, {renew: "HUP"})
```

After `kill -HUP` the program is started again from its file, takes over the socket, and the copies of the old version finish
what they have begun ([`std/workers`](std/workers.md#copies)). Not on Windows.

## The log

A line for each request goes to the terminal, in the Common Log Format with the time it took:

```
127.0.0.1 - - [13/Nov/2026:02:46:38 +0000] "GET /hello/world HTTP/1.1" 200 13 0ms
```

What begins with `http:` is from the server itself. Control characters are written as `\x0A`, because
what a stranger has sent may be in a line. The option `log: false` is for none, and
`log: proc(line) { ... }` for a place of your own. What is wrong with the program, such as an error in a
handler, goes to the error output, also with `log: false`; a proc for the log gets it with all the rest.
`app.stats()` has the numbers of connections and requests.

## What it does with the protocol

- Connections stay open, with HTTP/1.0 when the client asks for it. Requests that are sent without
  waiting for the answers are answered in their order.
- Bodies come with a length or in chunks. `Expect: 100-continue` is answered before the body.
- What cannot be read is a 400. No `Host` in HTTP/1.1, two of them, or one with characters that no
  name has are a 400 as well. Another way to send a body than chunks is a 501, a line with another version than 1.0 or 1.1 a 505.
- Line feeds alone may end the lines of a head, an address may be whole (`GET http://...`), and empty
  lines before a request do not matter.
- 150,000 odd requests got the same from Go's `net/http`, or there is a reason why not:
  [`tests/server/compare.go`](../tests/server/compare.go) has the list.
- HTTP/2 is that of RFC 9113, with the priorities of RFC 9218. It passes all of
  [h2spec](https://github.com/summerwind/h2spec). Not there: server push, which browsers have removed, `Upgrade: h2c`, and
  what may come behind a body (trailers), which is read and left out, as with HTTP/1.1.

## How fast it is

On a machine with four cores that had much else to do, the server built with `omg --build`, the
processor time that it took for one request:

| | |
| --- | ---: |
| a route, 1 connection | 0.05 ms |
| a route, 100 connections | 0.02 ms |
| a route, 1000 connections | 0.02 ms |
| a file of 1 KB, 50 connections | 0.03 ms |
| a file of 300 KB, 20 connections | 0.1 ms |
| a route, with a new connection each time | 0.03 ms |

More than half of that is the system's: reading, writing, and waiting for the next one.
`omg app.omg` runs machine code too, so it is as fast as the built server.
`tools/dev/http-bench.omg` measures any server: `bench -c 50 -n 20000 http://127.0.0.1:8080/`.

## Several processors

One server uses one processor. This runs it once for each, and the system shares the connections out:

<!-- omg: part -->
```omg
app.start()
workers.copies(proc(i) { app.listen() })
```

The copies ([`std/workers`](std/workers.md)) have nothing in common but the port. What a handler keeps in a variable, only
its own copy knows: sessions, counters and the like belong into a database then. When a copy
crashes, another one takes its place. On Windows there is one copy.

## The builtins underneath

`std/http` is ordinary OMG. What the language gives it is a small set
of socket builtins, available on every system OMG runs on:

| Builtin                              | |
| ------------------------------------ | --- |
| `tcp_listen(host, port)`             | A listening socket. With the port 0 the system chooses one that is free, and `tcp_local` says which. |
| `tcp_accept(listener)`               | The next connection. |
| `tcp_connect(host, port)`, `tcp_connect(host, port, ms)` | A connection to somewhere else. With `ms`, `NetError.Timeout` when nobody has answered in that time; without, that can take minutes. `NetError.Refused` when nobody listens there. |
| `tcp_pair()` | `[a, b]`, two sockets that are connected with each other: what is written to one is read from the other. For a program that calls `fork()`, which then has both twice and closes one of them on each side. Not through C on Windows |
| `tcp_read(h, max)`                   | Up to `max` bytes, as a byte list; empty when the other side has closed. |
| `tcp_write(h, data)`                 | Send a string, a byte list or a list of bytes. Returns the number of bytes sent. |
| `tcp_write(h, data, offset)`         | The same, starting `offset` bytes in: for carrying on after a partial write. |
| `tcp_finish(h)`                      | This side has nothing more to write. The other one reads the end, and what it still has to say can be read here. `tcp_close` ends both directions, so an answer that is on its way would be lost. |
| `tcp_close(h)`                       | |
| `tcp_nonblocking(h, on)`             | With it on, `tcp_accept` and `tcp_read` return `false` instead of waiting when there is nothing, and `tcp_write` sends what fits and says how much that was. |
| `tcp_poll(reads, writes, timeout_ms)`| Wait until a socket in `reads` has something to read (or accept), or one in `writes` has room, or the time runs out. Returns `[readable, writable]`. A negative timeout waits for ever; `0` only looks. |
| `tcp_peer(h)`                        | The other end's address: `"203.0.113.9:53012"`, `"[2001:db8:0:0:0:0:0:7]:53012"`, or `"unix"`. |
| `tcp_local(h)`                       | The address of this end, written the same way, also of a listener. |
| `tcp_peer_user(h)`                   | Who is at the other end of a `"unix:"` connection: `{pid, uid, gid}`, as they were when it connected. The system says so, not the other program, so it is good for deciding what somebody may do. `none` for a connection over a network. Not on Windows. |
| `interrupted()`                      | How many times the program has been asked to stop (Ctrl-C, SIGTERM) since it first called this. The first call takes those requests over: they no longer end the program, and a `tcp_poll` in progress returns early so the program can act. |
| `file_read(h, max)`                  | The next `max` bytes of an open file, so a large file can be sent a piece at a time. `file_read(h)` still reads all that is left. |
| `file_size(path)`, `file_mtime(path)`| A file's length in bytes, and when it was last changed (milliseconds since 1970). `file_info(path)` gives both at once, and what is there. |

The host is an address, IPv4 (`"192.0.2.1"`) or IPv6 (`"2001:db8::1"`,
without brackets; `"fe80::1%eth0"` for one that only means something on
one network), or a name. `tcp_connect` tries all addresses that a name
has, the IPv4 ones first. A server that listens at `"0.0.0.0"` is reached
over IPv4 from everywhere, one at `"::"` over IPv6 and IPv4, and one at
`"127.0.0.1"` or `"::1"` only from the same machine.

A host of the form `"unix:/run/app/socket"` is not a machine but a file
on this one: `tcp_listen("unix:" + path, 0)` makes it, and only programs
on this machine that may open the file can connect. On Linux and macOS
those are the programs of the same user (its mode is `0600` from the
start); `chmod(path, 0o666)` lets everyone in. The path has 1 to
107 bytes, and the port is not looked at. The file stays when the server
has ended. The next `tcp_listen` at that path takes its place when
nobody answers there, and raises `NetError.Busy` when somebody does or
when the file is not a socket. Of several programs that ask for the same
path at the same moment, one gets it (not promised on Windows).

#### Sockets that somebody hands over

A program can be started with sockets that are open already. The host `"fd:3"` is the one that it has as descriptor 3: `tcp_listen("fd:3", 0)`
for one that listens, `tcp_connect("fd:3", 0)` for one that is connected. The port is not looked at. Whoever starts it says which
handle is to be which descriptor:

<!-- omg: not on a page -->
```omg
alloc listener := tcp_listen("0.0.0.0", 443)          # only root may do that
process_start(["./server"], {fds: {"3": listener}, user: {uid: 1000, gid: 1000, groups: []}})
```

`systemd` does the same for a service with a `.socket` file. Each of them can be taken once. When there is none, or when it is a
descriptor that this program has opened itself, it is `NetError.NotFound`. On Windows it is `NetError.Unsupported`.
[`workers.listen`](std/workers.md) does all this for servers.

`tcp_read`, `tcp_write` and `tcp_poll` take more than sockets: the pipes
of a program started with
[`process_start`](03-language-tour.md#starting-programs), the terminal
that it was given with `pty`, and the handles of open files. A file is
always ready.

A non-blocking client is the same loop pointed the other way;
`tools/dev/http-bench.omg` is one in 400 lines.

### Single packets

Some programs do not talk over connections: they send one packet, and
perhaps get one back (DNS, network time, games, finding the devices of a
network).

| Builtin | |
| ------- | --- |
| `udp_open(host, port)` | A handle that sends and takes packets at a port of this machine, with the host and the port as for `tcp_listen`. |
| `udp_send(h, data, host, port)` | Send a string, a byte list or a list of bytes as one packet. Returns the number of bytes. |
| `udp_recv(h, timeout_ms)` | The next packet as `[bytes, host, port]`: what is in it, and who sent it. `none` when none has come in that time. A negative time waits for ever; `0` only looks. |
| `udp_set(h, changes)` | How packets are sent and what is told about them, see below. |
| `udp_error(h)` | What became of a packet that was sent, or `none`, see below. |
| `dns_lookup(name)` | The addresses that a name has, as strings, the IPv4 ones first, at most 8 of each kind. |

```omg
;;;omg
alloc here := udp_open("127.0.0.1", 0)
alloc port := int(tcp_local(here)[10:])
alloc client := udp_open("", 0)
udp_send(client, "what time is it?", "127.0.0.1", port)
alloc packet := udp_recv(here, 1000)
udp_send(here, "late", packet[1], packet[2])
emit bytes_to_string(udp_recv(client, 1000)[0])
```

A packet arrives whole or not at all: what is sent can get lost, come
twice or in another order, and the sender is not told. So ask again when
no answer comes, and look who sent one before believing it: everybody
can send to an open port. A packet has at most 65,507 bytes, and one of
more than about 1,400 is easily lost on the way.

`tcp_local`, `tcp_close` and `tcp_poll` take such a handle too. A signal
that the program counts ([`signal_action`](03-language-tour.md#starting-programs))
ends a `udp_recv` early, with `none`. A handle at `"::"` sends to and
hears from both kinds of addresses, and an IPv4 sender is written as
such.

The address of a group (multicast, `224.0.0.0` to `239.255.255.255` and
what begins with `ff`) can be sent to like any other. `udp_open` with one
enters the group: the handle gets what is sent to that group and to this
machine, at a port that other programs can have open the same way. It
leaves the group when it is closed. This is how a printer is found by its
name:

<!-- omg: part -->
```omg
alloc h := udp_open("224.0.0.251", 5353)
udp_send(h, question, "224.0.0.251", 5353)
alloc packet := udp_recv(h, 1000)
```

A group is entered at the usual network card, or for IPv6 at the one that
the address names (`"ff02::fb%2"`). Packets to it get as far as the next
router. When the group ends there anyway (`224.0.0.x` and `ff02::`), all
that the handle sends has 255 steps to go, by which others can tell that
it comes from no further away. Without a network there is no way to a group, and
`udp_open` or `udp_send` raises an error.

#### How far packets go, and what became of them

`udp_set(h, changes)` takes a dict with any of these:

| | |
| --- | --- |
| `hops` | 1 to 255: after so many routers a packet is thrown away. |
| `whole` | `true`: no router may take a packet apart. One that is too large for the way is thrown away then, which tells how much fits. `false`: every one may. |
| `tell_hops` | `true`: `udp_recv` gives a fourth item, how many hops the packet had left. |
| `errors` | `true`: what the network says about packets that were sent is kept for `udp_error`. |

`udp_error(h)` gives the next thing that was kept, or `none`. `tcp_poll`
says that there is something to read then, and a `udp_recv` that waits ends
with `none`. It is a dict: `from` is who said it (`""` when it was this
machine), `kind` and `code` are the numbers of the ICMP message, `error` is
the system's number for it (111 nobody listens there, 113 no way there, 90
too large), `info` is the size that fits when it was too large, `host` and
`port` are where the packet was going, and `data` is how it began. With this
the way to another machine can be found, as `traceroute` does it:

<!-- omg: part -->
```omg
alloc h := udp_open("", 0)
udp_set(h, {errors: true})
for hops in 1..30 {
    udp_set(h, {hops: hops})
    udp_send(h, "", "192.0.2.7", 33434 + hops)
    udp_recv(h, 1000)
    alloc said := udp_error(h)
    emit f"{hops} " + (said == none ? "*" : said.from)
    if said != none and said.kind == 3 { break }      # it is there
}
```

`udp_open("icmp:0.0.0.0", 0)`, or `"icmp:::"` for IPv6, is a handle for the
messages of `ping`. `udp_send` takes the message as it goes out, with the
port 0, and the system fills in its sum and its number. Linux allows that
to the groups in `/proc/sys/net/ipv4/ping_group_range`.

`tell_hops`, `errors`, `udp_error` and `icmp:` are there on Linux and on OMG
OS. Elsewhere they raise `NetError.Unsupported`.

### Where they work

All of these work interpreted and in built executables (machine code and
through C) on Linux, macOS and Windows. In JavaScript output the file
builtins work under Node, and the `tcp_*` and `udp_*` ones and
`dns_lookup` raise an error when called.

## What it does not do

- **HTTP/3.** A proxy in front (nginx, Caddy) can speak it for it.
- **More than 4,000 connections at once.** A program can have 4,096 connections, pipes and terminals open.
- **Files that come in pieces.** A body is read whole, in forms too, up to `max_body_bytes`.
