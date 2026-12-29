# 111. Exact decimal numbers: a class in std/decimal that never rounds by itself

2026-12-29. Accepted; built.

## Context

`0.1 + 0.2` is `0.30000000000000004` in OMG, as in every language with binary fractions. For money, taxes and
quantities in a contract that is wrong, and the guide tells people to count in cents. That works until a rate has
four places, or a sum comes out of a database as `numeric(12,4)`. A class can say what `+` does with its objects
([ADR 80](0080-operators-for-classes.md)), so a number of another kind can live in the library.

Languages that have such numbers do it in two ways. Python's have 28 digits, and any operation may round to
them. Java's are exact, but dividing fails when the result has no last digit, which depends on the values: `10 / 4`
works in the test, `10 / 3` fails at the customer. In Java `1.0` and `1.00` are also equal for one method and
unequal for another, and that ends up as two entries in a table.

## Decision

`std/decimal` has one class, `Decimal`. Its objects never change.

```omg
import "std/decimal" as decimal

alloc price := decimal.of("19.99")
alloc net := price * 3                          # 59.97
alloc tax := (net * decimal.of("0.19")).round(2, "half_up")
emit (net + tax).fixed(2)                       # 71.36
```

**Nothing is rounded unless the program says to how many places.** `+`, `-`, `*`, `//`, `%` and `**` with a whole
number are exact, however many digits that takes. **`/` is an error, always**, a TypeError which says what to write:
`a.divide(b, 2)`. So it is found when the line runs for the first time, not with the first 3 that comes along.

**A Decimal is a number, not the way it was written.** `1.50` and `1.5` are the same number, so they are equal, have the
same text, `1.5`, and are one key of a dict. How many places a person gets to see is said where it is shown:
`price.fixed(2)` is `1.50`.

**Only whole numbers mix with it.** A Float in `+` or `<` is a TypeError, because `price * 0.19` would bring back what
the class is there to avoid. `==` with a Float is no error, as for every class; it is true when both are exactly the
same number (`0.5` is, `0.1` is not). Texts are not turned into numbers: `+` with a String makes a text in OMG.

| Call | Gives |
| ---- | ----- |
| `decimal.of(x)` | a Decimal of an Int, of a text that `float()` would take (but no `inf` and `nan`), or of a Decimal. Any other text is a ValueError |
| `decimal.from_float(x)` | the number that the Float is shown as: `0.1` gives 0.1. A name of its own, so that it is seen in the source |
| `d.round(places := 0, way := "half_even")` | rounded. `places` may be below 0: `-3` gives whole thousands |
| `d.divide(by, places, way := "half_even")` | divided and rounded once |
| `d.fixed(places, group := "", point := ".")` | a text with exactly so many places: `total.fixed(2, ",")` is `1,234,567.80` |
| `"" + d` | a plain text, never with an exponent, and as short as it can be. `decimal.of` reads it back; databases, CSV and JSON take it |
| `d.places()` | how many digits it has behind the point |
| `d.abs()`, `d.sign()` | without its sign; -1, 0 or 1 |
| `d.to_int()`, `d.to_float()` | an Int, and a ValueError if it is not a whole number or too large; the nearest Float |
| `decimal.share(amount, parts, places)` | an amount in parts without losing a cent: `share("100", [1, 1, 1], 2)` is `[33.34, 33.33, 33.33]` |

**Ways to round** are texts: `half_even`, `half_up`, `half_down` for the nearest one, which differ when it lies right in the
middle; `up` away from 0, `down` towards 0, `ceil`, `floor`. What is usual is `half_even`, as for `round()` and f-strings
in OMG. Most tax laws mean `half_up`.

**`//` and `%`** round down as they do for Ints: `-7 % 3` is 2. Dividing by 0 is a ZeroDivisionError there and in `divide`.

**A power below 0 is a ValueError** that names `divide`, for every number: `d ** -1` has a last digit for 4 and none for 3.

**`share`** raises a ValueError when a part is below 0, when all parts together are 0, and when the amount has more places than the
parts may have.

**What is the same for every object, and surprises with a number.** `if price` is true also when the price is 0, so the page of the module
says to write `price != 0`.

**In JSON it is a text**, `"19.9"` ([ADR 114](0114-an-object-says-what-is-written-for-it.md)), because
most programs that read JSON make Floats of its numbers. Writing it as a number of JSON would be exact only on paper.

**That nothing changes a Decimal is a promise, not a lock.** Its fields begin with `_`. `freeze` would make a store into one an error, but
an addition would take twice as long (measured: 240 ns, and 200 ns more).

**Limits.** A number may have 20,000 digits, and an exponent in a text (`1e400`) may stand for 1,000 zeros at most. More is
a ValueError. Without this, eight letters from a stranger could take a gigabyte. At 100,000 digits, dividing two such numbers takes
5 seconds, which a stranger must not be able to ask for; at 20,000 it is 0.2.

## How

- A number whose digits fit into 18 places is one Int and the number of its places, and works with Ints alone. A longer one
  is a list with seven digits in each item. Seven, because the products of a whole column then fit into one Int, so there is
  one division for each column and not for each product, and in JavaScript they are ordinary numbers and not BigInts.
- Rounding stands in one proc, which gets the quotient, how what is left compares with half, and the way.

## Why not something else

- **A precision for the whole program**, as in Python. A setting far away decides what a line gives, and a sum of a million
  rows is rounded without a word when it gets long.
- **`/` with 28 or 34 digits.** Good for averages. But the result is one more number that looks exact and is not, and
  `a / b * b == a` would be false now and then.
- **Keep the zeros of `1.50`.** Python and Java do, so that a price is shown as it was written. Then two equal numbers have
  two texts, and a dict of OMG, whose keys are texts, has two entries.
- **A new kind of value, or literals such as `1.50d`.** ADR 80 says why numbers live in classes. With `alloc d := decimal.of`
  it is `d("1.50")`.
- **Whole cents in an Int.** Still right for a shop with one currency and no fractions of a cent, and faster.
- **Fractions** (`1/3` as it is). Exact too, but no database and no person writes them, and the numbers grow with each step.

## Consequences

- It is compared with Python's `decimal` on random numbers, for every operation and way to round, in each way to run it.
- An addition makes an object and takes 240 ns, some hundred times as long as one of Ints.
- Roots, logarithms and powers with fractions are not there: go through a Float, and say so with `from_float`.
- `f"{price:.2}"` is a TypeError, as for every object; it is `price.fixed(2)`. Should classes get a method for formats one
  day, this one fits it.
- `std/postgres` gives `numeric` as a Decimal. `std/sqlite` has no such kind: it takes the text.
