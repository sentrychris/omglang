# 86. An argument can name its parameter

2026-12-29. Accepted.

## Context

```omg
resize(photo, 800, none, true, false)
```

Nobody can read what `true` and `false` do here without looking up `resize`, and whoever only wants the last one has to
write out the ones before it, with the default values that stand in the other file. OMG has default values since 0.2.0
and no way to reach the second of them. What programs do instead is a dict of options, `resize(photo, {sharp: false})`:
then the proc takes it apart by hand, a misspelt name is no error, and `omg --check` knows no types.

Python, Kotlin, Swift, C# and Ruby have names for this. People from there look for it in the first hour.

## Decision

```omg
proc resize(photo, width := 800, height := none, sharp := true, keep := false) { ... }

resize(photo, sharp: false)
resize(photo, keep: true, width: 1200)
Point(x: 1, y: 2)
self.draw(on: canvas)
```

- `name: value` in a call gives the parameter `name` its value. Such arguments come behind those without a name, in any order.
  **The values are worked out in the order in which they stand:** those without a name, those with one, and then the
  default values of what is missing.
- Each parameter gets one value. Whoever leaves one out gets the default value, also in the middle; default values
  are worked out as ever, from left to right, after all arguments.
- It works wherever something is called: procs, methods, classes (the names are those of `init`), static procs, `super`, `x |> f(b: 1)`, `defer`, a
  proc in a variable. The one who writes the proc does nothing for it.
- A name that the proc does not have, one that is given twice and one that is missing are errors: a SyntaxError with a hint
  ("did you mean 'width'?") where the compiler knows the proc, else a TypeError, just as a wrong number of arguments is.
- **A parameter whose name begins with `_` has no name for callers.** That is how a proc keeps the right to call it
  something else, and how `_` itself stays without a name.
- Builtins take their arguments by their place only: `replace(s, from: "a")` is a SyntaxError. Most have one or two; the
  JavaScript, C and machine code versions have no names to begin with. A builtin that is held in a variable raises a TypeError.
- It is written with `:` as in a dict, not with `:=`, which gives a variable a value. `f(a: 1)` was a SyntaxError before, so no program changes its
  meaning (ADR 83).

**The names of parameters are now part of what a module promises.** From 1.0 on those in `std/` stay as they are, or begin with
`_`.

## How

**The compiler knows the proc** (a proc of this file or of an import, a class that nothing gives another value): it puts the
arguments in their places, and the call is the one that it would be without names. Where they stand in another order, they are worked out into variables of the
compiler first. This costs nothing.

**It does not** (a method, a variable): the call stays CALL_VALUE or CALL_METHOD, and its number of arguments has the number
of the list of names in its upper half: `g(1, width: 3)` is `2 | K << 16`. For each such number N in the program the compiler writes one
small proc beside every proc whose parameters fit it, `resize$N`, which has the parameters of the call in their order, adds the default
values, and goes on to `resize`. It is how `f$1` already serves calls with fewer arguments. The back ends look for it in the same place
where they look for `f$1`, so a call without names has nothing to look at in addition, and the memory for methods that were
found works for these as well. There is no new instruction. `omg --disasm` shows the names: `CallMethod("go", 2, "far, speed")`.

A default value that is more than a number, a text, `true`, `false` or `none` can stand in the middle: it becomes a proc of its own,
which sees the parameters before it. It is left out where no call needs it.

## Why not something else

- **The names looked up while the program runs**, as Python does: each call with names compares texts, and a missing default value in the
  middle needs a way to say "not given" in all four back ends. The versions need neither.
- **A dict of options with its own syntax.** Says nothing about which names there are.
- **Parameters that have to be named (`*` in Python), and `**options` for whatever comes.** The first is a rule for callers that can
  be added later without breaking anything. The second hides from the compiler and from people what a proc takes; whoever wants
  a dict takes a dict.
- **Names in front of the ones without.** `f(b: 1, 2)`: whose is the 2?

## Consequences

- A program that calls through a variable with names carries the versions of all procs that fit, about 60 bytes each; those that
  cannot be reached are left out (`needed.omg`).
- A method that a class overrides with other names for its parameters can be called by name for objects of one class and not of the
  other: that is a TypeError while the program runs. `omg --check` tells it where it knows which class the object has, or where
  no class that it can have takes the names. It does not warn of the overriding itself.
- An OMG from before this cannot run bytecode with such calls: it reads the number as one of arguments.
- The REPL writes the versions for procs of earlier lines when a line needs them.
- `--check`, the language server and `omg --fmt` read the names. The server offers the parameters that are still open.
