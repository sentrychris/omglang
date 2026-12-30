# 77. One style for the standard library

2026-12-29. Accepted.

## Context

`std/` had 22 modules, written one after the other by different hands. What a call is
named, what it does when nothing is there, and which error it raises had to be looked up for
each. A program that wanted a database, a log, an archive, or a text read line by line found
nothing and wrote its own: `tools/` has several versions of SHA-256, and 35 procs called
`is_digit`.

The library is about to become more than twice as large, and several threads write it at the
same time. What programs see of it cannot be changed later.

## Decision

**A module is a thing or a format**, named by one word (`std/log`, `std/zip`). Its names do not
say the module again: `log.info`, not `log.log_info`.

**The same thing has the same name everywhere.**

| Name | Means |
| ---- | ----- |
| `parse(text)`, `stringify(value)` | a format that is text, there and back |
| `pack(data)`, `unpack(data)` | a format that is bytes, there and back |
| `open(path)`, `connect(address)` | an object that holds something of the system. It has `close()`, and closing twice is fine |
| `read(most)`, `write(data)` | bytes from and to such an object. `read` gives what is there, and an empty byte list at the end. `line()` and `text()` give text, and `line()` is `none` at the end |
| `get(name, other := none)` | a value, or `other` when it is not there |
| `find(...)` | the first one that fits, or `none`; `index_of` gives a place, or `-1` |
| `each(..., proc)` | calls a proc for one after the other, without holding all in memory |
| `add(...)`, `end()` | an object that takes its input in pieces, and what comes out of it |

**What has a state is a class**, and the class can be used by itself (`crypto.Digest("sha1")`,
`io.Reader(path)`). What has none is a proc.

**What is usual can be left out.** Parameters have default values
([ADR 27](0027-default-values-of-parameters.md)). From the fourth on, they are one dict, the last
parameter, called `options`. A name in it that does not exist is a ValueError, because a misspelt
option would otherwise do nothing and say nothing. There are no second procs for a second way
(`parse_with_delim`).

**Nothing there is `none`**, never `false`, and never an error where it is usual (the end of a
file, a key that is not in a cookie jar). Wrong is an error, never `none`:

| Kind | When |
| ---- | ---- |
| `TypeError` | a value of the wrong kind |
| `ValueError` | the right kind, and it cannot be: a broken text, a number out of range |
| `IndexError` | a place outside of a list |
| `FileError`, `NetError`, `ProcessError`, `SystemError` | what the system refuses, with the parts of [ADR 93](0093-kinds-of-errors-have-parts.md): `FileError.NotFound`, `NetError.Timeout` |
| one of its own | only where a program would do something else about it: `DatabaseError`, with parts below it such as `DatabaseError.Busy`. It is named in the first comment of the module |

The text begins with the module and says what was wrong, and where: `toml.parse (line 7): ...`.
Input that comes from others is never trusted: it cannot make a program crash, wait for ever, or
take memory that does not fit its size. Where a small input can become a large output, there is a
limit, and a parameter to change it.

**Units are in the name or are the usual ones.** A length of time is in milliseconds and its name
ends in `_ms`. A moment is the Int of `time_ms()`. A size is in bytes. Text is a String and bytes
are `Bytes`; a proc that takes both says so, and takes the UTF-8 of the text.

**All that programs call has types**, and they are not narrower than what worked before.

**Importing costs nothing.** At the top level of a module stand numbers, texts and short lists. A
table is made when it is first used, and nothing is read, opened or started. What is large and
seldom needed is a file of its own, so that only programs which need it have it.

**A module runs everywhere**: as machine code on Linux, Windows and macOS, on the VM, through C
and as JavaScript. Where a system cannot do it, it raises an error that says so (the part `Unsupported`
of the group), and the first comment of the module names the system.

**It knows no network and no threads.** A protocol is an object that takes the bytes that came and
gives the bytes to send. Another module waits for sockets. So everything can be tested without a
network, and whatever way OMG gets of doing several things at once can drive it.

**The comments are the reference.** The one at the top of the file is the introduction. The one
above a public name says what it does, what comes back and what it raises, with an example that
the tests run. A name that begins with `_` is private.

**Nothing goes away before 1.0.** A call that broke these rules may get a better one beside it. The
old one keeps working and calls the new one. The line above it says so, in the form of
ADR 83: `# Outdated since 0.4.0: use csv.parse(text, {delim: ";"}).`

**A module that is large has a folder of its name** beside it (`std/unicode/`) with its parts. No
program imports those.

## Which modules, in which order

The order is that of need, counted in `tools/` and `examples/` and compared with what Python and Go
bring along. Networking (`std/net`, `std/http`, `std/tls`, `std/websocket`) and compression
(`std/deflate`, `std/zlib`, `std/gzip`, `std/zstd`) have their own records.

1. `crypto` (more digests, input in pieces, keys from passwords), `io` (files and streams line by
   line and buffered), `log`, `config` (INI, `.env`, the environment over files), `html`,
   `template`, `text` (differences, words of a command line, natural order).
2. `sqlite` and `postgres` ([ADR 78](0078-databases.md)), `unicode`, `xml`, `zip`, `tar`, `uuid`,
   `watch`.
3. `mail`, `image`, `yaml`, `decimal`, `msgpack`.

Old modules are repaired where they break the rules, as long as every call that works today gives
the same afterwards: usual values may be left out (`json.pretty`, `csv.parse`, `bytes.find`,
`process.run`), and tables are made when they are needed (`crypto`).

## Consequences

- A program that is as small as it can be pays for what it reaches only: a proc that nothing calls
  is not in it. A name that picks among many (`crypto.hash(name, ...)`) reaches them all. Where that
  is large, each also has a name of its own.
- Several procs of the library do in OMG what others do in C. Their speed is measured beside
  Python's in [`benchmarks/`](../../benchmarks/README.md), and what is slow is written in the
  comment of the proc.
- Until errors have fields, what more there is to know about one is asked of the object that
  raised it.
