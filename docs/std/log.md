<!-- Made from std/log.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/log

What a program tells about its work, for whoever runs it.

```omg
import "std/log" as log

log.info("listening", {port: 8080})
log.warn("slow answer", {path: "/orders", ms: 812})
```

writes to the standard error stream

```text
2026-12-29 22:10:05.123 INFO  listening port=8080
2026-12-29 22:10:07.590 WARN  slow answer path=/orders ms=812
```

What happened stands in the message, which is the same each time, and what it happened to in
the fields. So all slow answers can be found and counted later.

There are four levels: `debug`, which nobody sees unless it is switched on, `info`, `warn` for what
somebody should look at some day, and `error` for what did not work.

`log.setup` says once, at the start of a program, what is written, how and where:

```omg
import "std/io" as io
alloc out := io.Writer()
log.setup({format: "json", level: "debug", to: out, time: false, fields: {service: "shop"}})
log.debug("asked", {id: 7})
out.text()     # "{\"level\":\"debug\",\"message\":\"asked\",\"service\":\"shop\",\"id\":7}\n"
```

With `"json"` each line is one object, which the programs that collect the lines of many
servers can read. All modules of a program write to the same place, also what they made with
`log.with` before `setup` was called.

**An error that was caught** goes into a field. A field with several lines stands below its line:

```omg
try { int("twelve") } except err { log.error("no such number", {error: err, trace: traceback()}) }
```

**Nothing in a value can fake a line.** Ends of lines, colours and other control characters in
messages and fields are written as `\n` and `\u001b`.

**A log never ends a program.** When a line cannot be written, because the disk is full or nobody reads any
more, the program goes on. The first line that can be written again says how many are missing.

| | |
| --- | --- |
| [`Logger`](#logger) | What writes lines that all have some fields. |
| [`Logger.with`](#loggerwith) | A logger with these fields as well, and with a level of its own if one is given. |
| [`Logger.enabled`](#loggerenabled) | Is a line of this level written? |
| [`Logger.close`](#loggerclose) | Closes the file of `log.open`. |
| [`setup`](#setup) | Say what is written, how and where. |
| [`open`](#open) | A second log, which has nothing to do with the first, such as one line for each request of a server. |
| [`debug`](#debug) | What only somebody who looks for a mistake wants to know. |
| [`info`](#info) | What happened, and was to be expected. |
| [`warn`](#warn) | What somebody should look at, although it went on. |
| [`error`](#error) | What did not work. |
| [`with`](#with) | A logger that writes these fields in each line, for one module or one request. |
| [`enabled`](#enabled) | Is a line of this level written? |

## Logger

```omg
log.Logger(place: Dict, fields: Dict := {}, level: String? := none)
```

What writes lines that all have some fields. `log.with` and `log.open` make one.

## Logger.with

```omg
with(fields: Dict, level: String? := none): Logger
```

A logger with these fields as well, and with a level of its own if one is given.

```omg
import "std/io" as io
alloc out := io.Writer()
alloc main := log.open({to: out, time: false})
alloc request := main.with({request: "a1"})
request.info("begun")
request.with({user: "Ada"}).info("signed in")
out.text()                             # "INFO  begun request=a1\nINFO  signed in request=a1 user=Ada\n"
```

## Logger.enabled

```omg
enabled(level: String): Bool
```

Is a line of this level written? For what takes long to find out.

## Logger.close

```omg
close()
```

Closes the file of `log.open`.

## setup

```omg
log.setup(options: Dict := {})
```

Say what is written, how and where. What is left out is as in the table, also when something else
was set before.

| Option | |
| --- | --- |
| `level` | the least that is written: `"debug"`, `"info"` (if left out), `"warn"`, `"error"`, or `"off"` for nothing |
| `format` | `"text"` for people, `"json"` for programs |
| `to` | the path of a file, to whose end the lines go, a handle, or an object with `write(text)`. If left out, the standard error stream |
| `fields` | a dict with fields for each line |
| `most` | the size in bytes from which on a file is changed: `shop.log` becomes `shop.log.1`, and a new one begins. 0, if left out, is never |
| `keep` | how many of the old files stay, 5 if left out |
| `time` | `false`: without the time, where something else writes it, such as systemd |
| `zone` | the time zone. If left out, the one of the computer for `"text"`, and `"UTC"` for `"json"` |
| `colours` | `true` or `false`. If left out, there are colours on a terminal only |

A file that cannot be opened is a FileError here, and later a gap in the log. When another
program moves the file away, such as logrotate, a new one begins within a second. Several programs can
write to one file, as long as none of them has set `most`.

```omg
log.setup({to: "shop.log", most: 10_000_000, keep: 3})
log.info("begun")
length(read_file("shop.log")) > 30         # true
log.setup({level: "loud"})                 # ValueError
```

## open

```omg
log.open(options: Dict): Logger
```

A second log, which has nothing to do with the first, such as one line for each request of
a server. The options are those of `setup`.

```omg
alloc visits := log.open({to: "visits.log", format: "json"})
visits.info("visit", {path: "/", code: 200})
visits.close()
```

## debug

```omg
log.debug(message: String, fields: Dict := {})
```

What only somebody who looks for a mistake wants to know.

## info

```omg
log.info(message: String, fields: Dict := {})
```

What happened, and was to be expected.

## warn

```omg
log.warn(message: String, fields: Dict := {})
```

What somebody should look at, although it went on.

## error

```omg
log.error(message: String, fields: Dict := {})
```

What did not work.

## with

```omg
log.with(fields: Dict, level: String? := none): Logger
```

A logger that writes these fields in each line, for one module or one request. With `level` it has
one of its own.

```omg
alloc database := log.with({part: "database"}, "debug")
database.debug("connected")
```

## enabled

```omg
log.enabled(level: String): Bool
```

Is a line of this level written? For what takes long to find out.

```omg
log.setup()
if log.enabled("debug") { log.debug("all orders", {count: 3}) }
log.enabled("debug")                       # false
```
