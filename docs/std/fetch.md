<!-- Made from std/fetch.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/fetch

Asking web servers for something, and sending them something (HTTP and HTTPS).

```omg
import "std/fetch" as fetch

alloc r := fetch.get("https://api.example.org/users", {query: {page: 2}})
if r.ok { for user in r.json() { emit user.name } } else { emit r.status }

fetch.post("https://api.example.org/users", {json: {name: "Ada"}})
fetch.save("https://example.org/film.mp4", "film.mp4")
```

`get`, `head`, `post`, `put`, `patch`, `delete` and `request` give the whole [Answer](#answer).
An answer such as 404 is an answer and no error: `r.ok` says whether all is well. When there is no
answer that is a `NetError`:

| Error | When |
| --- | --- |
| `NetError.Timeout` | the server says nothing for too long |
| `NetError.Refused`, `NetError.NotFound` and the others of [std/net](net.md) | there is no connection, or it ends too early |
| `NetError.Tls` | the server is not who it should be |
| `NetError.Http` | what came is no HTTP, is too large, is no JSON, or leads nowhere |

The text names the method and the address, without a password. A ValueError is a mistake in the
call, and then nothing was sent.

All calls take these options:

| Option | What it says |
| --- | --- |
| `headers` | `{name: value}`; a list for one that is sent several times, `none` for one that is not to be sent |
| `query` | `{name: value}` for behind the "?"; a list for several values, `none` is left out |
| `json` | any value, sent as JSON |
| `form` | `{name: value}`, sent as the form of a web page is |
| `body` | what is sent: a text, bytes, or a proc that gives the next piece each time and an empty one at the end |
| `user`, `password` | for servers that ask for a name and a password (Basic). They can also stand in the address |
| `timeout_ms` | how long the server may say nothing: 30000 if left out, `none` for ever |
| `within_ms` | how long all of it may take, with redirects and the whole answer. Only looking up the name of a server has a limit of its own, about 20 seconds |
| `most` | how many bytes an answer in memory may have, unpacked: 64 MiB if left out |
| `redirects` | how many are followed: 10 if left out. With 0 the answer that says where else to go is the answer |
| `downgrade` | `true`: also follow a redirect from https:// to http:// |
| `proxy` | `"http://user:password@host:port"`, or `none` for no proxy. Left out: what the environment says (`http_proxy`, `https_proxy`, `all_proxy` and `no_proxy`, as curl reads them) |
| `tls` | `{ca: ..., trust: ...}` for std/tls |
| `compressed` | `false`: do not ask for packed answers, and leave alone what is packed |
| `http2` | `true`: talk HTTP/2 to servers with https:// that can; `false`: always HTTP/1.1, which is what happens if this is left out, but a later version will change that. `"plain"`: the same as `true`, and also to http:// addresses, whose servers have to be known to talk it |

Connections are kept for some seconds and used again. With HTTP/2 requests of several tasks
(std/tasks) to one server go over one connection at the same time. A [Client](#client) has settings, cookies
and connections of its own.

The server's side is a module of its own, std/http. Together they would be easier to find, but
this one brings all of TLS with it, and each small server would take six times as long to
compile.

In JavaScript there are no connections, so only a `Client` with the option `connect` works
there.

| | |
| --- | --- |
| [`Answer`](#answer) | What a server has answered. |
| [`Answer.read`](#answerread) | The next bytes, as soon as there are any and at most so many, and none at the end. |
| [`Answer.bytes`](#answerbytes) | The body: all of it, or what `read` has left. |
| [`Answer.text`](#answertext) | The body as text, by the charset in the header content-type: UTF-8, or Latin-1 with the signs that Windows added. |
| [`Answer.json`](#answerjson) | The value that the body has as JSON. |
| [`Answer.close`](#answerclose) | Lets go of the connection. |
| [`Client`](#client) | A client with settings, cookies and connections of its own. |
| [`Client.get`](#clientget) | Asks for what is at an address. |
| [`Client.request`](#clientrequest) | Asks with any method, and gives the whole answer. |
| [`Client.save`](#clientsave) | Saves what is at an address as a file, as the proc `save` does. |
| [`Client.open`](#clientopen) | Gives the answer before its body, as the proc `open` does. |
| [`Client.close`](#clientclose) | Closes the connections that wait. |
| [`get`](#get) | Asks for what is at an address, and gives the whole answer. |
| [`head`](#head) | Asks for the first lines of an answer only: whether something is there, how large, how old. |
| [`post`](#post) | Sends something to an address: `json`, `form` or `body` among the options. |
| [`put`](#put) | As `post`, with the method PUT: what is sent takes the place of what is there. |
| [`patch`](#patch) | As `post`, with the method PATCH: what is sent changes a part of what is there. |
| [`delete`](#delete) | Asks the server to remove what is at an address. |
| [`request`](#request) | Asks with any method, such as `"OPTIONS"`, and gives the whole answer. |
| [`open`](#open) | Gives the answer as soon as its first lines are there, for what is too large for the memory or never ends. |
| [`save`](#save) | Saves what is at an address as a file. |

## Answer

```omg
fetch.Answer(head, what, address, most, announced, next, end)
```

What a server has answered.

| Field | What it is |
| --- | --- |
| `status`, `reason` | `200` and `"OK"`. HTTP/2 does not send the words, there they are the usual ones |
| `version` | of HTTP: `"1.1"`, `"1.0"` or `"2"`, and later maybe others |
| `ok` | whether the status is one of 200 to 299 |
| `headers` | `{name: value}` with names in small letters. What came several times is one value with ", " between |
| `header_list` | `[[name, value], ...]` as they came, for `set-cookie`, which cannot be joined |
| `url` | the address that it came from in the end |

## Answer.read

```omg
read(most: Int := 65536): Bytes
```

The next bytes, as soon as there are any and at most so many, and none at the end. For
answers of `open`.

## Answer.bytes

```omg
bytes(): Bytes
```

The body: all of it, or what `read` has left.

## Answer.text

```omg
text(): String
```

The body as text, by the charset in the header content-type: UTF-8, or Latin-1 with the
signs that Windows added. Without a charset it is UTF-8 if it can be, else Latin-1.

## Answer.json

```omg
json()
```

The value that the body has as JSON. A NetError.Http when it is none.

## Answer.close

```omg
close()
```

Lets go of the connection. Whoever has read to the end does not need this, and closing twice
does no harm.

## Client

```omg
fetch.Client(options := {})
```

A client with settings, cookies and connections of its own.

```omg
alloc api := fetch.Client({base: "https://api.example.org/v1/", headers: {authorization: "Bearer " + key}})
api.get("users").json()
```

The options are those of a request, for all that go through it, and these:

| Option | What it says |
| --- | --- |
| `base` | an address that others are put together with, as links on a page are: with `"https://a.org/v1/"` (mind the "/" at the end), `"users"` is `https://a.org/v1/users`. A password, a cookie or an authorization among the options then only goes there |
| `cookies` | `true`: keep what servers set, and send it back to them |
| `connect` | a proc(host, port) that gives a connection, in place of `net.connect`: to a socket that is a file, through a tunnel, or for a test |

## Client.get

```omg
get(address: String, options: Dict := {}): Answer
```

Asks for what is at an address. `head`, `post`, `put`, `patch` and `delete` are the same with
another method.

## Client.request

```omg
request(method: String, address: String, options: Dict := {}): Answer
```

Asks with any method, and gives the whole answer.

## Client.save

```omg
save(address: String, path: String, options: Dict := {}): Answer
```

Saves what is at an address as a file, as the proc `save` does.

## Client.open

```omg
open(method: String, address: String, options: Dict := {}): Answer
```

Gives the answer before its body, as the proc `open` does.

## Client.close

```omg
close()
```

Closes the connections that wait. The client can be used again afterwards.

## get

```omg
fetch.get(address: String, options: Dict := {}): Answer
```

Asks for what is at an address, and gives the whole answer.

```omg
alloc r := fetch.get("https://example.org/weather", {query: {city: "Oslo"}, timeout_ms: 5000})
emit r.text()
```

## head

```omg
fetch.head(address: String, options: Dict := {}): Answer
```

Asks for the first lines of an answer only: whether something is there, how large, how old.

## post

```omg
fetch.post(address: String, options: Dict := {}): Answer
```

Sends something to an address: `json`, `form` or `body` among the options.

```omg
alloc r := fetch.post("https://api.example.org/users", {json: {name: "Ada"}})
if not r.ok { emit f"{r.status}: {r.text()}" }
```

## put

```omg
fetch.put(address: String, options: Dict := {}): Answer
```

As `post`, with the method PUT: what is sent takes the place of what is there.

## patch

```omg
fetch.patch(address: String, options: Dict := {}): Answer
```

As `post`, with the method PATCH: what is sent changes a part of what is there.

## delete

```omg
fetch.delete(address: String, options: Dict := {}): Answer
```

Asks the server to remove what is at an address.

## request

```omg
fetch.request(method: String, address: String, options: Dict := {}): Answer
```

Asks with any method, such as `"OPTIONS"`, and gives the whole answer.

## open

```omg
fetch.open(method: String, address: String, options: Dict := {}): Answer
```

Gives the answer as soon as its first lines are there, for what is too large for the memory or
never ends. `read` of the answer has the rest, and it has to be closed.

```omg
alloc r := fetch.open("GET", "https://example.org/log")
try {
    loop true {
        alloc b := r.read()
        if length(b) == 0 { break }
        print(bytes_to_string(b))
    }
} finally { r.close() }
```

## save

```omg
fetch.save(address: String, path: String, options: Dict := {}): Answer
```

Saves what is at an address as a file. What is at `path` is only replaced when all of it has come,
so a file there is never half of one. Any other status than 200 to 299 is a NetError.Http here. The
file is what the server has: nothing is unpacked, unless `compressed` is true.

```omg
fetch.save("https://example.org/film.mp4", "film.mp4")
```
