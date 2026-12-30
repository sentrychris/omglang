# 8. Types

A type behind a parameter, a parameter list or a variable says which values may go there. A program without types means the same as one whose types are all `Any`.

**[types.holds]** A value that does not fit is a TypeError when the parameter gets it, the variable is given it or the proc returns it. The variable then keeps what it had. This holds as long as the variable is there, in nested procs too.

```omg
;;;omg
alloc n: Int := 1
try { n := "two" } except err: TypeError { emit n }     # 1
proc half(x: Int): Int { return x / 2 }
half("4")                       # TypeError
```

**[types.result]** What `return` gives has to fit the type behind the parameter list, and at the end of the block `none` has to.

```omg
;;;omg
proc find(xs: [Int], x: Int): Int? { for i, y in xs { if x == y { return i } } }
emit find([5, 6], 6)            # 1
proc size(x): Int { if x { return 1 } }
size(false)                     # TypeError
```

**[types.kinds]** `None`, `Bool`, `Int`, `Float`, `String`, `List`, `Dict` and `Proc` are the [kinds of values](02-values.md), and `Any` is every value. Nothing is converted: an Int does not fit `Float`, nor a Bool `Int`.

```omg
;;;omg
alloc x: Any := 1
x := "one"
alloc f: Float := 1             # TypeError
```

**[types.bytes]** `Bytes` is a [byte list](02-values.md). It fits `List` too, but no other list fits `Bytes`.

```omg
;;;omg
alloc b: Bytes := to_bytes([1, 2])
alloc xs: List := b
b := [1, 2]                     # TypeError
```

**[types.classes]** The name of a class, also `module.Name`, is every object of this class and of those that extend it. Which class that is, is looked up each time that a value is tested.

```omg
;;;omg
class Animal { }
class Dog extends Animal { }
proc name(a: Animal): String { return "an animal" }
emit name(Dog())                # an animal
name({})                        # TypeError
```

**[types.together]** `A | B` is what fits `A` or `B`, and `A?` what fits `A`, and `none`. Brackets put a type together.

```omg
;;;omg
alloc x: Int | String := 1
x := "one"
alloc y: (Int | String)? := none
x := none                       # TypeError
```

**[types.inside]** `[T]` is a List and `{T}` a Dict. That each item or value fits `T` is what the program promises: `omg --check` uses it, and nothing tests it while the program runs.

```omg
;;;omg
alloc xs: [Int] := ["not tested"]
emit xs                         # ["not tested"]
xs := {}                        # TypeError
```

**[types.procs]** `proc(A, B): C` is what [can be called](06-procs.md): a Proc, a class, or a Dict with `__call__`. The rest is a promise as for items. The type behind the colon is one with its `?`; `|` there needs brackets, or it is a SyntaxError.

```omg
;;;omg
proc twice(f: proc(Int): Int, x: Int): Int { return f(f(x)) }
emit twice(proc(x) { return x * 3 }, 2)         # 18
twice(5, 2)                     # TypeError
```

**[types.names]** `type Name := T` at the top level of a file gives a type a name, which can be used above it and, as `module.Name`, in other files. In its own type it can stand only inside `[ ]`, `{ }` or `proc( )`. It is no value. `type` is
an ordinary name where no name follows it in the line.

```omg
;;;omg
alloc settings: Json := {size: [1, 2.5]}
type Json := None | Bool | Int | Float | String | [Json] | {Json}
alloc type := "a name"
emit type                       # a name
settings := type_of             # TypeError
```

```omg
;;;omg
type Number := Int | Float
emit Number                     # SyntaxError
```

**[types.unknown]** A name in a type that nothing declares is an [error before the program runs](03-names.md), and one of the file that is neither a class nor a type a TypeError when a value is tested.

```omg
;;;omg
proc f(x: Thing) { }            # UndefinedIdentError, before it runs
```

**[types.default]** A default value and what a pattern, `for` or a comprehension gives to a name with a type are tested too. A pattern is gone through from left to right: first whether it has as many items as the List, then each name with its type and each pattern in it in turn.

```omg
;;;omg
alloc [a: Int, [b: String]] := [1, ["x"]]
for k: String, v: Int in {one: 1} { emit k }    # one
proc f(n: Int := "two") { return n }
f()                             # TypeError
```

**[types.fields]** A type behind a field of a class, `alloc legs: Int := 4`, is tested whenever something is stored into this field, whoever stores it and however: by name, by index, in place, in a dict that is written with `__class__`, for a `static` one in the class. What a class that extends this one says is tested as well. The value may be left out: then the field is missing until something is stored, and reading it is a KeyError.

```omg
;;;omg
class Dog { alloc legs: Int := 4  alloc name: String }
alloc rex := Dog()
rex.legs -= 1
emit rex.legs                   # 3
try { emit rex.name } except err: KeyError { emit "no name yet" }       # no name yet
rex["legs"] := "four"           # TypeError
```

**[types.keep]** An object whose class has types for its fields gets another class only when that extends the first one and asks at least the same of each field; anything else is a TypeError. So is a dict that gets a class whose types its values do not fit.

```omg
;;;omg
class Dog { alloc legs: Int := 4 }
class Puppy extends Dog { }
alloc rex := Dog()
rex.__class__ := Puppy
emit rex.legs                   # 4
rex.__class__ := none           # TypeError
```

**[types.interfaces]** `interface Shape { alloc name: String  proc area(): Float }` at the top level of a file is a type for whatever has all these names: an object by its fields and methods, a Dict, a class by what is `static`, a module. Nobody declares that they fit. Only the names are tested; the types of what stands behind them are a promise as for items. `interface A extends B, m.C { }` asks for what the others ask for too. It can be used above its declaration and is no value. `interface` is an ordinary name where no name follows it in the line.

```omg
;;;omg
proc show(s: Shape): String { return s.name + " " + s.area() }
interface Named { alloc name: String }
interface Shape extends Named { proc area(): Float }
class Square { alloc name := "square"  proc area() { return 4.0 } }
emit show(Square())             # square 4.0
emit show({name: "dot", area: proc() { return 0.0 }})   # dot 0.0
show({name: "line"})            # TypeError
```

```omg
;;;omg
interface Shape { alloc size: Int := 2 }        # SyntaxError
```

**[types.is]** `x is T` is true when `x` fits `T`, and `x is not T` when it does not. `T` is one name: of a kind of value, a class, a type or an interface, also `module.Name`. A variable, parameter or class of this name that the file or the proc declares comes first, and is a TypeError when it is no class. More than a name is a SyntaxError.

```omg
;;;omg
type Id := Int | String
interface Sized { alloc size: Int }
emit [5 is Int, 5 is Float, none is None, "x" is Id, true is Id]        # [true, false, true, true, false]
emit [{size: 1} is Sized, {} is Sized, 5 is not Sized]          # [true, false, true]
proc f(Int) { return 5 is Int }
f(5)                            # TypeError
```

```omg
;;;omg
emit 5 is Int | String          # SyntaxError
```

**[types.params]** Behind the name of a proc, a method, a class, an interface or a `type` can stand type parameters, `<T, U: Bound>`. They are types in everything that is declared there, and stand for a type that a caller has in mind: what `T` is in one place it is in all of them. They are a promise as for items. While the program runs a value of the type `T` only has to fit its bound, and any value fits one without a bound. A bound cannot speak of its own name or a later one, and nothing `static` in a class of the class's parameters. A proc without a name has none.

```omg
;;;omg
proc first<T>(xs: [T], otherwise: T): T { return length(xs) > 0 ? xs[0] : otherwise }
emit first([], "none")          # none
proc double<N: Int | Float>(x: N): N { return x + x }
emit double(1.5)                # 3.0
double("a")                     # TypeError
```

```omg
;;;omg
proc f<A: [B], B>(x: A) { }     # SyntaxError
```

**[types.args]** `Name<A, B>` is the class, interface or `type` with these types for its parameters, as many as it has. `Name` alone has `Any` for each. Of a class and an interface only the class and the names are tested, as ever. What `type` names is tested with the types put in. A type parameter and a kind of value take none (a list of Int is `[Int]`), and the name behind `is` and in a call stands alone. Behind `extends` it can have them.

```omg
;;;omg
class Box<T> { alloc of: T  proc init(of: T) { self.of := of } }
type Maybe<T> := T | None
alloc box: Box<Int> := Box("not tested")
emit box.of                     # not tested
class Purse extends Box<Int> { proc init() { self.of := 100 } }
emit Purse().of                 # 100
alloc name: Maybe<String> := none
name := 5                       # TypeError
```

```omg
;;;omg
proc up(): Generator<Int> { yield "not tested either" }
emit up().next()                # not tested either
```

```omg
;;;omg
class Box<T> { }
alloc b: Box<Int, Int> := Box()         # SyntaxError
```

**[types.hiding]** A type parameter hides a class or type of the file with the same name, and is itself no value. It cannot have the name of a kind of value, of another parameter beside it, or of one around it.

```omg
;;;omg
class T { }
proc same<T>(x: T): T { return x }
emit same(5)                    # 5
```

```omg
;;;omg
proc make<T>(): Any { return T() }      # UndefinedIdentError, before it runs
```

**[types.check]** `omg --check` finds more without running the program. What it finds changes with versions, and it is no part of these rules.

Not tested: it says nothing of what a program does.
