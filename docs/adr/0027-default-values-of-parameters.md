# 27. A parameter can have a default value

2026-12-25. Accepted.

## Context

Programs in this repository had pairs of procs such as `open(path)` and
`open_with(path, mode)`, or callers that write `none, false, 0` because
the proc grew. Adding a parameter to a proc of a library meant to change
all who call it, so it got a second name instead.

## Decision

`proc f(a, b := 10, c := a + b)`. The last parameters can have a value for
calls that leave them out.

- **It is worked out by each call that needs it**, in the order of the
  parameters, before the body runs. A list that is written as a default
  value is a new list each time.
- **It sees the parameters before its own**, and what is around the proc:
  the names of the file or proc where it is written, `self` in a method.
  A later parameter or a variable of the body it cannot see. It is worked
  out in a place of its own: a proc that is written as a default value has
  the parameters as the call passed them, whatever the body does to its
  own.
- **`none` counts as given.** A call leaves an argument out by not writing
  it, from the right. There are no arguments with names.
- **After a parameter with a default value all have one.** Otherwise the
  number of arguments would not say which are missing.
- **A type holds for the default value too**, and each is tested before
  another one is worked out from it.
- **`:=`** and not `=`, which OMG does not have. It gives a name its value
  here as everywhere.

A proc is compiled as if it had no default values, plus one small proc for
each smaller number of arguments. `f$1(a)` works out `b` and `c` and ends
with a call of `f`. A call that says which proc it calls goes to `f$1`
directly, or passes values that are simply written out (`10`, `"x"`)
itself. For a call through a value, the runtime looks for the version when
the number of arguments does not fit, just before it would raise a
TypeError.

## Why this way

- **Nobody pays who does not use it.** A call with all arguments is what
  it was, and programs without default values are the same size. Measured
  in machine code, 3 million calls: all three arguments written 11 ms, two
  literals left out 10 ms, two values worked out 25 ms; through a value
  12 ms, and 76 ms with two literals left out.
- **No new instruction and no change to `.omgb` files**, so the VM and the
  three back ends had little to learn: each one finds `f$1` beside `f`.
- **An entry point inside of the proc for each count** (a jump over the
  first instructions) would have needed an instruction, and the types,
  slots and inlining of each back end would have had to know that a
  variable may or may not have a value.
- **Filling in at the place of the call** works for values that are
  written out. For all others the caller would need the names of the file
  that the proc is in.

## What follows

- A method that takes the place of another one should accept what the
  first one accepted. Nothing checks that; calling it raises a TypeError.
- `omg --check` knows how many arguments a proc takes at least and at
  most, and what the default values are.
- The traceback of an error in a default value names the proc, and the
  line of the value.
