<!-- Made from std/math.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/math

More to calculate with.

```omg
import "std/math" as math
```

What is built into the language is not here: `abs`, `floor`, `ceil`, `round`, `sqrt`,
`pow`, `log` (to the base of e), `sin`, `cos`, `tan`, and the operators `**`, `//` and `%`.
Angles are in radians. Chance is in `std/random`, and the least and greatest of a whole
list are `list.min` and `list.max` of `std/list`.

| | |
| --- | --- |
| [`PI`](#pi) | Half a turn in radians: how much longer a circle is than it is wide. |
| [`TAU`](#tau) | A whole turn in radians: 2 * PI. |
| [`E`](#e) | The base of natural logarithms. |
| [`SQRT2`](#sqrt2) | The square root of 2. |
| [`LN2`](#ln2) | The natural logarithm of 2. |
| [`LN10`](#ln10) | The natural logarithm of 10. |
| [`min`](#min) | The smaller of two. |
| [`max`](#max) | The greater of two. |
| [`clamp`](#clamp) | `x`, but not less than `lo` and not more than `hi`. |
| [`sign`](#sign) | -1 for a number below 0, 1 for one above, and 0 for 0. |
| [`lerp`](#lerp) | The number that is as far between `a` and `b` as `t` says: `a` for 0, `b` for 1. |
| [`approx_eq`](#approx_eq) | Are two numbers as good as equal, no further apart than `eps`? |
| [`gcd`](#gcd) | The greatest number that divides both. |
| [`lcm`](#lcm) | The smallest number that both divide. |
| [`is_prime`](#is_prime) | Is it a prime number? |
| [`factorial`](#factorial) | `1 * 2 * ... * n`. |
| [`deg_to_rad`](#deg_to_rad) | Radians for degrees. |
| [`rad_to_deg`](#rad_to_deg) | Degrees for radians. |
| [`hypot`](#hypot) | How far the point (x, y) is from (0, 0): the long side of a triangle. |
| [`exp`](#exp) | `e` to the power of `x`. |
| [`log2`](#log2) | To what power 2 has to be raised to give `x`. |
| [`log10`](#log10) | To what power 10 has to be raised to give `x`. |
| [`atan`](#atan) | The angle whose tangent is `x`, from -PI/2 to PI/2. |
| [`atan2`](#atan2) | The angle of the point (x, y), from -PI to PI. |
| [`asin`](#asin) | The angle whose sine is `x`, from -PI/2 to PI/2. |
| [`acos`](#acos) | The angle whose cosine is `x`, from 0 to PI. |
| [`mean`](#mean) | The average of a list of numbers. |
| [`median`](#median) | The number in the middle when they are sorted, or the average of the two there. |
| [`variance`](#variance) | How far numbers are spread: the average of the squares of how far each is from the mean. |
| [`stddev`](#stddev) | The square root of the variance, which is in the same unit as the numbers. |
| [`make_rng`](#make_rng) | Numbers that look like chance and are the same each time for the same `seed`. |

## PI

```omg
math.PI
```

Half a turn in radians: how much longer a circle is than it is wide.

## TAU

```omg
math.TAU
```

A whole turn in radians: 2 * PI.

## E

```omg
math.E
```

The base of natural logarithms.

## SQRT2

```omg
math.SQRT2
```

The square root of 2.

## LN2

```omg
math.LN2
```

The natural logarithm of 2.

## LN10

```omg
math.LN10
```

The natural logarithm of 10.

## min

```omg
math.min(a, b)
```

The smaller of two.

```omg
math.min(3, 2)                             # 2
```

## max

```omg
math.max(a, b)
```

The greater of two.

```omg
math.max(3, 2.5)                           # 3
```

## clamp

```omg
math.clamp(x: Int | Float, lo: Int | Float, hi: Int | Float): Int | Float
```

`x`, but not less than `lo` and not more than `hi`.

```omg
math.clamp(12, 0, 10)                      # 10
math.clamp(-3, 0, 10)                      # 0
math.clamp(1, 10, 0)                       # ValueError
```

## sign

```omg
math.sign(x: Int | Float): Int
```

-1 for a number below 0, 1 for one above, and 0 for 0.

```omg
math.sign(-2.5)                            # -1
```

## lerp

```omg
math.lerp(a: Int | Float, b: Int | Float, t: Int | Float): Int | Float
```

The number that is as far between `a` and `b` as `t` says: `a` for 0, `b` for 1.

```omg
math.lerp(10, 20, 0.25)                    # 12.5
```

## approx_eq

```omg
math.approx_eq(a: Int | Float, b: Int | Float, eps: Int | Float := 0.000000001): Bool
```

Are two numbers as good as equal, no further apart than `eps`? For numbers with a
fraction, whose last digit is seldom exact.

```omg
0.1 + 0.2 == 0.3                           # false
math.approx_eq(0.1 + 0.2, 0.3)             # true
```

## gcd

```omg
math.gcd(a: Int, b: Int): Int
```

The greatest number that divides both.

```omg
math.gcd(12, 18)                           # 6
```

## lcm

```omg
math.lcm(a: Int, b: Int): Int
```

The smallest number that both divide.

```omg
math.lcm(4, 6)                             # 12
```

## is_prime

```omg
math.is_prime(n: Int): Bool
```

Is it a prime number?

```omg
math.is_prime(97)                          # true
math.is_prime(1)                           # false
```

## factorial

```omg
math.factorial(n: Int): Int
```

`1 * 2 * ... * n`. A ValueError above 20, where an Int is too small for it.

```omg
math.factorial(5)                          # 120
math.factorial(21)                         # ValueError
```

## deg_to_rad

```omg
math.deg_to_rad(d: Int | Float): Float
```

Radians for degrees.

```omg
math.deg_to_rad(180) == math.PI            # true
```

## rad_to_deg

```omg
math.rad_to_deg(r: Int | Float): Float
```

Degrees for radians.

```omg
math.rad_to_deg(math.PI)                   # 180.0
```

## hypot

```omg
math.hypot(x: Int | Float, y: Int | Float): Float
```

How far the point (x, y) is from (0, 0): the long side of a triangle.

```omg
math.hypot(3, 4)                           # 5.0
```

## exp

```omg
math.exp(x: Int | Float): Float
```

`e` to the power of `x`.

```omg
math.exp(0)                                # 1.0
```

## log2

```omg
math.log2(x: Int | Float): Float
```

To what power 2 has to be raised to give `x`.

```omg
math.log2(1024)                            # 10.0
math.log2(0)                               # ValueError
```

## log10

```omg
math.log10(x: Int | Float): Float
```

To what power 10 has to be raised to give `x`.

```omg
math.log10(1000)                           # 3.0
```

## atan

```omg
math.atan(x: Int | Float): Float
```

The angle whose tangent is `x`, from -PI/2 to PI/2.

```omg
math.atan(1) == math.PI / 4                # true
```

## atan2

```omg
math.atan2(y: Int | Float, x: Int | Float): Float
```

The angle of the point (x, y), from -PI to PI. `y` comes first. A `y` of -0.0 is just
below the x axis, an `x` of -0.0 just left of the y axis.

```omg
math.atan2(1, 0) == math.PI / 2            # true
```

## asin

```omg
math.asin(x: Int | Float): Float
```

The angle whose sine is `x`, from -PI/2 to PI/2.

```omg
math.asin(1) == math.PI / 2                # true
math.asin(2)                               # ValueError
```

## acos

```omg
math.acos(x: Int | Float): Float
```

The angle whose cosine is `x`, from 0 to PI.

```omg
math.acos(1)                               # 0.0
```

## mean

```omg
math.mean(xs: List): Float
```

The average of a list of numbers.

```omg
math.mean([1, 2, 6])                       # 3.0
math.mean([])                              # ValueError
```

## median

```omg
math.median(xs: List): Float
```

The number in the middle when they are sorted, or the average of the two there.

```omg
math.median([9, 1, 2])                     # 2.0
```

## variance

```omg
math.variance(xs: List): Float
```

How far numbers are spread: the average of the squares of how far each is from the mean.

```omg
math.variance([2, 4, 4, 4, 5, 5, 7, 9])    # 4.0
```

## stddev

```omg
math.stddev(xs: List): Float
```

The square root of the variance, which is in the same unit as the numbers.

```omg
math.stddev([2, 4, 4, 4, 5, 5, 7, 9])      # 2.0
```

## make_rng

```omg
math.make_rng(seed: Int): Dict
```

Numbers that look like chance and are the same each time for the same `seed`. They are
not for passwords and keys: who has seen some can work out the next. This is
what `random.Source(seed)` of `std/random` is made with, which has more and is easier to
use. It gives a dict with these procs:

- `next()`: a whole number from 0 to 4294967295
- `float01()`: a number from 0 to 1, but never 1
- `int_range(lo, hi)`: a whole number from `lo` on, and less than `hi`
- `choice(xs)`: one item of a list
- `shuffle(xs)`: a new list with the items in another order

An example:

```omg
alloc a := math.make_rng(1)
alloc b := math.make_rng(1)
a.next() == b.next()                       # true
```
