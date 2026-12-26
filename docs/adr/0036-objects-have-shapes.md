# 36. Objects made alike have the same shape, in machine code

2026-12-26. Accepted.

## Context

An instance is a dict with `__class__` and its fields, and every program may
treat it as one: add a key, take one away, give it another class. A call
`x.name(...)` therefore looked for a field `name`, then for the class, then for
its methods, then for the method, each time. A place in the program that saw one
class remembered where it had found each of these and only compared; that still
took 21 ns. An object with five fields took 282 ns to make, and its dict grew on
the way.

## Decision

In the machine code runtime a dict whose first key is `__class__` has a *shape*:
a number for its class and for the keys that it has, in their order. Two dicts
with the same number have the same methods, and each field in the same entry.

- The number is in the dict (`D_CLASS`), beside the word that says whether it
  is frozen, so that a call compares both at once. A new key leads from one
  shape to the next (`rt_shape_with`). A key that is taken away, a key that is
  not one of the program's own texts, or another class ends it: the dict then
  has no shape and everything works as before, only slower.
- A place that calls a method notes the shape, the proc and its code
  (`rt_method_note`), and compares before it calls anything. Places that see
  several classes share a table of 512 (`rt_method_ways`).
- A place that gives an object a new field notes the shapes before and after.
- A class notes how much room its objects needed, and the next one is made with
  that room at once.
- **A number is never used again.** What is noted for a class that is gone can
  then never be found by mistake, and nothing has to be told when one goes.
- The one thing that can make a note wrong is a change of a class: another
  method in its `__methods__`, another `__call__` or `__new__`. A dict of methods
  from which something was noted is marked (`WATCHED`), and a change to it makes
  all places forget (`rt_methods_changed`).

The other runtimes do not know shapes: what they are for cannot be seen by a
program.

## Why not something else

- *Fields at fixed places instead of a dict.* An instance would no longer be a
  dict, which programs count on, and the VM, C and JavaScript would each need a
  second kind of object.
- *Counting the shapes that are in use, to use their numbers again.* Every object
  would have to say when it goes, for numbers of which there are 268 million.
  When they are used up new classes have no shape.
- *Telling only the places that noted a class about its change.* Programs change
  methods while they start, if at all. A list for each class would cost more than
  it saves.

## Consequences

- Measured on one machine, before and after: a call of a method 21.0 and 4.0 ns
  (three classes at one place 22.2 and 12.8), of one that sets a field 23.4 and
  5.6, an object with five fields 282 and 94. A call of a proc that is held in a
  field is a little slower: 15.6 and 16.4. `benchmarks/runtime/objects.omg` runs 37%
  fewer instructions.
- Whatever writes to a dict in the runtime has to look at `D_FROZEN`, and at
  `D_CLASS` if it changes the keys. `tests/regression/random_objects.omg` changes
  objects and classes at random and compares with the same done to plain lists.
