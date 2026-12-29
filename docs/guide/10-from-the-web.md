# 10. Something from the web

[`std/fetch`](../std/fetch.md) asks other computers: for a page, a file, or data that a service
offers. This is `weather.omg`, for a service that needs no key for private use:

<!-- omg: not on a page -->
```omg
;;;omg
import "std/fetch" as fetch

alloc r := fetch.get("https://api.open-meteo.com/v1/forecast", {
    query: {latitude: 52.52, longitude: 13.41, current: "temperature_2m,wind_speed_10m"}
})
if not r.ok { exit_with_error(f"no weather today: {r.status} {r.text()}") }
alloc now := r.json().current
emit f"Berlin: {now.temperature_2m} degrees, wind {now.wind_speed_10m} km/h"
```

`query` becomes the part behind the `?` of the address, with everything in it that is needed so
that blanks and other signs arrive. The service can also say no, for instance when too many people
of your network have asked it today, so the program looks at `r.ok` first. `r` is the answer:

| | |
| --- | --- |
| `r.status`, `r.ok` | The status, and whether it is one from 200 to 299 |
| `r.text()`, `r.json()`, `r.bytes()` | What came, as a text, as the value that the JSON stands for, or as it is |
| `r.headers["content-type"]` | What is said about it; the names are in small letters |
| `r.url` | Where it came from in the end, after redirects |

## When it does not work

The network is the one part of a program that fails every day without anybody having made a
mistake. There are two ways, and they are told apart:

- **An answer that says no**, such as 404 or 500, is an answer. Look at `r.ok`.
- **No answer** is an error: no such computer, no connection, silence for longer than 30
  seconds, a certificate that is wrong.

To see both, here is a small service that makes trouble,

<!-- file: trouble.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/http" as http

alloc app := http.server({port: 8080})
app.get("/albums", proc(req) { return http.json(200, [{title: "Blue Train", year: 1958}, {title: "Time Out", year: 1959}]) })
app.listen()
```

<!-- omg: goes on -->
```console
$ omg trouble.omg
http: listening on http://127.0.0.1:8080
```

and a program that asks it three things:

<!-- file: ask.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/fetch" as fetch

proc albums(url) {
    try {
        alloc r := fetch.get(url, {timeout_ms: 5000})
        if not r.ok { return f"no albums there ({r.status})" }
        return [a.title for a in r.json()]
    } except err: NetError {
        return "nobody answers"
    }
}

emit albums("http://127.0.0.1:8080/albums")
emit albums("http://127.0.0.1:8080/songs")
emit albums("http://127.0.0.1:1/")
```

```console
$ omg ask.omg
["Blue Train", "Time Out"]
no albums there (404)
nobody answers
```

## Sending something

<!-- omg: part -->
```omg
fetch.post("https://example.org/api/links", {json: {name: "docs", to: "https://example.org/"}})
fetch.post("https://example.org/login", {form: {user: "ada", password: password}})
fetch.get("https://example.org/me", {headers: {Authorization: "Bearer " + token}})
```

A key or a password does not belong in the program, where everybody sees it who gets the file.
Take it from the environment: `env_get("WEATHER_KEY")`, which is `none` when it is not set.

## Files

`fetch.save("https://example.org/film.mp4", "film.mp4")` writes what comes to the disk, piece by
piece, so the file may be larger than the memory.

## Many at once

One request waits for the answer of the one before it. Most of that time nothing happens, so several can
wait beside each other: [`std/tasks`](../std/tasks.md) does that. This program gets addresses on the
command line and says of each what comes back:

<!-- file: check.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/fetch" as fetch
import "std/tasks" as tasks

proc ask(url) {
    try {
        return f"{fetch.get(url, {timeout_ms: 5000}).status} {url}"
    } except err: NetError {
        return f"--- {url}"
    }
}

for line in tasks.map(args[1:], ask, 10) { emit line }
```

```console
$ omg check.omg http://127.0.0.1:8080/albums http://127.0.0.1:8080/songs http://127.0.0.1:1/
200 http://127.0.0.1:8080/albums
404 http://127.0.0.1:8080/songs
--- http://127.0.0.1:1/
```

`tasks.map` calls `ask` for each address, for ten of them at a time, and gives the results in the
order of the addresses. There is nothing special about `ask`: whatever waits, for the network, for another
program or with `sleep_ms`, lets the others go on meanwhile.

## Try it yourself

Let `check.omg` also say after how many milliseconds each answer came (`clock_ms()` before and
after), and end with `exit(1)` when one of them did not answer or not with 200, so that another
program can call it every hour.

<details>
<summary>How to go about it</summary>

`ask` returns a dict in place of a text, `{ok: r.ok, line: f"..."}`. The loop at the end shows the lines, and
`list.all(answers, proc(a) { return a.ok })` of `std/list` says whether all is well.

</details>

Next: [a program with a window](11-window.md)
