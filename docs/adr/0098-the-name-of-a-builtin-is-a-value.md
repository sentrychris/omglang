# 98. The name of a builtin is a value

2026-12-29. Accepted; built.

## Context

A proc is a value: `list.sort_on(words, last_letter)`. A builtin was not. `list.map(words, length)` was an
UndefinedIdentError, although `length(words)` works, and a program had to write `proc(w) { return length(w) }`. It is
one of the first things that people try who learn the language, and since
[decision 95](0095-a-name-that-nothing-declares.md) such a program would not even begin. There was no good answer to
"what is `length`, then?".

## Decision

Where a name is read that means nothing else, and it is the name of a builtin (or `panic` or `raise`), it is a proc that
calls the builtin.

    emit list.map(["one", "three"], length)          # [3, 5]
    alloc show := {"hex": hex, "bits": binary}
    emit length == length                            # true: it is one value, wherever it is read

- **It is a proc in every way**: `type_of` says so, it is printed as `<proc>`, it takes the numbers of arguments that the
  builtin takes, and a wrong number or a wrong kind is the same error.
- **What the program declares goes first**, as everywhere: a parameter `length` is that parameter.
- **A statement that is only such a name stays an error** before the program begins: `except e { raise }` and
  `exit` would do nothing and say nothing about it. What is told says how it is called.
- `omg --check` knows what it takes and gives: `apply(chr, "a")` is reported where `apply` wants a `proc(String): Int`.
- Calling a builtin by its name is as fast as before, and what does not read such a name has nothing in it for this. A
  program that does gets one small proc for each, made before its first line, so a call through the value costs one call
  more than a direct one.
- In raw mode there is no such value, because there is nothing that could hold one.

## Why not something else

- *A new kind of value, a builtin.* Every place that asks "is it a proc?" would have to know it, in four runtimes and in
  programs.
- *Making the proc where the name stands.* Then `length == length` would be false, and a loop would make one each time.

## Consequences

- The compiler adds the procs (`cc_builtin_value`), as text that it compiles with the program. No back end and no
  runtime knows of it.
- In a traceback the builtin's error is in the line that calls the value, like that of a direct call.
- A misspelt name that happens to be that of a builtin is a value now and no error before the program runs:
  `emit [floor]` prints `[<proc>]`. `--check` finds many of these by the kinds.
