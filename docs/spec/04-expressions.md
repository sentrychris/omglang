# 4. Expressions

What binds tighter than what is in [the grammar](grammar.md#expressions), from the loosest to the tightest.

## The order in which things are worked out

**[expressions.order]** What stands further left is worked out first: operands, the items of a list, the keys and values of a dict, the parts of an f-string and of `x[a:b:c]`. Each operand is
worked out once, and what it gave does not change when a later one changes the variable that it came from.

```omg
;;;omg
alloc said := []
proc at(name, value) {
    append(said, name)
    return value
}
emit at("a", 1) + at("b", 2) * at("c", 3)
emit [at("d", 1), {k: at("e", 2)}, f"{at("f", 3)}{at("g", 4)}"]
emit list_join(said, "")
alloc x := 1
proc set(v) {
    x := v
    return v
}
emit [x, set(5), x]
```

```output
7
[1, {k: 2}, "34"]
abcdefg
[1, 5, 5]
```

**[expressions.order-calls]** In a call the thing that is called comes first, then the values that it gets. Only a method is looked up after them: `d.name(x)` works out `d`, then `x`, then
looks for `name`. Whether it can be called with these values is seen last.

```omg
;;;omg
proc told(v) {
    emit v
    return v
}
alloc d := {}
try { d.nope(told("the value")) } except err: KeyError { emit "no such method" }
alloc nothing := none
nothing(told("another"))        # TypeError
```

```output
the value
no such method
another
```

## Numbers

**[expressions.arithmetic]** `+`, `-` and `*` give an Int for two Ints and a Float if one of the two is a Float. `/` always gives a Float. For Floats all of them give the Float that is nearest to the
exact result, from the middle the even one, as IEEE 754 has it.

```omg
;;;omg
emit [7 + 2, 7 - 2.0, 7 * 2, 7 / 2, 6 / 2]      # [9, 5.0, 14, 3.5, 3.0]
```

**[expressions.floor]** `a // b` is the greatest whole number that is not greater than the quotient, and `a % b` is what is left of `a`, with the sign of `b`. For Ints both are Ints, otherwise
Floats. They are exact for Floats too.

```omg
;;;omg
emit [7 // 2, -7 // 2, 7 // -2, -7 % 3, 7 % -3]         # [3, -4, -4, 2, -2]
emit [7.5 // 2, -7.5 % 2, 1 // 0.1, 1 % 0.1]            # [3.0, 0.5, 9.0, 0.09999999999999995]
```

**[expressions.percent]** Values get into a text by standing in it, in an f-string. `%` between a text that is written out and has a `%` in it, and anything else, is a SyntaxError, unless a class
of the program has a method `__rmod__`.

```omg
;;;omg
alloc name := "Ada"
emit f"Hello {name}"            # Hello Ada
```

```omg
;;;omg
alloc name := "Ada"
emit "Hello %s" % name          # SyntaxError
```

**[expressions.zero]** `/`, `//` and `%` by zero are a ZeroDivisionError, for Floats too.

```omg
;;;omg
emit 1.0 / 0.0                  # ZeroDivisionError
```

**[expressions.power]** `a ** b` is an Int for an Int and an Int that is not less than 0, otherwise a Float. It is the same as `pow(a, b)`. What is too large is `inf`. 0 to a power below 0 is a ZeroDivisionError, and a number below 0 to a power that is not whole a ValueError. It binds from right to left and tighter than a sign in front of it.

```omg
;;;omg
emit [2 ** 10, 2 ** -1, 9.0 ** 0.5]     # [1024, 0.5, 3.0]
emit [2 ** 3 ** 2, -2 ** 2, 2 ** -2]    # [512, -4, 0.25]
emit (-8) ** 0.5                        # ValueError
```

**[expressions.overflow]** When the result of `+`, `-`, `*`, `//`, `**` or a sign for Ints does not fit into 64 bits, it is a ValueError. Nothing becomes a Float by itself.

```omg
;;;omg
alloc least := -9223372036854775807 - 1
proc fails(f) {
    try { f() } except _: ValueError { return true }
    return false
}
emit [fails(proc() { return least - 1 }), fails(proc() { return -least }), fails(proc() { return least // -1 }), fails(proc() { return 10 ** 19 })]
emit least % -1
```

```output
[true, true, true, true]
0
```

**[expressions.bits]** `&`, `|`, `^`, `~`, `<<` and `>>` work on the 64 bits of Ints, with the sign as in two's complement. `<<` drops what goes out at the top, `>>` keeps the sign. A shift by less than 0 or more than 63 is a ValueError, and
a Float a TypeError.

```omg
;;;omg
emit [6 & 3, 6 | 3, 6 ^ 3, ~0]  # [2, 7, 5, -1]
emit [1 << 63, -8 >> 1, 3 << 62]        # [-9223372036854775808, -4, -4611686018427387904]
emit 1 << 64                    # ValueError
```

**[expressions.numbers]** For these operators a Bool counts as 1 or 0. Everything else that is no number is a TypeError, also a String with a number in it: `int(x)` and `float(x)` make one of it. `+` with a String [joins](#texts-lists-and-dicts).

```omg
;;;omg
emit [true + 1, "5" + 2, int("5") - 2]  # [2, "52", 3]
emit "5" - 2                    # TypeError
```

**[expressions.plus]** `+x` is `x * 1`: a number is what it is, and a Bool 1 or 0.

```omg
;;;omg
emit [+5, +-2.5, +true]         # [5, -2.5, 1]
emit +"5"                       # TypeError
```

## Texts, lists and dicts

**[expressions.join]** `+` with a String on one side joins the [texts](02-values.md) of both.

```omg
;;;omg
emit "a" + 1 + [2]              # a1[2]
emit 1 + 2 + "a"                # 3a
```

**[expressions.lists]** `+` for two Lists is a new List with the items of both, a byte list if both are one. For a Dict, `none` or a Proc without a String on the other side `+` is a TypeError.

```omg
;;;omg
emit [1] + [2, "x"]             # [1, 2, "x"]
emit {a: 1} + {b: 2}            # TypeError
```

**[expressions.list]** `[a, b]` is a new List each time that it is worked out. `*x` in it puts in the items of a List or a range, one by one; anything else behind `*` is a TypeError.

```omg
;;;omg
alloc xs := [1, 2]
emit [0, *xs, *5..7]            # [0, 1, 2, 5, 6]
emit [*"ab"]                    # TypeError
```

**[expressions.dict]** `{key: value}` is a new Dict each time. A key is a name or a word of the language, which stand for their own text, a String, or `[e]`: `e` is worked out before the value, and is the key as in `d[e] := value`. The same key again gives its entry the later value. `**x` in it puts in the
entries of a Dict; anything else behind `**` is a TypeError.

```omg
;;;omg
alloc name := "x"
alloc d := {name: 1, "two words": 2}
emit {**d, name: 3, more: 4}    # {name: 3, "two words": 2, more: 4}
emit {if: 1, none: 2}["if"]     # 1
emit {[name]: 1, [name + "y"]: 2, [7]: 3}       # {x: 1, xy: 2, "7": 3}
```

**[expressions.comprehension]** `[e for x in y if c]` is a List of `e` for each turn of [`for x in y`](05-statements.md) in which `c` is true, and `{k: v for x in y if c}` a Dict. In each turn `c` comes
first, then `k` and `v`. `k` is worked out as it stands: `[k]` there is a List. `if c` may be left out.

```omg
;;;omg
emit [n * n for n in 1..6 if n % 2 == 1]        # [1, 9, 25]
emit {k + "!": v for k, v in {a: 1, b: 2}}      # {"a!": 1, "b!": 2}
emit [a + b for [a, b] in [[1, 2], [3, 4]]]     # [3, 7]
```

**[expressions.range]** `a..b` is the Ints from `a` to below `b`, and `a..=b` to `b` with it. It is empty when there are none. As a value it is a List; behind `in` no List is made. Both ends have to be
Ints, or it is a TypeError.

```omg
;;;omg
emit [1..4, 1..=4, 4..1]        # [[1, 2, 3], [1, 2, 3, 4], []]
emit 1000000000000 in 0..=9223372036854775807   # true
emit 1..2.5                     # TypeError
```

## Items and parts

**[expressions.index]** `x[i]` is an item of a List or a character of a String. `i` counts from 0, and a negative one from the end. One that is not there is an IndexError, one that is no Int a TypeError.

```omg
;;;omg
alloc xs := [10, 20, 30]
emit [xs[0], xs[-1], "abc"[1]]  # [10, 30, "b"]
emit xs[3]                      # IndexError
```

**[expressions.key]** `d[k]` is the value of a Dict under a key, and `d.name` the same as `d["name"]`. One that is not there is a KeyError. What is neither a List, a String nor a Dict has nothing in it: a TypeError.

```omg
;;;omg
alloc d := {name: "Ada"}
emit [d["name"], d.name]        # ["Ada", "Ada"]
emit d.age                      # KeyError
```

**[expressions.part]** `x[a:b]` is a new List or String with what stands from place `a` to before `b`, and `x[a:b:s]` with every `s`th of it, backwards if `s` is less than 0. Each may be left out. What lies
outside is cut off and is no error. A step of 0 is a ValueError, and what is no Int a TypeError, but for `none`, which is the same as nothing. A part of a byte list is one.

```omg
;;;omg
alloc xs := [0, 1, 2, 3, 4, 5]
emit [xs[2:4], xs[:2], xs[-2:], xs[4:2], xs[3:99]]      # [[2, 3], [0, 1], [4, 5], [], [3, 4, 5]]
emit [xs[::2], xs[::-1], xs[4:1:-2], "hello"[1:3]]      # [[0, 2, 4], [5, 4, 3, 2, 1, 0], [4, 2], "el"]
emit xs[::0]                    # ValueError
```

## Conditions

**[expressions.logic]** `a and b` works out `b` only if `a` [counts as true](02-values.md), and `a or b` only if it does not. They and `not` always give a Bool. `not` binds looser than a comparison.

```omg
;;;omg
proc never() { panic("not needed") }
emit [0 and never(), 1 or never(), 1 and "x", not 1 == 2]       # [false, true, true, true]
```

**[expressions.choice]** `c ? a : b` is `a` if `c` counts as true and otherwise `b`. Only that one is worked out.

```omg
;;;omg
alloc n := 0
emit n == 0 ? "none" : 100 / n  # none
emit true ? 1 : false ? 2 : 3   # 1
```

**[expressions.compare]** `==`, `!=`, `<`, `<=`, `>`, `>=`, `in` and `is` bind equally, from left to right. So `a < b < c` compares the Bool that `a < b` is with `c`, which is a TypeError.

```omg
;;;omg
emit 1 < 2 == true              # true
emit 1 < 2 < 3                  # TypeError
```

**[expressions.in]** `x in y` says whether a List holds something [equal](02-values.md) to `x`, a Dict the key `x`, a String the String `x`, or a range the number `x`. `not in` is the opposite.
Another kind on the right is a TypeError, and so is something else than a String in a String.

```omg
;;;omg
emit [2.0 in [1, 2], "a" in {a: 1}, "ell" in "hello", 3 not in 0..3]    # [true, true, true, true]
emit 1 in "123"                 # TypeError
```

**[expressions.is]** `x is C` says whether `x` is an object of the class `C` or of one that extends it, and `is not` the opposite. What counts is the class itself, not a copy of it. What stands on the right has to be a class, or it is a TypeError.

```omg
;;;omg
class Animal { }
class Dog extends Animal { }
emit [Dog() is Animal, Animal() is Dog, 5 is Dog, Dog is Animal]        # [true, false, false, false]
emit Dog() is "Dog"             # TypeError
```

**[expressions.absent]** `a ?? b` is `a`, or `b` if that is `none`. `b` is worked out only then. When the last step of `a` is `[key]` or `.name`, what is not there counts as `none`: a key of a Dict, a field of an object, an
index of a List or a String. Everything else that goes wrong in `a` is an error as elsewhere.

```omg
;;;omg
alloc d := {port: 80, off: false}
emit [d.port ?? 1, d.host ?? "here", d.off ?? true, [7][3] ?? 0]        # [80, "here", false, 0]
emit d.a ?? d.b ?? "neither"    # neither
emit d.a.b ?? 1                 # KeyError
```

## Handing on

**[expressions.pipe]** `x |> f` is `f(x)`, and `x |> f(a, b)` is `f(x, a, b)`. This is so in every way, also in the order in which things are worked out.

```omg
;;;omg
proc add(a, b) { return a + b }
emit 3 |> add(4) |> add(5)      # 12
emit [1, 2, 3] |> length        # 3
```

**[expressions.proc]** `proc(a, b) { ... }` in an expression is a [proc](06-procs.md) without a name: a new one each time that it is worked out.

```omg
;;;omg
alloc add := proc(a, b) { return a + b }
emit add(1, 2)                  # 3
```
