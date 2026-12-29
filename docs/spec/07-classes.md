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
