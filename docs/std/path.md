<!-- Made from std/path.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/path

Taking paths of files apart and putting them together.

```omg
import "std/path" as path
```

Works on texts only: nothing here looks at a disk (that is `std/files`). Both `/` and
`\` separate, and drive letters of Windows (`C:/a`, `C:\a`, `C:a`) are kept, on every
system. What comes back is written with `/`, which Windows understands too.

| | |
| --- | --- |
| [`is_abs`](#is_abs) | Does this path begin at the top, with `/`, `\` or a drive such as `C:/`? |
| [`normalize`](#normalize) | The same path written in the shortest way: without `.`, `..`, doubled separators and one at the end. |
| [`join`](#join) | Two parts of a path put together. |
| [`join_all`](#join_all) | Any number of parts put together. |
| [`dirname`](#dirname) | The folder that a path is in. |
| [`basename`](#basename) | The last part of a path: the name without the folder. |
| [`ext`](#ext) | The ending of the name, with its dot, or "" if it has none. |
| [`stem`](#stem) | The name without its ending. |
| [`with_ext`](#with_ext) | The same path with another ending. |
| [`split_parts`](#split_parts) | All parts of a path. |
| [`matches`](#matches) | Does a name look like `pattern`? |

## is_abs

```omg
path.is_abs(p: String): Bool
```

Does this path begin at the top, with `/`, `\` or a drive such as `C:/`?

```omg
path.is_abs("/etc/hosts")                  # true
path.is_abs("C:/Users")                    # true
path.is_abs("notes/a.txt")                 # false
```

## normalize

```omg
path.normalize(p: String): String
```

The same path written in the shortest way: without `.`, `..`, doubled separators and
one at the end. `..` never leads above the top.

```omg
path.normalize("a//b/./c/../d/")           # "a/b/d"
path.normalize("C:\\Users\\ada")           # "C:/Users/ada"
path.normalize("")                         # "."
```

## join

```omg
path.join(a: String, b: String): String
```

Two parts of a path put together. If the second begins at the top, it is the answer.

```omg
path.join("notes", "may.txt")              # "notes/may.txt"
path.join("notes/2026", "../may.txt")      # "notes/may.txt"
path.join("notes", "/etc/hosts")           # "/etc/hosts"
```

## join_all

```omg
path.join_all(parts: [String]): String
```

Any number of parts put together.

```omg
path.join_all(["home", "ada", "notes"])    # "home/ada/notes"
path.join_all([])                          # ""
```

## dirname

```omg
path.dirname(p: String): String
```

The folder that a path is in.

```omg
path.dirname("notes/may.txt")              # "notes"
path.dirname("may.txt")                    # "."
path.dirname("/")                          # "/"
```

## basename

```omg
path.basename(p: String): String
```

The last part of a path: the name without the folder.

```omg
path.basename("notes/may.txt")             # "may.txt"
path.basename("notes/")                    # "notes"
path.basename("/")                         # ""
```

## ext

```omg
path.ext(p: String): String
```

The ending of the name, with its dot, or "" if it has none. A dot at the front does
not count.

```omg
path.ext("notes/may.txt")                  # ".txt"
path.ext("site.tar.gz")                    # ".gz"
path.ext(".bashrc")                        # ""
```

## stem

```omg
path.stem(p: String): String
```

The name without its ending.

```omg
path.stem("notes/may.txt")                 # "may"
```

## with_ext

```omg
path.with_ext(p: String, new_ext: String): String
```

The same path with another ending. The dot may be left out; "" takes the ending away.

```omg
path.with_ext("notes/may.txt", ".html")    # "notes/may.html"
path.with_ext("notes/may.txt", "")         # "notes/may"
```

## split_parts

```omg
path.split_parts(p: String): [String]
```

All parts of a path. The top, if there is one, is the first.

```omg
path.split_parts("/home/ada/notes")        # ["/", "home", "ada", "notes"]
```

## matches

```omg
path.matches(name: String, pattern: String): Bool
```

Does a name look like `pattern`? `*` stands for any number of characters, `?` for one,
`[a-c]` for one of these, `[!a-c]` for one that is none of these. The whole name has to
fit, and small and capital letters are different. (`files.matching` looks through
folders with it.)

```omg
path.matches("may.csv", "*.csv")           # true
path.matches("may.csv", "m??.csv")         # true
path.matches("photo7.jpg", "photo[0-9].*") # true
path.matches("may.csv", "*.CSV")           # false
```
