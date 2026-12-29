<!-- Made from std/test.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/test

Checks for your own programs.

```omg
import "std/test" as test
```

A file whose name ends in `_test.omg` holds checks, and `omg --test` runs all that it
finds:

```omg
import "tip.omg" as tip
alloc t := test.suite("tip")
t.eq(tip.share(50.0, 2), 25.0, "two share evenly")
t.raises(proc() { tip.share(50.0, 0) }, "ValueError", "nobody cannot share")
t.finish()
```

A check that fails says so, and the others still run. `finish` ends the program with
the exit code 1 if any did.

| | |
| --- | --- |
| [`suite`](#suite) | Begin a set of checks with this name. |

## suite

```omg
test.suite(name: String): Dict
```

Begin a set of checks with this name. It gives a dict with these procs; the `label` says
what a check is about, and may be left out:

- `check(cond, label)`: `cond` is true
- `eq(actual, expected, label)`: both are equal
- `ne(actual, unexpected, label)`: they are not
- `approx(actual, expected, eps, label)`: the two numbers differ by `eps` at most
- `raises(fn, kind, label)`: calling `fn` raises an error of this kind, or any if it is ""
- `passed()`, `failed()`: how many checks did
- `summary()`: print a line that says how it went, and give true if none failed
- `finish()`: the same, and end the program with exit code 1 if one failed

An example:

```omg
alloc t := test.suite("sums")
t.eq(1 + 1, 2)                             # true
t.passed()                                 # 1
```
