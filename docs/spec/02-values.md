# 2. Values

## Kinds

**[values.kinds]** Every value is of one of eight kinds: None, Bool, Int, Float, String, List, Dict and Proc. `type_of` tells
them apart by a number from 0 to 7, in this order. A value keeps its kind.

```omg
;;;omg
emit [type_of(v) for v in [none, true, 1, 1.0, "1", [1], {a: 1}, proc() { }]]   # [0, 1, 2, 3, 4, 5, 6, 7]
```

**[values.none]** `none` is the only value of its kind. It stands for something that is not there.

```omg
;;;omg
proc nothing() { }
emit nothing() == none          # true
```

**[values.int]** An Int is a whole number from -9223372036854775808 to 9223372036854775807 (64 bits). What would be outside of that is a ValueError
([expressions.overflow](04-expressions.md)).

```omg
;;;omg
alloc most := 9223372036854775807
emit -most - 1                  # -9223372036854775808
emit most + 1                   # ValueError
```

**[values.float]** A Float is a number with 64 bits as IEEE 754 has it. There are `inf`, `-inf`, `nan` and `-0.0`.

```omg
;;;omg
alloc inf := float("inf")
emit [inf, -inf, inf - inf, -0.0]       # [inf, -inf, nan, -0.0]
emit 0.1 + 0.2 == 0.3           # false
```

**[values.string]** A String is a row of characters, each of them a number of Unicode from 0 to 1114111 (0x10ffff) that is no half of a pair (0xd800 to 0xdfff).
`length`, indexes and parts count characters. A String cannot change.

```omg
;;;omg
alloc word := "né😀"
emit [length(word), word[1], word[-1]]  # [3, "é", "😀"]
word[0] := "m"                  # TypeError
```

**[values.list]** A List holds values of any kinds in an order, and can change. A **byte list** is a List that holds only Ints from 0 to 255, and
takes one byte for each. It comes from `bytes_repeat`, `to_bytes`, `string_bytes` and what reads bytes; `type_of` says 5 for both, and
a type can tell them apart ([types.bytes](08-types.md)).

```omg
;;;omg
alloc xs := [1, "two", [3]]
append(xs, none)
emit length(xs)                 # 4
alloc b := to_bytes([1, 2])
append(b, 255)
emit b                          # [1, 2, 255]
append(b, 256)                  # ValueError
```

**[values.dict]** A Dict holds values under keys, and can change. Keys are Strings, and each is there once. Classes and objects are Dicts too ([chapter 7](07-classes.md)).

```omg
;;;omg
alloc d := {name: "Ada", "birth year": 1815}
d.name := "Ada Lovelace"
emit d                          # {name: "Ada Lovelace", "birth year": 1815}
```

**[values.keys]** A key that is no String is turned into the text that it is [shown as](#how-values-are-shown). Only `none` is no key: no Dict has it, and a store under it is a TypeError.

```omg
;;;omg
alloc d := {}
d[1] := "one"
emit [d["1"], 1 in d, none in d, d[none] ?? "nothing"]          # ["one", true, false, "nothing"]
emit d[1.0] ?? "not there"      # not there
d[none] := 1                    # TypeError
```

**[values.order]** The keys of a Dict are in the order in which they were put in. A new value for a key that is there leaves it in its place, and
one that was deleted and comes again is at the end. That is the order in which `for`, `dict_keys` and everything else sees them.

```omg
;;;omg
alloc d := {b: 1, a: 2, c: 3}
d.b := 10
dict_delete(d, "a")
d.a := 20
emit d                          # {b: 10, c: 3, a: 20}
```

**[values.frozen]** `freeze(d)` gives a Dict with the same keys and values that cannot change: every attempt is a FrozenWriteError. What is in its values can change.

```omg
;;;omg
alloc f := freeze({xs: [1]})
append(f.xs, 2)
emit f                          # {xs: [1, 2]}
f.xs := []                      # FrozenWriteError
```

**[values.proc]** A Proc is something to call that is no Dict: a proc with a name or without one, and the method of an object.

```omg
;;;omg
proc twice(n) { return n * 2 }
alloc f := twice
emit f(4)                       # 8
```

## One value in several places

**[values.shared]** Variables, items of lists and values in dicts hold a List, a Dict or a Proc by reference: giving one to somebody else makes no copy, and what
one changes all see. Nobody can tell whether a None, a Bool, an Int, a Float or a String is shared, since none of these can change.

```omg
;;;omg
alloc a := [1]
alloc b := a
append(b, 2)
emit a                          # [1, 2]
```

**[values.copy]** A part `x[a:b]`, `+` for two lists, `[*x]`, `{**x}` and a comprehension make a new List or Dict. What is in it is not copied.

```omg
;;;omg
alloc a := [[1], 2]
alloc b := a[:]
b[1] := 3
append(b[0], 4)
emit [a, b]                     # [[[1, 4], 2], [[1, 4], 3]]
```

## What counts as true

**[values.true]** Where a condition is asked for, `none`, `false`, `0`, `0.0`, `""`, `[]` and `{}` count as false. Every other value counts as true,
`nan` too.

```omg
;;;omg
emit [x ? 1 : 0 for x in [none, false, 0, 0.0, -0.0, "", [], {}]]       # [0, 0, 0, 0, 0, 0, 0, 0]
emit [x ? 1 : 0 for x in [true, -1, 0.1, float("nan"), "0", " ", [0], {a: 0}]]  # [1, 1, 1, 1, 1, 1, 1, 1]
```

## When two values are equal

**[values.equal]** `==` compares what is in the values. Two of different kinds are never equal, but for an Int and a Float, which are when they are the same
number exactly. `!=` is the opposite of `==`. Neither is ever an error.

```omg
;;;omg
emit [1 == 1.0, 1 == true, 1 == "1", none == false, "" == []]   # [true, false, false, false, false]
emit 9007199254740993 == 9007199254740992.0     # false
```

**[values.equal-nan]** `nan` is equal to nothing, not to itself either. `0.0` and `-0.0` are equal.

```omg
;;;omg
alloc nan := float("nan")
emit [nan == nan, nan != nan, 0.0 == -0.0]      # [false, true, true]
```

**[values.equal-lists]** Two Lists are equal when they are of the same length and their items are, one by one; whether one is a byte list plays no part. Two Dicts are equal when
they have the same keys, in any order, with equal values. Whether one is frozen plays no part. For objects a class can [say something else](07-classes.md#operators).

```omg
;;;omg
emit [1, [2, 3]] == [1.0, [2, 3]]       # true
emit to_bytes([1, 2]) == [1, 2]         # true
emit {a: 1, b: 2} == {b: 2, a: 1}       # true
emit freeze({a: 1}) == {a: 1}           # true
```

**[values.equal-procs]** A Proc is equal to itself and to no other, but two methods are equal when they are the same one of equal objects.

```omg
;;;omg
alloc f := proc() { return 1 }
alloc g := proc() { return 1 }
emit [f == f, f == g]           # [true, false]
```

**[values.equal-cycles]** Lists and Dicts that hold themselves can be compared too, and it ends.

```omg
;;;omg
alloc a := [1]
append(a, a)
emit a == a                     # true
```

## Less and greater

**[values.less]** `<`, `<=`, `>` and `>=` compare two numbers, Int or Float, by their exact values, and two Strings, character by character by their numbers in Unicode;
a String that the other one begins with is less. Anything else is a TypeError.

```omg
;;;omg
emit [2 < 2.5, 9007199254740993 > 9007199254740992.0]   # [true, true]
emit ["Z" < "a", "ab" < "abc", "z" < "é"]               # [true, true, true]
emit true < 2                   # TypeError
```

**[values.less-nan]** With `nan` all four are false.

```omg
;;;omg
alloc nan := float("nan")
emit [nan < 1, nan > 1, nan <= nan, nan >= nan]         # [false, false, false, false]
```

## How values are shown

`emit`, a text joined with `+` or `f"..."`, and a key that is no String take the text of a value:

**[values.text]** `none`, `true` and `false` are these words, an Int its decimal digits with a `-` in front if it is less than 0, and a String itself.

```omg
;;;omg
emit "" + none + true + -5 + "x"        # nonetrue-5x
```

**[values.text-float]** A Float has the fewest digits of which no other Float is nearer. It always has a point or an exponent: digits from `0.0001` to below `1e17`, and outside of that
an exponent with at least two digits.

```omg
;;;omg
emit [1.0, 0.1, 1 / 3, 1e16, 1e17, 0.0001, 0.00001, 1.5e300]
```

```output
[1.0, 0.1, 0.3333333333333333, 10000000000000000.0, 1e+17, 0.0001, 1e-05, 1.5e+300]
```

**[values.text-list]** A List is shown as `[a, b]` and a Dict as `{key: value, key: value}`. What they hold is shown as it is written in a program: a String in quotes, with
`\"`, `\\`, `\n`, `\t` and `\r` for these characters and `\xNN` for the others below 32 and for 127. A key has no quotes when it consists of
the letters `a` to `z` and `A` to `Z`, digits and `_` and begins with no digit. What holds itself is shown as `[...]` or `{...}` where it comes again.

```omg
;;;omg
emit [1, "a b", none, [2.0], {k: "v"}]  # [1, "a b", none, [2.0], {k: "v"}]
emit ["1", "", "a\n\"b\"\x00é"]     # ["1", "", "a\n\"b\"\x00é"]
emit {if: 1, "two words": 2, "1": 3}  # {if: 1, "two words": 2, "1": 3}
alloc a := [1]
append(a, a)
emit a                          # [1, [...]]
```

**[values.text-object]** An object is shown with the name of its class and its fields, unless the class has a [`__str__`](07-classes.md#operators), and a class as `<class P>`.

```omg
;;;omg
class P {
    alloc x := 1
    proc init(y) { self.y := y }
}
emit [P(["a"]), P]              # [P {x: 1, y: ["a"]}, <class P>]
```

**[values.text-proc]** How a Proc is shown is left open.

Not tested: nothing is promised.
