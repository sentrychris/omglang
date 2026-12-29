<!-- Made from std/decimal.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/decimal

Exact numbers with digits behind the point, for money and everything else that is counted in tens.

```omg
import "std/decimal" as decimal

0.1 + 0.2 == 0.3                           # false
decimal.of("0.1") + decimal.of("0.2") == decimal.of("0.3")    # true

alloc price := decimal.of("19.99")
alloc net := price * 3
alloc tax := (net * decimal.of("0.19")).round(2, "half_up")
(net + tax).fixed(2)                       # "71.36"
```

Numbers with a fraction in OMG, Floats, are kept in halves, quarters, eighths and so on. A tenth
is no such number, so they are off by a little, and it shows sooner or later. A `Decimal` is
exactly the number that you see.

**Nothing is rounded unless you say to how many places.** `+`, `-`, `*`, `//`, `%` and `**` with a whole
number give the exact result, however many digits it has. `/` is a TypeError, because 10 / 3 has no last digit:
write `a.divide(b, 2)`.

Whole numbers mix with them (`price * 3`, `price > 20`), Floats do not: `price * 0.19` is a TypeError, and
`price * decimal.of("0.19")` is right. A shorter name helps where there are many:

```omg
alloc d := decimal.of
d("0.10") + d("0.20") == d("0.30")         # true
```

**`1.50` and `1.5` are the same number.** They are equal, are written `1.5`, and are one key in a dict. How many
places somebody gets to see you say where you show it, with `fixed`.

```omg
f"{d("1.50")} or {d("1.50").fixed(2)}"     # "1.5 or 1.50"
```

`fixed` gives a text, and a text can have a width: `f"{price.fixed(2):>10}"`. A Decimal by itself cannot stand in front of
a `:` there.

## Ways to round

| `way` | What it does | 2.5 | -2.5 | 2.6 |
| ----- | ------------ | --- | ---- | --- |
| `"half_even"` | to the nearest, and from the middle to the even one. This is what is usual, here and in `round()` | 2 | -2 | 3 |
| `"half_up"` | to the nearest, and from the middle away from 0. Most rules for taxes mean this | 3 | -3 | 3 |
| `"half_down"` | to the nearest, and from the middle towards 0 | 2 | -2 | 3 |
| `"up"` | away from 0 | 3 | -3 | 3 |
| `"down"` | towards 0, which cuts digits off | 2 | -2 | 2 |
| `"ceil"` | to the next one above | 3 | -2 | 3 |
| `"floor"` | to the next one below | 2 | -3 | 2 |

## What to know

- A `Decimal` in a condition is true, as every object is, also when it is 0: write `if price != 0`.
- `json.stringify` writes it as a text, `"19.9"`, and `std/yaml` and `std/toml` do too: many programs that read JSON make Floats of numbers, and a
  text arrives as it was. If it has to have two places, give `price.fixed(2)`. `decimal.of` reads both.
- `json.parse(text, {numbers: decimal.of})` makes a Decimal of each number that is no Int.
- `==` with a Float is true if both are exactly the same number: 0.5 is, 0.1 is not.
- A number can have 20,000 digits; more is a ValueError.
- An addition takes about 0.25 microseconds, and 1.5 with 30 digits. That is some hundred times as long as adding two Ints.

| | |
| --- | --- |
| [`Decimal`](#decimal) | An exact number. |
| [`Decimal.round`](#decimalround) | Rounded to so many places behind the point. |
| [`Decimal.divide`](#decimaldivide) | Divided by a number, and rounded once, to so many places. |
| [`Decimal.fixed`](#decimalfixed) | A text with exactly so many places, for people. |
| [`Decimal.places`](#decimalplaces) | How many digits it has behind the point. |
| [`Decimal.abs`](#decimalabs) | The same number without its sign. |
| [`Decimal.sign`](#decimalsign) | -1 for a number below 0, 1 for one above, and 0 for 0. |
| [`Decimal.to_int`](#decimalto_int) | The same number as an Int. |
| [`Decimal.to_data`](#decimalto_data) | Its text, which is what JSON, YAML and others write for it, without zeros at the end. |
| [`Decimal.to_float`](#decimalto_float) | The Float that is nearest to it. |
| [`of`](#of) | The number that a text, an Int or another Decimal stands for. |
| [`from_float`](#from_float) | The number that a Float is shown as, with the fewest digits that mean this Float. |
| [`share`](#share) | An amount in parts that are as large as `weights` say, each with so many places, without losing or winning anything: together they are the amount. |

## Decimal

```omg
decimal.Decimal(n: Int, places: Int, big: List?)
```

An exact number. `decimal.of` and `decimal.from_float` make them, and nothing changes one afterwards.

```omg
decimal.of("2.50") is decimal.Decimal      # true
```

## Decimal.round

```omg
round(places: Int := 0, way: String := "half_even"): Decimal
```

Rounded to so many places behind the point. See [ways to round](#ways-to-round).

```omg
decimal.of("2.345").round(2)           # decimal.of("2.34")
decimal.of("2.345").round(2, "half_up")    # decimal.of("2.35")
decimal.of("2.5").round()              # decimal.of(2)
decimal.of("1234567").round(-3)        # decimal.of("1235000")
```

## Decimal.divide

```omg
divide(by: Decimal | Int, places: Int, way: String := "half_even"): Decimal
```

Divided by a number, and rounded once, to so many places. See [ways to round](#ways-to-round). Dividing by 0 is a ZeroDivisionError.

```omg
decimal.of(10).divide(3, 2)            # decimal.of("3.33")
decimal.of("119").divide(decimal.of("1.19"), 2)    # decimal.of(100)
decimal.of(20).divide(3, 0, "up")      # decimal.of(7)
```

## Decimal.fixed

```omg
fixed(places: Int, group: String := "", point: String := "."): String
```

A text with exactly so many places, for people. What has more is rounded to the nearest, from the
middle to the even one; for another way use `round` first. `group` stands between thousands, and `point` in
front of the fraction.

```omg
decimal.of("1234567.8").fixed(2)       # "1234567.80"
decimal.of("1234567.8").fixed(2, ",")  # "1,234,567.80"
decimal.of("1234567.8").fixed(2, ".", ",")    # "1.234.567,80"
decimal.of("-0.001").fixed(2)          # "0.00"
```

## Decimal.places

```omg
places(): Int
```

How many digits it has behind the point. Zeros at the end do not count.

```omg
decimal.of("19.990").places()          # 2
decimal.of("300").places()             # 0
```

## Decimal.abs

```omg
abs(): Decimal
```

The same number without its sign.

```omg
decimal.of("-2.5").abs()               # decimal.of("2.5")
```

## Decimal.sign

```omg
sign(): Int
```

-1 for a number below 0, 1 for one above, and 0 for 0.

```omg
decimal.of("-2.5").sign()              # -1
```

## Decimal.to_int

```omg
to_int(): Int
```

The same number as an Int. If it is not a whole one, or too large for an Int, that is a ValueError.

```omg
decimal.of("3.00").to_int()            # 3
decimal.of("3.99").to_int()            # ValueError
decimal.of("3.99").round(0, "down").to_int()    # 3
```

## Decimal.to_data

```omg
to_data(): String
```

Its text, which is what JSON, YAML and others write for it, without zeros at the end. For an amount of money with its
two places write `price.fixed(2)`.

## Decimal.to_float

```omg
to_float(): Float
```

The Float that is nearest to it. One that is too large becomes `inf`.

```omg
decimal.of("0.25").to_float()          # 0.25
```

## of

```omg
decimal.of(value: String | Int | Decimal): Decimal
```

The number that a text, an Int or another Decimal stands for. The text is one that `float` takes, but not `inf` and `nan`: a sign
if there is one, digits with a point in them or not, and perhaps an exponent. Anything else is a ValueError.

```omg
decimal.of("-19.90")                       # decimal.of("-19.9")
decimal.of(3) + decimal.of("2.5e-3")       # decimal.of("3.0025")
decimal.of("12,50")                        # ValueError
```

## from_float

```omg
decimal.from_float(value: Float | Int): Decimal
```

The number that a Float is shown as, with the fewest digits that mean this Float. `inf` and `nan` are a ValueError.

```omg
decimal.from_float(0.1)                    # decimal.of("0.1")
decimal.from_float(0.1 + 0.2)              # decimal.of("0.30000000000000004")
decimal.from_float(0.1 + 0.2).round(2)     # decimal.of("0.3")
```

## share

```omg
decimal.share(amount: String | Int | Decimal, weights: List, places: Int): [Decimal]
```

An amount in parts that are as large as `weights` say, each with so many places, without losing or winning anything: together they
are the amount. What cannot be divided goes to those that were rounded down the most, and among equals to the first. An amount with more
places than the parts may have is a ValueError, and so is a weight below 0.

```omg
[p.fixed(2) for p in decimal.share("100", [1, 1, 1], 2)]    # ["33.34", "33.33", "33.33"]
[p.fixed(2) for p in decimal.share("0.05", [3, 7], 2)]      # ["0.02", "0.03"]
```
