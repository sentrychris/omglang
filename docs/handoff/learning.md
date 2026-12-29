# The guide, the reference and the examples

What somebody needs who has never seen OMG. Why it is as it is:
[ADR 74](../adr/0074-a-manual-that-is-run.md). State: complete but for two pages
about the web.

## Where it is

| | |
| --- | --- |
| [`docs/guide/`](../guide/README.md) | From the first line to a window, in order; two pages for people who know Python or JavaScript |
| [`docs/std/`](../std/README.md) | The library, made from the comments in `std/`. Never change it by hand |
| [`docs/built-in-functions.md`](../built-in-functions.md) | The only list of them |
| [`examples/`](../../examples/README.md) | Five programs that do something useful, and small ones |
| [`tools/doc/`](../../tools/doc/README.md) | Makes the reference and runs the examples; how comments are written stands there |
| `tests/run.sh manual` | All of it, in 17 seconds |

## Rules

- A sentence in the guide that says what a program prints is followed by the program, so that
  the test sees when it is no longer true. A block that is not run needs a reason.
- The website shows these pages and reads the same marks (`<!-- omg: part -->` and so on).
  Tell whoever keeps it when a file gets another name.
- The first sentence of a comment in `std/` stands in the table of its page. It says what
  the call gives.

## Traps

- `bin/std/ui.omg` may not exist in the repository: it needs `tools/ui` beside it, which only an
  archive of a release has. `scripts/release.sh` puts them there.
- A program with a window that is built does not carry its fonts. It takes those of the computer.
- `examples/data/*.log` is ignored by git; the log there is called `.txt`.
- The examples of `std/process` do not run on Windows and not as JavaScript.
- [`tools/apps/edit/places.omg`](../../tools/apps/edit/places.omg) reads tracebacks. Whoever changes how they
  look runs the suite `edit`.

## What nobody has tried

- An archive with `std/ui` on Windows, on ARM or on a Mac.
- The guide with somebody who has never programmed. It was written from what stopped its author.

## What comes next

1. Page 9, a web service, and page 10, data from the web, when `std/http` and `std/fetch` are on
   main (backlog, L64). They are written, and were tried with stand-ins for the two modules.
2. Page 1 once a name that nothing declares is an error before the start (L72).
