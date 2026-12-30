<!-- Made from std/regex.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/regex

Searching texts for a pattern.

```omg
import "std/regex" as regex

regex.is_match("^[a-z0-9_]+$", "omg_5")            # true
regex.find("[0-9]+", "room 12, floor 3").text      # "12"
```

Parentheses take a text apart:

```omg
alloc day := regex.find("(\\d+)-(\\d+)-(\\d+)", "on 2026-12-29 at noon")
day.text                                           # "2026-12-29"
day.groups                                         # ["2026", "12", "29"]
```

In a pattern stand for something, and all else stands for itself:

- `.` any character but the end of a line
- `[abc]`, `[a-z0-9]` one of these; `[^0-9]` one that is none of these
- `\d` a digit, `\w` a letter from a to z or A to Z, a digit or `_`, `\s` a blank, a tab or the
  end of a line; `\D`, `\W` and `\S` anything but that
- `*` behind something: any number of it, `+` one or more, `?` one or none, `{3}` three,
  `{2,4}` two to four, `{2,}` two or more. As many as fit, or as few with one more `?`
  behind it: `".*?"` ends at the next quotation mark, `".*"` at the last one of the line
- `a|b` one or the other: the first that leads to a match
- `(...)` a group: what belongs together, and is found in `groups` afterwards.
  `(?<year>\d+)` gives it a name, and `(?:...)` holds together without being a group
- `^` the beginning of the text, `$` its end, `\b` where a word begins or ends, `\B` where not
- `\n`, `\t`, `\r`, `\f`, `\v`, `\0` as in a text, `\x41` and `\u{1F600}` a character by its number;
  `\` before a sign takes its meaning: `\.`
- `(?i)` at the beginning: small and capital letters are the same; more in `compile`

In a text of a program each `\` is written twice: `"\\d+"`. Patterns mean the same as in
other languages. Two things of theirs are left out, looking ahead `(?=...)` and the same text
once more `\1`: without them no pattern takes long, whatever the text is. It goes through
it once, and never back.

| | |
| --- | --- |
| [`compile`](#compile) | Read a pattern once, for one that is used many times. |
| [`is_match`](#is_match) | Is there a place in the text where the pattern fits? |
| [`find`](#find) | The first place where the pattern fits, or none: |
| [`whole`](#whole) | The match if the pattern fits the whole text, from its beginning to its end, or none. |
| [`find_all`](#find_all) | All places where the pattern fits, one behind the other. |
| [`replace`](#replace) | The text with `by` in the first place where the pattern fits. |
| [`replace_all`](#replace_all) | The text with `by` in every place where the pattern fits. |
| [`split`](#split) | The parts of the text between the places where the pattern fits. |
| [`escape`](#escape) | A pattern that fits this text and nothing else: with a `\` before every sign that means something. |

## compile

```omg
regex.compile(pattern: String, options: Dict := {}): Dict
```

Read a pattern once, for one that is used many times. All procs here take what this gives
in place of a text. A ValueError if the pattern makes no sense.

```omg
alloc word := regex.compile("[a-z]+")
regex.find(word, "12 apples").text                 # "apples"
regex.compile("(a")                                # ValueError
```

The options, each true or false:

- `ignore_case`: small and capital letters are the same, as with `(?i)` in the pattern
- `lines`: `^` and `$` are the beginning and the end of each line, as with `(?m)`
- `dot_all`: `.` is any character, the end of a line too, as with `(?s)`

```omg
regex.is_match(regex.compile("^total", {ignore_case: true, lines: true}), "Sum\nTotal")      # true
```

## is_match

```omg
regex.is_match(pattern: String | Dict, text: String): Bool
```

Is there a place in the text where the pattern fits? With `^` and `$` around it the whole
text has to.

```omg
regex.is_match("\\d", "room 12")                   # true
regex.is_match("^\\d+$", "room 12")                # false
```

## find

```omg
regex.find(pattern: String | Dict, text: String, from: Int := 0): Dict?
```

The first place where the pattern fits, or none:

- `text`: what is there
- `start`, `end`: where it begins, and where the text goes on behind it
- `groups`: what each pair of parentheses holds, or none for one that was not needed
- `named`: the same for those with a name, as a dict

```omg
alloc size := regex.find("(\\d+) ?(mm|cm)", "about 40 cm wide")
size.start                                         # 6
size.groups                                        # ["40", "cm"]
regex.find("(?<hour>\\d+):(?<minute>\\d+)", "at 9:30").named       # {hour: "9", minute: "30"}
regex.find("[0-9]+", "room")                       # none
```

It looks from the place `from` on.

```omg
regex.find("[0-9]+", "room 12, floor 3", 7).text   # "3"
```

## whole

```omg
regex.whole(pattern: String | Dict, text: String): Dict?
```

The match if the pattern fits the whole text, from its beginning to its end, or none.

```omg
regex.whole("(\\w+)@(\\w+\\.\\w+)", "ada@example.org").groups      # ["ada", "example.org"]
regex.whole("\\d+", "12 apples")                   # none
```

## find_all

```omg
regex.find_all(pattern: String | Dict, text: String): [Dict]
```

All places where the pattern fits, one behind the other.

```omg
[m.text for m in regex.find_all("\\w+", "to be, or")]      # ["to", "be", "or"]
[m.groups for m in regex.find_all("(\\w)=(\\d)", "a=1 b=2")]       # [["a", "1"], ["b", "2"]]
```

## replace

```omg
regex.replace(pattern: String | Dict, text: String, by: String | Proc | Dict): String
```

The text with `by` in the first place where the pattern fits.

```omg
regex.replace("\\s+", "a   b   c", " ")            # "a b   c"
```

## replace_all

```omg
regex.replace_all(pattern: String | Dict, text: String, by: String | Proc | Dict): String
```

The text with `by` in every place where the pattern fits. `by` is a text, or a proc that is
given the match, as from `find`, and gives the text.

```omg
regex.replace_all("\\s+", "a   b   c", " ")        # "a b c"
regex.replace_all("\\d+", "2 cups, 3 eggs", proc(m) { return 2 * int(m.text) })       # "4 cups, 6 eggs"
```

A text is put in as it is: a `$1` or `\1` means nothing in it. What the groups have found, a proc puts in:

```omg
regex.replace_all("(\\w+), (\\w+)", "Lovelace, Ada", proc(m) { return m.groups[1] + " " + m.groups[0] })       # "Ada Lovelace"
```

## split

```omg
regex.split(pattern: String | Dict, text: String, most: Int := -1): [String]
```

The parts of the text between the places where the pattern fits. No more than `most` of these
places count, if it is given, and the last part has the rest.

```omg
regex.split("[,;]\\s*", "a, b;c")                  # ["a", "b", "c"]
regex.split(":\\s*", "time: 9:30", 1)              # ["time", "9:30"]
```

## escape

```omg
regex.escape(text: String): String
```

A pattern that fits this text and nothing else: with a `\` before every sign that means
something.

```omg
regex.escape("1+1")                                # "1\\+1"
```
