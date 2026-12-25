# 13. Types may be written, and what is written holds

2026-12-25. Accepted.

## Context

A mistake about what kind of value goes where is found when the line
runs, which for a rare branch is on somebody else's machine. The large
programs here (a browser, a database, an operating system) say in
comments what a parameter is. Nothing checks the comments, and the back
ends guess the same facts again from how a value is used.

## Decision

A type can be written behind a parameter, a variable, a field and a
parameter list:

```omg
proc find(xs: [Int], wanted: Int): Int? {
    for i, x in xs { if x == wanted { return i } }
    return none
}
alloc names: [String] := []
class Dog { alloc legs: Int := 4 }
```

| Type | Values |
| ---- | ------ |
| `Bool` `Int` `Float` `String` `List` `Bytes` `Dict` `Proc` `None` | of that kind |
| `Dog` | an object of the class or of one that extends it |
| `[Int]` | a list, whose items are Ints. Also `[[Int]]`, `[Dog]` |
| `{Int}` | a dict, whose values are Ints |
| `Int?` | an Int or `none` |
| `Int \| Float` | one or the other |
| `Any` | everything, the same as no type |

**What is written holds.** `omg --check` finds what cannot be right
without running the program. What it cannot know is tested when the
program runs: at the start of a proc, at every store into a variable or
field with a type, and at `return`. A value of another kind is a
TypeError that names the parameter, there and not three calls later.

**Nothing else changes.** Without types a program means what it meant.
Taking the types out of a program that has no type error changes nothing
it does. So a type never converts: an Int is no `Float`, and a proc that
takes both says `Int | Float`.

**Only the outside is tested while running.** For `[Int]` that is "a
list". Testing the items would make a call cost as much as the list is
long. `--check` believes the item type, and the back ends do not: they
test an item before they use it as a number, as they do now.

**No type is no opinion.** A value without a type may go anywhere, and
`--check` does not complain about it. It does work out the type of a
variable where every store agrees, so types in the signatures are most
of what there is to write.

## Why not something else

- **Types that are only checked, and erased** (TypeScript, Python). They
  cost nothing at run time and may be wrong there: a value from a file or
  from a part without types goes in, and the error comes from somewhere
  else. The back ends could not use them either.
- **Types everywhere, or worked out everywhere** (ML, Rust). Another
  language. OMG is for programs of ten lines as well.
- **Testing the items of a list when it is passed.** See above. Wrapping
  the list so that items are tested when they are taken makes every list
  slower and `==` strange.
- **`Float` takes Ints and converts them.** Then `emit x` prints `3.0`
  with the type and `3` without it.
- **Type parameters** (`proc first(xs: [T]): T`). Left out until there is
  a need that `Any` does not cover. The syntax has room for them.

## Consequences

- One new instruction, `EXPECT`, with the kinds that are allowed and the
  words for the error. All four executors have it. After it the x86-64
  and C back ends know the kind of the variable, and guess no more.
- The compiler stays one file without imports. What `--check` knows
  about types is in `src/types.omg`, which only the `omg` command has.
- `omg --fmt`, the fuzzer's printer and the editor's grammar have to know
  the syntax.
- The standard library gets types where they say something, once the
  checked-in `omg` understands them (the bootstrap rule).
