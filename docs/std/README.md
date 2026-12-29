<!-- Made from tools/doc/std.toml and the comments of the modules by tools/doc/omg-doc.omg. -->

# The standard library

These modules come with OMG. A program imports what it needs, under a name of its choice:

```omg
;;;omg
import "std/str" as str
import "std/list" as list

emit str.pad_left("7", 3, "0")                # 007
emit list.sort(["pear", "apple", "fig"])      # ["apple", "fig", "pear"]
```

To look for something: [all of it on one page](all.md). What needs no import, such as `length`,
`append` or `read_file`, is among [the built-in functions](../built-in-functions.md).

Every example on these pages is run by the tests. `EXPRESSION    # VALUE` means that the
expression gives this value, and `EXPRESSION    # ValueError` that it raises an error of
this kind. In the pages a module has the name of its file: `str.trim` is `trim` of
`std/str`.

## Texts, numbers and collections

| Module | What it is for |
| --- | --- |
| [`std/str`](str.md) | Working with text. |
| [`std/list`](list.md) | Searching, sorting and rebuilding lists. |
| [`std/dict`](dict.md) | Rebuilding dicts, and asking them for what may not be there. |
| [`std/set`](set.md) | Sets: things without an order that matters, each at most once. |
| [`std/heap`](heap.md) | Queues in which the most urgent comes first, and the largest few of many. |
| [`std/math`](math.md) | More to calculate with. |
| [`std/decimal`](decimal.md) | Exact numbers with digits behind the point, for money and everything else that is counted in tens. |
| [`std/random`](random.md) | Numbers, choices and words that nobody can foresee. |
| [`std/uuid`](uuid.md) | Names for things that nobody else gives to another thing, made without asking anybody (UUID, RFC 9562). |
| [`std/regex`](regex.md) | Searching texts for a pattern. |
| [`std/bytes`](bytes.md) | Bytes as text (hex, Base64), and numbers in files and packets. |
| [`std/text`](text.md) | Working with whole texts: what changed between two, the words of a command line, an order for names with numbers, the word that was probably meant, sizes and times for people. |
| [`std/unicode`](unicode.md) | Letters of all scripts. |
| [`std/charset`](charset.md) | Text that is not UTF-8: files of older programs, mails, web pages. |

## Files, programs and the terminal

| Module | What it is for |
| --- | --- |
| [`std/files`](files.md) | Reading and writing files, and folders with everything in them. |
| [`std/io`](io.md) | Reading and writing piece by piece. |
| [`std/path`](path.md) | Taking paths of files apart and putting them together. |
| [`std/cli`](cli.md) | What a program is told on the command line. |
| [`std/term`](term.md) | Colours, tables and questions in a terminal. |
| [`std/process`](process.md) | Run other programs, feed them, and keep what they say. |
| [`std/log`](log.md) | What a program tells about its work, for whoever runs it. |
| [`std/config`](config.md) | The settings of a program: what is usual, a file, and the environment, which wins. |
| [`std/errors`](errors.md) | Taking an error apart. |
| [`std/test`](test.md) | Checks for your own programs. |

## Dates

| Module | What it is for |
| --- | --- |
| [`std/time`](time.md) | Dates, times of day and time zones. |
| [`std/zones`](zones.md) | The rules of the world's time zones, for `std/time`. |

## Data from elsewhere

| Module | What it is for |
| --- | --- |
| [`std/json`](json.md) | Reading and writing JSON (RFC 8259). |
| [`std/yaml`](yaml.md) | The settings of many other programs, and any data that people should be able to read (YAML 1.2). |
| [`std/csv`](csv.md) | Tables as text, as spreadsheets save and open them (CSV, RFC 4180). |
| [`std/toml`](toml.md) | Settings that people write by hand (TOML 1.0). |
| [`std/ini`](ini.md) | Settings in lines with `name = value` below `[section]`, as many programs have them. |
| [`std/url`](url.md) | Addresses of the web, taken apart and put together. |
| [`std/crypto`](crypto.md) | Checksums, and proof that a message is from somebody who knows a secret. |
| [`std/html`](html.md) | HTML, read as a browser reads it. |
| [`std/xml`](xml.md) | XML, read and written: feeds, maps of sites, drawings, answers of older services, and the files inside of documents. |
| [`std/template`](template.md) | Texts with places to fill in, for web pages, mails and configuration files. |

## Databases

| Module | What it is for |
| --- | --- |
| [`std/sqlite`](sqlite.md) | Databases in one file each, with the SQLite of the system. |

## Windows

| Module | What it is for |
| --- | --- |
| [`std/ui`](ui.md) | Programs with windows: buttons, texts, lists, tables, menus and dialogs. |

## Several things at once, and other languages

| Module | What it is for |
| --- | --- |
| [`std/tasks`](tasks.md) | Do several things at once: answer many connections, wait for several programs, stop what takes too long. |
| [`std/workers`](workers.md) | Spread work over the processors of the machine. |
| [`std/ffi`](ffi.md) | Calling libraries that are written in C, and the memory they work with. |
