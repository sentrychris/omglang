# 6. When things go wrong

## An error ends the program

```omg
;;;omg
proc share(cake, people) { return cake / people }

emit share(12, 4)               # 3.0
```

With nobody there, dividing makes no sense, and the program ends with a message:

<!-- file: cake.omg -->
<!-- omg: wrong -->
```omg
;;;omg
proc share(cake, people) { return cake / people }

emit share(12, 0)
emit "This line is never reached."
```

```console
$ omg cake.omg
Traceback (most recent call last):
  File "...cake.omg", line 4, column 6, in <top-level>
    emit share(12, 0)
         ^^^^^
  File "...cake.omg", line 2, column 40, in share
    proc share(cake, people) { return cake / people }
                                           ^
ZeroDivisionError: ...
```

The last line has the kind of error and what happened. Above it is how the program got there:
line 4 called `share`, and in there line 2 went wrong, at the `/` in column 40.

## Going on after an error

`try` tries something, and `except` says what to do if it fails:

```omg
;;;omg
proc share(cake, people) {
    try {
        return cake / people
    } except err: ZeroDivisionError {
        return cake
    }
}

emit share(12, 4)               # 3.0
emit share(12, 0)               # 12
```

Behind the name `err` and a colon stands the kind of error it is meant for. Errors of other
kinds go on as if there were no `try`. That is what you want: `share("cake", 4)` is an error
too, and it should not be mistaken for a cake without guests. `err` is a text with the kind
and the message.

Kinds that you meet often:

| | |
| --- | --- |
| `ValueError` | The kind of value is right, but not this one: `int("twelve")` |
| `TypeError` | A value of the wrong kind: `length(5)` |
| `KeyError` | A dict has no such key |
| `IndexError` | A list or a text has no such place |
| `FileError` | The system cannot do it with this file: `FileError.NotFound` when there is none |
| `UndefinedIdentError` | A name that has no value yet. One that is misspelt is found before the program begins |

`finally` is for what has to be done in any case, whether it went well or not:

```omg
;;;omg
proc work() {
    emit "lights on"
    try {
        emit "working"
        return "done"
    } finally {
        emit "lights off"
    }
}
emit work()
```

```output
lights on
working
lights off
done
```

`defer` says the same in the line behind the one that makes it necessary. What stands behind
it is done when the block ends, however it ends:

```omg
;;;omg
proc work() {
    emit "lights on"
    defer emit "lights off"
    emit "working"
    return "done"
}
emit work()
```

```output
lights on
working
lights off
done
```

## Raising an error yourself

When a proc is given something it cannot work with, it says so at once. Otherwise the program
goes wrong much later, somewhere else, and nobody sees why:

```omg
;;;omg
proc price(amount, count) {
    if count < 1 { raise("ValueError", f"there is no price for {count} pieces") }
    return amount * count
}

try {
    emit price(5, 0)
} except err: ValueError {
    emit err                    # ValueError: there is no price for 0 pieces
}
```

The kind may be one of your own: `raise("SoldOutError", "no apples left")`. With a dot it gets
parts, for whoever wants to know more exactly:

```omg
;;;omg
proc order(fruit) {
    if fruit == "kiwis" { raise("OrderError.Unknown", f"we never have {fruit}") }
    raise("OrderError.SoldOut", f"no {fruit} left")
}

for fruit in ["kiwis", "apples"] {
    try {
        order(fruit)
    } except err: OrderError.SoldOut {
        emit f"Try again tomorrow: {err}"
    } except err: OrderError {          # all the others
        emit err
    }
}
```

```output
OrderError.Unknown: we never have kiwis
Try again tomorrow: OrderError.SoldOut: no apples left
```

For somebody who uses your program, a traceback is no help. When they made the mistake,
`exit_with_error("tasks: there is no task 9")` ends the program with this one line.

## Is it there?

Most of the time no error is needed. Ask first, say with `??` what to take when there is
nothing, or use a proc that gives `none`:

```omg
;;;omg
import "std/str" as str

alloc settings := {width: "80"}
alloc width := str.to_int(settings.width, 100)
alloc height := str.to_int(settings.height ?? "", 40)
emit f"{width} by {height}"             # 80 by 40
emit file_exists("no such file")        # false
```

## Finding a mistake

- Read the message from below, and look at the line it names.
- A misspelt name and a call with too few values or too many are found before the first line runs.
  `omg --check program.omg` also finds fields that an object does not have and values of the wrong kind,
  without running anything. And it names lines that do nothing, such as `list.sort(names)`, which gives a new list that
  nobody takes, and a proc whose last line is a value without `return`.
- Put `emit f"here: {width}"` where you want to know what a variable holds.
- `facts width > 0` ends the program with an AssertionError when it is not so. It says what
  you take for granted, and shows when you are wrong about it.
- In an `except` block, `traceback()` says where the error came from, line by line. Write it
  into the log of a program that has to go on.
- `omg --build --debug` makes a program that a [debugger](../07-debugging.md) can stop at any
  line.

## Tests

A test is a program that uses yours and checks what it gives. You run it after every change,
and it notices what you broke without meaning to.

<!-- file: words.omg -->
```omg
;;;omg
import "std/str" as str

# The longest word of a text; the first one if several are as long.
proc longest(text) {
    alloc best := ""
    for word in str.words(text) {
        if length(word) > length(best) { best := word }
    }
    return best
}
```

Tests are in a file beside it whose name ends with `_test.omg`. Each proc there whose name begins
with `test_` is one:

<!-- file: words_test.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/test" as test
import "words.omg" as words

proc test_longest() {
    test.eq(words.longest("the quick brown fox"), "quick")
    test.eq(words.longest("a b c"), "a")
}

proc test_no_words() {
    test.eq(words.longest(""), "")
}
```

`omg --test` finds these files in a folder and runs all of them:

```console
$ omg --test .
  PASS  words_test.omg (2 tests, ... ms)
---
2 test(s): 2 passed, 0 failed (... ms)
```

`test.eq(actual, expected)` is the check you need most. There are also `test.raises` for errors,
`test.approx` for numbers with a point and [a few others](../std/test.md), and `facts` works as well.
Suppose somebody writes `>=` in place of `>` in `longest`, so that the last one of several wins:

<!-- file: words.omg -->
<!-- omg: not on a page -->
```omg
;;;omg
import "std/str" as str

proc longest(text) {
    alloc best := ""
    for word in str.words(text) {
        if length(word) >= length(best) { best := word }
    }
    return best
}
```

The test says what it expected, what came, and where:

```console
$ omg --test .
  FAIL  test_longest: expected "quick", got "brown"
          File ".../words_test.omg", line 6, column 10, in test_longest
            test.eq(words.longest("the quick brown fox"), "quick")
                 ^^
  FAIL  words_test.omg (2 tests, ... ms)
---
2 test(s): 1 passed, 1 failed (... ms)
```

With many tests, `omg --test --only longest .` runs those with "longest" in their names. And
`omg --test --cover .` says which lines of your programs no test ever ran; there is an example
[on the page about a project](13-project.md#its-tests).

A test that ends the whole program, with `exit(0)` say, has failed: what comes after it did not run. One that never
ends is stopped after ten minutes, or after five seconds with `omg --test --timeout 5 .`

## Try it yourself

Change `longest` so that it leaves out a comma or a point at the end of a word, and write the
test for it first. See it fail, then make it pass.

<details>
<summary>An answer</summary>

The test:

<!-- omg: part -->
```omg
proc test_longest_without_commas() {
    test.eq(words.longest("cats, elephants."), "elephants")
}
```

The change, at the beginning of the loop:

<!-- omg: part -->
```omg
word := str.trim_suffix(str.trim_suffix(word, ","), ".")
```

</details>

Next: [a tool for the command line](07-command-line-tool.md)
