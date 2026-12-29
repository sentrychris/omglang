# 102. Bytes are searched by a builtin

2026-12-29. Accepted; built.

## Context

Whoever reads a file line by line, takes a request of HTTP apart or looks for a marker in a picture has bytes and
wants to know where something stands in them. `str_find` does that for texts and counts in characters. For bytes there
was `bytes.find` of `std/bytes`, a loop in OMG: 4 ns for each byte, 0.44 s to find the ends of the lines in a file of
107 MB. Making a text of the bytes first copies them, and a place in the text is not a place in the bytes.

## Decision

`bytes_find(b, what)` and `bytes_find(b, what, from)` give the index in the byte list `b` where `what` stands first, at or
after `from`, or `-1`. The rules are those of `str_find`: a negative `from` counts from the end, and an empty `what` is
found at `from`.

- `what` is one byte as an Int, a String (its UTF-8 is looked for) or a byte list. An Int that is no byte is a
  ValueError: it cannot be found, and somebody meant something else.
- **It takes a few steps for each byte at most, whatever is looked for.** Servers search what strangers send, and the
  simple way takes length times length for a row of `a` in a longer one.

## How

The first byte is looked for, eight at a time (`memchr` in C, `indexOf` in JavaScript), then the rest is compared. When
the comparing has cost more than four times the way so far, the rest is done by the way of Knuth, Morris and Pratt, with a table
of 8 bytes for each byte of `what`.

One byte: 27 ms for 107 MB (Python 9 ms). All 2 million lines of that file: 0.07 s (0.39 s).

## Why not something else

- *`str_find` for both.* What comes back would count characters in one case and bytes in the other.
- *One more proc for counting, splitting, replacing.* They are a loop around this one.

## Consequences

- `bytes.find` and `std/io` use it, and `std/http` can.
- `str_find` still has the slow case. It can take the same way.
