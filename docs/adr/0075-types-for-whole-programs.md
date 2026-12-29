# 75. Types for whole programs: fields, procs, interfaces, type parameters

2026-12-29. Accepted. Built: step 1 of the four at the end.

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

- *Every* store is tested, whoever makes it and however: `rex.legs := x`, `rex[key] := x`,
  `{**rex, legs: x}`, `bytes_to_value`, or giving a dict a `__class__`. What does not fit is a
  TypeError and the object stays as it was. (`bytes_to_value` raises its ValueError.)
- It holds for the objects of classes that extend this one. A class that writes a type for a field it
  inherits adds to it: the value has to fit both.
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
  only, so files that import each other can use each other's types.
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
- A field's type costs its stores a comparison. The figures go here when it is built; a program without
  such fields runs the same machine code as before.
