<!-- Made from std/toml.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/toml

Pure-OMG TOML configuration parser and serializer.

Self-contained, zero-dependency TOML 1.0 parser and serializer operating on
UTF-8 byte buffers for linear-time scanning.

Parsing supports:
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
does, with line information.

| | |
| --- | --- |
| [`parse`](#parse) | Parse a TOML document string into a nested OMG dict. |
| [`stringify`](#stringify) | Serialize an OMG dict into clean, valid TOML text with top-level scalars first followed by `[section]` tables and `[[array]]` tables. |

## parse

```omg
toml.parse(text: String): Dict
```

Parse a TOML document string into a nested OMG dict.
Raises `ValueError` on syntax errors, duplicate keys/tables, invalid escapes,
invalid numbers, or nesting exceeding 128 levels.

## stringify

```omg
toml.stringify(tbl): String
```

Serialize an OMG dict into clean, valid TOML text with top-level scalars
first followed by `[section]` tables and `[[array]]` tables.
Produces lossless roundtrip text: `parse(stringify(tbl)) == tbl`.
Raises `ValueError` if `tbl` is not a dict or contains unsupported values
(`none`, procs, or nesting > 128).
