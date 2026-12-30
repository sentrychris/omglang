# 75. Types for whole programs: fields, procs, interfaces, type parameters

2026-12-29. Accepted. Built: all four steps at the end. `std/` does not use the last one yet.

## Context

[ADR 13](0013-optional-types.md) gave types to parameters, results and variables. A program of
more than a file leans on other things: what the fields of an object hold, what a callback is
called with, what an object must be able to do, that a stack of Ints gives back Ints. There a
type can only be `Any`, `Proc` or `List`, and `omg --check` has to guess. `std/list.omg` writes
`fn: Proc | Dict` for each of its callbacks.

ADR 13 left out two of these for a reason: any line may store into a field of a value it knows
nothing about, and type parameters had no need yet. The first has an answer now: machine code, C
and JavaScript all look at one flag of a dict before they write to it, because imported modules
are frozen.

## Decision

One rule for all of it, the one of ADR 13: **the outside of a value is tested while the program
runs, and what is inside is what `--check` goes by.** No type converts anything, no type is
needed anywhere, and a program without types means what it meant.

```omg
type Json := None | Bool | Int | Float | String | [Json] | {Json}

interface Shape {
    alloc name: String
    proc area(): Float
    proc scale(by: Float)
}

class Stack<T> {
    alloc items: [T] := []
    alloc limit: Int := 100
    alloc on_full: proc(T): Bool            # no value to begin with
    static alloc made: Int := 0

    proc push(x: T) { append(self.items, x) }
    proc pop(): T? { return self.items == [] ? none : list_pop(self.items) }
}

proc largest<S: Shape>(shapes: [S], better: proc(S, S): Bool): S? { ... }

alloc numbers: Stack<Int> := Stack()
alloc [width: Int, height: Int] := size_of(window)
for name: String, value: Int in counts { ... }
```

| Type | Tested while running | What `--check` knows besides |
| ---- | -------------------- | ---------------------------- |
| `proc(Int, String): Bool` | it can be called: a proc, a class, an object with `__call__` | how many arguments, what they are, what comes back. Without `: Bool` nothing is said of that. Parameters may have names, `proc(line: Int)` |
| `Shape`, an interface | it is a dict (an object, a class, a module too) that has all the names | what the fields hold, how the procs are called |
| `Stack<Int>` | it is a `Stack` | what `T` is |
| `T` | nothing; with `<T: Shape>` what `Shape` tests | it is the same type in the whole call, or for the whole object |
| `Pet`, after `type Pet := Dog \| Cat` | what stands behind `:=` | the same |
| `(proc(Int): Int)?` | brackets put types together. What a proc gives is one type and the `?` behind it: `proc(): Int?` gives an `Int?`, and `proc(): Int \| Bool` is a SyntaxError that asks for brackets | |

**Fields.** Behind the name of a field in a class, `static` or not. It may go without a value then:
the field is not there until something is stored, and reading it before is the KeyError it
always was.

- *Every* store is tested, whoever makes it and however, through `self` in a method and from outside: `rex.legs := x`,
  `rex[key] := x`, `{**rex, legs: x}`, `bytes_to_value`, or giving a dict a `__class__`. What does not fit is a
  TypeError and the object stays as it was. (`bytes_to_value` raises its ValueError.)
- It holds for the objects of classes that extend this one. A class that writes a type for a field it
  inherits adds to it: the value has to fit both, also the one that the class above begins with, when an object is made.
- Whoever has a `Dog` can go by the types of its fields, so nothing may take them away. An object
  with such a class keeps it: `dict_delete(rex, "__class__")` and `rex.__class__ := Cat` are a TypeError, and only
  a class that extends the one it has can take its place. And a method cannot stand where a class above
  has a field, unless its type takes a `Proc`. No program could do either before there were such types.
- `dict_delete` may take a field away. A field that an object gets later and that no class wrote
  down has no type. `d.k` for a dict that is no object asks nothing.
- The classes in a field's type are looked up once, when the class is made. They may be the class
  itself, and classes further down in the same block or at the top level of a file, so that a
  `Parent` can have a `Child` and the other way round. (For a variable it stays as it is: they are looked up
  for each value.)

**Names for types, and interfaces,** are declared at the top level of a file, before or after they are used,
and belong to it like its procs: `zoo.Pet` in another file. They are no values. The type begins on the line of its name, as the value of an `alloc` does. A
class in it is one of the top level of its file. `type` and
`interface` are words only where a name follows on the same line; a variable may still be called
`type`. An interface can extend others. What fits an interface is not declared anywhere: an
object fits when it has what is asked for, so a dict of closures and a module fit as well.
A name may stand in its own type only inside `[ ]`, `{ }`, `proc( )` or `< >`. The name of a type is one
of the names that a file declares once, so `type Pet` beside `alloc Pet` is a SyntaxError. Used as a value it is one too,
and `zoo.Pet` is then what a missing export is.

**Type parameters** belong to a named proc, a method, a class, an interface or a `type`. They are gone when the
program runs. `Stack()` is written without them: what a `Stack` is one of says the variable, the field,
the parameter or the result it goes to. `class Ints extends Stack<Int>` says it for a class. `T` hides a class or
a type of the file with that name. `Stack<Stack<Int>>` needs no blank between the last two.

- `Stack` alone is a `Stack<Any>`. One type too many or too few is a SyntaxError.
- What `type` names is no more than a short way to write it, so there the types are put in before the compiler makes a test of it:
  `type Maybe<T> := T | None` makes `Maybe<Int>` the test for `Int | None`.
- A bound, `<A, B: Shape<A>>`, may speak of the parameters before it, not of itself or later ones. That way no bound has to be put into another one without end.
- `T` cannot have the name of a kind of value, which every reader knows, nor that of a parameter around it. A class's `T` says nothing where something is `static`:
  the class is there once for all its objects.
- `T` is not known behind `is`, and `x is Stack<Int>` is a SyntaxError that says why: the answer is not there while the program runs.

**`x is TYPE`** for one name: `x is Int`, `x is Shape`, `x is zoo.Pet`. It tests what the type
tests while running, and `--check` goes by it in the block behind. A variable that the file or the proc declares with that
name comes first, so `x is Dog` means what it meant; that is decided when the file is compiled. (In the REPL: when the
line is. An `alloc Int` typed later counts from the next line on.) `|` binds tighter than `is`, and
`x is Int?` or `x is [Int]` would read like other things, so more than a name is a SyntaxError that says to
give the type a name first.

**Not for `except`**: the name there always holds a text, and behind its colon stand kinds of errors.
Names in `[a, b] := ...` without `alloc` are not declared there and have no types.

**What `--check` says** stays: a line that fails each time it runs, and a promise
that is broken for certain. New promises are: what goes into a field; a proc given for
`proc(Int): Int` that cannot take one Int or never gives one; a call of such a proc with something else;
an object given for an interface that has not got a name, or has it with a proc that cannot
be called like that; something for `T` that cannot be the type `T` has here. Two types break a promise when no
value could be both. That one of them is wider is no reason to say anything: an `Int?` may go to an `Int`.

What `T` is in a call comes from its arguments, all of them: `either(1, "x")` gives an `Int | String`. For an object that is made just now it
comes from what `init` gets, also from a list written there. **What nobody says is `Any`, not nothing**: a class `Cache<T>` whose `init` takes no
`T` may read its values from a file. So `alloc c := Cache()` and then `c.put("x")` and `c.put(1)` is right, and who wants a cache of Ints
writes `alloc c: Cache<Int> := Cache()`. A list that has just been written is known item by item (`[1, "x"]` for a `[Int]` is a broken promise), until
a variable holds it: from then on anybody can put something else into it.

## How

- The bytecode gets no instruction. A test that one `EXPECT` cannot do is an internal builtin,
  `_omg_fits(value, kinds, classes)`, in all runtimes; `is`, parameters and fields ask the same one.
- A class with types for fields has a frozen dict `__types__` (and `__static_types__` for its own fields): name ->
  what is tested, and the words for the error. `dict_keys(Stack)` shows them, as it shows `__methods__`; names that begin
  and end with `__` belong to the language. An object of such a class has a bit beside the one for
  *frozen*, which every store looks at already. Only behind that bit anything new happens. In machine
  code a place that stores notes the shape of the object ([ADR 36](0036-objects-have-shapes.md)) with
  the kinds that the field takes, so that the next store compares once more and is done.
- The names of types are put in by the compiler. For a file that is imported it reads the syntax tree
  only, so the types of a file can be used above its import.
- `src/types.omg` works out signatures and type parameters, `src/flow.omg` keeps following values;
  a field with a type is a cell with one.

## Why not something else

- **Fields tested only in the methods of the class.** Cheaper to build, and then a type says what a field
  mostly holds. Whoever reads the field could not go by it, nor could a back end later on.
- **`Stack[Int]`.** Reads like `[Int]`, but `class Ints extends classes[0]` is a program today and
  would look the same.
- **`class Circle implements Shape`.** The class would have to know the interface, and a module or a dict
  could never fit. Misspelt methods are found where the object is given to a `Shape`.
- **Testing signatures, items and `T` while running.** A proc says nothing about itself that is worth
  a test, a list costs its length. An error names the place where it shows, as before.
- **`Stack<Int>()`, types in a call.** `f(a < b, c > (d))` is a program today. What the variable, the field or the result says does the same, and nearly
  always the arguments say it already.
- **A `T` that is there while running**, so that `x is T` answers. Every object and each call would have to carry its types along.
- **Saying whether a `Stack<Dog>` may be a `Stack<Animal>`** (`out T` in Kotlin, `+T` in Scala). `--check` only speaks up when no value could be
  both, and something that is both a Dog and an Animal can be, so nobody has to say it.
- **An error for whatever is not proven to fit** (TypeScript, mypy with `--strict`). In a language where most
  values have no type that is mostly noise. It can be an option of `--check` one day, and
  nothing here is in its way.
- **Types of texts and dicts** (`"up" | "down"`, `{name: String, age: Int}`). An interface with two `alloc`
  does the second. The syntax stays free: both are SyntaxErrors.

## Consequences

- It is built in steps, each on the VM, machine code, C and JavaScript, with the
  formatter, the reference interpreter of the fuzzer and the language servers: (1) names, procs,
  patterns and `for`; (2) fields; (3) interfaces and `is`; (4) type parameters. Then `std/` says exactly what its
  callbacks are.
- For libraries: a type where there was none, a narrower one, and another name in an interface can break
  programs that use them.
- A field's type costs its stores a comparison. Measured on 2026-12-29 on Linux x86-64, with a loop that stores into
  three fields of an object in each step (instructions are counted by valgrind, times are the best of 15 runs on a
  shared machine that varied by about a tenth):

  | | before | now, without types | with types for the three fields |
  | - | - | - | - |
  | machine code, instructions per step | 257.1 | 257.3 | 313.9 |
  | machine code, 30 million steps | 0.55 s | 0.60 s | 0.67 s |
  | C, instructions per step | 1567 | 1593 | 2203 |
  | C, 10 million steps | 0.76 s | 0.81 s | 1.19 s |
  | JavaScript (Node 22), 10 million steps | 0.93 s | 0.98 s | 1.54 s |

  Machine code notes per place what it has seen, so that is about 19 instructions a store. C and JavaScript look the
  name up in the types of the class each time: about 14 and 20 billionths of a second. `benchmarks/runtime/objects.omg`
  mostly makes objects and calls methods: 366 instructions per step before, now and with types. `trees.omg` with depth 12
  takes 24,427,524 before and 24,427,525 now.
- A test for a class became cheaper when interfaces came, because both ask one builtin, `_omg_fits`, and that notes in machine
  code which shape of an object fits what. A loop with three such tests in each step, two parameters and an `is`,
  measured the same way on the same day:

  | | a class, before | a class, now | an interface with a field and a proc |
  | - | - | - | - |
  | machine code, instructions per step | 2051 | 511 | 640 |
  | machine code, 5 million steps | 0.69 s | 0.21 s | 0.21 s |
  | C, instructions per step | 9558 | 2218 | 2512 |
  | C, 5 million steps | 2.86 s | 0.72 s | 0.77 s |
  | JavaScript (Node 22), 5 million steps | 1.7 s | 0.69 s | 1.0 s |
