# 1. Source text

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

[The grammar](grammar.md) has the exact forms. This chapter says what they stand for.

## Files

**[source.encoding]** A program is a text in UTF-8. A byte order mark at its beginning is ignored. Bytes that are no UTF-8 may only stand in
comments; what a text holds that is written with some [differs](13-differences.md).

```omg
;;;omg
emit length("größe")            # 5
emit string_bytes("ö")          # [195, 182]
```

**[source.header]** `;;;omg` at the beginning of the first line that is not empty says that the file is OMG. It changes nothing, and
the rest of its line is ignored. It may be left out.

```omg
;;;omg and a remark
emit "here"                     # here
```

**[source.blanks]** Blanks, tabs and carriage returns separate words and mean nothing else, however many there are. A line that ends
with a carriage return and a line feed is a line like others.

```omg
;;;omg
emit       1   +	2               # 3
```

**[source.lines]** A line end ends an expression, but not where [the grammar](grammar.md#line-ends) has `nl`: behind an operator with two sides, between
the parts of what stands in brackets, and anywhere between the parentheses around an expression. A statement needs no line of its own.

```omg
;;;omg
alloc a := 1 alloc b := 2 emit a +
    b                           # 3
alloc sum := (a
    + b
    + 10)
emit sum                        # 13
```

```omg
;;;omg
alloc a := 1
    + 2                         # SyntaxError
```

**[source.comments]** A comment goes from `#` to the end of the line, or from `/*` to the next `*/`. Comments in the second form do not go into
each other, and one that does not end is a SyntaxError.

```omg
;;;omg
emit 1 /* one /* still one */ + 1       # 2
```

```omg
;;;omg
emit 1
/* and so on                    # SyntaxError
```

**[source.names]** A name consists of letters `a` to `z` and `A` to `Z`, digits and `_`, and does not begin with a digit. Small and
capital letters are different. The [words of the language](grammar.md#tokens) are no names. `defer`, `type` and `yield` are.

```omg
;;;omg
alloc Count_2 := 1
alloc count_2 := 2
alloc type := "both"
emit [Count_2, count_2, type]   # [1, 2, both]
```

```omg
;;;omg
alloc größe := 1                # SyntaxError
```

## Numbers

**[source.numbers]** A number without a point and an exponent is an Int: decimal, or in base 16, 8 or 2 behind `0x`, `0o` or `0b`. `_` may stand
between two digits. It has to be less than 2 to the power of 63; the sign is not part of the number.

```omg
;;;omg
emit [1_000_000, 0xff, 0o17, 0b1010_0001]       # [1000000, 255, 15, 161]
emit 9223372036854775807        # 9223372036854775807
```

```omg
;;;omg
emit -9223372036854775808       # SyntaxError
```

**[source.floats]** A number with a point and digits behind it, or with an exponent, is a Float: the one that is nearest to what is written.

```omg
;;;omg
emit [0.5, 2e3, 1.5e-3, 1_0.2_5]        # [0.5, 2000.0, 0.0015, 10.25]
emit 0.1 + 0.2                  # 0.30000000000000004
```

**[source.point]** A point behind a number without a digit behind the point does not belong to the number.

```omg
;;;omg
emit [i for i in 1..3]          # [1, 2]
emit 5.                         # SyntaxError
```

## Texts

**[source.strings]** A text stands between `"` and `"`. It may go over several lines, and the line ends in it belong to it.

```omg
;;;omg
emit "two
lines"
emit length("a
b")
```

```output
two
lines
3
```

**[source.escapes]** In a text `\n`, `\t`, `\r` and `\0` are the characters 10, 9, 13 and 0, and `\\`, `\"` and `\'` the character behind the `\`. `\xNN`, `\uNNNN` and
`\u{N}` are the character with this number in base 16: with two digits, four, or one to six. A number that is no character is
a SyntaxError.

```omg
;;;omg
emit string_bytes("\n\t\r\0\\\"\'")     # [10, 9, 13, 0, 92, 34, 39]
emit "\x41\u00e9\u{1F600}" == "Aé😀"   # true
```

```omg
;;;omg
emit "\u{D800}"                 # SyntaxError
```

**[source.backslash]** A `\` in front of any other character is a `\`.

```omg
;;;omg
emit "\d+\."                    # \d+\.
emit length("\d")               # 2
```

**[source.joined]** `f"..."` is a text with expressions in it, each between `{` and `}`. They are worked out from left to right, and each is put in as the text
that it is [shown as](02-values.md). `{{` and `}}` are a single brace. In an expression everything may
stand that can stand elsewhere, texts and line ends too.

```omg
;;;omg
alloc name := "Ada"
emit f"{name} has {2 + 3} {"apples"}, {{really}}"       # Ada has 5 apples, {really}
emit f"{f"{name}!"}{none}"      # Ada!
```

```omg
;;;omg
emit f"{}"                      # SyntaxError
```

**[source.format]** Behind an expression in an f-string a `:` and a format may stand. A `:` that belongs to the expression, inside of brackets or to a `?`, does not begin one. In a
format come, each only if it is wanted: a side, `<`, `>` or `^`, with the character to fill with before it; `+`; `0`; a width; `,`; `.` and a number
of digits; and one of `x`, `X`, `b`, `o` and `f`. The width and the number of digits may be expressions in braces.

```omg
;;;omg
alloc n := 1234567.891
emit f"[{"left":8}] [{"right":>8}] [{"both":*^8}]"
emit f"[{42:6}] [{42:06}] [{42:+}] [{n:,.2}] [{255:x} {255:X} {5:b} {8:o}]"
emit f"{true ? "yes" : "no":>5}|{"wide":{3 * 3}}|"
```

```output
[left    ] [   right] [**both**]
[    42] [000042] [+42] [1,234,567.89] [ff FF 101 10]
  yes|wide     |
```

**[source.format-parts]** `0` cannot stand with a side or a comma, and `x`, `X`, `b` and `o` with neither a comma nor digits: a SyntaxError. A
value that the format does not fit is a TypeError.

```omg
;;;omg
emit f"{5:<05}"                 # SyntaxError
```

```omg
;;;omg
emit f"{"five":x}"              # TypeError
```

**[source.format-digits]** The digits behind the point are those of the exact value, rounded to the nearest, and from the middle to the even one. For a
text they are the most characters that are taken of it.

```omg
;;;omg
emit f"{2.5:.0} {3.5:.0} {0.125:.2} {2.675:.2} {7:.2}"  # 2 4 0.12 2.67 7.00
emit f"{"abcdef":.3}"           # abc
```

<!-- {% endraw %} -->
