<!-- Made from std/json.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/json

RFC 8259 JSON parser, serializer, and pretty-printer.

Zero-dependency pure OMG implementation operating directly on UTF-8 byte
buffers for linear-time scanning and serialization, even on large Unicode
documents.

Invalid JSON, excessive nesting and non-finite floats raise ValueError.
A value of a type JSON cannot represent, such as a proc, raises TypeError.

| | |
| --- | --- |
| [`parse`](#parse) | Parse an RFC 8259 JSON string into OMG values: objects -> dict, arrays -> list, strings -> string, integers -> int, fractional/exponential numbers -> float, booleans -> bool, null -> none. |
| [`stringify`](#stringify) | Serialize an OMG value into a compact canonical JSON string. |
| [`pretty`](#pretty) | Serialize an OMG value into a multi-line indented JSON string using `indent_spaces` spaces per nesting level (must be a non-negative int). |

## parse

```omg
json.parse(text: String)
```

Parse an RFC 8259 JSON string into OMG values:
objects -> dict, arrays -> list, strings -> string, integers -> int,
fractional/exponential numbers -> float, booleans -> bool, null -> none.
Raises ValueError on syntax errors or nesting > 128 levels.

## stringify

```omg
json.stringify(val): String
```

Serialize an OMG value into a compact canonical JSON string.
Supports none (null), bool, int, finite float, string, list/byte list, and dict.
Raises ValueError on NaN/Infinity or depth > 128, and TypeError on procs.

## pretty

```omg
json.pretty(val, indent_spaces: Int): String
```

Serialize an OMG value into a multi-line indented JSON string using
`indent_spaces` spaces per nesting level (must be a non-negative int).
