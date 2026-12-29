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

**[types.default]** A default value and what a pattern, `for` or a comprehension gives to a name with a type are tested too.

```omg
;;;omg
alloc [a: Int, [b: String]] := [1, ["x"]]
for k: String, v: Int in {one: 1} { emit k }    # one
proc f(n: Int := "two") { return n }
f()                             # TypeError
```

**[types.fields]** A type behind the name of a field, `static` or not, is tested at every store, whoever makes it and however. What does not fit is a TypeError, and the object stays as it was. Without a value the field is not there until something is stored. In a class that
extends another the types of both hold. An object of such a class keeps its class: only one that extends it can take its place.

```omg
;;;omg
class Dog {
    alloc name: String
    alloc legs: Int := 4
}
alloc d := Dog()
try { emit d.name } except err: KeyError { emit "no name yet" }     # no name yet
d.name := "Rex"
try { d["legs"] := "four" } except err: TypeError { emit d.legs }   # 4
d.__class__ := none             # TypeError
```

**[types.check]** `omg --check` finds more without running the program. What it finds changes with versions, and it is no part of these rules.

Not tested: it says nothing of what a program does.
