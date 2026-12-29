# 85. `defer` does something when the block ends

2026-12-29. Accepted; built.

## Context

What is opened has to be closed, also when something fails in between. OMG has `try { ... } finally { ... }` for that. It
puts the closing far below the opening and moves everything between them one level in, so people leave it out:
717 procs in this repository open a file, a folder or a connection and close it themselves, and 425 of them have no
`finally`. An error in one of those leaves it open.

## Decision

```omg
proc first_line(path) {
    alloc f := file_open(path, "r")
    defer file_close(f)
    alloc all := file_read(f)
    return all[:str_find(all, "\n")]
}
```

`defer STATEMENT`, or `defer { ... }`, is carried out **when the block it stands in ends**, whichever way: at its end, by
`return`, `break` or `continue`, or by an error. Of several the last one comes first.

- It belongs to the nearest `{ }`: in a loop it is carried out at the end of each turn. At the top level of a file the
  block is the file, and other files can import what is declared behind it.
- It is carried out only if the program got as far as the `defer`.
- The statement is worked out at the end, with the values that its variables have then. A value to return is worked
  out before it.
- `return`, `break` and `continue` may not lead out of it. An error in it takes the place of one that is on its way,
  as in `finally`, and those that are left are still carried out. `exit()` carries out none, as with `finally`.
- **`defer` as the last statement of its block is a SyntaxError**: it would run at once. That is what somebody who knows
  Go writes, `if f != none { defer file_close(f) }`, where it means the end of the proc.
- `defer` is a word only where a statement begins and a name, `{` or a word like `emit` follows on the same line. A proc or a
  variable may be called `defer`. Two statements in one line, of which the first is only the name of a variable, did
  nothing before.

## How

The parser makes `try { the rest of the block } finally { STATEMENT }` of it. A proc has one scope, so nothing changes for what is
declared behind it, and nothing after the parser knows about it. A loop in a proc with a `defer` is as fast as without.

At the top level of a file such a `try` would hide from other files what is declared in it. There the compiler
opens it at the `defer` and closes it where the file ends, and the statements between stay statements of the file.
`--check` gets the nested form of both (`defers_nested`).

## Why not something else

- **`with open(path) as f { ... }`.** Needs two more methods in classes and an agreement about what a file or a socket is (they are
  Ints here), and moves the block in again. `defer` works with every proc there is.
- **At the end of the proc, as in Go.** Then a `defer` in a loop collects work until the proc ends, which needs a list
  while the program runs, and files stay open longer than anybody thinks.
- **Closing by itself when nobody holds the value any more.** Machine code could, JavaScript cannot say when.

## Consequences

- A call in `return f(x)` behind a `defer` is no tail call, as in every `try`.
- The block is there once for each way out of the rest: a `defer` of ten lines in front of ten `return` is a hundred
  lines of machine code. Such a block belongs into a proc.
- The language server and the editor's grammar know the word. The extension's own server, which is going away, does not.
- Raw mode has no `try`, so it has no `defer`.
