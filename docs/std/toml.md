<!-- Made from std/toml.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/toml

Settings that people write by hand (TOML 1.0).

```omg
import "std/toml" as toml

alloc text := "title = \"My site\"\n\n[server]\nport = 8_080\nnames = [\"a\", \"b\"]\n"
alloc settings := toml.parse(text)
settings.server.port                       # 8080
settings.server.names                      # ["a", "b"]
```

Such a file looks like this:

```toml
title = "My site"

[server]
port = 8_080            # what stands behind # is for people
names = ["a", "b"]
```

It may contain:

  - Comments (`# ...`) and blank lines
  - Bare keys (`A-Za-z0-9_-`), basic/literal quoted keys, and dotted keys
  - Table headers (`[section]`, `[a.b.c]`) and arrays of tables (`[[items]]`)
  - Basic strings (`"..."`), literal strings (`'...'`), and multiline strings
    (`"""..."""`, `'''...'''`) with full `\uXXXX` / `\UXXXXXXXX` Unicode escapes
    and line-ending backslash trimming
  - Decimal, hex (`0x`), octal (`0o`), and binary (`0b`) integers with `_` separators
  - Fractional and exponential floats with `_` separators, `inf` and `nan`
  - Booleans (`true`, `false`), multiline arrays with trailing commas, and inline tables

Dates and times are not supported. They raise `ValueError`, as invalid TOML
does, with line information. So does a text that is not in UTF-8, and one with
more than 128 tables and arrays inside each other.

| | |
| --- | --- |
| [`parse`](#parse) | The dict that a text in TOML stands for: a dict in it for each `[name]`, a list of dicts for `[[name]]`. |
| [`stringify`](#stringify) | A dict as TOML, that `parse` makes the same dict of: first what is simple, then a `[section]` for each dict in it and `[[name]]` for each dict of a list. |

## parse

```omg
toml.parse(text: String): Dict
```

The dict that a text in TOML stands for: a dict in it for each `[name]`, a list of dicts for
`[[name]]`. What is wrong is a `ValueError` with the number of the line, and so is a name
that is there twice.

```omg
toml.parse("a = 1\n[b.c]\nd = 2.5\n")      # {a: 1, b: {c: {d: 2.5}}}
toml.parse("a = \n")                       # ValueError
```

U+FEFF at the beginning, which some programs put into every file, does not matter.

## stringify

```omg
toml.stringify(tbl): String
```

A dict as TOML, that `parse` makes the same dict of: first what is simple, then a
`[section]` for each dict in it and `[[name]]` for each dict of a list. TOML has no word for
`none`, which is a `ValueError`. Bytes in a string that are no UTF-8 become U+FFFD.

```omg
toml.stringify({title: "My site", server: {port: 8080}})
    # "title = \"My site\"\n\n[server]\nport = 8080\n"
```

An object is written as what its `to_data()` gives, as in std/json.
