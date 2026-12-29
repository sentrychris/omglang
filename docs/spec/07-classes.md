# 7. Classes

**[classes.class]** `class C { }` declares a class: a value under the name `C`. `C(a, b)` makes an object of it.

```omg
;;;omg
class Dog {
    alloc legs := 4
    proc init(name) { self.name := name }
    proc speak() { return self.name + " barks" }
}
alloc rex := Dog("Rex")
emit [rex.name, rex.legs, rex.speak()]  # [Rex, 4, Rex barks]
```

**[classes.members]** In a class stand fields, `alloc x := e`, methods, `proc f() { }`, and both with `static` in front. Two members of one class cannot have the same name, but a static one and another may: a SyntaxError.

```omg
;;;omg
class C {
    alloc x := 1
    proc x() { return 2 }       # SyntaxError
}
```

**[classes.typed-fields]** A field can have a [type](08-types.md), `alloc x: Int := 1`. Everything that is stored into it is tested, wherever that happens: in a method, from outside, by an index, in a copy `{**p, x: e}`, or when a Dict is given its class. What does not fit is a TypeError, and the object keeps what it had.

```omg
;;;omg
class Dog { alloc legs: Int := 4 }
alloc rex := Dog()
try { rex["legs"] := "four" } except e: TypeError { emit rex.legs }     # 4
emit {**rex, legs: 3}.legs      # 3
rex.legs := none                # TypeError
```

**[classes.typed-empty]** A field with a type may go without a value. It is not there until something is stored.

```omg
;;;omg
class Node { alloc next: Node? }
alloc n := Node()
emit has_key(n, "next")         # false
n.next := Node()
n.next.next                     # KeyError
```

**[classes.typed-parent]** The type holds for the objects of classes that extend this one. When such a class writes a type for the same field, a value has to fit both.

```omg
;;;omg
class A { alloc x: Int | Float := 1 }
class B extends A { alloc x: Int | String := 2 }
alloc b := B()
b.x := 3
try { b.x := "three" } except e: TypeError { emit b.x }                 # 3
b.x := 0.5                      # TypeError
```

**[classes.typed-kept]** An object whose class has types for fields keeps its class: `dict_delete(o, "__class__")` is a TypeError, and `o.__class__ := C` too, unless `C` extends the class that it has.

```omg
;;;omg
class Dog { alloc legs: Int := 4 }
class Puppy extends Dog { }
class Cat { }
alloc rex := Dog()
rex.__class__ := Puppy
emit rex is Puppy               # true
rex.__class__ := Cat            # TypeError
```

**[classes.make]** When an object is made, the values for `init` are worked out first. Then the object gets its fields: for each `alloc` the expression is worked out anew, those of the class that is extended first, each class from top to bottom. Then `init` runs with the values. What `init`
returns is dropped.

```omg
;;;omg
proc told(what, v) {
    emit what
    return v
}
class A {
    alloc one := told("field one", 1)
    proc init(v) { emit "init" }
}
class B extends A { alloc two := told("field two", self.one + 1) }
emit B(told("value", 0)).two
```

```output
value
field one
field two
init
2
```

**[classes.init]** A class without `init` has that of the class it extends. When there is none at all, `C()` takes no values.

```omg
;;;omg
class A { proc init(n) { self.n := n } }
class B extends A { }
emit B(7).n                     # 7
class Empty { }
Empty(1)                        # TypeError
```

**[classes.self]** `self` in a method, a static one left out, and in the value of a field is the object. It is no parameter that is written down, cannot be given another value, and in a nested proc it is still the object. Outside of a class it is a
SyntaxError.

```omg
;;;omg
class Counter {
    alloc n := 0
    proc adder() { return proc(k) { self.n += k } }
}
alloc c := Counter()
c.adder()(5)
emit c.n                        # 5
```

```omg
;;;omg
emit self                       # SyntaxError
```

**[classes.object]** An object is a Dict that holds its fields and, under `__class__`, its class. What holds for Dicts holds for it: fields can be added, `dict_keys` and `for` see the fields, and two are [equal](02-values.md) when the class and the fields are.

```omg
;;;omg
class P { proc init(x) { self.x := x } }
alloc p := P(1)
p.colour := "red"
emit [p == P(1), P(1) == P(1), p["colour"], has_key(p, "x")]    # [false, true, red, true]
emit dict_keys(p)               # [__class__, x, colour]
```

**[classes.methods]** `x.name` is the field of this name, and if there is none the method of the class, or of the nearest class above that has one. A method taken so keeps its object. The methods are not among the keys of an object.

```omg
;;;omg
class Dog {
    proc init(name) { self.name := name }
    proc speak() { return self.name }
}
alloc rex := Dog("Rex")
alloc speak := rex.speak
emit speak()                    # Rex
rex.speak := proc() { return "a field" }
emit rex.speak()                # a field
emit rex.fly()                  # KeyError
```

**[classes.extends]** `class C extends E { }` takes over what the class `E` has. `E` may be an expression, which is worked out when the declaration is reached; what is no class is a TypeError. What `C` declares under a name comes before what is taken over, also a field before a method and the other way
round.

```omg
;;;omg
class Animal {
    proc name() { return "animal" }
    proc tell() { return "a " + self.name() }
}
class Dog extends Animal { proc name() { return "dog" } }
emit [Animal().tell(), Dog().tell()]    # [a animal, a dog]
class No extends 5 { }          # TypeError
```

**[classes.super]** `super.f(x)` calls the method `f` as the class that is extended has it, for the same object. When it has none it is a KeyError. Outside of a method, and in a class that extends none, `super` is an error.

```omg
;;;omg
class A { proc f() { return "A" } }
class B extends A { proc f() { return "B" + super.f() } }
class C extends B { proc f() { return "C" + super.f() } }
emit C().f()                    # CBA
```

**[classes.static]** A `static` field or method belongs to the class and not to its objects: `C.x`, `C.f()`. Its value is worked out once, when the declaration is reached. A class that extends another gets the methods, and the fields with the values that they have at that moment;
changes later on are not shared.

```omg
;;;omg
class A {
    static alloc made := 0
    static proc one() { return 1 }
}
A.made := 5
class B extends A { }
A.made := 6
emit [B.one(), B.made, A.made]  # [1, 5, 6]
```

**[classes.call]** An object of a class with a method `__call__` can be called: `x(a)` is `x.__call__(a)`.

```omg
;;;omg
class Times {
    proc init(k) { self.k := k }
    proc __call__(x) { return self.k * x }
}
alloc triple := Times(3)
emit [triple(1), 2 |> triple]   # [3, 6]
```

**[classes.local]** A class can be declared in a proc. Each time that the declaration is reached it is another class, and it holds the variables around it.

```omg
;;;omg
proc make(n) {
    class Local { proc get() { return n } }
    return Local
}
alloc One := make(1)
alloc Two := make(2)
emit [One().get(), Two().get(), One() is Two]   # [1, 2, false]
```

## Operators

**[classes.operators]** A class can say what operators do with its objects, with methods of these names. An operator works out both values first, as [always](04-expressions.md), and then asks the class. A field with such a name says nothing.

| Method | Is asked by |
| ------ | ----------- |
| `__add__(b)` `__sub__` `__mul__` `__truediv__` `__floordiv__` `__mod__` `__pow__` | `a + b`, `-`, `*`, `/`, `//`, `%`, `**` |
| `__and__(b)` `__or__` `__xor__` `__lshift__` `__rshift__` | `a & b`, `\|`, `^`, `<<`, `>>` |
| `__radd__(a)` and so on, with an `r` in front of each of these twelve | the same, when the object is on the right and the value on the left has no method for it |
| `__neg__()` `__invert__()` | `-a`, `~a` |
| `__eq__(b)` | `==`, `!=` |
| `__cmp__(b)` | `<`, `<=`, `>`, `>=`, and `==` for objects of related classes |
| `__str__()` | whatever shows a value or makes a text of it |
| `__len__()` | `length(a)` |
| `__getitem__(key)` `__setitem__(key, value)` | `a[key]`, `a[key] := value` |
| `__contains__(x)` | `x in a` |
| `__iter__()` | `for x in a`, comprehensions, `[*a]`, and `x in a` without `__contains__` |

```omg
;;;omg
class Money {
    proc init(cents) { self.cents := cents }
    proc __add__(other) { return Money(self.cents + other.cents) }
    proc __mul__(times) { return Money(self.cents * times) }
    proc __rmul__(times) { return self * times }
    proc __str__() { return f"{self.cents / 100:.2f} EUR" }
}
emit 3 * Money(250) + Money(1)  # 7.51 EUR
emit Money(1) - Money(1)        # TypeError
```

**[classes.op-names]** Another method whose name begins and ends with `__` is a SyntaxError, and so is one of these that is static or takes another number of values.

```omg
;;;omg
class A { proc __plus__(b) { return b } }       # SyntaxError
```

**[classes.op-equal]** `a == b` asks the object on the left for `__eq__`, then the one on the right. When neither has it, `__cmp__` is asked, but only when one of the two classes is the other or extends it. Otherwise two objects are equal as [Dicts](02-values.md) are. An object is equal to itself and never to `none`, and nobody is asked for that. `match`, `x in list` and values in Lists and Dicts that are compared ask in the same way.

```omg
;;;omg
class Name {
    proc init(s) { self.s := s }
    proc __eq__(other) { return self.s == (type_of(other) == 4 ? other : other.s) }
}
alloc ada := Name("Ada")
emit [ada == "Ada", "Ada" == ada, ada != Name("Ada"), ada in ["Bob", "Ada"], [ada] == ["Ada"], ada == none]
class Size {
    proc init(n) { self.n := n }
    proc __cmp__(other) { return self.n - other.n }
}
emit [Size(1) == Size(1), Size(1) == 1, Size(1) == "x"]
```

```output
[true, true, false, true, true, false]
[true, false, false]
```

**[classes.op-order]** `__cmp__` gives a number that is below 0 when the object comes first, 0 when both are the same and above 0 when the other one comes first, or `none` when neither holds: then `<`, `<=`, `>` and `>=` are all false.

```omg
;;;omg
class Size {
    proc init(n) { self.n := n }
    proc __cmp__(other) { return other.n == none or self.n == none ? none : self.n - other.n }
}
emit [Size(1) < Size(2), Size(2) <= Size(1), Size(none) < Size(1), Size(none) >= Size(1)]       # [true, false, false, false]
```

**[classes.op-text]** `__str__` is asked wherever a text is made of an object: by `emit`, `+` with a String, f-strings, `raise`, for an item of a List that is shown and for the key of a Dict. A String on one side of `+` always makes a text, whatever `__add__` says.

```omg
;;;omg
class Name {
    proc init(s) { self.s := s }
    proc __str__() { return "~" + self.s }
    proc __add__(other) { return "never" }
}
alloc ada := Name("Ada")
alloc d := {}
d[ada] := 1
emit [ada, "is " + ada, f"{ada:>6}", d]
```

```output
[~Ada, is ~Ada,   ~Ada, {~Ada: 1}]
```

**[classes.op-items]** `a.name` is always a field or a method. `a["name"]` is one too, unless the class has `__getitem__`. In `a[key] ?? b` a KeyError and an IndexError of `__getitem__` mean that nothing is there.

```omg
;;;omg
class Row {
    proc init() { self.cells := {} }
    proc __len__() { return 10 }
    proc __getitem__(i) { if i > 9 { raise("IndexError", "" + i) } return self.cells[i] ?? 0 }
    proc __setitem__(i, v) { self.cells[i] := v }
    proc __contains__(v) { return v < 100 }
}
alloc r := Row()
r[3] := 7
r[3] += 1
emit [length(r), r[3], r[4], r[12] ?? "none", 5 in r]           # [10, 8, 0, none, true]
```

**[classes.op-for]** `__iter__` gives something that `for` can go through.

```omg
;;;omg
class Pair {
    proc init(a, b) { self.a := a self.b := b }
    proc __iter__() { return [self.a, self.b] }
}
for x in Pair(1, 2) { emit x }
emit [[*Pair(1, 2)], [x * 2 for x in Pair(1, 2)], 2 in Pair(1, 2)]
```

```output
1
2
[[1, 2], [2, 4], true]
```

**[classes.op-gives]** What such a method gives has to fit: a Bool from `__eq__` and `__contains__`, a number or `none` from `__cmp__`, a String from `__str__`, an Int from `__len__`. Anything else is a TypeError, and a length below 0 a ValueError. An error in the method goes out of the operator unchanged.

```omg
;;;omg
class A { proc __len__() { return "long" } }
emit length(A())                # TypeError
```

**[classes.op-not]** Nobody is asked for slices, destructuring, whether an object counts as true (it always does), `x in a..b` and `list_join`.

```omg
;;;omg
class Empty {
    proc __len__() { return 0 }
    proc __iter__() { return [] }
}
emit Empty() ? "true" : "false"         # true
```
