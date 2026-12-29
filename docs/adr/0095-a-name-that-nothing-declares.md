# 95. A name that nothing declares is an error before the program runs

2026-12-29. Accepted; built.

## Context

`emit totel` in a program without a `totel` was an UndefinedIdentError when the line was reached, and nothing before.
A misspelt name in a branch that runs once a month, or in an `except`, was found by whoever ran it then.
`omg --check` finds such names, for those who know it and call it.

A name in OMG means what the text says: a variable of the proc or of one around it, something the file declares at its
top level, a builtin, or one of the three names that every file has (`args`, `module_file`, `current_dir`). Nothing
adds names while a program runs, and an imported module cannot be changed. So the compiler knows for certain when a name
can mean nothing, and Go, Rust, Java and TypeScript refuse such programs. Python and JavaScript cannot, because names
can come to be there later.

## Decision

A name that is read, called, given a value with `:=` or `+=`, or stands in a type, and that nothing declares anywhere it
could be seen from, is an error when the program is compiled, whatever compiles it: `omg FILE`, `--build`, `--compile`,
`--emit-c`, `--emit-js`, `--test`. So is `module.name` where the module has no such name (an `import` inside of a proc
says so when the line is reached). It is shown like a syntax
error, with its line, a mark under the name and what was probably meant, and all of them in all files are shown at once.
The program does not begin.

    UndefinedIdentError: totel (did you mean 'total'?) on line 12 in shop.omg
      12:10 |     emit totel
            |          ^^^^^

- **The kind stays UndefinedIdentError.** While a program runs it is still raised for a name that is declared and has no
  value yet: above its `alloc`, or behind an `if` that was not taken.
- **What is never compiled counts too**: `if false { emit nowhere }`. Otherwise the same mistake would be an error or not
  depending on what the compiler can work out before.
- **`str.newer ?? older` asks** whether a module has a name. That is how a program can run with two versions of a module.
  There is no way to ask for a builtin that only a newer OMG has: such a program does not begin on the older one. `omg.toml`
  says which OMG a package needs at least.
- In the REPL everything typed is as before: a proc may use what a later line declares. A module that is imported there is
  held to this.
- A program in raw mode (`--build --raw`) keeps the check of its own, which knows the names that raw mode adds.
- A `.omgb` file made by an older OMG still raises the error when it gets to the line.
- `omg --check` goes on finding what it found, and everything else that it knows.

## Why not something else

- *A warning.* It is read once and then never again, and a program that prints a warning at every start is of no use to
  others.
- *Only `--check`.* That is how it was. Those who need it most do not know it.
- *Also wrong numbers of arguments, wrong kinds.* The number of arguments of a proc of the same file is an error already.
  Kinds are only certain when much is known of the program; that stays with `--check`.

## Consequences

- A program with such a name in a line that never runs does not start any more. Of the 947 programs of this repository
  that was so for ten, and all ten are tests of exactly this. (Some 240 more are parts of programs in raw mode, which
  nobody starts by themselves.)
- After 1.0 such a change would break a promise, so it comes before.
- What was probably meant is found out only when a compile fails. It used to be looked for in every program that had such
  a name, and stood in its code.
