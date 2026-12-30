# 80. A class can say what operators do with its objects

2026-12-29. Accepted; built.

## Context

An object can be called, if its class has a method `__call__`. Nothing else in the language knows
objects: `a + b` raises a TypeError, `==` compares all fields, `emit` shows them, `for` goes through their
names. So a number that is no Int, a point, a set or a table with keys of any kind needs a proc
for each thing that everybody writes with a sign: this repository has 396 procs called `add`, `sub`,
`mul` and the like in 305 files, and 248 called `to_text`, `describe` or `show`. Whoever uses such a thing cannot
hand it to a proc that was written for numbers, or put it into an f-string.

Big integers, decimal numbers and maps with any key are asked for. Built into the language, each would
be a new kind of value, which every test of a kind in every back end would have to know.

## Decision

A class can have methods with these names, which are those of Python. They are asked where an operator meets an object.

| Methods | For |
| ------- | --- |
| `__add__(other)` `__sub__` `__mul__` `__truediv__` `__floordiv__` `__mod__` `__pow__` | `+` `-` `*` `/` `//` `%` `**`, and `pow(a, b)` |
| `__and__(other)` `__or__` `__xor__` `__lshift__` `__rshift__` | `&` `\|` `^` `<<` `>>` |
| `__radd__(other)` and so on, an `r` in front of each of these twelve | the same when only the object on the right has a method for it; `other` is what stands on the left |
| `__neg__()` `__invert__()` | `-a` `~a` |
| `__eq__(other)`, gives a Bool | `==` and `!=`, also in `match`, in `x in list` and for items of lists and dicts that are compared |
| `__cmp__(other)`, gives a number below, at or above 0, or `none` | `<` `<=` `>` `>=`, which are all false for `none`; and `==` between objects of related classes, if there is no `__eq__` |
| `__str__()`, gives a String | wherever a text is made of it: `emit`, `+` with a String, f-strings, `raise`, an item of a list that is shown, a key of a dict |
| `__len__()`, gives an Int that is not below 0 | `length(a)` |
| `__getitem__(key)` `__setitem__(key, value)` | `a[key]` and `a[key] := value` |
| `__contains__(x)`, gives a Bool | `x in a` |
| `__iter__()`, gives something `for` can go through | `for`, comprehensions, `[*a]`, and `x in a` if there is no `__contains__` |

```omg
class Money {
    proc init(cents) { self.cents := cents }
    proc __add__(other) { return Money(self.cents + other.cents) }
    proc __mul__(times) { return Money(self.cents * times) }
    proc __rmul__(times) { return self * times }
    proc __cmp__(other) { return self.cents - other.cents }
    proc __str__() { return f"{self.cents / 100:.2f} EUR" }
}
emit 3 * Money(250) + Money(1)         # 7.51 EUR
```

**Who is asked**

- Only the class, as for `__call__`: a field with such a name, or a key of a dict, means nothing.
  Classes below inherit the methods. An object whose class has none of them does what it did.
- Both operands are worked out first, left to right. Then the object on the left is asked, and the one on the right
  with its `r` method if the left one has none. There is no third try: a method that does not know its operand
  raises an error, or asks for the other way itself with `return other.__radd__(self)`.
- `==` asks the left one for `__eq__`, then `__cmp__`, then the right one. In `x in list` the item is on the left, in
  `match` the subject. **`==` never fails because the other value is of another kind**, and `"x" in prices` must not either. So `__cmp__` is
  asked for it only when the other one is an object of the same class, or of one above or below it; without `__eq__` all others are
  unequal. A number of one's own that is to be equal to an Int has an `__eq__` that says so.
  **An object is equal to itself and never to `none`; nobody is asked for that.** Testing for `none` is what
  programs do all the time.
- **A String on either side of `+` makes a text**, as always. No `__add__` is asked then, only `__str__`.
- An object whose class has no `__str__` is `Money {cents: 250}`, its class and its fields, and a class `<class Money>`. (Before, `emit`
  wrote all that the class is made of as well.)
- `a.name` is always a field or a method. `a["name"]` is too, unless the class has `__getitem__`.
- `a[key] ?? other`: a KeyError or an IndexError of `__getitem__` says that nothing is there, and `none` does. It is asked once.
- Not asked: slices, destructuring, truth (every object is true), `x in a..b`, `list_join` (it joins Strings), and what
  compares two methods taken as values.

**What a method gives** has to be of the kind in the table, otherwise it is a TypeError (a ValueError for a length below
0). An error in a method goes out unchanged; its traceback has the line of the operator and that in the method.

**Another method that begins and ends with `__`** is a SyntaxError which names the nearest one, and so is
one that is static or takes the wrong number of parameters. Otherwise a misspelt one would never be called, and nobody would know.
`a += b` is `a := a + b`; a class cannot tell them apart.

**`same(a, b)`** is a new builtin: are they one and the same list, dict, object or proc? With an `__eq__` that says something else, or
in a method that goes through what holds itself, `==` cannot answer that.

## How

- **The runtimes call no OMG code.** The compiler puts one instruction in front of an operator, `HAS_OBJECT`, which asks whether one of
  the operands is an object, and for a yes a call of a small proc that looks for the method. These procs are written in OMG,
  in `compiler.omg`, and only those that are needed go into the program. So calls, errors, tracebacks and memory are what they
  are for every other proc, on every back end, and a back end has one simple instruction to learn.
- Only operators for which some class of the program has a method are asked about. **Without such a class the bytecode is what it was, byte for byte.**
- With one, `kinds.omg` finds out where an operand can never be an object, and `asks.omg` takes these questions out before
  a back end sees them. What is left costs a look at a kind.
- `omg --check` follows the methods as it does calls, so it knows what `a + b` gives, and says when no class has a method
  for an operator.

## Why not something else

- **New kinds of values for big integers and decimals.** Fast, but a tag costs every test of a kind, and the next
  one who needs a kind of number (fractions, vectors, units) is where we are now.
- **The runtimes call the methods**, where they raise a TypeError today. The first draft. Every place that compares, shows or
  goes through values would have had to cope with a program that changes them meanwhile, or raises an error, four times over.
- **`static proc __add__(a, b)`**, one method for both sides, as in C# and Lua. It needs no `r` methods. But `self` is what
  methods of OMG have, and everybody who knows Python writes `__add__(other)` and would wonder why nothing happens.
- **Six methods for comparing.** They can contradict each other. One number cannot, and `list.sort` takes the same.
- **`NotImplemented`**, Python's way of passing on. A value that nobody may keep, for a case that one line does.
- **`__contains__` for `a[key] ?? other`.** It says for a list whether a value is in it, not whether there is an item with that number.
- **`__bool__`**: `if x` means that there is one. **`__iadd__`**: `a += b` would change other
  holders of `a` for some classes and not for others. **`__getattr__`, `__setattr__`**: a misspelt field would go unnoticed, and
  every access to a field would get slower. **`__hash__`**: keys of dicts are texts. **`__del__`**: `defer`
  ([ADR 85](0085-defer.md)) says when.

## Consequences

- `==` on two objects can run any code, and so can showing a list.
- A program with a method of its own called `__something__` that is not in the table no longer compiles. None in this repository had one.
- An operator that meets an object takes about 1.4 times as long as calling the method by its name (x86-64). Other parts
  of a program with such a class get slower only where it is not known that they have no objects: with one added, six programs of
  `benchmarks/runtime` took between 2% less and 6% more time, and `sort`, which compares whatever it is given, 20% more.
- The conformance corpus has a program for each group of the table, and the fuzzer writes classes with operators and
  compares them with an interpreter that was written from this page by somebody else.
- Big integers, maps with any key and sets with operators can be written in `std/` (ADR 89).
