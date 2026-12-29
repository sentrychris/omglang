<!-- Made from std/json.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/json

Reading and writing JSON (RFC 8259).

```omg
import "std/json" as json
import "std/files" as files

alloc ada := json.parse("{\"name\": \"Ada\", \"born\": 1815}")
ada.name                                   # "Ada"
ada.born + 36                              # 1851
json.stringify({tags: [1, true, none]})    # "{\"tags\":[1,true,null]}"
```

A file with settings, or with what a program remembers:

```omg
files.save("notes.json", json.pretty({open: 2, titles: ["milk", "post"]}, 2))
json.parse(read_file("notes.json")).titles # ["milk", "post"]
```

| JSON | OMG |
| --- | --- |
| object | dict, in the order of the text |
| array | list |
| string | string |
| `12` | int |
| `12.0`, `1e3` | float |
| `true`, `false` | bool |
| `null` | `none` |

What is no JSON is a `ValueError` that says why, and in which line and column. So is a text
or a value with more than 128 lists and dicts inside each other, a text that is not in
UTF-8, and a number that JSON has no word for, such as infinity. A proc or an object of a
class is a `TypeError`.

Of a name that is twice in an object the last one counts. A number with more digits than an
Int has becomes a Float, and one that is too large for that infinity.

| | |
| --- | --- |
| [`parse`](#parse) | The value that a text in JSON stands for. |
| [`stringify`](#stringify) | A value as JSON on one line, without blanks: to send, or for a file with one value on each line. |
| [`pretty`](#pretty) | A value as JSON that people like to read: each thing on a line of its own, `indent_spaces` further in for each level. |

## parse

```omg
json.parse(text: String)
```

The value that a text in JSON stands for.

```omg
json.parse("[1, 2.0, null]")               # [1, 2.0, none]
json.parse("\"caf\\u00e9\"")               # "café"
json.parse("[1, 2")                        # ValueError
```

U+FEFF at the beginning, which some programs put into every file, does not matter.

## stringify

```omg
json.stringify(val): String
```

A value as JSON on one line, without blanks: to send, or for a file with one value on each
line. Bytes in a string that are no UTF-8 become U+FFFD.

```omg
json.stringify([1, "two", {three: 3.0}])   # "[1,\"two\",{\"three\":3.0}]"
json.stringify(json.parse)                 # TypeError
```

## pretty

```omg
json.pretty(val, indent_spaces: Int := 2): String
```

A value as JSON that people like to read: each thing on a line of its own, `indent_spaces`
further in for each level.

```omg
json.pretty({a: [1]})                      # "{\n  \"a\": [\n    1\n  ]\n}"
json.pretty([1], 0)                        # "[\n1\n]"
```
