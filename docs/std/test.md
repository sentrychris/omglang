<!-- Made from std/test.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/test

Checks for your own programs.

```omg
import "std/test" as test
```

Tests are in files whose names end in `_test.omg`. Each proc there whose name begins with
`test_` is one, and `omg --test` runs them all:

```omg
import "tip.omg" as tip

proc test_two_share_evenly() {
    test.eq(tip.share(50.0, 2), 25.0)
}

proc test_nobody_cannot_share() {
    test.raises(proc() { tip.share(50.0, 0) }, "ValueError")
}
```

A check that does not hold raises an AssertionError, which ends its test, and the others
still run. So does any other error, and `facts CONDITION` is a check as well. For each test
that failed you see what was expected, and the line:

```
  FAIL  test_two_share_evenly: expected 25.0, got 24.0
          File "/home/ada/tip_test.omg", line 5, column 10, in test_two_share_evenly
            test.eq(tip.share(50.0, 2), 25.0)
                 ^^
```

`omg --test --only share` runs those with "share" in their names.

| | |
| --- | --- |
| [`eq`](#eq) | Is this value `expected`? |
| [`ne`](#ne) | Is this value anything but `unexpected`? |
| [`check`](#check) | Is `cond` true? |
| [`approx`](#approx) | Do two numbers differ by `eps` at most? |
| [`raises`](#raises) | Does calling `fn` raise an error of this kind, or any if none is named? |
| [`skip`](#skip) | Leave the test that is running, because it cannot be done here. |
| [`run`](#run) | Run the tests of a module: each proc whose name begins with `test_`, or only those with `only` in their names. |
| [`suite`](#suite) | The other way, for a program that is its own test: a set of checks that are counted, and go on after one that does not hold. |

## eq

```omg
test.eq(actual, expected, label := none)
```

Is this value `expected`? If not, the message says both, and for something long where
they begin to differ. Every check here takes a `label` at the end, a text that stands in front
of the message.

```omg
test.eq(1 + 1, 2)
test.eq([1, 2], [1, 3], "the sum")         # AssertionError
```

## ne

```omg
test.ne(actual, unexpected, label := none)
```

Is this value anything but `unexpected`?

```omg
test.ne("a", "b")
```

## check

```omg
test.check(cond, label := none)
```

Is `cond` true?

```omg
test.check(length("abc") > 2, "the text is long enough")
```

## approx

```omg
test.approx(actual: Int | Float, expected: Int | Float, eps: Int | Float := 0.000000001, label := none)
```

Do two numbers differ by `eps` at most? Floats are rarely equal: `0.1 + 0.2 == 0.3` is false.

```omg
test.approx(0.1 + 0.2, 0.3)
```

## raises

```omg
test.raises(fn: Proc | Dict, kind: String := "", label := none): String
```

Does calling `fn` raise an error of this kind, or any if none is named? It gives the text
of the error, for a closer look.

```omg
alloc said := test.raises(proc() { int("x") }, "ValueError")
str_find(said, "'x'") > 0                  # true
```

## skip

```omg
test.skip(why: String)
```

Leave the test that is running, because it cannot be done here. It counts as skipped.

```omg
proc test_links() {
    if env_get("OS") == "Windows_NT" { test.skip("Windows asks for a right to make links") }
    ...
}
```

## run

```omg
test.run(module: Dict, only: String := "", all: Bool := false, before: Proc? := none): Dict
```

Run the tests of a module: each proc whose name begins with `test_`, or only those with `only`
in their names. `omg --test` does this with every file. What failed is printed, and with
`all` also what did not. It gives `{passed, failed, skipped}`. `before` is called before each
test, with that as it is then and the name of the test.

```omg
import "tip_test.omg" as tip_test
test.run(tip_test).failed                  # 0
```

## suite

```omg
test.suite(name: String): Dict
```

The other way, for a program that is its own test: a set of checks that are counted, and go on
after one that does not hold. It begins with a name and gives a dict with these procs; the `label` says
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

`omg --test` takes such a file as one test, which fails if the program ends with an exit code
other than 0.
