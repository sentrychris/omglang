# 107. A call with a wrong number of arguments is an error before the program runs

2026-12-29. Accepted; built.

## Context

`f(1, 2)` for a proc `f(a)` of the same file was a SyntaxError before the program began. `length(1, 2)` and
`str.trim("a", 2)` were a TypeError when the line was reached, although the compiler knows as much about them: a built-in
function takes what it takes, and an imported file cannot be changed. `omg --check` found those of a module, and said nothing
about built-in functions. So whoever changed the parameters of a proc in one file found the calls in the
others by running the lines.

Of the errors that stood, only the first was shown. After a change to a proc that is called in 20 places that made
20 rounds.

## Decision

Where a call names what it calls, and the compiler knows what that is, a wrong number of arguments is a SyntaxError
when the program is compiled, whatever compiles it. That is so for

- a proc of the same file, as before, also one inside of another that calls itself;
- a built-in function, with `raise` (at most a kind and a text) and `panic` (at most a text);
- `module.name` for a proc of a file that is imported at the top level;
- a class, by its name or as `module.name`, and `super.init`. The class stands at the top level of its file, nothing gives its name another
  value, and it has an `init` or gets that of a class above which is known in the same way.

They are told together with the [names that nothing declares](0095-a-name-that-nothing-declares.md), all at once in all files,
in the order of the text, each with its place. The same mistake with the same number in several lines is shown once, with
how many more lines there are. `omg --check` lists each of them.

    SyntaxError: function 'str.trim' expects 1 argument, got 2 on line 3 in shop.omg
      3:23 | proc f() { return str.trim("a", 2) }
           |                       ^^^^ and on 4 more lines

- **What is never compiled counts too** (`if false { ... }`), as for names.
- **A call through a value is a TypeError when it is reached**, as before: a parameter, an item of a list, `[length][0](1, 2)`,
  and `call_builtin(name, values)`. So is a call of a name of a module that is imported inside of a proc, because
  the import may be another one the next time.
- A class that stands inside of a proc, and one that extends what an expression gives (`class Odd extends pick(1) { }`) and has no `init`
  of its own, are asked when the line is reached. `omg --check` says what it knows about them.
- In the REPL a name can get another meaning with each line, so there a call of a proc or of a module is asked when it
  runs. Built-in functions are asked at once.

## Why not something else

- *A TypeError before the program runs.* It is one by its nature, but what is refused before the program begins
  was a SyntaxError for procs of the file already, and nobody can catch it.
- *Leave classes out*, because the class above can be the value of an expression and `init` may come from there. It was built so
  at first. But making an object is the call that people get wrong most when a class changes, and of 2,719 files of this repository none
  makes one with a wrong number but in tests of just that.
- *A warning.* See decision 95.

## Consequences

- A program that has such a call in a line that it never reaches does not start any more. Of the 952 programs of this repository that
  was so for three, and all three are tests of exactly this; for four more tests with classes.
- A program cannot call a built-in function with an argument that only a newer OMG takes and catch the error on an older
  one. `call_builtin` can. `omg.toml` says which OMG a package needs.
- The bytecode of such a call is gone: it was `call_builtin(name, [values])`. Files made by an older OMG still have it, and it
  still works.
