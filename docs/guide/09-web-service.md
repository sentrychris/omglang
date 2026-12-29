# 9. A web service

A web service is a program that waits for questions from browsers and other programs, and
answers them. [`std/http`](../std/http.md) does the waiting.

## The first page

<!-- file: hello.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/http" as http

alloc app := http.server({port: 8080})
app.get("/", proc(req) { return http.html(200, "<h1>Hello!</h1>") })
app.get("/hello/:name", proc(req) { return http.text(200, f"Hello, {req.params.name}!\n") })
app.listen()
```

<!-- omg: goes on -->
```console
$ omg hello.omg
http: listening on http://127.0.0.1:8080
```

Open that address in a browser, and then `http://127.0.0.1:8080/hello/Ada`. Or ask from another
terminal:

```console
$ curl -s http://127.0.0.1:8080/hello/Ada
Hello, Ada!
```

`app.get` says which proc answers for which path. `:name` in a path stands for anything, and
`req.params.name` is what stood there. `req` is the question: `req.query` has what is behind a
`?` in the address, `req.headers` what the browser says about itself. The proc returns the
answer: a status (200 is "here you are", 404 "there is no such thing") and what is in it.

`app.listen()` does not return: it answers, and writes a line in the terminal for each question.
Ctrl-C ends the program, after what was begun is answered.

`127.0.0.1` is your own computer, and nobody else can reach the service. With
`http.server({port: 8080, host: "0.0.0.0"})` everybody in your network can.

## Short links

A service that is of use: it keeps short names for long addresses. `/docs` leads to wherever you
said. People use it with a browser, and programs with JSON.

<!-- file: links.omg -->
<!-- omg: not on a page -->
```omg
;;;omg

# links: short names for long addresses.

import "std/files" as files
import "std/http" as http
import "std/json" as json
import "std/str" as str

alloc STORE := "links.json"
alloc links := file_exists(STORE) ? json.parse(read_file(STORE)) : {}

proc page(req) {
    alloc rows := [f"<li><a href=\"/{name}\">{name}</a>: {http.html_escape(l.to)}, {l.visits} visits</li>" for name, l in links]
    return http.html(200, f"<!doctype html>
<title>Links</title>
<h1>Links</h1>
<ul>{list_join(rows, "\n")}</ul>
<form method=post action=/add>
  <input name=name placeholder=name> <input name=to placeholder=https://...> <button>Add</button>
</form>")
}

# Puts a link into the list, or raises an error that the asker gets to see.
proc add(name, to) {
    if name == "" or not str.is_alnum(name) { raise("BadRequest", "a name is made of letters and digits") }
    if not str.starts_with(to, "https://") and not str.starts_with(to, "http://") { raise("BadRequest", "that is no address") }
    links[name] := {to: to, visits: 0}
    files.save(STORE, json.pretty(links))
}

proc visit(req) {
    alloc name := req.params.name
    if name not in links { return http.error_page(404, "There is no such link.") }
    links[name].visits += 1
    return http.redirect(302, links[name].to)
}

alloc app := http.server({port: 8080})

# For people
app.get("/", page)
app.post("/add", proc(req) {
    alloc form := http.form(req)
    add(form.name, form.to)
    return http.redirect(303, "/")
})
app.get("/:name", visit)

# For programs
app.get("/api/links", proc(req) { return http.json(200, links) })
app.post("/api/links", proc(req) {
    alloc given := http.body_json(req)
    add(given.name, given.to)
    return http.json(201, links[given.name])
})

app.listen()
```

<!-- omg: goes on -->
```console
$ omg links.omg
http: listening on http://127.0.0.1:8080
```

```console
$ curl -s -d '{"name": "docs", "to": "https://example.org/manual"}' http://127.0.0.1:8080/api/links
{"to":"https://example.org/manual","visits":0}
$ curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' http://127.0.0.1:8080/docs
302 https://example.org/manual
$ curl -s -d '{"name": "a b", "to": "https://example.org/"}' http://127.0.0.1:8080/api/links -w '%{http_code}\n' -o /dev/null
400
$ curl -s http://127.0.0.1:8080/api/links
{"docs":{"to":"https://example.org/manual","visits":1}}
```

What to take from it:

- **Everything that comes from outside may be anything.** A name goes through `is_alnum`, and an
  address through `html_escape` before it is written into the page. Without that, somebody could
  put a program of their own into your page as an "address".
- `raise("BadRequest", ...)` ends the answer with status 400 and that text. Any other error in a
  proc is your mistake and not theirs: the asker gets a bare 500, and the message with its line
  is in your terminal.
- A form sends its fields with `post`. The answer to it is a `redirect` with 303, so that pressing
  F5 does not send the form again.
- One question is answered after the other, so two of them never change `links` at the same
  moment. In turn, nobody else gets an answer while a proc calculates.

## Files, and more

`app.files("/", "public")` serves a folder with pages, pictures and styles. For a service on
the internet use HTTPS: `http.server({port: 443, tls: tls.server({cert: "chain.pem", key:
"key.pem"})})` with [`std/tls`](../std/tls.md), or a server such as Caddy in front of it.

All that the server can do is in [the page about it](../09-http-server.md): answers that come
later or in pieces, cookies, limits.

`omg --build links.omg links` makes a single file that you copy to a server and start. There is
nothing to install there.

## Try it yourself

Let people remove a link: a button behind each one, and `DELETE /api/links/docs` for programs
(`app.delete`).

<details>
<summary>How to go about it</summary>

The button is a form of its own, `<form method=post action=/remove/docs><button>x</button></form>`,
with `app.post("/remove/:name", ...)`. Both ways call one proc `remove(name)`, which uses
`dict_delete`, saves, and raises `BadRequest` when there is no such name.

</details>

Next: [something from the web](10-from-the-web.md)
