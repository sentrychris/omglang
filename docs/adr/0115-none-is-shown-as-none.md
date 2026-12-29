# 115. `none` is shown as `none`, and is no key

2026-12-29. Accepted; built, tested.

## Context

`none` had no text. That is the one value whose mistakes nobody saw:

| Program | Gave |
| ------- | ---- |
| `emit "total: " + total`, `emit f"Hello {name}"` | `total: ` and `Hello `, as if the text ended there |
| `emit find(x)` for a proc without a `return` | an empty line |
| `emit [none]`, since [ADR 103](0103-texts-in-lists-are-in-quotes.md) | `[none]` |
| `d[none] := 1` | an entry under `""`, the same as `d[""]` |

ADR 103 left it out on purpose, as a question of its own. It has to be answered in the same version: how values are shown changes once before 1.0
([ADR 83](0083-what-stays.md)), and no version in between can make an error of it.

## How many programs count on it

A runtime that raised an error wherever `none` became a text ran 2,536 checks of the programs in `tools/`. The error came up in ten places. In eight of them
the test itself printed a value that can be `none`. In two it was a program: `scp` makes a key of its own out of a name, a computer and a port, which
works with the word as well, and a message about a disk with LUKS said "a password that is kept with " and nothing behind it. Nothing was stored under `none`,
but for one line of the conformance suite.

## Decision

**The text of `none` is `none`**, for `emit`, `+`, f-strings, `raise` and everything else that makes a text of any value. What takes
only Strings (`print`, `list_join`, `write_file`) raises a TypeError as before.

**`none` is no key of a Dict.** No Dict has it: `none in d` and `has_key(d, none)` are false, `d[none] ?? x` is `x`, `d[none]` is a KeyError and
`dict_delete(d, none)` false. A store under it is a TypeError. Otherwise it would now be the same entry as `d["none"]`, without a word. A question
stays allowed, because a program looks up what it does not know: `if user in names`.

## Why not something else

- **A TypeError for `"a" + none`**, as in Python or Go. In OMG `+` with a String takes every value: numbers, lists, objects. That is what makes `"port: " + port`
  short, and one value that ends the program in a line for the log would be a trap. In Python an f-string takes `None` for the same reason.
- **Leave it empty.** Some programs are shorter for it: `first + " " + middle`. But they are right only as long as nobody forgets that a value can be missing,
  and `middle ?? ""` says it.
- **Leave `d[none]` as `d[""]`.** Then the key that `none` becomes and the text it is shown as are two different things, where for all other values they are one.

## Consequences

- What a program prints changes where it shows a value that is `none`. `(x ?? "")` is what it was. The changelog names it beside ADR 103, and
  `tests/kept` compares the programs of 0.2.0 without the word.
- One line in each runtime for the text (`rt_buf_value`, `omg_value_to_bytes`, `omg_to_string`), and one wherever a value becomes a key.
- The rules `values.text` and `values.keys` of [the specification](../spec/02-values.md) and `none_shown` in the conformance suite.
