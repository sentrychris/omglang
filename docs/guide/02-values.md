# 2. Values and names

## Numbers

```omg
;;;omg
emit 17 + 5         # 22
emit 17 - 5 * 2     # 7
emit 17 / 5         # 3.4
emit 17 // 5        # 3
emit 17 % 5         # 2
emit 2 ** 10        # 1024
emit (17 - 5) * 2   # 24
```

`/` divides, `//` divides and leaves out what is behind the point, and `%` is what remains
then. A number is whole (an `Int`), or it has a fraction (a `Float`), and `/` always gives
one with a fraction: `10 / 5` is `2.0`.

Large numbers may be written with `_` in them, as in `1_000_000`. Whole numbers go up to
about nine quintillion, 9,223,372,036,854,775,807; what would be larger is an error and not
a wrong number.

Numbers with a fraction are as exact as a computer usually has them, about sixteen digits:

```omg
;;;omg
emit 0.1 + 0.2                  # 0.30000000000000004
emit round(2.6)                 # 3
emit f"{0.1 + 0.2:.2}"          # 0.30
```

So do not ask whether two of them are equal, round what you show, and count money in cents or with
[`std/decimal`](../std/decimal.md), whose numbers are exact.

## Texts

A text stands between double quotes. `+` puts texts together, and turns whatever is added to
a text into one:

```omg
;;;omg
alloc name := "Ada"
emit "Hello, " + name + "!"     # Hello, Ada!
emit "She is " + 36             # She is 36
emit f"{name} is {36 + 1}"      # Ada is 37
emit length("Grüße")            # 5
```

The third form, with an `f` in front, is the one to use when several things go into a text.
Behind a `:` it says how a value is laid out:

```omg
;;;omg
alloc price := 1234.5
emit f"[{price:.2}]"            # [1234.50]
emit f"[{price:,.2}]"           # [1,234.50]
emit f"[{price:10.2}]"          # [   1234.50]
emit f"[{"tea":<10}]"           # [tea       ]
emit f"[{7:03}]"                # [007]
```

`.2` are the digits behind the point, `10` is how wide it is at least, `<`, `>` and `^` put it
to the left, to the right or into the middle, `,` groups thousands and `0` fills up with
zeros.

In a text `\n` is the end of a line, `\t` a tab, `\"` a quote, and `\\` a backslash. A text
may also simply go on in the next line.

Single letters and pieces are taken out by their place. The first place is 0, and places
below 0 count from the end:

```omg
;;;omg
alloc word := "umbrella"
emit word[0]                    # u
emit word[-1]                   # a
emit word[2:5]                  # bre
emit word[5:]                   # lla
```

`word[2:5]` begins at place 2 and ends before place 5.

What else can be done with texts is in [`std/str`](../std/str.md):

```omg
;;;omg
import "std/str" as str

emit str.upper("Grüße")                     # GRÜSSE
emit str.trim("  much room  ")              # much room
emit str.replace("one two", "two", "three") # one three
emit str.split("red,green,blue", ",")       # ["red", "green", "blue"]
emit str.starts_with("umbrella", "um")      # true
```

## True and false

Comparing gives `true` or `false`, and `and`, `or` and `not` put them together:

```omg
;;;omg
alloc age := 36
emit age >= 18                  # true
emit age == 36                  # true
emit age != 36                  # false
emit age > 18 and age < 30      # false
emit not (age == 40)            # true
emit "b" in "abc"               # true
```

`==` asks whether two things are equal. `:=` is something else: it gives a variable a value.

## Nothing

`none` stands for something that is not there: an answer that nobody gave, a thing that was
not found. `??` takes another value in its place:

```omg
;;;omg
alloc nickname := none
emit nickname                   # none
emit nickname == none           # true
emit nickname ?? "no nickname"  # no nickname
```

You will meet it again with [lists and dicts](04-lists-and-dicts.md), where it helps out when a
place is empty.

## Variables

`alloc` makes a variable. From then on `:=` alone gives it another value:

```omg
;;;omg
alloc total := 0
total := total + 5
total += 10                     # the same as total := total + 10
emit total                      # 15
```

A name has letters, digits and `_` in it, does not begin with a digit, and says what it is
for: `price_of_tea`, not `x3`. Without `alloc` before its first use it is an error, so a
misspelt name does not become a new variable by itself.

What is not to change can say so by its name: `alloc VAT := 0.19`. That is only a habit, and
OMG does not enforce it.

## Kinds

Every value has a kind. `int`, `float` and `"" + value` turn one into another:

```omg
;;;omg
emit int("42") + 1              # 43
emit "42" + 1                   # 421
emit float("2.5") * 2           # 5.0
emit int(2.9)                   # 2
```

`+` puts a text together with anything. All other signs want numbers, and a text is none, whatever
stands in it: `"42" * 2` is an error that tells you about `int`.

A text that somebody typed may be no number at all. [`str.to_int`](../std/str.md#to_int)
gives `none` then, or what you say:

```omg
;;;omg
import "std/str" as str

emit str.to_int("42")           # 42
emit str.to_int("many") == none # true
emit str.to_int("many", 0)      # 0
```

## Try it yourself

A film runs for 137 minutes. Let a program say it as `2 h 17 min`, and as `2:17`. Then do the
same for 125 minutes: does the second one say `2:05`?

<details>
<summary>An answer</summary>

```omg
;;;omg
alloc minutes := 125
emit f"{minutes // 60} h {minutes % 60} min"    # 2 h 5 min
emit f"{minutes // 60}:{minutes % 60:02}"       # 2:05
```

</details>

Next: [decisions and loops](03-decisions-and-loops.md)
