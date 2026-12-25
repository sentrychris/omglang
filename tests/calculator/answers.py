#!/usr/bin/env python3
"""Writes answers.txt: sums, and what they come to according to Python.

    pip install mpmath
    python3 tests/calculator/answers.py > tests/calculator/answers.txt

Each line is a sum in the calculator's own words, a tab, and the answer.
The first part is about how sums are read: trees made at random, written
with as few brackets as the rules allow, and worked out exactly with
fractions. The answers are "numerator/denominator". The second part is
about functions: 45 digits from mpmath, which works with 200 here.
"""

import math
import random
from fractions import Fraction

import mpmath
from mpmath import mpf

mpmath.mp.dps = 200
rng = random.Random(20261225)

# How tightly a sum holds together: + and - 1, * and / 2, a minus sign 3,
# powers 4, "!" and "%" 5, a number 6.


def number():
    if rng.random() < 0.6:
        n = rng.randint(0, 20)
        return str(n), Fraction(n), 6
    a, b = rng.randint(0, 99), rng.randint(0, 99)
    return f"{a}.{b:02d}", Fraction(a * 100 + b, 100), 6


def held(part, least):
    text, _, tight = part
    return text if tight >= least else f"({text})"


def tree(deep):
    if deep == 0 or rng.random() < 0.15:
        return number()
    kind = rng.choice("++--**//~^!%mji")
    a = tree(deep - 1)
    if kind == "~":
        return "-" + held(a, 3), -a[1], 3
    if kind == "!":
        n = rng.randint(0, 9)
        return f"{n}!", Fraction(math.factorial(n)), 5
    if kind == "%":
        return held(a, 5) + "%", a[1] / 100, 5
    if kind == "^":
        n = rng.randint(-3, 4)
        if a[1] == 0 and n <= 0:
            return a
        # what is raised stands before the sign: (-2)^2, but -2^2 is -4
        return f"{held(a, 5)}^{n}", a[1] ** n, 4
    b = tree(deep - 1)
    if kind in "+-":
        # "x + 10%" means a tenth of x: that has a part of its own below
        right = held(b, 2)
        if right.endswith("%"):
            right = f"({right})"
        space = rng.choice(["", " "])
        value = a[1] + b[1] if kind == "+" else a[1] - b[1]
        return f"{held(a, 1)}{space}{kind}{space}{right}", value, 1
    if kind == "*":
        return f"{held(a, 2)}{rng.choice([' * ', '*', ' × '])}{held(b, 3)}", a[1] * b[1], 2
    if kind == "j":  # nothing between them
        left = held(a, 2)
        if left.endswith("%"):  # "5% (3)" is 5 mod 3
            left = f"({left})"
        return f"{left}({b[0]})", a[1] * b[1], 2
    if b[1] == 0:
        return a
    if kind == "m":
        return f"{held(a, 2)} mod {held(b, 3)}", a[1] - b[1] * math.floor(a[1] / b[1]), 2
    return f"{held(a, 2)}{rng.choice([' / ', '/', ' ÷ '])}{held(b, 3)}", a[1] / b[1], 2


def small(v):
    return len(str(v.numerator)) < 60 and len(str(v.denominator)) < 60


print("# how sums are read")
done = 0
while done < 700:
    text, value, _ = tree(rng.randint(1, 5))
    if len(text) > 90 or not small(value):
        continue
    print(f"{text}\t{value.numerator}/{value.denominator}")
    done += 1
for _ in range(60):
    a, p = number(), rng.randint(0, 150)
    sign = rng.choice("+-")
    value = a[1] * (1 + Fraction(p, 100) * (1 if sign == "+" else -1))
    print(f"{a[0]} {sign} {p}%\t{value.numerator}/{value.denominator}")
for _ in range(60):
    a, b = rng.getrandbits(rng.randint(1, 60)), rng.getrandbits(rng.randint(1, 60))
    by = rng.randint(0, 20)
    for text, value in [
        (f"{a} and {b}", a & b), (f"{hex(a)} or {b}", a | b), (f"{a} xor {bin(b)}", a ^ b),
        (f"not {oct(a)}", ~a), (f"{a} << {by}", a << by), (f"{a} >> {by}", a >> by),
    ]:
        print(f"{text}\t{value}/1")


def some(low, high):
    digits = rng.randint(1, 12)
    return f"{rng.uniform(low, high):.{digits}f}"


def right(name, given, value):
    print(f"{name}({', '.join(given)})\t{mpmath.nstr(value, 45, strip_zeros=False, min_fixed=0, max_fixed=0)}")


RAD = mpmath.pi / 180
print("# functions, with angles in degrees")
for _ in range(25):
    x = some(-1000, 1000)
    right("sin", [x], mpmath.sin(mpf(x) * RAD))
    right("cos", [x], mpmath.cos(mpf(x) * RAD))
    right("tan", [x], mpmath.tan(mpf(x) * RAD))
    y = some(-1, 1)
    right("asin", [y], mpmath.asin(mpf(y)) / RAD)
    right("acos", [y], mpmath.acos(mpf(y)) / RAD)
    z = some(-50, 50)
    right("atan", [z], mpmath.atan(mpf(z)) / RAD)
    right("exp", [z], mpmath.exp(mpf(z)))
    right("cbrt", [z], mpmath.cbrt(abs(mpf(z))) * mpmath.sign(mpf(z)))
    u = f"{rng.uniform(0.1, 10):.9f}e{rng.randint(-30, 30)}"
    right("sqrt", [u], mpmath.sqrt(mpf(u)))
    right("ln", [u], mpmath.log(mpf(u)))
    right("log", [u], mpmath.log10(mpf(u)))
    right("log2", [u], mpmath.log(mpf(u), 2))
    n = str(rng.randint(2, 9))
    v = some(0.001, 100)
    right("root", [v, n], mpmath.root(mpf(v), int(n)))
    right("log", [v, n], mpmath.log(mpf(v), int(n)))
    w = some(-9, 9)
    print(f"{v}^{w}\t{mpmath.nstr(mpf(v) ** mpf(w), 45, min_fixed=0, max_fixed=0)}")
for _ in range(20):
    n, k = rng.randint(0, 90), rng.randint(0, 90)
    right("ncr", [str(n), str(k)], mpf(math.comb(n, k)))
    right("npr", [str(n), str(k)], mpf(math.perm(n, k)))
    right("gcd", [str(n), str(k)], mpf(math.gcd(n, k)))
    right("lcm", [str(n), str(k)], mpf(math.lcm(n, k)))
print(f"pi\t{mpmath.nstr(mpmath.pi, 45)}")
print(f"e\t{mpmath.nstr(mpmath.e, 45)}")
