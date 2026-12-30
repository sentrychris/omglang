<!-- Made from std/str.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/str

Working with text.

```omg
import "std/str" as str
```

A text never changes: each of these gives a new one back. Positions and
lengths count characters, not bytes. What is built into the language is not
here: `length(s)`, `s[2:5]`, `sub in s`, `str_find(s, sub)`, `list_join(parts, sep)`
and `f"{value:>8}"`.

| | |
| --- | --- |
| [`is_space`](#is_space) | Is there something in `c`, and nothing but blanks, tabs and ends of lines? |
| [`is_digit`](#is_digit) | Is there something in `c`, and nothing but the digits 0 to 9? |
| [`is_alpha`](#is_alpha) | Is there something in `c`, and nothing but the letters A to Z and a to z? |
| [`is_alnum`](#is_alnum) | Is there something in `c`, and nothing but the letters A to Z and a to z, and digits? |
| [`is_hex_digit`](#is_hex_digit) | Is there something in `c`, and nothing but digits of hexadecimal numbers? |
| [`trim_left`](#trim_left) | `s` without the blanks, tabs and ends of lines at its beginning. |
| [`trim_right`](#trim_right) | `s` without those at its end. |
| [`trim`](#trim) | `s` without those at both ends. |
| [`split`](#split) | The parts of `s` between every `sep`. |
| [`words`](#words) | The words of `s`: what stands between blanks, tabs and ends of lines. |
| [`split_lines`](#split_lines) | The lines of a text, without what ends them (`\n`, `\r\n` or `\r`). |
| [`join`](#join) | The items of a list as one text, with `sep` between them. |
| [`starts_with`](#starts_with) | Does `s` begin with `prefix`? |
| [`ends_with`](#ends_with) | Does `s` end with `suffix`? |
| [`trim_prefix`](#trim_prefix) | `s` without `prefix` at its beginning, if it is there. |
| [`trim_suffix`](#trim_suffix) | `s` without `suffix` at its end, if it is there. |
| [`to_int`](#to_int) | The whole number that is written in `s`, or `otherwise` if there is none. |
| [`to_float`](#to_float) | The number that is written in `s`, as a Float, or `otherwise` if there is none. |
| [`contains`](#contains) | Is `sub` somewhere in `s`? |
| [`count`](#count) | How often `sub` is in `s`, not counting those that overlap. |
| [`replace`](#replace) | `s` with `new_s` wherever `old` was. |
| [`replace_all`](#replace_all) | The same as `replace` without `max_count`. |
| [`to_upper`](#to_upper) | `s` with the letters a to z as A to Z, and everything else as it is. |
| [`to_lower`](#to_lower) | `s` with the letters A to Z as a to z, and everything else as it is. |
| [`capitalize`](#capitalize) | `s` with its first letter as a capital one and all others as small ones, for A to Z only. |
| [`upper`](#upper) | `s` in capital letters, whatever alphabet it is written in. |
| [`lower`](#lower) | `s` in small letters, whatever alphabet it is written in. |
| [`repeat`](#repeat) | `s`, `n` times. |
| [`pad_left`](#pad_left) | `s` with `ch` in front of it until it has `width` characters. |
| [`pad_right`](#pad_right) | `s` with `ch` behind it until it has `width` characters. |
| [`center`](#center) | `s` in the middle of `width` characters. |
| [`wrap`](#wrap) | `s` in lines of at most `width` characters, broken between words. |
| [`chars`](#chars) | The characters of a text as a list. |
| [`quoted`](#quoted) | `s` as it is written in a program: in quotes, with `\n` for the end of a line. |
| [`reverse`](#reverse) | `s` from its end to its beginning. |
| [`index_of`](#index_of) | Where `sub` begins in `s`, or -1. |
| [`last_index_of`](#last_index_of) | Where the last `sub` in `s` begins, or -1. |

## is_space

```omg
str.is_space(c: String): Bool
```

Is there something in `c`, and nothing but blanks, tabs and ends of lines?

```omg
str.is_space(" \t")            # true
str.is_space("")               # false
```

## is_digit

```omg
str.is_digit(c: String): Bool
```

Is there something in `c`, and nothing but the digits 0 to 9?

```omg
str.is_digit("2026")           # true
str.is_digit("-1")             # false
```

## is_alpha

```omg
str.is_alpha(c: String): Bool
```

Is there something in `c`, and nothing but the letters A to Z and a to z?

```omg
str.is_alpha("OMG")            # true
str.is_alpha("caf\u{e9}")       # false
```

## is_alnum

```omg
str.is_alnum(c: String): Bool
```

Is there something in `c`, and nothing but the letters A to Z and a to z, and digits?

```omg
str.is_alnum("x64")            # true
```

## is_hex_digit

```omg
str.is_hex_digit(c: String): Bool
```

Is there something in `c`, and nothing but digits of hexadecimal numbers?

```omg
str.is_hex_digit("fF09")       # true
```

## trim_left

```omg
str.trim_left(s: String): String
```

`s` without the blanks, tabs and ends of lines at its beginning.

```omg
str.trim_left("  hi  ")        # "hi  "
```

## trim_right

```omg
str.trim_right(s: String): String
```

`s` without those at its end.

```omg
str.trim_right("  hi  ")       # "  hi"
```

## trim

```omg
str.trim(s: String): String
```

`s` without those at both ends.

```omg
str.trim("  hi there \n")      # "hi there"
```

## split

```omg
str.split(s: String, sep: String, most: Int := -1): [String]
```

The parts of `s` between every `sep`. With `most` it is cut at the first `most` of
them only. With an empty `sep` the parts are the characters.

```omg
str.split("a,b,,c", ",")       # ["a", "b", "", "c"]
str.split("key=a=b", "=", 1)   # ["key", "a=b"]
```

## words

```omg
str.words(s: String): [String]
```

The words of `s`: what stands between blanks, tabs and ends of lines.

```omg
str.words("  to be \n or  not ")      # ["to", "be", "or", "not"]
```

## split_lines

```omg
str.split_lines(s: String): [String]
```

The lines of a text, without what ends them (`\n`, `\r\n` or `\r`). There is no
empty line after the last one.

```omg
str.split_lines("one\ntwo\n")   # ["one", "two"]
```

## join

```omg
str.join(parts: List, sep: String): String
```

The items of a list as one text, with `sep` between them. They can be anything;
`list_join` is built in, and takes only texts.

```omg
str.join([1, 2, 3], " + ")     # "1 + 2 + 3"
```

## starts_with

```omg
str.starts_with(s: String, prefix: String): Bool
```

Does `s` begin with `prefix`?

```omg
str.starts_with("omg.toml", "omg")   # true
```

## ends_with

```omg
str.ends_with(s: String, suffix: String): Bool
```

Does `s` end with `suffix`?

```omg
str.ends_with("photo.jpg", ".png")   # false
```

## trim_prefix

```omg
str.trim_prefix(s: String, prefix: String): String
```

`s` without `prefix` at its beginning, if it is there.

```omg
str.trim_prefix("v1.2.0", "v")       # "1.2.0"
```

## trim_suffix

```omg
str.trim_suffix(s: String, suffix: String): String
```

`s` without `suffix` at its end, if it is there.

```omg
str.trim_suffix("notes.txt", ".txt")     # "notes"
```

## to_int

```omg
str.to_int(s: String, otherwise := none)
```

The whole number that is written in `s`, or `otherwise` if there is none. Blanks
around it do not matter. `int(s)` raises an error in place of that.

```omg
str.to_int(" 42 ")             # 42
str.to_int("many")             # none
str.to_int("many", 0)          # 0
```

## to_float

```omg
str.to_float(s: String, otherwise := none)
```

The number that is written in `s`, as a Float, or `otherwise` if there is none.

```omg
str.to_float("2.50")           # 2.5
str.to_float("n/a")            # none
```

## contains

```omg
str.contains(s: String, sub: String): Bool
```

Is `sub` somewhere in `s`? The same as `sub in s`.

```omg
str.contains("hello", "ell")   # true
```

## count

```omg
str.count(s: String, sub: String): Int
```

How often `sub` is in `s`, not counting those that overlap.

```omg
str.count("banana", "an")      # 2
```

## replace

```omg
str.replace(s: String, old: String, new_s: String, max_count: Int := -1): String
```

`s` with `new_s` wherever `old` was. With `max_count` only the first ones are
replaced.

```omg
str.replace("a-b-c", "-", "+")       # "a+b+c"
str.replace("a-b-c", "-", "+", 1)    # "a+b-c"
```

## replace_all

```omg
str.replace_all(s: String, old: String, new_s: String): String
```

The same as `replace` without `max_count`.

```omg
str.replace_all("a-b-c", "-", "")    # "abc"
```

## to_upper

```omg
str.to_upper(s: String): String
```

`s` with the letters a to z as A to Z, and everything else as it is. This is for
names that computers compare, such as `Content-Type`. For what people read there is
`upper`.

```omg
str.to_upper("get")            # "GET"
```

## to_lower

```omg
str.to_lower(s: String): String
```

`s` with the letters A to Z as a to z, and everything else as it is.

```omg
str.to_lower("Content-Type")   # "content-type"
```

## capitalize

```omg
str.capitalize(s: String): String
```

`s` with its first letter as a capital one and all others as small ones, for A to Z
only. For other letters: `str.upper(s[:1]) + str.lower(s[1:])`.

```omg
str.capitalize("hELLO")        # "Hello"
```

## upper

```omg
str.upper(s: String): String
```

`s` in capital letters, whatever alphabet it is written in.

```omg
str.upper("Caf\u{e9}")          # "CAF\u{c9}"
str.upper("stra\u{df}e")       # "STRASSE"
```

## lower

```omg
str.lower(s: String): String
```

`s` in small letters, whatever alphabet it is written in. To compare two names no
matter how they are written, compare `lower(upper(name))` of both: capitals make one of
"\u{df}" and "ss", and small letters alone do not.

```omg
str.lower("\u{c4}RGER")         # "\u{e4}rger"
str.lower(str.upper("Stra\u{df}e")) == str.lower(str.upper("STRASSE"))     # true
```

## repeat

```omg
str.repeat(s: String, n: Int): String
```

`s`, `n` times.

```omg
str.repeat("-", 10)            # "----------"
```

## pad_left

```omg
str.pad_left(s: String, width: Int, ch: String := " "): String
```

`s` with `ch` in front of it until it has `width` characters. In an f-string that
is `{s:>5}`.

```omg
str.pad_left("42", 5)          # "   42"
str.pad_left("42", 5, "0")     # "00042"
```

## pad_right

```omg
str.pad_right(s: String, width: Int, ch: String := " "): String
```

`s` with `ch` behind it until it has `width` characters.

```omg
str.pad_right("name", 8, ".")  # "name...."
```

## center

```omg
str.center(s: String, width: Int, ch: String := " "): String
```

`s` in the middle of `width` characters.

```omg
str.center("menu", 10, "=")    # "===menu==="
```

## wrap

```omg
str.wrap(s: String, width: Int): String
```

`s` in lines of at most `width` characters, broken between words. Ends of lines that are
there stay, and so do blanks at the beginning of a line: what goes on below begins with
as many. A word that is longer has a line to itself.

```omg
str.wrap("the quick brown fox", 10)      # "the quick\nbrown fox"
str.wrap("  the quick brown fox", 12)    # "  the quick\n  brown fox"
```

## chars

```omg
str.chars(s: String): [String]
```

The characters of a text as a list. `for c in s` goes through them without one.

```omg
str.chars("abc")               # ["a", "b", "c"]
```

## quoted

```omg
str.quoted(s: String): String
```

`s` as it is written in a program: in quotes, with `\n` for the end of a line. It is what
`emit` shows inside of a list, and good for messages, where one sees what is in a text.

```omg
str.quoted("two words ")       # "\"two words \""
str.quoted("a\tb")             # "\"a\\tb\""
```

## reverse

```omg
str.reverse(s: String): String
```

`s` from its end to its beginning.

```omg
str.reverse("stressed")        # "desserts"
```

## index_of

```omg
str.index_of(s: String, sub: String): Int
```

Where `sub` begins in `s`, or -1. The same as `str_find(s, sub)`.

```omg
str.index_of("banana", "na")   # 2
```

## last_index_of

```omg
str.last_index_of(s: String, sub: String): Int
```

Where the last `sub` in `s` begins, or -1.

```omg
str.last_index_of("banana", "na")    # 4
```
