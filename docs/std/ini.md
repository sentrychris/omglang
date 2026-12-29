<!-- Made from std/ini.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/ini

Settings in lines with `name = value` below `[section]`, as many programs have them.

```omg
import "std/ini" as ini

alloc text := "color = auto\n\n[user]\nname = Ada Lovelace\n; for people\nemail = \"ada@example.org\"\n"
alloc settings := ini.parse(text)
settings.color                             # "auto"
settings.user.name                         # "Ada Lovelace"
ini.stringify({user: {name: "Bo", age: 36}})  # "[user]\nname = Bo\nage = 36\n"
```

There is no standard for such files, and each program reads them a little differently. This is what
most agree on:

- Behind a name stands `=` or `:`, and blanks around it mean nothing.
- A line that begins with `;` or `#` is for people. Behind a value they belong to the value, because a
  password may contain them; the option `comments` changes that.
- All values are texts, `int` and `float` make numbers of them. Quotes around a value fall away.
- A line that stands further in than the name above it continues its value, until an empty line comes.
- A section that comes twice is one, and of a name that comes twice the last value counts; with
  the option `all` it is a list of all of them.

To write a file for settings of your own, TOML is the better choice (`std/toml`), and `std/config` reads both.

| | |
| --- | --- |
| [`parse`](#parse) | The settings: names above the first section stand in the dict itself, and each section is a dict in it. |
| [`stringify`](#stringify) | The text for settings: first what stands in the dict itself, then a section for each dict in it. |

## parse

```omg
ini.parse(text: String, options: Dict := {}): Dict
```

The settings: names above the first section stand in the dict itself, and each section is a dict in it.

| Option | |
| --- | --- |
| `comments` | `true`: also behind a value, `;` and `#` with a blank before them begin a comment |
| `bare` | `true`: a name may stand alone, its value is `none`. Otherwise it is a ValueError |
| `all` | `true`: a name that comes more than once in its section has a list of its values |

```omg
ini.parse("[mysqld]\nskip-networking\n", {bare: true})  # {mysqld: {"skip-networking": none}}
ini.parse("[a]\nx = 1\nx = 2\n", {all: true}).a.x   # ["1", "2"]
ini.parse("what is this?")                 # ValueError
```

## stringify

```omg
ini.stringify(settings: Dict): String
```

The text for settings: first what stands in the dict itself, then a section for each dict in it. Numbers and bools
are written as `emit` shows them, `none` as a name alone, and a list as one line for each value.
What would not be read as it was is a ValueError.

```omg
ini.stringify({a: "x", s: {on: true, tags: ["b", "c"]}})  # "a = x\n\n[s]\non = true\ntags = b\ntags = c\n"
ini.stringify({s: {t: {u: 1}}})            # ValueError
```
