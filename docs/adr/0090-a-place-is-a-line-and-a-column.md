# 90. A place is a line and a column in one number

2026-12-29. Accepted; built.

## Context

An error at run time named the file and the line. `return a["x"] + b[5] + c[7]` has five places that can
fail, and "index 7 out of range" does not say which. The compiler knew: each token came from somewhere. But tokens, the
nodes of the tree and the table of lines in the bytecode held a line and nothing else.

## Decision

**A place is one Int: the line in its low 21 bits, the column above them.** A column counts letters
from 1, as editors do, and is 0 where nobody knows it or beyond 1023: so a
place is a positive number in 32 bits too, for C and JavaScript. `line_in(place)` and
`column_in(place)` in `src/compiler.omg` take it apart.

So nothing that hands a line on had to change. Tokens and nodes have a place where they had a line, the last
item; the bytecode has it in the same 32 bits (version `0x000201`). Only who *shows* or *compares* a line
asks for it with `line_in`; what knows nothing of columns (raw mode, debug information) takes the table through
`be.plain_lines`.

**The place of an instruction is what an error in it is about**, not where its expression begins:

| What fails | Its place |
| ---------- | --------- |
| an operator, `+=`, `in`, `is`, `..` | the operator |
| a call, `raise(...)` | the name that is called, or the bracket if there is none |
| `a[i]`, a slice | the bracket |
| `x.name` | the name |
| a type that does not fit | the variable, the parameter's type, or `return` |
| `for x in y`, `*y`, `**y` | `y`, or the star |
| `alloc [a, b] := y` | the pattern |

An expression that the compiler has finished leaves the place of the one around it, so that what is done with the
operands belongs to the operator and not to the last operand. That also changed lines: a call that goes over
several lines is on the line of its name. It was on that of its last argument.

## Why not something else

- *A third number for each instruction.* 4 bytes more in the file for each, and every place in the compiler, the back
  ends and the tools that hands on a line would have to hand on two.
- *The bytes from where to where*, to mark all of `b[5]`. Errors of the compiler do that; it has the source then. A program that is
  built has no source, and "line 4, column 19" is what editors can go to.
- *Finding the column from the source when an error is shown.* It would be a guess, and only where the source is.

## Consequences

- A line has 2 million values. A longer file has wrong lines, as it had before with 4 billion.
- `omg --check` and the compiler's own errors read as before.
- `tests/places/cases.omg` has a line for each kind of failure with a mark under what it is about.
- New syntax: give a node `tok_place(i)` of the token that an error in it is about, never `tok_line(i)`, and add
  a case there.
