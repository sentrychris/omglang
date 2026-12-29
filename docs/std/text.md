<!-- Made from std/text.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/text

Working with whole texts: what changed between two, the words of a command line, an order for names with numbers, the word that was probably meant, sizes and times for people.

```omg
import "std/text" as text

text.unified("one\ntwo\n", "one\n2\n", {old: "a", new: "b"})
    # "--- a\n+++ b\n@@ -1,2 +1,2 @@\n one\n-two\n+2\n"
text.command_words("cp 'my file' /tmp")    # ["cp", "my file", "/tmp"]
text.nearest("statsu", ["start", "status"])  # "status"
text.size(1536000)                         # "1.5 MB"
```

What is about single letters and pieces of a text is in `std/str`, and what depends on languages in
`std/unicode`.

| | |
| --- | --- |
| [`changes`](#changes) | How to make `new` from `old`: a list of pieces in their order, each of which is `{kind, old, new, items}`. |
| [`unified`](#unified) | The changes between two texts, line by line, as `diff -u` and git show them and `patch` reads them. |
| [`command_words`](#command_words) | The words of a line as a shell would see them: blanks are between words, and mean nothing in quotes and behind a backslash. |
| [`command_line`](#command_line) | The line that a shell of Linux or macOS takes apart into these words again, for a command that is shown to people or given to `sh -c`. |
| [`natural`](#natural) | The order of names with numbers in them, as people expect it: -1 when `a` comes first, 1 when `b` does, 0 when they are the same. |
| [`distance`](#distance) | How many characters have to be changed, put in, left out or changed with the next one to make `b` of `a`. |
| [`nearest`](#nearest) | The one of `words` that somebody probably meant who wrote `word`, or `none` when none is near: more than two characters differ, or more than one of a word with up to three. |
| [`indent`](#indent) | Each line that is not empty with `by` in front. |
| [`dedent`](#dedent) | A text without the blanks that all of its lines have in front. |
| [`size`](#size) | A number of bytes for people, with three digits at most. |
| [`to_size`](#to_size) | The number of bytes that such a text means, or `none` when it means none. |
| [`duration`](#duration) | A length of time for people: its two largest parts, or milliseconds below a second. |
| [`to_duration`](#to_duration) | The milliseconds that such a text means, or `none` when it means none. |

## changes

```omg
text.changes(old: [String], new: [String]): [Dict]
```

How to make `new` from `old`: a list of pieces in their order, each of which is
`{kind, old, new, items}`. `kind` is `"same"`, `"gone"` (only in `old`) or `"added"` (only in `new`), `old`
and `new` are the places where it stands, and `items` is what stands there. As few items as possible are gone
and added; only where two long lists have very little in common there can be a few more.

```omg
alloc c := text.changes(["a", "b", "c"], ["a", "x", "c"])
[[one.kind, one.items] for one in c]
    # [["same", ["a"]], ["gone", ["b"]], ["added", ["x"]], ["same", ["c"]]]
```

## unified

```omg
text.unified(old: String, new: String, options: Dict := {}): String
```

The changes between two texts, line by line, as `diff -u` and git show them and `patch` reads them. `""` when they
are the same.

| Option | |
| --- | --- |
| `old`, `new` | the names of the two in the first lines, `"old"` and `"new"` if left out |
| `around` | how many lines before and behind a change are shown, 3 if left out |

```omg
text.unified("a\n", "a\n")                 # ""
text.unified("a", "a\n", {around: 0})
    # "--- old\n+++ new\n@@ -1 +1 @@\n-a\n\\ No newline at end of file\n+a\n"
```

## command_words

```omg
text.command_words(line: String): [String]
```

The words of a line as a shell would see them: blanks are between words, and mean nothing in quotes and
behind a backslash. `$`, `*`, `|` and all else that a shell does something about is a part of the word. A quote that is not
closed is a ValueError.

```omg
text.command_words("git commit -m \"two words\"")  # ["git", "commit", "-m", "two words"]
text.command_words("a\\ b 'it''s' \"\"")   # ["a b", "its", ""]
text.command_words("say 'hi")              # ValueError
```

## command_line

```omg
text.command_line(words: [String]): String
```

The line that a shell of Linux or macOS takes apart into these words again, for a command that is shown to people or
given to `sh -c`. To start a program no shell is needed: `process.run` takes the words.

```omg
text.command_line(["cp", "my file", "it's", "$x"])  # "cp 'my file' 'it'\\''s' '$x'"
```

## natural

```omg
text.natural(a: String, b: String): Int
```

The order of names with numbers in them, as people expect it: -1 when `a` comes first, 1 when `b` does, 0 when
they are the same. Numbers are compared by how large they are, all else by its characters, for `list.sort_by`.
For the alphabets of the world there is `unicode.compare`.

```omg
import "std/list" as list
list.sort_by(["file10", "file9", "file1"], text.natural)  # ["file1", "file9", "file10"]
text.natural("v1.10", "v1.9")              # 1
```

## distance

```omg
text.distance(a: String, b: String): Int
```

How many characters have to be changed, put in, left out or changed with the next one to make `b` of `a`.

```omg
text.distance("kitten", "sitting")         # 3
text.distance("form", "from")              # 1
```

## nearest

```omg
text.nearest(word: String, words: [String]): String?
```

The one of `words` that somebody probably meant who wrote `word`, or `none` when none is near: more than two
characters differ, or more than one of a word with up to three.

```omg
text.nearest("prot", ["host", "port"])     # "port"
text.nearest("xyzzy", ["host", "port"])    # none
```

## indent

```omg
text.indent(s: String, by: String): String
```

Each line that is not empty with `by` in front.

```omg
text.indent("a\n\nb\n", "  ")              # "  a\n\n  b\n"
```

## dedent

```omg
text.dedent(s: String): String
```

A text without the blanks that all of its lines have in front. Lines with nothing but blanks do not count, and become
empty.

```omg
text.dedent("    if x:\n        y\n\n")    # "if x:\n    y\n\n"
```

## size

```omg
text.size(bytes: Int): String
```

A number of bytes for people, with three digits at most.

```omg
[text.size(0), text.size(999), text.size(1000), text.size(123456789)]  # ["0 bytes", "999 bytes", "1 kB", "123 MB"]
```

## to_size

```omg
text.to_size(s: String): Int?
```

The number of bytes that such a text means, or `none` when it means none. `kB`, `MB`, `GB` and `TB` are thousands,
`KiB` to `TiB` and the letters `K` to `T` alone are steps of 1,024. Capitals do not matter.

```omg
[text.to_size("10 MB"), text.to_size("64K"), text.to_size("1.5 GiB"), text.to_size("many")]
    # [10000000, 65536, 1610612736, none]
```

## duration

```omg
text.duration(ms: Int): String
```

A length of time for people: its two largest parts, or milliseconds below a second.

```omg
[text.duration(250), text.duration(61000), text.duration(5400000), text.duration(90061001)]
    # ["250ms", "1m 1s", "1h 30m", "1d 1h"]
```

## to_duration

```omg
text.to_duration(s: String): Int?
```

The milliseconds that such a text means, or `none` when it means none. The units are `ms`, `s`, `m`, `h`,
`d` and `w`, also `sec` and `min`; a number alone means nothing, except `"0"`.

```omg
[text.to_duration("1h 30m"), text.to_duration("1.5s"), text.to_duration("30")]  # [5400000, 1500, none]
```
