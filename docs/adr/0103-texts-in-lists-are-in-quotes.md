# 103. Texts inside lists and dicts are shown in quotes

2026-12-29. Accepted; not built yet.

## Context

`emit` shows a List as `[a, b]` with the text of each value in it. So different values look the same:

| Program | Shows today |
| ------- | ----------- |
| `emit ["1", 1]` | `[1, 1]` |
| `emit [""]`, `emit [none]`, `emit []` | `[]`, three times |
| `emit ["a, b"]`, `emit ["a", "b"]` | `[a, b]` |
| `emit {price: "3.5"}` | `{price: 3.5}` |

What comes out of a file, a form or a database is text, and `+` makes a text of anything. So a sum over the rows of a table
gives `"03.51.25"` without an error, and whoever prints the rows to find out why sees numbers. Everybody who learns
the language runs into this, and the interactive mode shows quotes already because of it.

This is a change that no version in between can make an error of, as rule 2 of [ADR 83](0083-what-stays.md) wants: a list that
is shown is no mistake. So it has to come now or never. The next version changes how objects and classes are shown as well
([ADR 80](0080-operators-for-classes.md)), and a program is looked through once for both.

## Decision

**Inside a List, a Dict or an object a value is shown as it is written in a program.** On its own nothing changes.

| Value | On its own | Inside |
| ----- | ---------- | ------ |
| `"a \"b\""` | `a "b"` | `"a \"b\""` |
| `none` | nothing | `none` |
| a key of a Dict | | without quotes if it can stand so in a program, `{name: 1, "two words": 2, "1": 3}` |
| an object | `P {x: "a"}`, or what its `__str__` gives | the same, without quotes around it |
| everything else | as today | as today |

- In quotes stand `\"`, `\\`, `\n`, `\t` and `\r` for these characters, and `\xNN` for the others below 32 and for 127. All
  others stand as they are, letters of every language as well as bytes that are no UTF-8.
- A key has no quotes when it consists of the letters a to z and A to Z, digits and `_` and begins with no digit. So that this holds for all of
  them, a word of the language can be a key in a program too: `{if: 1}`, a SyntaxError today.
- What a List or Dict of numbers, texts, Bools and `none` is shown as can be put into a program and gives an equal value. Only `inf` and
  `nan`, which have no spelling in a program, are left out of that. The suite tries it with random values.
- It holds wherever a value becomes a text: `emit`, `+`, f-strings, `raise`, keys of Dicts. `d[["a"]]` has the key `["a"]` from
  then on.
- `list_join` takes Strings as before, `std/json` and `value_to_bytes` have formats of their own, and what `print` writes is a String. None of them changes.
- The interactive mode shows what `emit` shows inside of a list, by the same code.

## Why not something else

- **A second function that shows a value with quotes**, as `repr` in Python or `%r`. One has to know that it is needed, and who prints a list to
  find a mistake does not know yet. It is `"" + [x]` without the brackets, for the few who want it for one value; `std/str` can give it a name.
- **Quotes only for texts that could be something else** (`"1"`, `""`, `"none"`, `"a, b"`). Shorter lists of names, but how a text is shown
  would depend on what is in it, and `[a, "b, c"]` looks like two kinds of values.
- **`none` as a word on its own too**, so that `"total: " + none` is `total: none`. That is a question of what `+` does with `none`,
  and is on the list of [production.md](../production.md#what-should-change-before-10) by itself.
- **Leaving it, and `--check` warns.** It cannot know what somebody reads off a screen.

## Consequences

- Programs calculate what they did. What they print changes wherever a list with texts is printed as it is, and where a program takes such a text
  apart or compares it. `list_join(xs, ", ")` says what is meant when people are to read it.
- Many expected outputs in `tests/`, in the guide and in `docs/std` change. They are changed by running them, and each difference is read:
  it has to be a pair of quotes or a `none`, and nothing else.
- The changelog names it first under *Can break a program*. `tests/kept` lists the programs of 0.2.0 that print something else.
- One proc in each runtime (`rt_buf_value` in `core.omg`, `omg_compound_to_bytes` in `omg_rt.h`, `omg_to_string` in `omg_rt.js`), and the reference of the
  fuzzer. The rules `values.text-list` and `values.text-object` of [the specification](../spec/02-values.md) change in the same commit.
