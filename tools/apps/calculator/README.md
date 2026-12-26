# OMG Calculator

A calculator that you type into as you would write.

```sh
bin/omg --build tools/apps/calculator/calculator.omg omg-calculator
./omg-calculator                      # the window
./omg-calculator "2(3 + 4)^2"         # 98, without a window
./omg-calculator --digits 50 "sqrt 2" # up to 60 digits
./omg-calculator --exact 1/2 + 1/3    # 5/6
```

- **The answer comes while you type.** Enter puts the sum on the list
  above. The next one goes on with the result when it begins with a sign
  such as `+` or `×`, and can use it as `ans` anywhere.
- **Numbers are exact.** `0.1 + 0.2` is 0.3, `1/3 * 3` is 1, and `2^200`
  is right to the last digit. `=` stands before a number that is exactly
  what it says, `≈` before one that is rounded, and a short fraction is
  shown under it.
- **Earlier sums** come back with the arrows up and down, or with two
  clicks. The right mouse button copies them, uses their results or
  removes them.
- **Three sets of keys** (Ctrl+1, Ctrl+2, Ctrl+3): simple, functions, and
  one for programmers, which also shows the result to the bases 16, 8
  and 2. All that the keys do can be typed too.
- Ctrl+C copies the result, or what is selected. Ctrl+L empties the list,
  F1 tells what can be typed.

## What can be typed

| | |
| --- | --- |
| `+ - * / ^ ( )` | also `× ÷ − ·`, `**` for a power, `²` and `³` |
| `2(3 + 4)`, `2 pi` | times, where nothing stands between two of them |
| `200 + 10%` | 220. `50%` alone is 0.5 |
| `10 mod 3`, `10 % 3` | what is left over. It has the sign of the second number |
| `5!` | factorial |
| `r = 5` | gives a number a name, until the window is closed |
| `ans`, `pi`, `π`, `e` | the last result, and two numbers that are never exact |
| `sqrt √ cbrt root(27, 3)` | roots |
| `sin cos tan asin acos atan` | in degrees or in radians |
| `ln log log2 log(8, 2) exp` | logarithms: to the bases e, 10, 2 and any |
| `abs floor ceil round(x, 2) min max` | |
| `gcd lcm ncr npr` | dividing and counting |
| `0xff 0b1010 0o17` | numbers to the bases 16, 2 and 8 |
| `and or xor not << >>` | for whole numbers of up to 64 bits. `not` and negative numbers go as in OMG: `not 5` is -6 |

In a language that writes numbers with a comma, such as German, French or
Russian, the calculator does too: `1,5 + 1` is `2,5`, and a `;` stands
between the numbers for a function: `root(27; 3)`. `1.234.567` is then
read with dots between groups of digits, and `1.5` still as one and a
half; about `1.234`, which can be both, it asks. Sums given as arguments
are always written with a point.

A function of one number needs no brackets: `sin 30 + 1` is 1.5. Brackets
that are still open at the end are closed there. `^` comes before a minus
sign, so `-2^2` is -4, and goes from the right: `2^3^2` is 2^9.

## How it works

[`number.omg`](number.omg) keeps every number as a fraction of two whole
numbers of any size ([`tools/lib/big.omg`](../../lib/big.omg)). What
cannot be a fraction, such as a root or a sine, is worked out to more
than 60 digits, kept with 60, and from then on marked as not exact. Where
such a result is a plain number after all, as `sqrt 16`, `sin 30` or
`log 1000`, it is exact again.

[`sums.omg`](sums.omg) reads a sum and works it out in one go.
[`pages.omg`](pages.omg) is the window, and [`calculator.omg`](calculator.omg)
starts it. [`keep.omg`](keep.omg) remembers which keys were shown and how
angles are measured, in `~/.local/state/omg/calculator.json`
(`OMG_CALCULATOR_STATE` names another file). The sums are not kept.

## Limits

- No complex numbers: `sqrt -1` is told to have no answer.
- Numbers may have 5,000 digits, before and behind the point together.
  A sum that takes more than ten seconds is given up.
- No graphs, no units and no currencies.
- Building it through C gives a program that cannot open a window yet;
  sums as arguments work there.

The tests are in [`tests/calculator/`](../../../tests/calculator/README.md).
