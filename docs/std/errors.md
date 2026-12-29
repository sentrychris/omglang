<!-- Made from std/errors.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/errors

Taking an error apart.

```omg
import "std/errors" as errors

errors.kind("FileError.NotFound: there is no 'x'")     # "FileError.NotFound"
errors.text("FileError.NotFound: there is no 'x'")     # "there is no 'x'"
```

An error is a String: its kind, a colon, a space, and what happened. To do one thing for one
kind and another for another, `except` is enough and needs nothing from here:

```omg
alloc notes := ""
try { notes := read_file("notes.txt") } except _: FileError.NotFound { notes := "none yet" }
notes                                   # "none yet"
```

This module is for an error that a program holds as a value: to show it to people without its
kind, to count or to log by kind, to hand it on.

| | |
| --- | --- |
| [`kind`](#kind) | The kind of an error with all its parts, `""` when the text does not begin with one. |
| [`group`](#group) | The first name of the kind. |
| [`text`](#text) | What happened, without the kind in front. |
| [`is_kind`](#is_kind) | Would `except _: wanted` take the error? |
| [`again`](#again) | Raise a caught error once more, with what the program was doing in front of its text. |

## kind

```omg
errors.kind(err: String): String
```

The kind of an error with all its parts, `""` when the text does not begin with one.

```omg
errors.kind("IndexError: 5 is too much")           # "IndexError"
errors.kind("FileError.Full: cannot write 'a'")    # "FileError.Full"
errors.kind("no such luck")                        # ""
```

## group

```omg
errors.group(err: String): String
```

The first name of the kind.

```omg
errors.group("FileError.NotFound: there is no 'x'")    # "FileError"
```

## text

```omg
errors.text(err: String): String
```

What happened, without the kind in front.

```omg
errors.text("ValueError: 'twelve' is no number")   # "'twelve' is no number"
errors.text("no such luck")                        # "no such luck"
```

## is_kind

```omg
errors.is_kind(err: String, wanted: String): Bool
```

Would `except _: wanted` take the error? It does when its kind is `wanted` or a part of it.

```omg
alloc err := "FileError.NotFound: there is no 'x'"
errors.is_kind(err, "FileError")                   # true
errors.is_kind(err, "FileError.NotFound")          # true
errors.is_kind(err, "FileError.Full")              # false
```

## again

```omg
errors.again(err: String, doing: String)
```

Raise a caught error once more, with what the program was doing in front of its text. The
kind stays, so whoever catches it can still tell what happened.

```omg
proc size_of(path) {
    try { return int(read_file(path)) } except err { errors.again(err, "the size") }
}
size_of("no such file")                            # FileError.NotFound
```
