<!-- Made from std/yaml.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/yaml

The settings of many other programs, and any data that people should be able to read (YAML 1.2).

```omg
import "std/yaml" as yaml

alloc text := "name: shop\nports: [80, 443]\nmail:\n  - ada@example.com   # first\n  - bo@example.com\n"
alloc settings := yaml.parse(text)
settings.ports                             # [80, 443]
settings.mail[1]                           # "bo@example.com"
yaml.stringify({name: "shop", ports: [80, 443]})
    # "name: shop\nports:\n  - 80\n  - 443\n"
```

Such a file looks like this:

```yaml
name: shop
replicas: 3
image: "shop:1.10"       # what stands behind # is for people
ports: [80, 443]
env:
  - name: MODE
    value: production
start: |
  cd /app
  ./shop --serve
```

## What a word means

A value without quotes is a Bool if it is `true` or `false`, `none` if it is `null`, `~` or nothing at all, and a number
if it is one: `3`, `-1.5`, `1e3`, `0x1f`, `0o17`, `.inf`. **Everything else is a String**, `yes`, `no`, `on`, `12:30`, `2026-12-29`
and `1.2.3` too. What stands in quotes is always a String.

```omg
yaml.parse("[no, 1.10, \"1.10\", 12:30, true]")    # ["no", 1.1, "1.10", "12:30", true]
```

Older readers, those of version 1.1, take `no` for `false`, `12:30` for 750 and `0755` for an octal number. Here `0755` is
755, as version 1.2 says; `0o755` is octal. `stringify` puts all of these into quotes, so that everybody reads the same.

Keys are texts, as they stand in the file: `80: web` has the key `"80"`. A key that is there twice is an error, and so is a list
or a dict as a key.

## Parts with names

`&name` gives a part of the text a name, and `*name` puts a copy of it somewhere else. `<<: *name` takes over the keys of a
dict that are not there:

```omg
alloc both := yaml.parse("small: &s {cpu: 1, disk: 10}\nlarge: {<<: *s, cpu: 8}\n")
both.large                                 # {cpu: 8, disk: 10}
```

What is wrong is a ValueError which says where: `yaml.parse (line 3, column 7): ...`.

| | |
| --- | --- |
| [`parse`](#parse) | The value in a text. |
| [`parse_all`](#parse_all) | A list with the value of each document in a text. |
| [`stringify`](#stringify) | The text for a value: a line for each key and each item, in their order, with two spaces for each level. |
| [`stringify_all`](#stringify_all) | The text for several documents, each behind a line `---`. |

## parse

```omg
yaml.parse(text: String, options: Dict := {})
```

The value in a text. An empty text is `none`. If there are several documents, which a line `---` divides, that is a ValueError:
`parse_all` reads those.

```omg
yaml.parse("a: 1\nb:\n- x\n- y z\n")       # {a: 1, b: ["x", "y z"]}
yaml.parse("a: 1\na: 2\n")                 # ValueError
```

The options:

- `tags`: what to do with a value that has a tag of its own, such as `!Ref queue`. The proc gets the tag and the value, a
  text, a list or a dict, and gives what stands there instead. Without it a tag that YAML does not know is a ValueError.
- `most`: how many values names may bring in (`*name`). Usually it is 100,000, and 10 more for each byte of the text.
  A text of a few lines could otherwise stand for a billion.
- `numbers`: a proc that makes a number of a text, such as `decimal.of`, for amounts that have to stay exact. It is
  called for each number with a point or an exponent, and for each whole one that does not fit into an Int. All others are Ints.

```omg
yaml.parse("queue: !Ref jobs", {tags: proc(tag, value) { return tag + " " + value }})    # {queue: "!Ref jobs"}
```

## parse_all

```omg
yaml.parse_all(text: String, options: Dict := {}): List
```

A list with the value of each document in a text. A line `---` stands between them. The options are those of `parse`.

```omg
yaml.parse_all("a: 1\n---\nb: 2\n")        # [{a: 1}, {b: 2}]
```

## stringify

```omg
yaml.stringify(value): String
```

The text for a value: a line for each key and each item, in their order, with two spaces for each level.

```omg
yaml.stringify({name: "shop", ports: [80, 443]})
    # "name: shop\nports:\n  - 80\n  - 443\n"
yaml.stringify({country: "no", at: "12:30", start: "cd /app\n./shop\n"})
    # "country: \"no\"\nat: \"12:30\"\nstart: |\n  cd /app\n  ./shop\n"
```

`parse` gives the same value back, and so do other readers, those of version 1.1 too: a String that one of them would take
for something else stands in quotes. A byte list is a list of numbers, as in std/json.

An object is written as what its `to_data()` gives, a Decimal as its text; without that proc it is a TypeError, as a proc is. More than 128 levels are a ValueError, and so is a list or a dict that is inside of
itself.

## stringify_all

```omg
yaml.stringify_all(values: List): String
```

The text for several documents, each behind a line `---`.

```omg
yaml.stringify_all([{a: 1}, [2]])          # "---\na: 1\n---\n- 2\n"
```
