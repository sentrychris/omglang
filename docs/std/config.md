<!-- Made from std/config.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/config

The settings of a program: what is usual, a file, and the environment, which wins.

```omg
import "std/config" as config

alloc shape := {
    host: "127.0.0.1",
    port: config.value("int", {usual: 8080, least: 1, most: 65535}),
    wait: config.value("duration", {usual: "30s"}),
    database: {path: config.value("text"), password: config.value("text", {usual: "", secret: true})}
}
alloc settings := config.load(shape, {over: {database: {path: "shop.db"}}})
settings.port                              # 8080
settings.wait                              # 30000
settings.database.path                     # "shop.db"
```

The shape says which settings there are. A plain value in it is what is usual, and any other has to be of the
same kind. `config.value` can say more, also that there is no usual value and somebody has to give one.

In a real program they come from a file and from the environment:

```omg
alloc settings := config.load(shape, {file: "shop.toml", env: "SHOP_"})
```

With that `port = 9000` in `shop.toml` counts more than what is usual, and the variable `SHOP_PORT` more than
the file. A setting in a section has the name of the section in front: `SHOP_DATABASE_PATH`.

**What is wrong is said at the start, and all of it at once**, in one ConfigError:

```text
ConfigError: 3 settings are wrong
  shop.toml: prot: there is no such setting. Is it port?
  SHOP_WAIT: wait: a time such as "30s" is needed, and not "soon"
  database.path: is missing. It can stand in shop.toml or in SHOP_DATABASE_PATH
```

| | |
| --- | --- |
| [`Value`](#value) | What is known about one setting. |
| [`value`](#value-1) | One setting of a shape, when its usual value does not say enough. |
| [`load`](#load) | The settings of a program, as a dict that looks like the shape. |
| [`show`](#show) | The settings with `***` in place of each secret that is not empty, to write them into a log. |
| [`describe`](#describe) | A text for people with all settings, one in a line, for `--help`: the name, the variable of the environment when `env` is given, what is needed, what is usual, and `about`. |
| [`parse_env`](#parse_env) | The variables of a file such as `.env`, which many programs read: |

## Value

```omg
config.Value(kind: String | Dict, options: Dict)
```

What is known about one setting.

## value

```omg
config.value(kind: String, options: Dict := {}): Value
```

One setting of a shape, when its usual value does not say enough. The kinds are:

| Kind | In a file | In the environment | In the program |
| --- | --- | --- | --- |
| `"text"` | a text | as it is | String |
| `"int"`, `"float"` | a number | `8080`, `0.5` | Int, Float |
| `"bool"` | true or false | `true`, `yes`, `on`, `1` or `false`, `no`, `off`, `0` | Bool |
| `"duration"` | a text such as `"250ms"`, `"30s"`, `"1h 30m"`, `"7d"` | the same | Int, in milliseconds |
| `"size"` | a number of bytes, or a text such as `"64 KiB"`, `"10 MB"` | the same | Int, in bytes |
| `"list"` | a list | with commas: `a, b, c` | List |
| `"table"` | a table whose names nobody knows before, such as a key for each customer | not there | Dict |

and the options:

| Option | |
| --- | --- |
| `usual` | the value if nobody gives one. Without this option there has to be one. `none` is allowed |
| `least`, `most` | limits for numbers, durations and sizes (these as texts, too), and for the length of texts and lists |
| `among` | a list of the values that it can have |
| `of` | for a list or a table: the kind of what is in it, `"text"` if left out, or a shape when these are tables |
| `secret` | `true`: the value is in no error, and `config.show` hides it |
| `about` | what it is for, shown by `config.describe` |

```omg
config.load({level: config.value("text", {usual: "info", among: ["info", "debug"]})}, {over: {level: "loud"}})
    # ConfigError
config.value("number")                     # ValueError
```

## load

```omg
config.load(shape: Dict, options: Dict := {}): Dict
```

The settings of a program, as a dict that looks like the shape. Later ones in this table win over those before:

| Option | |
| --- | --- |
| `file` | the path of a file that has to be there. Its ending says what it is: `.toml`, `.json`, or `.ini`, `.cfg`, `.conf` for `std/ini` |
| `files` | a list of paths. Those that are there are read, one after the other |
| `dotenv` | the path of a file with variables (see `parse_env`), read if it is there. The real environment wins over it |
| `env` | what the names of variables begin with, such as `"SHOP_"`. `""` is nothing. Without this option the environment is not looked at |
| `variables` | a dict that is asked in place of the environment, for tests |
| `over` | a dict with settings that win over all others, such as those of the command line. What is `none` in it was not given |

A `{}` in the shape takes whatever a file has there, and `value("table")` says more about it. What is wrong is a ConfigError with a line for each
setting; a file that cannot be read is a FileError.

```omg
alloc h := file_open("app.toml", "w")
file_write(h, "[server]\nport = 9000\nnames = [\"a\"]\n")
file_close(h)
alloc shape := {server: {port: 80, names: ["localhost"]}, debug: false}
config.load(shape, {file: "app.toml", over: {debug: true}})
    # {server: {port: 9000, names: ["a"]}, debug: true}
config.load({server: {prt: 80}}, {file: "app.toml"})  # ConfigError
```

## show

```omg
config.show(shape: Dict, settings: Dict): Dict
```

The settings with `***` in place of each secret that is not empty, to write them into a log.

```omg
alloc shape := {user: "ada", password: config.value("text", {secret: true})}
config.show(shape, config.load(shape, {over: {password: "hunter2"}}))  # {user: "ada", password: "***"}
```

## describe

```omg
config.describe(shape: Dict, env: String? := none): String
```

A text for people with all settings, one in a line, for `--help`: the name, the variable of the
environment when `env` is given, what is needed, what is usual, and `about`.

```omg
config.describe({port: config.value("int", {usual: 80, most: 65535, about: "where it listens"})}, "SHOP_")
    # "port  SHOP_PORT  a whole number up to 65535, usually 80: where it listens\n"
```

## parse_env

```omg
config.parse_env(text: String): {String}
```

The variables of a file such as `.env`, which many programs read:

```text
# for people
export NAME=value       # so is this
GREETING="two words, and\nthe next line"
PATTERN='as it stands: \n $HOME'
```

In double quotes `\n`, `\r`, `\t`, `\"`, `\\` and `\$` mean what they do elsewhere, and between quotes there
may be several lines. A `$NAME` is not replaced, here or there: a password may contain a dollar.

```omg
config.parse_env("A=1\nexport B='x # y' # z\n")  # {A: "1", B: "x # y"}
config.parse_env("A=\"open")                # ValueError
```
