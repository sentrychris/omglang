<!-- Made from std/random.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/random

Numbers, choices and words that nobody can foresee.

```omg
import "std/random" as random
```

All of it comes from the system's own source of chance, the one that keys and passwords
are made from, so it needs no starting value. A program that wants the same "chance"
each time, a game with a level number or a test, makes a `random.Source` with a number.
That one is not for passwords: who has seen some of its numbers can work out the next.

```omg
alloc dice := random.Source(7)
[dice.between(1, 6) for _ in 0..5]         # [4, 5, 4, 4, 5]
```

| | |
| --- | --- |
| [`Source`](#source) | Where chance comes from. |
| [`Source.bits`](#sourcebits) | A whole number from 0 to 9223372036854775807: 63 bits of chance. |
| [`between`](#between) | A whole number from `low` to `high`; both can come. |
| [`number`](#number) | A number with a fraction, from `low` on and less than `high`: from 0 to 1 if they are left out. |
| [`chance`](#chance) | True `p` times out of one: `random.chance(0.25)` about every fourth time. |
| [`pick`](#pick) | One item of a list, or one character of a text. |
| [`shuffle`](#shuffle) | The items of a list in any order, as a new list. |
| [`sample`](#sample) | `n` items of a list, each at most once, in any order. |
| [`token`](#token) | A word of `n` small letters and digits that nobody can guess: for a password, a link that is only for some, the number of a session. |

## Source

```omg
random.Source(seed: Int? := none)
```

Where chance comes from. With a `seed` it gives the same things in the same order each
time, on every system; without one nobody can tell what comes. It has all that the
module has, but for `token`: `between`, `number`, `chance`, `pick`, `shuffle`, `sample`.

```omg
random.Source(42).between(1, 100) == random.Source(42).between(1, 100)     # true
```

## Source.bits

```omg
bits(): Int
```

A whole number from 0 to 9223372036854775807: 63 bits of chance.

```omg
random.Source().bits() >= 0            # true
```

## between

```omg
random.between(low: Int, high: Int): Int
```

A whole number from `low` to `high`; both can come.

```omg
random.between(1, 6) in [1, 2, 3, 4, 5, 6]         # true
random.between(6, 1)                               # ValueError
```

## number

```omg
random.number(low: Int | Float := 0.0, high: Int | Float := 1.0): Float
```

A number with a fraction, from `low` on and less than `high`: from 0 to 1 if they are
left out.

```omg
alloc degrees := random.number(20, 30)
degrees >= 20 and degrees < 30                     # true
```

## chance

```omg
random.chance(p: Int | Float): Bool
```

True `p` times out of one: `random.chance(0.25)` about every fourth time.

```omg
random.chance(1)                                   # true
random.chance(0)                                   # false
```

## pick

```omg
random.pick(xs: List | String, weights: List? := none)
```

One item of a list, or one character of a text. With `weights`, a number for each item,
one with 3 comes three times as often as one with 1.

```omg
random.pick(["heads", "tails"]) in ["heads", "tails"]      # true
random.pick(["sun", "rain"], [1, 0])                       # "sun"
random.pick([])                                            # ValueError
```

## shuffle

```omg
random.shuffle(xs: List): List
```

The items of a list in any order, as a new list.

```omg
length(random.shuffle([1, 2, 3]))                  # 3
```

## sample

```omg
random.sample(xs: List, n: Int): List
```

`n` items of a list, each at most once, in any order.

```omg
length(random.sample(["Ada", "Bo", "Cy"], 2))      # 2
random.sample([1, 2], 3)                           # ValueError
```

## token

```omg
random.token(n: Int := 32): String
```

A word of `n` small letters and digits that nobody can guess: for a password, a link
that is only for some, the number of a session.

```omg
length(random.token())                             # 32
length(random.token(8))                            # 8
```
