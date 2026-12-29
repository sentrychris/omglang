# 118. A UUID is a text

2026-12-29. Accepted.

## Context

Rows of databases, requests of web services and files need names that nobody else gives to something else. The usual one is a UUID (RFC 9562), and `random_bytes(16)`
leaves everybody to set the bits of the version by hand.

## Decision

`std/uuid` makes them as texts, always in the usual form with small letters: `uuid.v7()`, `uuid.v4()` and `uuid.v5(space, name)`.

- **`v7` for keys.** It begins with the time, so new rows come at the end of an index and not somewhere in it. Within a millisecond 12 bits count, so the UUIDs of one
  program are in order as texts, also when the clock is set back. 62 bits stay random. When the count is full the time goes on by one, which the standard allows.
- **`v4`** where the time is nobody's business, **`v5`** for the same UUID from the same name.
- `uuid.parse(text)` takes every usual way to write one and gives the usual form; everything else is a ValueError. `is_valid`, `version`, `time_of`, `bytes_of` and `from_bytes` do what they say.

## Why not something else

- **A class.** A text is a key of a dict, goes into JSON, a database and an address, and is compared with `==`, all without a word. A class would be converted at each of these places, and
  the only thing it could say in return is that somebody has called `parse`.
- **Bytes.** Half as long, but nobody can read them in a log. `bytes_of` gives them for a column of 16 bytes.
- **Versions 1, 2, 3, 6 and 8.** 1 tells which computer it was, 3 is 5 with an older hash, 6 is 1 in another order. They are read, and not made.

## Consequences

- Two texts that differ only in large letters are two texts: what comes from outside has to go through `parse` once.
- It takes about a microsecond to make one, because the chance comes from the system each time.
