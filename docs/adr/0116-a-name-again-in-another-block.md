# 116. At the top level, `alloc` may name the same variable in separate blocks

2026-12-29. Accepted; built, tested.

## Context

At the top level of a file a name could be declared once, also in different blocks. In a proc it never was so. The rule kept slips out, such as a
second `alloc total := 0` far below the first one. But it also refused what is no slip:

```omg
if length(args) > 1 { alloc name := args[1] } else { alloc name := "world" }        # SyntaxError
for line in first { alloc words := split(line) }
for line in second { alloc words := split(line) }                                   # SyntaxError
try { alloc port := int(text) } except { alloc port := 80 }                         # SyntaxError
```

The names of a `for` could be used again all the time. Whoever wrote programs as at work, to see what OMG lacks for them, ran into it: the way out is a new name or a proc around
the lines. And lines that are moved out of a proc to the top level were refused there.

## Decision

At the top level, **an `alloc` may declare a name again when neither block is in the other**: the branches of an `if` or a `match`, a `try` and its `except`, two loops,
two `defer`. In the same block it stays a SyntaxError, and in a block and one around it too: there people from other languages expect a new variable, and would change the outer one.

- **It is one variable.** A block is no place of its own (`names.blocks`), so the second `alloc` gives the variable of the first another value, as `:=` would. What was
  made in the first block and holds it sees that. This is what `names.turns-top` says of a loop, and different from a proc, where each `alloc` makes a new one.
- With a type, it is the same type in all the places, as in a proc.
- `proc`, `class`, `type` and `import` stay as they are: once in a file. The compiler calls a proc of the file directly, also from above, so there can be only one, and what a
  module gives to others has to be known without running it.
- The language server says the same, and the error shows the declaration that is in the way, not simply the first one.

## Why not something else

- **Scopes for blocks**, as in JavaScript or Go. Then `emit name` behind the `if` of the first example would not find it, and every program that counts on `names.blocks` would break.
- **Allow it everywhere, as in a proc.** `alloc count := 0` twice in the same lines of a long file is nearly always a slip, and at the top level the variables are shared by all procs.
- **A new variable for each block, held by what was made there.** For that the top level would need a place for each, and the procs of the file could not say which one they mean.

## Consequences

- No program that ran means something else: those that use it were refused.
- `cc_declare_once` keeps for each name in which blocks it stands. What follows a `defer` is compiled as a block, but is none in the program, and is left out there.
- A file gives others only what is declared outside of blocks, as before.
- The rules `names.once` and `names.again` of [the specification](../spec/03-names.md), `names_again` in the conformance suite, and random programs that declare names again.
