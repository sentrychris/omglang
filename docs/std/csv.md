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
may end as on Windows, and the mark that Excel puts at the front of a file is left out.

A text in OMG is UTF-8. Files that Excel saved as "CSV" without "UTF-8" in the name are usually not: `charset.decode(read_bytes(path),
"windows-1252")` of `std/charset` reads them, and `charset.encode(text, "UTF-8", {mark: true})` gives what Excel reads right.

The last parameter of each proc is a dict of options, which may be left out:

| Option | |
| --- | --- |
| `delim` | what stands between the fields: `","` if left out. `";"` is common where people write `1,5` for one and a half, and `"\t"` is what a copied piece of a spreadsheet has |
| `columns` | with dicts: the names of the columns |
| `line_end` | for `stringify`: `"\n"` if left out. RFC 4180 has `"\r\n"` |

The text is UTF-8. A file from an old program or an old Excel often is not, and then a row with other
bytes in it is a ValueError that names the line, because "M\xfcller" is no text and would
be wrong everywhere it goes. `std/charset` reads the other alphabets:

```omg
import "std/charset" as charset
csv.each(charset.Reader("list.csv", "windows-1252"), show)
```

A table that is too large for the memory is read row by row with `each` or a `Reader`, and written
with `out.line(csv.stringify([row]))`, where `out` is a Writer of `std/io`.

| | |
| --- | --- |
| [`parse`](#parse) | The rows of a table, each a list of texts. |
| [`parse_dicts`](#parse_dicts) | A table whose first row has the names of the columns: a dict for each of the other rows. |
| [`Reader`](#reader) | A table that is read row by row, so that it may be larger than the memory. |
| [`Reader.next`](#readernext) | The next row, or `none` behind the last one. |
| [`Reader.next_dict`](#readernext_dict) | The next row as a dict, or `none`. |
| [`Reader.close`](#readerclose) | Closes the file, when a path was given. |
| [`each`](#each) | Call `fn` with one row after the other of a table that may be larger than the memory. |
| [`each_dict`](#each_dict) | As `each`, with a dict for each row, as `parse_dicts` makes them. |
| [`stringify`](#stringify) | Rows as text, without a line end behind the last one. |
| [`stringify_dicts`](#stringify_dicts) | Dicts as a table whose first row has the names of the columns: all keys, in the order in which they are met. |
| [`parse_with_delim`](#parse_with_delim) | The rows of a table with `delim` between the fields. |
| [`parse_dicts_with_delim`](#parse_dicts_with_delim) | As `parse_dicts`, with `delim` between the fields. |
| [`stringify_with_delim`](#stringify_with_delim) | As `stringify`, with `delim` between the fields. |

## parse

```omg
csv.parse(text: String, options: Dict := {}): [[String]]
```

The rows of a table, each a list of texts. An empty line is a row with one empty field.

```omg
csv.parse("a,b\n1,\"x, y\"\n")              # [["a", "b"], ["1", "x, y"]]
csv.parse("a;b\n1,5;2\n", {delim: ";"})    # [["a", "b"], ["1,5", "2"]]
csv.parse("a,\"b")                         # ValueError
```

## parse_dicts

```omg
csv.parse_dicts(text: String, options: Dict := {}): [{String}]
```

A table whose first row has the names of the columns: a dict for each of the other rows. A
row that is too short has `""` for what is missing. With `columns` the names are those, and the
first row is one like the others.

```omg
csv.parse_dicts("name,age\nAda,36\nLinus\n")
    # [{name: "Ada", age: "36"}, {name: "Linus", age: ""}]
csv.parse_dicts("Ada,36\n", {columns: ["name", "age"]})  # [{name: "Ada", age: "36"}]
```

## Reader

```omg
csv.Reader(source: String | List | Int | Dict, options: Dict := {})
```

A table that is read row by row, so that it may be larger than the memory. `source` is a path or
anything else that a Reader of `std/io` takes. `line` is the number of the line in which
the row that came last begins, for messages about what is wrong in it.

```omg
import "std/io" as io
alloc out := io.Writer("sales.csv")
for row in [["what", "price"], ["pear", 2], ["fig", "?"]] { out.line(csv.stringify([row])) }
out.close()

alloc table := csv.Reader("sales.csv")
table.next()                               # ["what", "price"]
table.next()                               # ["pear", "2"]
[table.next(), table.line]                 # [["fig", "?"], 3]
table.next()                               # none
table.close()
```

## Reader.next

```omg
next(): [String] | None
```

The next row, or `none` behind the last one. A ValueError says in which line something is wrong.

## Reader.next_dict

```omg
next_dict(): {String} | None
```

The next row as a dict, or `none`. The names are the option `columns`; without it they are
the first row, which the first call reads.

```omg
alloc people := csv.Reader(to_bytes("id,name\n1,Ada\n"))
people.next_dict()                     # {id: "1", name: "Ada"}
```

## Reader.close

```omg
close()
```

Closes the file, when a path was given.

## each

```omg
csv.each(source: String | List | Int | Dict, fn: Proc | Dict, options: Dict := {})
```

Call `fn` with one row after the other of a table that may be larger than the memory. When `fn`
returns false, that was the last one. A Reader says the numbers of the lines, too.

```omg
alloc sum := 0
csv.each(to_bytes("pear,2\nfig,3\n"), proc(row) { sum += int(row[1]) })
sum                                        # 5
```

## each_dict

```omg
csv.each_dict(source: String | List | Int | Dict, fn: Proc | Dict, options: Dict := {})
```

As `each`, with a dict for each row, as `parse_dicts` makes them.

```omg
alloc names := []
csv.each_dict(to_bytes("id,name\n1,Ada\n2,Bo\n"), proc(person) { append(names, person.name) })
names                                      # ["Ada", "Bo"]
```

## stringify

```omg
csv.stringify(rows: [List], options: Dict := {}): String
```

Rows as text, without a line end behind the last one. Numbers and bools are written as
`emit` shows them, and `none` is an empty field.

```omg
csv.stringify([["Ada", 1815, true, none]]) # "Ada,1815,true,"
csv.stringify([["a", "b"], [1.5, 2]], {delim: "\t"})  # "a\tb\n1.5\t2"
```

## stringify_dicts

```omg
csv.stringify_dicts(dicts: [Dict], options: Dict := {}): String
```

Dicts as a table whose first row has the names of the columns: all keys, in the order in which they
are met. `columns` says which ones, and in which order. What a dict does not have is an empty field.

```omg
csv.stringify_dicts([{name: "Ada", born: 1815}, {name: "Bo", town: "Oslo"}])
    # "name,born,town\nAda,1815,\nBo,,Oslo"
csv.stringify_dicts([{name: "Ada", born: 1815}], {columns: ["born"]})  # "born\n1815"
```

## parse_with_delim

```omg
csv.parse_with_delim(text: String, delim: String): [[String]]
```

The rows of a table with `delim` between the fields.
Outdated since 0.4.0: use csv.parse(text, {delim: ";"}).

## parse_dicts_with_delim

```omg
csv.parse_dicts_with_delim(text: String, delim: String): [{String}]
```

As `parse_dicts`, with `delim` between the fields.
Outdated since 0.4.0: use csv.parse_dicts(text, {delim: ";"}).

## stringify_with_delim

```omg
csv.stringify_with_delim(rows: [List], delim: String): String
```

As `stringify`, with `delim` between the fields.
Outdated since 0.4.0: use csv.stringify(rows, {delim: ";"}).
