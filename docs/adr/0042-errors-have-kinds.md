# 42. The kind of an error is the front of its text

2026-12-26. Accepted.

## Context

An error in OMG is a string, `"Kind: message"`. Programs could catch all errors
or none, and raise only a RuntimeError. Who wanted to handle a missing key
compared the front of the text and raised the rest again. That made a new
RuntimeError of it, with the old kind inside the message and a traceback that
began in the handler, so the place of the mistake was lost. This repository had
about 1,800 `except` blocks. Each took every error there is, a misspelt name in the
program included, and ten or so raised some of them again.

Other languages have classes for errors, with fields and one below the other.

## Decision

A kind stays what it was: a name at the front of the text.

- `raise("ConfigError", "no port")` raises an error of any kind. Nothing declares it.
- `except err: KeyError | IndexError { }` takes errors of these kinds, several
  `except` may follow a `try`, and the first that fits runs. One without a kind
  comes last. What nobody takes goes on.
- `raise()` in an `except` block raises the same error again.
- An error that goes on, past an `except`, through `finally` or with `raise()`,
  keeps the places it came through. An uncaught one shows where it began.

The parser makes the blocks of a `try` into one that compares the front of
the text. The bytecode has no new instruction, only two more kinds of `RAISE`: the
text has its kind in front already, and the same with the places kept. So the
VM, machine code, C and JavaScript cannot disagree on which block runs.

`except KeyError { }` is an error of its own. Read as Python it means that
kind, but here the name behind `except` is a variable, and it took every error.

## Why not classes

An error would be an object, and every program that reads `err` as a text would
have to change. An error would need its class where it is raised and where it is
caught, so a module would have to be imported to name what it raises. The
runtimes raise errors where no class exists: in the VM, in the runtime in raw
mode, and in C. What classes would add is fields, and nobody has asked for them so far:
a program that wants to give more than a sentence can return it.

What a name costs is that a misspelt one is not noticed. `omg --check` looks for
kinds in an `except` that nothing in the program raises and that are nearly one that
is, and says so. It does not complain about others, because it does not see the
errors that a program passes on from texts.

## Consequences

- The kind is found by comparing up to the colon, so a kind is a name: letters,
  digits and `_`. A literal that is not is refused by the compiler.
- There is no kind that includes others. `except err: A | B` lists them.
- The places belong to the handler, which can catch other errors before it raises
  its own again. It keeps them in a variable of the compiler, beside the text (since
  29 December 2026; before that the last error that was caught took their place).
  That costs an error on its way through such a handler about 30 ns in machine code.
- 32 places are kept, the innermost. An error from deeper inside, raised again,
  shows a gap.
- New kinds that the runtimes raise go into `ERROR_KINDS` in
  `src/compiler.omg` and in the extension's `parser.ts`.
