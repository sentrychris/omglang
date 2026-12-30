# 105. What a program declares goes before a builtin of the same name, also when it is called

2026-12-29. Accepted; built, tested.

## Context

[ADR 83](0083-what-stays.md) promises that one more builtin breaks no program. That was true for the procs
and classes of a program. It was not for its variables:

```omg
proc sorted(xs, same) {
    ...
    if same(a, b) { ... }
}
```

This ran with 0.3.0. The next version has a builtin `same`, and there the parameter is passed over without a word:
the builtin is called. Every builtin that comes takes such a name away from somebody.

It was so on purpose. `alloc length := length(xs)` was to be possible, with a call of the builtin behind it. That had
been the only way to read the name before the name of a builtin became a value ([ADR 98](0098-the-name-of-a-builtin-is-a-value.md)); since then
`length` alone means the variable, and `length(xs)` in the next line something else.

## Decision

**A name means what the program declared, whether it is read or called.** A proc or a class counts in the whole file or
proc that declares it, as before. A variable, a parameter, the variable of a loop or of a pattern counts from its declaration
on; in procs, a variable of the file counts wherever it stands.

So `alloc floor := floor(2.5)` still works: while the right side is worked out there is no variable yet. After it,
`floor(3.5)` is a TypeError, "an Int is not a proc and cannot be called", and `omg --check` says it before the program runs.

## Why not something else

- **Only for builtins that are new**, and the old ones as they were. Nothing would break, and nobody could say what a call means
  without the list of the builtins of 0.3.0.
- **An error for one version**, as rule 2 of ADR 83 wants for a change of meaning. The rule leaves out repairs of what contradicts the
  specification, and `names.builtin` says "it means what was declared". What changes without an error
  is only a program that has a proc in a variable, calls it by its name, and until now got the builtin. That was a mistake in the
  program that nobody had seen.
- **To forbid such names for variables.** Then each new builtin would be an error in programs that had the name.

## Consequences

- One program of this repository had a call of a builtin where a variable has its name: `tools/audio/silk.omg`, above the
  declaration, so it does what it did.
  All others, some 1,300 files with the compiler and the browser among them, compile to the same bytes as before.
- *Can break a program*, in the changelog: "After `alloc length := length(xs)`, `length(ys)` calls the variable, which is a TypeError.
  Give the variable another name."
- `raise`, `panic` and `traceback` are such names too. They are no words of the language, and `raise()` in an `except` calls the
  program's own proc if it has one.
- `omg --check` and the language server follow it. They are asked by [`cc.calls_own`](../../src/compiler.omg).
