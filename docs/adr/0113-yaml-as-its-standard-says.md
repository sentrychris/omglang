# 113. YAML is read as version 1.2 of its standard says, and never guessed

2026-12-29. Accepted.

## Context

Settings of Kubernetes, GitHub Actions, Docker Compose, Ansible and OpenAPI are YAML. A program in OMG that works beside them has
to read it, and often to write it. The format has a bad name for two reasons. Version 1.1 turned texts into other things: `no`
(Norway) into `false`, `12:30` into 750, `1.10` was a number and lost its zero. And readers differ, so that a file means one thing to
one program and another to the next. The standard has had version 1.2 since 2009, and there is a collection of 402 cases with
what each has to give.

## Decision

`std/yaml` reads YAML 1.2 with its *core schema*, all of the syntax, and passes the whole collection.

| Call | Gives |
| ---- | ----- |
| `yaml.parse(text, options := {})` | the value in the text: a Dict, a List, a String, a number, a Bool or `none`. More than one document is a ValueError |
| `yaml.parse_all(text, options := {})` | a list with the value of each document, which `---` divides |
| `yaml.stringify(value)` | the text for a value |
| `yaml.stringify_all(values)` | the same with `---` in front of each |

**What a word without quotes means**: `null`, `~` and nothing at all are `none`; `true` and `false` (also `True`, `TRUE`) are Bools; digits
are numbers (`0x1f` and `0o17` too, and `017` is 17). Everything else is a String: `yes`, `no`, `on`, `12:30`, `2026-12-29`, `1.2.3`.

**Keys are texts**, as in every dict of OMG. `8080: web` has the key `"8080"`, the text as it stands in the file. A list or a dict as a key is a ValueError.

**A ValueError, with line and column, and never a guess**: a key that is there twice, an Int that does not fit into 64 bits, a tab where
the indentation should be, `a: b: c`, more than 128 levels, bytes that are no UTF-8, control characters outside of quotes.

**Anchors** (`&base`, `*base`) give a copy, so that changing one part does not change another. A text of 300 bytes can stand for a
billion values that way. So what aliases bring in is counted, and more than 100,000 values and 10 for each byte of the text are a ValueError; `{most: 1000000}` allows
more. An alias inside of what it names is an error.

**`<<: *base`** takes over the keys of another dict that are not there. It is not in version 1.2, but Docker Compose and GitLab
use it and every reader knows it. `"<<"` in quotes is a key like others.

**Tags**: `!!str`, `!!int`, `!!float`, `!!bool`, `!!null`, `!!seq` and `!!map` are obeyed, `!!binary` gives `Bytes`. Any other (`!Ref`, `!vault`) is a ValueError, because the value
without it would be something else, unless the program says what to do: `{tags: proc(tag, value) { ... }}`.

**Written** are texts that every reader understands in the same way, those of version 1.1 too: what one of them would take for something else
stands in quotes (`"no"`, `"12:30"`, `"0755"`). Dicts and lists have a line for each item, texts of several lines stand behind `|`.

Where readers do not agree about a text that is right (blanks alone in a line, a text of a whole document that begins with a blank), it is written in quotes, which they all read the same.

## Why not something else

- **The safe subset only** (no anchors, no block texts, as StrictYAML). Then the files that people have cannot be read.
- **Version 1.1**, as PyYAML does. `country: no` is the reason not to.
- **Do what most readers do with a key that is there twice**: the last one wins, silently. In a file of 500 lines that is a mistake, and the standard calls it one.
- **libyaml through the foreign function interface.** It is not on every system, and reads version 1.1.
- **Keep comments and the way it was written**, for programs that change a file. That is another program: it works on the text, not on
  the values. It can come later under a name of its own.

## Consequences

- The collection of cases is in `tests/library/yaml`, and random values are compared with PyYAML in both directions. What `stringify` writes was also read by libyaml, by the
  packages `yaml` (as 1.2 and as 1.1) and `js-yaml` of npm: 24,000 random values, no difference.
- `0755` in a file for Ansible or an old Kubernetes means 493 to them and 755 here. The page of the module says so.
- `std/config` can take YAML beside TOML, JSON and INI with one line.
