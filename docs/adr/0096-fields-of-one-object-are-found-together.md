# 96. Several fields of one object are found together, in machine code

2026-12-29. Accepted.

## Context

`b.x := b.x + dt * b.vx` looks for three names in the same dict. Each place
remembered where it found its name last ([ADR 36](0036-objects-have-shapes.md))
and compared that, about 14 instructions each time: is this a dict, is there such
an entry, is the name in it the same. Programs that compute with objects spent
most of their time on that. The planets of `benchmarks/languages/nbody` took nine
times as long as in C.

Only objects had a shape. A dict that is written `{x: 1, y: 2}` had none, though
programs use them for the same things.

## Decision

**Every dict has a shape.** `D_CLASS` is never 0. An object's shape stands for its
class and its keys, any other dict's (`PLAIN`) for its keys in their order. What
has more than 64 keys, a key that is not one of the program's own texts, or lost
a key, has the one number that says nothing (`SHAPE_NONE`).

**The compiler finds groups** (`mg_find_groups`): fields of the same variable
that are read or set one after the other, while nothing in between can change the
variable or take a key away. Whatever can run code of the program ends a group:
calls first of all, and `dict_delete`. The first field of a group compares the
word with shape and frozen mark once with the one that the place has noted. All
fields of the group then have their entry at the offset noted with it.

**Not found is no guess that failed.** A field that the shape does not have has the
offset -1, and goes the slow way that it always went. So a group needs no careful
version of the proc, both versions of a proc share what is noted, and errors, new
fields and frozen dicts stay where they were.

A place that sees several shapes keeps a row of up to 32 of them. It goes through
the row in code written by hand (`.fields`).

## Why not something else

- *Going to the careful version of a proc when the shape is another one.* That was
  built first. Two kinds of objects at one place are common, and each change cost a
  walk through the careful version.
- *Groups for every two fields.* In a web page of the browser 1.02 million of them
  met several shapes and cost more than they saved: 625 ms, and 598 without. A group
  is made only where it pays: when it counts 5, with 2 for each field that is
  needed for certain, 1 for one that may be, 8 for one in a loop.
- *Fields at fixed places instead of a dict*: see ADR 36.

## Consequences

- Before and after, with the two changes that went with it (a table of methods by
  shape, compound assignments without hidden variables): nbody 28 and 13 ms (for
  2000 steps 14.1 and 7.3 million instructions); objects 49 and 34 ms; dicts 124 and
  117; a page of the browser 614 and 608.
- Runtime code that changes the keys of *any* dict has to change its shape or end
  it, not only for objects.
- An instruction or a builtin that can run code of the program, or change the keys of
  a dict, may not be in `MG_LOOKS`, `MG_LOOKING`, `MG_CHANGING` or `MG_GROUP_CALM`.
  An operator that a class can define is such an instruction where it meets an object.
- `tests/fuzz/fields.omg` writes programs for this. Five mistakes put in on purpose
  (`fields-taken` and following in `tests/fuzz/mistakes.txt`) are found with it
  within a minute, two of which the other programs had not found in 200 seconds.
