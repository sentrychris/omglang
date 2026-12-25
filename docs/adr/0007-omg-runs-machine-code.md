# 7. `omg foo.omg` runs machine code, in its own process

2026-12-25. Accepted.

## Context

`omg foo.omg` interpreted, 200 to 700 times slower on loops than what
`omg --build` makes of the same file. Most programs are only ever run
this way, so most programs were slow. A build costs about 110 ms for a
small program, and 100 of them go into compiling the same runtime again.

## Decision

On x86-64 Linux and Windows `omg foo.omg` compiles the program to machine
code in memory, links it against the runtime that is part of the running
`omg`, and starts the process over with it. The compiler's memory is
given back first. `omg --vm` interprets, and so does every `omg` that
cannot do this: one built through C, one in a browser, or one on a system
that refuses memory for code. How it works is in
[compilation-pipeline.md](../compilation-pipeline.md#starting-over-in-the-same-process).

## Why not something else

- **Build a file and start it.** With the runtime kept in compiled form
  that takes about 25 ms instead of 1. It needs a place to write to, and
  on Windows a program that has just been written and is started at once is
  what virus scanners look for.
- **Keep what was built in a cache.** A second start of a large program
  would be faster. But a cache has to be found, limited, checked against
  every imported file and kept from other users, and small programs do
  not need it. It can be added later: the browser, the largest program
  here, takes 1.3 s to compile.
- **Make the interpreter faster.** Worth doing for the REPL and for ARM,
  but not by a factor of 200.

## Consequences

- The x86-64 back end is now what people meet first. Where it differed
  from the others, that was a bug in the default
  (`tests/conformance/undefined_names.omg` is the first one found so).
- The interpreter is no longer tested by accident. Suites that mean it
  say `--vm`, and the conformance corpus runs both ways.
- The runtime runs twice in one process. Every global in
  `src/runtime/x64/` must get its value from its own `alloc`, which runs
  again at the second start, and whatever a program changes outside its
  memory (the terminal, the console's code page) must be put back in
  `os_leave`.
- `omg` holds every proc of the runtime and a table of their names, which
  makes it 80 KB larger (1.3 per cent). Other programs do not have them.
- Program and runtime must be within two gigabytes of each other, which
  limits a program run this way to about that.
