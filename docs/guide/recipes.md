# Recipes

Short programs for things that come up again and again. Each is complete, and the tests of OMG run
it, so you can take one and change it. What stands behind `#` is what the line prints. Every heading
names the page of the library that has more.

| | |
| --- | --- |
| **Texts** | [Take a line apart](#take-a-line-apart), [find what looks like this](#find-what-looks-like-this), [show a table](#show-a-table) |
| **Lists and dicts** | [Count things](#count-things), [put into groups](#put-into-groups), [sort by two things](#sort-by-two-things) |
| **Numbers and dates** | [Calculate with money](#calculate-with-money), [read a number that may be none](#read-a-number-that-may-be-none), [count days](#count-days), [the same moment elsewhere](#the-same-moment-elsewhere) |
| **Files and data** | [Go through a folder](#go-through-a-folder), [read a file that is too large](#read-a-file-that-is-too-large), [from CSV to JSON](#from-csv-to-json), [keep data in a database](#keep-data-in-a-database) |
| **Other programs and computers** | [Run a program](#run-a-program), [ask a service](#ask-a-service), [do many things at once](#do-many-things-at-once), [give up after a while](#give-up-after-a-while) |
| **Programs that others run** | [Settings](#settings), [write down what happens](#write-down-what-happens), [keep a password](#keep-a-password), [ask the person](#ask-the-person) |

## Texts

### Take a line apart

With [`std/str`](../std/str.md):

```omg
;;;omg
import "std/str" as str

alloc parts := [str.trim(part) for part in str.split("Ada Lovelace; 1815 ;London", ";")]
emit parts                              # ["Ada Lovelace", "1815", "London"]
emit str.words("  many   blanks ")      # ["many", "blanks"]
emit list_join(parts, ", ")             # Ada Lovelace, 1815, London
```

### Find what looks like this

With patterns, of [`std/regex`](../std/regex.md):

```omg
;;;omg
import "std/regex" as regex

alloc text := "Ordered on 2026-12-24, sent on 2026-12-29."
alloc dates := regex.find_all("(\\d+)-(\\d+)-(\\d+)", text)
emit [d.text for d in dates]            # ["2026-12-24", "2026-12-29"]
emit dates[0].groups                    # ["2026", "12", "24"]

proc our_way(m) {
    alloc [year, month, day] := m.groups
    return f"{day}.{month}.{year}"
}
emit regex.replace_all("(\\d+)-(\\d+)-(\\d+)", text, our_way)     # Ordered on 24.12.2026, sent on 29.12.2026.
```

The parts of the pattern in round brackets are the groups. A proc says what comes in the place of each find; a text there is put
in as it is, also when it has a `$1` in it.

### Show a table

Columns that stand below each other, with [`std/term`](../std/term.md):

```omg
;;;omg
import "std/term" as term

emit term.plain(term.table([["fruit", "price"], ["pear", 1.2], ["apple", 0.85]]))
```

```output
fruit  price
pear     1.2
apple   0.85
```

A list of dicts will do as well. On a terminal the first line is bold, which `term.plain` takes away here.

## Lists and dicts

### Count things

With [`std/list`](../std/list.md) and [`std/dict`](../std/dict.md):

```omg
;;;omg
import "std/dict" as dict
import "std/list" as list
import "std/str" as str

alloc counted := list.tally(str.words("the cat and the dog and the bird"))
for word, times in dict.sort(counted, none, true) {
    if times > 1 { emit f"{times} {word}" }
}
```

```output
3 the
2 and
```

### Put into groups

```omg
;;;omg
import "std/list" as list

alloc costs := [{who: "Ada", much: 12}, {who: "Bo", much: 5}, {who: "Ada", much: 30}]
for who, theirs in list.group_by(costs, proc(c) { return c.who }) {
    emit f"{who} paid {list.sum([c.much for c in theirs])}"
}
```

```output
Ada paid 42
Bo paid 5
```

### Sort by two things

A list as the key: the second item decides when the first ones are equal.

```omg
;;;omg
import "std/list" as list

alloc people := [{name: "Cy", born: 1990}, {name: "Bo", born: 1985}, {name: "Al", born: 1990}]
alloc sorted := list.sort_on(people, proc(p) { return [p.born, p.name] })
emit [p.name for p in sorted]           # ["Bo", "Al", "Cy"]
```

## Numbers and dates

### Calculate with money

A Float is off by a little sooner or later. [`std/decimal`](../std/decimal.md) is exact:

```omg
;;;omg
import "std/decimal" as decimal

alloc net := decimal.of("19.99") * 3
alloc tax := (net * decimal.of("0.19")).round(2, "half_up")
emit f"{(net + tax).fixed(2)} with {tax.fixed(2)} of tax"    # 71.36 with 11.39 of tax
```

### Read a number that may be none

What people type is not always what was asked for:

```omg
;;;omg
proc number(text: String, otherwise: Int): Int {
    try { return int(text) } except _: ValueError { return otherwise }
}
emit number("42", 0)                    # 42
emit number("many", 0)                  # 0
```

### Count days

With [`std/time`](../std/time.md):

```omg
;;;omg
import "std/time" as time

alloc start := time.date(2026, 12, 24)
alloc end := time.date(2027, 3, 1)
emit time.days_between(start, end)                                # 67
emit time.format(time.add(start, {months: 2}), "%-d %B %Y")       # 24 February 2027
emit time.format(start, "%A")                                     # Thursday
```

`time_ms()` is now, and `time.start_of(time_ms(), "day")` when today began.

### The same moment elsewhere

```omg
;;;omg
import "std/time" as time

alloc meeting := time.parse("2026-12-30T09:30", "Europe/Berlin")
emit time.format(meeting, "%H:%M", "America/New_York")            # 03:30
emit time.format(meeting, "%H:%M", "Asia/Tokyo")                  # 17:30
```

## Files and data

### Go through a folder

The largest files in it, with [`std/files`](../std/files.md):

```omg
;;;omg
import "std/files" as files
import "std/list" as list
import "std/path" as path

alloc folder := files.temp_dir()
files.save(path.join(folder, "small.txt"), "a")
files.save(path.join(folder, "large.txt"), list_join(list_repeat("a", 5000), ""))

alloc sizes := [[file_info(file).size, path.basename(file)] for file in files.walk(folder)]
for [size, name] in list.sort(sizes, true)[:10] { emit f"{size:>8} {name}" }
files.remove_tree(folder)
```

```output
    5000 large.txt
       1 small.txt
```

### Read a file that is too large

Line by line, so that only one is in the memory, with [`std/io`](../std/io.md):

```omg
;;;omg
import "std/files" as files
import "std/io" as io
import "std/path" as path

alloc folder := files.temp_dir()
alloc file := path.join(folder, "visits.log")
files.save(file, "ok /\nerror /shop\nok /about\n")

alloc errors := 0
alloc from := io.Reader(file)
alloc line := from.line()
loop line != none {
    if line[:6] == "error " { errors += 1 }
    line := from.line()
}
from.close()
emit errors                             # 1
files.remove_tree(folder)
```

### From CSV to JSON

[`std/csv`](../std/csv.md) reads what a spreadsheet saves, [`std/json`](../std/json.md) writes what most
services take. [`std/yaml`](../std/yaml.md) and [`std/toml`](../std/toml.md) have the same two procs, `parse` and `stringify`.

```omg
;;;omg
import "std/csv" as csv
import "std/json" as json

alloc people := csv.parse_dicts("name,born\nAda,1815\nGrace,1906\n")
for p in people { p.born := int(p.born) }
emit json.stringify(people)             # [{"name":"Ada","born":1815},{"name":"Grace","born":1906}]
```

### Keep data in a database

[`std/sqlite`](../std/sqlite.md) works with SQLite, which keeps everything in one file. It has to be installed;
most Linux systems, macOS and Windows have it. The values go in by their own way, never into the text
of the statement:

<!-- omg: not on a page -->
```omg
;;;omg
import "std/sqlite" as sqlite

alloc db := sqlite.open("shop.db")
db.script("CREATE TABLE IF NOT EXISTS fruit (name TEXT UNIQUE, price INTEGER)")
db.transaction(proc() {
    for [name, price] in [["pear", 120], ["fig", 45]] {
        db.run("INSERT INTO fruit VALUES (?, ?) ON CONFLICT DO UPDATE SET price = excluded.price", [name, price])
    }
})
for row in db.query("SELECT name, price FROM fruit WHERE price < ?", [100]) { emit f"{row.name}: {row.price}" }
db.close()
```

## Other programs and computers

### Run a program

And look at what it says, with [`std/process`](../std/process.md):

```omg
;;;omg
import "std/process" as process
import "std/str" as str

alloc r := process.run(["omg", "-e", "emit 6 * 7"])
if r.code != 0 { exit_with_error(r.stderr) }
emit int(str.trim(r.stdout)) + 1        # 43
```

The words stand in a list, so a blank or a quote in one of them does no harm.

### Ask a service

With [`std/fetch`](../std/fetch.md). [Page 10](10-from-the-web.md) says what to do when it does not answer:

<!-- omg: not on a page -->
```omg
;;;omg
import "std/fetch" as fetch

alloc r := fetch.post("https://example.org/orders", {json: {fruit: "pear", many: 3}, headers: {authorization: "Bearer ..."}})
if not r.ok { exit_with_error(f"{r.status}: {r.text()}") }
emit r.json().number
```

The other side, a service of your own, is on [page 9](09-web-service.md).

### Do many things at once

Work that waits, for servers or for programs, is done by tasks, here ten at a time
([`std/tasks`](../std/tasks.md)):

```omg
;;;omg
import "std/tasks" as tasks

proc ask(name) {
    sleep_ms(20)                        # here a server would be asked
    return f"{name} is well"
}
emit tasks.map(["Ada", "Bo", "Cy"], ask, 10)    # ["Ada is well", "Bo is well", "Cy is well"]
```

Work that calculates goes to all processors with `workers.map` of [`std/workers`](../std/workers.md).

### Give up after a while

```omg
;;;omg
import "std/tasks" as tasks

try {
    tasks.within(50, proc() { sleep_ms(60000) })
} except _: TimeoutError {
    emit "that took too long"           # that took too long
}
```

## Programs that others run

### Settings

What is usual, a file, and the environment, with [`std/config`](../std/config.md). Whatever is wrong in them is said at the
start:

```omg
;;;omg
import "std/config" as config

alloc settings := config.load({
    port: config.value("int", {usual: 8080, least: 1, most: 65535}),
    wait: config.value("duration", {usual: "30s"})
}, {env: "SHOP_"})
emit settings.port                      # 8080
emit settings.wait                      # 30000
```

With `SHOP_PORT=9000` in front of the command it is 9000.

### Write down what happens

One line for each event, with the time in front, with [`std/log`](../std/log.md):

<!-- omg: not on a page -->
```omg
;;;omg
import "std/log" as log

log.setup({level: "debug", to: "shop.log", most: 10000000, keep: 5})
log.info("order taken", {number: 17, fruit: "pear"})
log.error("no answer from the bank", {after_ms: 30000})
```

### Keep a password

Never the password itself: only what [`std/crypto`](../std/crypto.md) makes of it, which nobody can turn back.

```omg
;;;omg
import "std/crypto" as crypto
import "std/random" as random

alloc kept := crypto.password_hash("correct horse")
emit crypto.password_check("correct horse", kept)     # true
emit crypto.password_check("wrong horse", kept)       # false
emit length(random.token()) >= 32                     # true
```

`random.token()` is a text that nobody can guess, for a link or a session.

### Ask the person

At the terminal, with [`std/term`](../std/term.md); for options and arguments of a command there is
[`std/cli`](../std/cli.md), on [page 7](07-command-line-tool.md).

<!-- omg: not on a page -->
```omg
;;;omg
import "std/term" as term

alloc name := term.ask("What is your name?", "Ada")
if term.confirm(f"Shall I greet {name}?", true) { emit f"Hello, {name}" }
```

---

Something is missing that you needed? [Tell us](https://github.com/sentrychris/omglang/issues): this page grows by what
people ask for.
