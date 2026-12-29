<!-- Made from std/regex.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/regex

Searching texts for a pattern.

```omg
import "std/regex" as regex

regex.is_match("^[a-z0-9_]+$", "omg_5")            # true
regex.find("[0-9]+", "room 12, floor 3").text      # "12"
```

In a pattern stand for something, and all else stands for itself:

- `.` any character but the end of a line; `^` the beginning of the text, `$` its end
- `[abc]`, `[a-z0-9]` one of these; `[^0-9]` one that is none of these
- `\d` a digit, `\w` a letter, a digit or `_`, `\s` a blank, a tab or the end of a line;
  `\D`, `\W` and `\S` anything but that
- `*` behind something: any number of it, `+` one or more, `?` one or none
- `a|b` one or the other, `(...)` what belongs together
- `\n`, `\t`, `\r`, `\f`, `\v`, `\0` as in a text; `\` before a sign takes its meaning: `\.`

In a text of a program each `\` is written twice: `"\\d+"`. Of all places where a pattern
fits, the first is taken, and there the longest. No pattern takes long, whatever the
text is: it goes through it once, and never back.

| | |
| --- | --- |
| [`compile`](#compile) | Read a pattern once, for one that is used many times. |
| [`is_match`](#is_match) | Is there a place in the text where the pattern fits? |
| [`find`](#find) | The first place where the pattern fits, as `{start, end, text}`, or none. |
| [`find_all`](#find_all) | All places where the pattern fits, one behind the other. |
| [`replace`](#replace) | The text with `repl` in the first place where the pattern fits. |
| [`replace_all`](#replace_all) | The text with `repl` in every place where the pattern fits. |
| [`split`](#split) | The parts of the text between the places where the pattern fits. |

## compile

```omg
regex.compile(pattern: String): Dict
```

Read a pattern once, for one that is used many times. All procs here take what this gives
in place of a text. A ValueError if the pattern makes no sense.

```omg
alloc word := regex.compile("[a-z]+")
regex.find(word, "12 apples").text                 # "apples"
regex.compile("(a")                                # ValueError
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
regex.find(pattern: String | Dict, text: String): Dict?
```

The first place where the pattern fits, as `{start, end, text}`, or none. `end` is behind
the last character.

```omg
regex.find("[0-9]+", "room 12")                    # {start: 5, end: 7, text: "12"}
regex.find("[0-9]+", "room")                       # none
```

## find_all

```omg
regex.find_all(pattern: String | Dict, text: String): [Dict]
```

All places where the pattern fits, one behind the other.

```omg
[m.text for m in regex.find_all("\\w+", "to be, or")]      # ["to", "be", "or"]
```

## replace

```omg
regex.replace(pattern: String | Dict, text: String, repl: String): String
```

The text with `repl` in the first place where the pattern fits.

```omg
regex.replace("\\s+", "a   b   c", " ")            # "a b   c"
```

## replace_all

```omg
regex.replace_all(pattern: String | Dict, text: String, repl: String): String
```

The text with `repl` in every place where the pattern fits.

```omg
regex.replace_all("\\s+", "a   b   c", " ")        # "a b c"
```

## split

```omg
regex.split(pattern: String | Dict, text: String): [String]
```

The parts of the text between the places where the pattern fits.

```omg
regex.split("[,;]\\s*", "a, b;c")                  # ["a", "b", "c"]
```
