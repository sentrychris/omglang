<!-- Made from std/csv.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/csv

RFC 4180 CSV / TSV parser and serializer.

Pure OMG zero-dependency implementation supporting quoted fields, escaped
double quotes (""), embedded newlines inside quoted fields, CRLF/LF line
endings, custom delimiters (e.g. "\t", ";"), header-to-dict parsing, and
lossless roundtrip serialization.

| | |
| --- | --- |
| [`parse_with_delim`](#parse_with_delim) | Parse delimited text (`delim` is a single-character string such as "," or "\t") according to RFC 4180 rules, returning a list of rows (each a list of strings). |
| [`parse`](#parse) | Parse RFC 4180 comma-separated CSV text into a list of rows (each a list of strings). |
| [`parse_dicts_with_delim`](#parse_dicts_with_delim) | Parse delimited text using the first row as column headers, returning a list of dicts. |
| [`parse_dicts`](#parse_dicts) | Parse comma-separated CSV text using the first row as header keys, returning a list of dicts. |
| [`stringify_with_delim`](#stringify_with_delim) | Serialize a list of rows (list of lists) into RFC 4180 delimited text using `delim`. |
| [`stringify`](#stringify) | Serialize a list of rows (list of lists) into comma-separated RFC 4180 CSV text. |

## parse_with_delim

```omg
csv.parse_with_delim(text: String, delim: String): [[String]]
```

Parse delimited text (`delim` is a single-character string such as "," or "\t")
according to RFC 4180 rules, returning a list of rows (each a list of strings).
Handles quoted fields with embedded newlines and doubled quotes (""), both
CRLF and LF line endings, empty fields, and optional trailing newline.

## parse

```omg
csv.parse(text: String): [[String]]
```

Parse RFC 4180 comma-separated CSV text into a list of rows (each a list of strings).

## parse_dicts_with_delim

```omg
csv.parse_dicts_with_delim(text: String, delim: String): [{String}]
```

Parse delimited text using the first row as column headers, returning a list of dicts.
Missing trailing fields in a data row default to "".

## parse_dicts

```omg
csv.parse_dicts(text: String): [{String}]
```

Parse comma-separated CSV text using the first row as header keys, returning a list of dicts.

## stringify_with_delim

```omg
csv.stringify_with_delim(rows: [List], delim: String): String
```

Serialize a list of rows (list of lists) into RFC 4180 delimited text using `delim`.
Fields containing `delim`, double quotes, or line breaks are quoted with `"` doubled.

## stringify

```omg
csv.stringify(rows: [List]): String
```

Serialize a list of rows (list of lists) into comma-separated RFC 4180 CSV text.
