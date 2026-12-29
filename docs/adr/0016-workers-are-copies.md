# 16. Work on several processors is done by copies of the program

2026-12-25. Accepted. On Windows there are copies since 2026-12-29: [decision 71](0071-copies-on-windows.md).

## Context

A program uses one processor. The runtimes count references without
locks, keep their state in globals, and free what nobody holds at once;
that is much of why they are fast and why nothing pauses. Two threads in
one heap would need an atomic count at every copy of a value, locks in
the allocator, and rules for programs about who may change what.

What people want several processors for is mostly one thing: the same
work for many items.

## Decision

`std/workers` has `map(work, items)`. It gives what
`[work(x) for x in items]` gives, and does it on all processors.

**A worker is a copy of the program (`fork`).** It sees everything the
program has at that moment, so `work` can be any proc, with what it
captured, and `items` need not be sent. The system copies memory only
where one of them writes. What a worker changes stays with it. So there
are no data races, no locks, and no new rules in the language.

**Only results travel**, over a socket (`tcp_pair`), as bytes.
`value_to_bytes` and `bytes_to_value` are builtins, because the same
written in OMG took 3 times as long for Ints, 8 times for Strings and 180
times for Floats. The bytes are the same on every back end and can be
kept in files. Objects of classes take a list of classes that both sides
have; a proc cannot travel.

**The same answer everywhere.** Results are in the order of the items. An
error is the one of the first item that has one, however the work was
shared out. Where a program cannot copy itself (Windows, JavaScript), the
work is done one item after the other, and the results go through the same
bytes, so that a proc in a result is an error there too.

## What it costs

Four processors, Linux, machine code. Counting primes for 60 numbers:
272 ms alone, 144 with two workers, 114 with three, 81 with four. A `map`
that does nothing takes 0.5 ms with four workers. 100,000 small dicts take
17 ms to become bytes and 47 ms to become values again.

## Consequences

- Nothing changes for programs that do not ask for it.
- On Windows there is no gain yet. A copy would have to be started as a
  new program that gets the items sent and finds the proc by its name.
- Workers cannot talk to each other, and nothing is shared. A program
  that needs that starts programs and connects them (`process_start`,
  `tcp_pair`).
- A worker that has a window or a sound device open must leave it alone,
  as after any `fork`.
- OMG OS needs `socketpair` (53) for this.
