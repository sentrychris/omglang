<!-- Made from std/http.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/http

A web server: pages, files and services for other programs.

```omg
import "std/http" as http

alloc app := http.server({port: 8080})

app.get("/hello/:name", proc(req) {
    return http.text(200, f"hello, {req.params.name}\n")
})
app.files("/", "public")
app.listen()
```

To *ask* a server for something is the work of `std/fetch`.

A handler is a proc that takes a request and gives an answer. The request is a dict:

| | |
| --- | --- |
| `method` | `"GET"`, `"POST"` and so on |
| `path` | `"/a b"`: decoded, and without `.` and `..` |
| `params` | what the pattern of the route has caught: `{name: "Ada"}` |
| `query` | `{x: "1"}`: what stands behind the `?`; `query_string` is all of it, as it came |
| `headers` | `{"user-agent": "..."}`, with names in small letters. One that was sent twice has its values joined with `, ` |
| `body` | a byte list. See `body_text`, `body_json` and `form` |
| `host` | the name and the port that the client asked for: `"example.org:8080"` |
| `peer` | who is asking: `"192.0.2.7:53012"` |
| `target`, `version` | the address as it was sent, and which HTTP it was: `"1.1"`, `"1.0"` or `"2"`, and later maybe others |
| `secure` | whether it came by HTTPS. Then `tls` says more |

The answer is a dict as well, `{status: 200, headers: {...}, body: ...}` with a text or a byte
list as its body, and `text`, `html`, `json`, `send_file` and the others here make one.

A handler may wait, for another server, a program or the time: the others go on meanwhile, because
each request is a task of `std/tasks`. What two handlers share can change while one of them waits, and
at no other time. One that computes for a second, or asks a database in a file, does not
wait: it holds up everybody for that second. `workers.copies` runs the server once for each processor.

`docs/09-http-server.md` tells it from the beginning.

| | |
| --- | --- |
| [`text`](#text) | Plain text. |
| [`html`](#html) | A page. |
| [`json`](#json) | Any value, as JSON. |
| [`bytes`](#bytes) | Bytes, with a content type: a picture that was made here, say. |
| [`empty`](#empty) | An answer without a body, such as 204. |
| [`response`](#response) | Just what you say. |
| [`redirect`](#redirect) | "It is over there." 303 is for after a form, 302 for now, and 301 and 308 for ever: browsers remember those. |
| [`error_page`](#error_page) | The small page that the server itself sends for an error. |
| [`send_file`](#send_file) | A file from the disk, with all that `app.files` does for one: its type, 304, parts of it. |
| [`pending`](#pending) | "The answer comes later." Keep the request, and give the answer to `app.respond`. |
| [`stream`](#stream) | An answer in pieces, for what is too large for the memory or comes bit by bit. |
| [`header`](#header) | A header by its name in any case, or `""` when it was not sent. |
| [`body_text`](#body_text) | The body as text. |
| [`body_json`](#body_json) | The value that was sent as JSON. |
| [`form`](#form) | The fields of a form that a page has sent with POST. |
| [`form_all`](#form_all) | The same with all the values of each field, for boxes to tick and lists to choose several from. |
| [`files`](#files) | The files that a page has sent in a form with `enctype="multipart/form-data"`, each as `{field, name, type, body}`: the field of the form, the name that the file has there, what it is said to be, and its bytes. |
| [`cookies`](#cookies) | The cookies that came with the request. |
| [`set_cookie`](#set_cookie) | Gives a cookie along with an answer, and gives the answer back. |
| [`get`](#get) | `d[key]`, or `other` when there is no such key: for `req.query` and forms. |
| [`html_escape`](#html_escape) | Text so that it means nothing in HTML, also between quotes of either kind. |
| [`url_decode`](#url_decode) | `%20` and the like back into what they stand for. |
| [`url_encode_path`](#url_encode_path) | A path so that it can stand in an address. |
| [`parse_query`](#parse_query) | What stands behind the `?` of an address, as a dict. |
| [`parse_query_all`](#parse_query_all) | The same with all the values of each name. |
| [`http_date`](#http_date) | A time as headers have it, from milliseconds since 1970. |
| [`parse_http_date`](#parse_http_date) | The other way, in seconds since 1970; -1 when it is no such date. |
| [`reason`](#reason) | What a status is called. |
| [`server`](#server) | A server, which does nothing until `listen()`. |
| [`Server`](#server-1) | What `server` gives. |
| [`Server.get`](#serverget) | Answers GET, and HEAD, for the paths of a pattern. |
| [`Server.post`](#serverpost) | Answers POST, as `get` does GET. |
| [`Server.put`](#serverput) | Answers PUT, as `get` does GET. |
| [`Server.patch`](#serverpatch) | Answers PATCH, as `get` does GET. |
| [`Server.delete`](#serverdelete) | Answers DELETE, as `get` does GET. |
| [`Server.any`](#serverany) | Answers all methods, as `get` does GET. |
| [`Server.route`](#serverroute) | Answers a method by its name, as `get` does GET. |
| [`Server.files`](#serverfiles) | The files of a folder, below a path. |
| [`Server.before`](#serverbefore) | Runs before the routes, `proc(req)`. |
| [`Server.after`](#serverafter) | Sees every answer on its way out, `proc(req, res)`, and may give another one. |
| [`Server.not_found`](#servernot_found) | Answers for paths that no route has. |
| [`Server.on_error`](#serveron_error) | Is told when a handler fails, `proc(req, err)`, and may give the answer. |
| [`Server.listen`](#serverlisten) | Serves until the server is stopped: by `stop`, by Ctrl-C or by SIGTERM. |
| [`Server.start`](#serverstart) | For programs that do something else as well: `start()` begins to listen, and each `poll(ms)` serves for up to so long. |
| [`Server.poll`](#serverpoll) | Serves for up to `ms`, see `start`. |
| [`Server.stop`](#serverstop) | Ends the server in good order: nobody new comes in, and requests that have come in by now have `within_ms` (the option `shutdown_timeout_ms`) to be answered. |
| [`Server.running`](#serverrunning) | Is it running? |
| [`Server.port`](#serverport) | The port, which is the real one after `start()` also with the option `port: 0`. |
| [`Server.respond`](#serverrespond) | The answer to a request whose handler has returned `pending()`. |
| [`Server.send`](#serversend) | One more piece of a `stream`: a text or a byte list. |
| [`Server.finish`](#serverfinish) | The end of a `stream`. |
| [`Server.backlog`](#serverbacklog) | How many bytes the client has not taken yet. |
| [`Server.timer`](#servertimer) | Calls `work()` once, in `ms`. |
| [`Server.every`](#serverevery) | Calls `work()` every `ms`. |
| [`Server.cancel`](#servercancel) | Ends a timer. |
| [`Server.stats`](#serverstats) | `{connections, accepted, refused, requests, draining}`. |
| [`Server.options`](#serveroptions) | The options in use. |

## text

```omg
http.text(status: Int, body: String): Dict
```

Plain text.

```omg
http.text(200, "hello\n").body      # "hello\n"
```

## html

```omg
http.html(status: Int, body: String): Dict
```

A page. What comes from elsewhere has to go through `html_escape` first, or somebody else
writes your page.

```omg
http.html(200, "<p>" + http.html_escape("1 < 2") + "</p>").body      # "<p>1 &lt; 2</p>"
```

## json

```omg
http.json(status: Int, value): Dict
```

Any value, as JSON. A text becomes JSON as well, with quotes: what is JSON already goes out with
`response`.

```omg
http.json(200, {id: 7, tags: ["a"]}).body      # "{\"id\":7,\"tags\":[\"a\"]}"
http.json(200, "yes").body                     # "\"yes\""
```

## bytes

```omg
http.bytes(status: Int, content_type: String, body: [Int]): Dict
```

Bytes, with a content type: a picture that was made here, say.

```omg
http.bytes(200, "image/png", [137, 80, 78, 71]).headers      # {"Content-Type": "image/png"}
```

## empty

```omg
http.empty(status: Int): Dict
```

An answer without a body, such as 204.

```omg
http.empty(204).body      # ""
```

## response

```omg
http.response(status: Int, headers: Dict, body: String | [Int]): Dict
```

Just what you say. A header with a list as its value is sent several times.

```omg
alloc r := http.response(200, {"Set-Cookie": ["a=1; HttpOnly", "b=2"]}, "hello")
r.headers["Set-Cookie"][1]      # "b=2"
```

A line break in a header is refused when the answer is sent, so nobody can add headers of
their own by what they send.

## redirect

```omg
http.redirect(status: Int, location: String): Dict
```

"It is over there." 303 is for after a form, 302 for now, and 301 and 308 for ever: browsers
remember those.

```omg
http.redirect(303, "/links/a b").headers["Location"]      # "/links/a%20b"
```

An address that a stranger has sent can lead your visitors anywhere: check that it begins with
one `/` and not two.

## error_page

```omg
http.error_page(status: Int, detail: String := ""): Dict
```

The small page that the server itself sends for an error. `detail` is text, not HTML.

```omg
http.error_page(404, "no such link").status      # 404
```

## send_file

```omg
http.send_file(req: Dict, path: String, options: Dict := {}): Dict
```

A file from the disk, with all that `app.files` does for one: its type, 304, parts of it.

```omg
app.get("/report", proc(req) { return http.send_file(req, "reports/latest.pdf") })
```

A path with something of the request in it can lead out of your folder. `app.files` watches
over that, this one does not. The options are those of `app.files` that are about one file:
`cache_control` and `types`.

## pending

```omg
http.pending(): Dict
```

"The answer comes later." Keep the request, and give the answer to `app.respond`.

```omg
app.get("/slow", proc(req) {
    app.timer(2000, proc() { app.respond(req, http.text(200, "worth the wait\n")) })
    return http.pending()
})
```

## stream

```omg
http.stream(status: Int, headers: Dict := {}, work: Proc? := none): Dict
```

An answer in pieces, for what is too large for the memory or comes bit by bit. The head goes out
first, and then `work` runs and writes the pieces, each a text or bytes:

```omg
app.get("/numbers", proc(req) {
    return http.stream(200, {"Content-Type": "text/csv"}, proc(out) {
        for row in db.query("SELECT * FROM numbers") { out.write(f"{row.id},{row.n}\n") }
    })
})
```

`out.write` waits while the visitor has not taken what came before, so a slow one costs no memory.
When the visitor has gone, `out.write` is a NetError.Closed, and if `work` waits for something else at
that time, that is a CancelledError; you need not catch either. Any other error in `work` is written to
the log and ends the connection, so that the client sees that something is missing. `work`
needs a server that runs with `app.listen()`.

Without `work`, `app.send` sends the pieces, from wherever you like, and `app.finish` ends the answer:

```omg
app.get("/clock", proc(req) {
    app.every(1000, proc() { app.send(req, f"{time_ms()}\n") })
    return http.stream(200, {"Content-Type": "text/plain"})
})
```

## header

```omg
http.header(req: Dict, name: String): String
```

A header by its name in any case, or `""` when it was not sent.

```omg
http.header({headers: {"user-agent": "curl"}}, "User-Agent")      # "curl"
```

## body_text

```omg
http.body_text(req: Dict): String
```

The body as text.

```omg
http.body_text({body: string_bytes("hello")})      # "hello"
```

When it is no UTF-8 this raises a `BadRequest`. In a handler nobody has to catch that: the client
gets a 400 that says so. The same goes for the procs below, and for every
`raise("BadRequest", "what is wrong")` of your own.

## body_json

```omg
http.body_json(req: Dict)
```

The value that was sent as JSON. What is no JSON is a `BadRequest`.

```omg
http.body_json({body: string_bytes("[1, 2]")})      # [1, 2]
```

## form

```omg
http.form(req: Dict): {String}
```

The fields of a form that a page has sent with POST.

```omg
http.form({body: string_bytes("name=Ada+L&x=%26")})      # {name: "Ada L", x: "&"}
```

Anybody can leave a field out, so ask with `has_key` or `get`. Of a field that was sent twice this
has the last value. Forms with files in them (`multipart/form-data`) are read as well, and `files`
has the files.

## form_all

```omg
http.form_all(req: Dict): {[String]}
```

The same with all the values of each field, for boxes to tick and lists to choose several from.

```omg
http.form_all({body: string_bytes("day=mon&day=fri")})      # {day: ["mon", "fri"]}
```

## files

```omg
http.files(req: Dict): [Dict]
```

The files that a page has sent in a form with `enctype="multipart/form-data"`, each as `{field,
name, type, body}`: the field of the form, the name that the file has there, what it is
said to be, and its bytes.

```omg
app.post("/pictures", proc(req) {
    for file in http.files(req) {
        if file.field == "picture" { files.write_bytes(f"pictures/{new_number()}.jpg", file.body) }
    }
    return http.redirect(303, "/pictures")
})
```

The name and the type are what the sender says. The name never has a folder in it, but it can be
that of a file which you have already, so better give files names of your own. All of the request is
in memory, and `max_body_bytes` says how much that may be: the usual megabyte is little for
pictures.

## cookies

```omg
http.cookies(req: Dict): {String}
```

The cookies that came with the request.

```omg
http.cookies({headers: {cookie: "sid=31; theme=dark"}})      # {sid: "31", theme: "dark"}
```

## set_cookie

```omg
http.set_cookie(res: Dict, name: String, value: String, options: Dict := {}): Dict
```

Gives a cookie along with an answer, and gives the answer back.

```omg
alloc r := http.set_cookie(http.text(200, "hello\n"), "sid", "31", {max_age: 3600, secure: true})
r.headers["Set-Cookie"]      # "sid=31; Path=/; Max-Age=3600; Secure; HttpOnly; SameSite=Lax"
```

| | | |
| --- | --- | --- |
| `max_age` | `none` | Seconds to keep it; `none`: until the browser is closed; 0: throw it away. |
| `secure` | `false` | Only by HTTPS. Set it on every site that has HTTPS. |
| `http_only` | `true` | Scripts of the page do not see it. |
| `same_site` | `"Lax"` | Pages of other sites send it only along with a link that was followed. `"Strict"`: never, `"None"`: always. |
| `path` | `"/"` | Below which path. |
| `domain` | `""` | Also for the names below this one; `""`: for this host alone. |

Anybody can change the cookies that they send. What must not be changed has to be a
number that nobody can guess (`crypto.random_bytes`) and that your side knows, or signed.

## get

```omg
http.get(d, key: String := "", other := none)
```

`d[key]`, or `other` when there is no such key: for `req.query` and forms.

```omg
http.get({page: "2"}, "page", "1")      # "2"
http.get({}, "page", "1")               # "1"
```

This does not get anything from the network: that is `fetch.get` in `std/fetch`.

## html_escape

```omg
http.html_escape(s: String): String
```

Text so that it means nothing in HTML, also between quotes of either kind.

```omg
http.html_escape("<b> & \"c\"")      # "&lt;b&gt; &amp; &quot;c&quot;"
```

## url_decode

```omg
http.url_decode(s: String, plus: Bool := false): String
```

`%20` and the like back into what they stand for. With `plus` a `+` is a blank, as in forms.

```omg
http.url_decode("a%20b+c", false)      # "a b+c"
```

## url_encode_path

```omg
http.url_encode_path(s: String): String
```

A path so that it can stand in an address. Slashes stay.

```omg
http.url_encode_path("/my files/50%")      # "/my%20files/50%25"
```

## parse_query

```omg
http.parse_query(s: String): {String}
```

What stands behind the `?` of an address, as a dict. A name given twice keeps its last value.

```omg
http.parse_query("a=1&b=two+words")      # {a: "1", b: "two words"}
```

## parse_query_all

```omg
http.parse_query_all(s: String): {[String]}
```

The same with all the values of each name.

```omg
http.parse_query_all("tag=a&tag=b")      # {tag: ["a", "b"]}
```

## http_date

```omg
http.http_date(ms: Int): String
```

A time as headers have it, from milliseconds since 1970.

```omg
http.http_date(784111777000)      # "Sun, 06 Nov 1994 08:49:37 GMT"
```

## parse_http_date

```omg
http.parse_http_date(s: String): Int
```

The other way, in seconds since 1970; -1 when it is no such date.

```omg
http.parse_http_date("Sun, 06 Nov 1994 08:49:37 GMT")      # 784111777
http.parse_http_date("yesterday")                          # -1
```

## reason

```omg
http.reason(status: Int): String
```

What a status is called.

```omg
http.reason(404)      # "Not Found"
```

## server

```omg
http.server(options: Dict := {}): Server
```

A server, which does nothing until `listen()`. All options can be left out, and one that there is
not is a ValueError.

| | | |
| --- | --- | --- |
| `host` | `"127.0.0.1"` | Only this computer. `"0.0.0.0"`: all others as well, `"::"`: by IPv6, too. |
| `port` | `8080` | 0: one that is free, see `app.port`. |
| `listener` | `none` | A socket that listens already, in place of `host` and `port`: from `workers.listen` or `net.listen`. |
| `tls` | `none` | HTTPS: what `tls.server({cert: ..., key: ...})` of `std/tls` gives. |
| `compress` | `none` | `{gzip: gzip, zstd: zstd}`, the modules: pack answers. See below. |
| `http2` | `false` | `true`: talk HTTP/2 to visitors by HTTPS who can, and HTTP/1.1 to the others; a later version will do so by itself. `"plain"`: also without TLS, to those who begin with it. See below. |
| `hosts` | `none` | The names it goes by, `["example.org"]`. Requests for others are a 421. |
| `max_connections` | `512` | At once. When it is full, one that has been idle for longest makes room. |
| `max_connections_per_address` | a quarter of them | For one IPv4 address, or one network of IPv6. This computer itself has no such limit. |
| `max_header_bytes` | `16384` | More is a 431. |
| `max_body_bytes` | `1048576` | More is a 413. |
| `max_requests_per_connection` | `1000` | Then the client has to connect again. |
| `max_open_requests_per_connection` | `100` | At the same time, with HTTP/2. |
| `idle_timeout_ms` | `15000` | For a connection with no request on it. |
| `header_timeout_ms` | `10000` | From the first byte of a request to the end of its headers, or it is a 408. |
| `body_timeout_ms` | `30000` | To the end of its body, or it is a 408. |
| `write_timeout_ms` | `30000` | For a client that does not take its answer. |
| `handler_timeout_ms` | `60000` | For a handler that waits, or a `pending()` that nobody answers. It is a 503 then, and the handler ends where it waits, with a CancelledError. |
| `shutdown_timeout_ms` | `10000` | How long a stop waits for requests that are being answered. |
| `handle_signals` | `true` | Stop in good order on Ctrl-C and SIGTERM. |
| `server_name` | `"omg-http"` | The header `Server`; `""`: none. |
| `log` | `true` | A line for each request on the terminal; `false`: none; or a `proc(line)`. What goes wrong in the program itself is written to the error output with `true` and with `false`. |

With `compress` answers of 1000 bytes and more go out packed to clients that can unpack them, if
they are of a kind that shrinks: text, not pictures. Leave it off for pages that hold a secret
and also repeat what the request says: whoever can make a visitor ask for such a page again and
again, and sees how long the answers are, can guess the secret piece by piece (the attack is
called BREACH). `compress: false` in one answer does it for that one.

With `http2` nothing changes for a handler but `req.version`. One connection has many requests at the
same time then, so browsers need one for a page instead of six. The limits for a request, its size
and its times, count for each of them. `"plain"` is for a server behind a proxy that talks HTTP/2 to it,
and for services that ask each other; a browser never does it. WebSockets stay with HTTP/1.1, which
browsers ask for by themselves.

## Server

```omg
http.Server(loop_)
```

What `server` gives.

## Server.get

```omg
get(pattern: String, handler: Proc): Bool
```

Answers GET, and HEAD, for the paths of a pattern. `:name` in it stands for one part of the
path, and `*name` at the end for all the rest; `req.params` has what was there. Routes are
tried in the order in which they were added.

```omg
app.get("/users/:id", proc(req) { return http.json(200, users[req.params.id]) })
app.get("/docs/*page", show_page)
```

## Server.post

```omg
post(pattern: String, handler: Proc): Bool
```

Answers POST, as `get` does GET.

## Server.put

```omg
put(pattern: String, handler: Proc): Bool
```

Answers PUT, as `get` does GET.

## Server.patch

```omg
patch(pattern: String, handler: Proc): Bool
```

Answers PATCH, as `get` does GET.

## Server.delete

```omg
delete(pattern: String, handler: Proc): Bool
```

Answers DELETE, as `get` does GET.

## Server.any

```omg
any(pattern: String, handler: Proc): Bool
```

Answers all methods, as `get` does GET.

## Server.route

```omg
route(method: String, pattern: String, handler: Proc): Bool
```

Answers a method by its name, as `get` does GET.

## Server.files

```omg
files(prefix: String, folder: String, options: Dict := {}): Bool
```

The files of a folder, below a path. Nothing leads out of the folder, except links that lie in
it.

```omg
app.files("/", "public")
app.files("/films", "films", {listing: true, cache_control: "max-age=3600"})
```

| | | |
| --- | --- | --- |
| `index` | `"index.html"` | What a folder shows; `""`: nothing. |
| `listing` | `false` | Show what is in a folder that has no index. |
| `dotfiles` | `false` | Also give out names that begin with a dot. |
| `cache_control` | `"no-cache"` | Browsers may keep a file, but ask each time whether it is still right. |
| `types` | `{}` | Content types by the end of the name: `{gpx: "application/gpx+xml"}`. |

## Server.before

```omg
before(hook: Proc): Bool
```

Runs before the routes, `proc(req)`. An answer that it gives is the answer, and with
anything else the request goes on.

```omg
app.before(proc(req) {
    if http.header(req, "X-Api-Key") != key { return http.text(401, "no\n") }
})
```

## Server.after

```omg
after(hook: Proc): Bool
```

Sees every answer on its way out, `proc(req, res)`, and may give another one.

## Server.not_found

```omg
not_found(handler: Proc): Bool
```

Answers for paths that no route has.

## Server.on_error

```omg
on_error(handler: Proc): Bool
```

Is told when a handler fails, `proc(req, err)`, and may give the answer. Without it the visitor
gets a 500 that says nothing about the error, and a `BadRequest` is a 400 with its text.
`traceback()` in it says where the error comes from. An error is also written to the log,
or to the error output, with the lines of the program that it went through; a
`BadRequest` is not.

## Server.listen

```omg
listen(): Bool
```

Serves until the server is stopped: by `stop`, by Ctrl-C or by SIGTERM. Each request has a task, so
its handler, the hooks and the proc for the log may wait. With several processors, one
copy of the server for each:

```omg
app.start()
workers.copies(proc(i) { app.listen() })
```

They share the port and nothing else: what a handler keeps in a variable, only its copy knows.

## Server.start

```omg
start(): Bool
```

For programs that do something else as well: `start()` begins to listen, and each
`poll(ms)` serves for up to so long. It is false once the server has stopped. Without tasks:
handlers run one after the other, and while one waits nobody is served. So a `stream` with
`work` and `websocket.answer` are a 500 here.

```omg
app.start()
loop app.poll(100) { look_at_the_queue() }
```

## Server.poll

```omg
poll(ms: Int): Bool
```

Serves for up to `ms`, see `start`.

## Server.stop

```omg
stop(within_ms: Int? := none): Bool
```

Ends the server in good order: nobody new comes in, and requests that have come in by now have
`within_ms` (the option `shutdown_timeout_ms`) to be answered. Connections that are open
without a request have half a second for one more, whose answer says that it is the last. So a client that asks at this
very moment loses nothing. A second call ends it at once.

A server whose listening socket was closed by somebody else stops by itself in the same way. That
is how `workers.copies` changes the version of a program while it runs:

```omg
alloc app := http.server({listener: workers.listen("0.0.0.0", 8080)})
app.start()
workers.copies(proc(i) { app.listen() }, none, {renew: "HUP"})
```

## Server.running

```omg
running(): Bool
```

Is it running?

## Server.port

```omg
port(): Int
```

The port, which is the real one after `start()` also with the option `port: 0`.

## Server.respond

```omg
respond(req: Dict, res: Dict): Bool
```

The answer to a request whose handler has returned `pending()`. This and the next two are false,
and do nothing, when nobody waits for it any more.

## Server.send

```omg
send(req: Dict, data: String | [Int]): Bool
```

One more piece of a `stream`: a text or a byte list.

## Server.finish

```omg
finish(req: Dict): Bool
```

The end of a `stream`.

## Server.backlog

```omg
backlog(req: Dict): Int
```

How many bytes the client has not taken yet. Who sends more than it takes fills the memory, so
wait until this has gone down.

## Server.timer

```omg
timer(ms: Int, work: Proc): Int
```

Calls `work()` once, in `ms`. Gives a number for `cancel`. With `listen` it may wait.

## Server.every

```omg
every(ms: Int, work: Proc): Int
```

Calls `work()` every `ms`. If it is still at work when it is time again, that time is left out.

## Server.cancel

```omg
cancel(id: Int): Bool
```

Ends a timer.

## Server.stats

```omg
stats(): Dict
```

`{connections, accepted, refused, requests, draining}`.

## Server.options

```omg
options(): Dict
```

The options in use.
