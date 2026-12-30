# 106. What becomes an error before 1.0, and what stays as it is

2026-12-29. Accepted; built, tested.

## Context

After 1.0 a program that runs goes on to run ([ADR 83](0083-what-stays.md)). So whatever does something odd without a word has to
be decided before. [docs/production.md](../production.md#what-should-change-before-10) had a list of these things. Most of them have the
same form: a value of the wrong kind is taken for another one, and the mistake shows somewhere else.

| Program | Gave |
| ------- | ---- |
| `"5" * 3`, `"2" ** 3`, `"3" & 1`, `-"5"`, `sqrt("4")` | 15, 8.0, 1, -5, 2.0; but `"5" + 3` gave `"53"`, and `floor("4")` was a TypeError |
| `int(none)`, `float(none)` | 0, so a setting that is missing was 0 |
| `+none`, `+[]`, `+"a"`, `+true` | the value as it is, where `-true` was -1 |
| `0 ** -1`, `(-8) ** 0.5` | `inf` and `nan`, where `1 / 0` and `sqrt(-8)` were errors |
| `try { panic("lost") } finally { return 1 }` | 1, and nobody ever hears of the error |

The first of these cost this project a line in its own compiler: it calculated with the keys of a dict, which are texts, and nobody knew.

## Decision

**A text is no number, whatever is in it.** `-`, `*`, `/`, `//`, `%`, `**`, `&`, `|`, `^`, `~`, `<<`, `>>`, a sign in front and the functions of
mathematics raise a TypeError for a String: "a String is not a number: int() and float() make one of it". `+` joins as before.

**`int()` and `float()` take no `none`.** It is a TypeError. `int(x ?? 0)` says what is meant.

**`+x` is `x * 1`**: a number as it is, 1 or 0 for a Bool, and a TypeError for all else.

**A power that has no value is an error.** 0 to a power below 0 is a ZeroDivisionError, and a number below 0 to one that is not whole a
ValueError. What is only too large is still `inf`, as for `*`.

**Nothing leads out of a `finally`.** `return`, `break` and `continue` that would are a SyntaxError, as they are in a `defer`
([ADR 85](README.md)). An error that is raised in it still takes the place of the one before: that one cannot get lost without another.

All of these are errors from one version to the next, and none does something else without a word, so rule 2 of ADR 83 is kept.

## What stays

- **`true + 1` is 2.** A Bool counts as 1 or 0. `sum += x > 3` is common, and it hides no mistake that anybody has found here.
- **Every key of a Dict is a text.** `d[1]` and `d["1"]` are the same entry, and `d[[1, 2]]` is one for the list as it is shown. Programs use
  both, for tables with two numbers as the key among others. Dicts with any value as the key are a type of their own (ADR 89).
- **`false` from `stdin_readline()`, `pty_read()` and `executable_path()`**, where others give `none`. A program asks `line == false` for the end of the
  input. With `none` it would run for ever, and no version in between could say so. The modules of `std/` give `none`.
- **Numbers from `type_of()`**, for the same reason: `type_of(x) == 4` would be false from then on. A function that gives names can
  come at any time.
- **A TypeError from `ascii("ab")` and `bytes_to_string([300])`.** The one wants a character and the other a list of bytes, and that is neither.
  `to_bytes([300])` makes a list of bytes out of numbers, so there the number is wrong: a ValueError.
- **Two ways to ask for the time of a file.** That is more than needed, and hurts nobody.

## What it breaks

- Of the 92 conformance programs of 0.2.0 four more do something else: `bytes`, `loop_bytes` and `numbers`, which tried just these cases, and `finally_nested`.
- In this repository one line of the compiler and one of a test calculated with the keys of a dict, two conformance programs
  left a `finally`. In `std/` and `examples/` nothing. In `tools/`, of whose suites 25 of 60 ran with more
  than 2,000 checks, two: `awk` left it to the language what the power of a text is, and a list of numbers for a printer
  was built with `*` from a text. `omg --check` had named that one.
- The 578 test programs of 0.3.0 did arithmetic with the keys of a dict in four places: `for page in pages { file_seek(f, page * 4096) }`
  needs `int(page)` now. That is the case that others will meet most. `omg --check` names it where it is certain what
  the key goes into, which was so in three of the four.

## Why not something else

- **Texts as numbers everywhere**, `floor("4")` too, as in Perl. Then `+` would have to choose between joining and adding, and
  `"1" + "2"` is the first thing that would go wrong.
- **A warning.** Nobody reads the output of a service, and a program that prints something it has not been told to print is broken in another way.
- **To let `finally` win**, as Python, Java and JavaScript do. Java's compiler and the usual checkers of JavaScript warn about it, and since
  version 3.14 Python itself does.
