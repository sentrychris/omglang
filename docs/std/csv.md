<!-- Made from std/csv.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/csv

Tables as text, as spreadsheets save and open them (CSV, RFC 4180).

```omg
import "std/csv" as csv

alloc people := csv.parse_dicts("name,born\nAda,1815\nLinus,1969\n")
people[1].name                             # "Linus"
int(people[1].born) - int(people[0].born)  # 154

csv.stringify([["name", "says"], ["Ada", "one, two"]])
    # "name,says\nAda,\"one, two\""
```

All that is read is text: `int` and `float` make numbers of it. A field that contains a
comma, a quote or the end of a line stands in quotes, with the quotes in it doubled. Lines
may end as on Windows.

Where something else stands between the fields, take the procs whose names end with
`_with_delim`: `";"` is common where people write `1,5` for one and a half, and `"\t"` is
what a copied piece of a spreadsheet has.

| | |
| --- | --- |
| [`parse_with_delim`](#parse_with_delim) | The rows of a table with `delim`, one character, between the fields. |
| [`parse`](#parse) | The rows of a table, each a list of texts. |
| [`parse_dicts_with_delim`](#parse_dicts_with_delim) | As `parse_dicts`, with `delim` between the fields. |
| [`parse_dicts`](#parse_dicts) | A table whose first row has the names of the columns: a dict for each of the other rows. |
| [`stringify_with_delim`](#stringify_with_delim) | As `stringify`, with `delim` between the fields. |
| [`stringify`](#stringify) | Rows as text, without a line end behind the last one. |

## parse_with_delim

```omg
csv.parse_with_delim(text: String, delim: String): [[String]]
```

The rows of a table with `delim`, one character, between the fields.

```omg
csv.parse_with_delim("a;b\n1,5;2\n", ";")  # [["a", "b"], ["1,5", "2"]]
```

## parse

```omg
csv.parse(text: String): [[String]]
```

The rows of a table, each a list of texts. An empty line is a row without fields.

```omg
csv.parse("a,b\n1,\"x, y\"\n")              # [["a", "b"], ["1", "x, y"]]
csv.parse("a,\"b")                         # ValueError
```

## parse_dicts_with_delim

```omg
csv.parse_dicts_with_delim(text: String, delim: String): [{String}]
```

As `parse_dicts`, with `delim` between the fields.

```omg
csv.parse_dicts_with_delim("a;b\n1;2\n", ";")  # [{a: "1", b: "2"}]
```

## parse_dicts

```omg
csv.parse_dicts(text: String): [{String}]
```

A table whose first row has the names of the columns: a dict for each of the other rows. A
row that is too short has `""` for what is missing.

```omg
csv.parse_dicts("name,age\nAda,36\nLinus\n")
    # [{name: "Ada", age: "36"}, {name: "Linus", age: ""}]
```

## stringify_with_delim

```omg
csv.stringify_with_delim(rows: [List], delim: String): String
```

As `stringify`, with `delim` between the fields.

```omg
csv.stringify_with_delim([["a", "b"], [1.5, 2]], "\t")  # "a\tb\n1.5\t2"
```

## stringify

```omg
csv.stringify(rows: [List]): String
```

Rows as text, without a line end behind the last one. Numbers and bools are written as
`emit` shows them, and `none` is an empty field.

```omg
csv.stringify([["Ada", 1815, true, none]]) # "Ada,1815,true,"
```
