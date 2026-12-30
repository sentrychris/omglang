# 84. Generators: a proc that hands out one value after the other

2026-12-29. Accepted; built, tested.

## Context

`for` goes through lists, dicts, texts, ranges and, since [ADR 80](0080-operators-for-classes.md), objects whose class has an
`__iter__`. All of these have everything there before the loop begins. What comes bit by bit (the lines of a large
file, rows of a database, pages of an answer, the nodes of a tree, numbers without an end) needs either a list of all of it first, or a
callback for each, as `files.each_line(path, fn)`. From a callback nobody can `break` or `return`.

[ADR 76](0076-tasks.md) brings coroutines to every back end: a proc that can stand still in the middle. That is what a generator needs.

## Decision

A proc with a `yield` in it is a **generator proc**. A call of it runs nothing of its body; it gives a `Generator`. `for` runs it from one `yield` to the next.

```omg
proc pieces(path) {
    alloc f := file_open(path, "rb")
    defer file_close(f)
    loop true {
        alloc piece := file_read(f, 65536)
        if piece == [] { return }
        yield piece
    }
}

for piece in pieces("film.mkv") {
    if 0 in piece { break }                 # the file is closed here
}
```

**`yield VALUE`** is a statement, at any depth of the proc: in loops, in `try`, behind a `defer`. It belongs to the nearest proc around it, a method or a proc
without a name as well, and it counts wherever it stands, also where the program never gets to. At the top level of a file and in an `init` it is a
SyntaxError, and so is `return VALUE` in the same proc as a `yield`: the values are what is yielded. A plain `return` ends it, and so does the end of the body.

**`for x in g`** and **`for i, x in g`**, where `i` counts from 0 as for a list. The body of the loop and that of the generator take turns; nothing is worked out ahead.
- **However the loop ends, the generator ends with it**: after the last value, by `break`, by `return` and by an error. If it is still standing at a `yield`, a
  `CancelledError` is raised there, so what stands in its `finally` and `defer` is carried out. An `except` without kinds lets
  that error pass (ADR 76). A `yield` on this way out is a RuntimeError.
- An error in the generator comes out at the `for`. The traceback has the line of the loop and those in the generator. An error on the
  way out, in a `finally`, takes the place of the one that ended the loop.
- `return f(x)` in the loop works out `f(x)` first, and then the generator ends.
- **A second loop over the same generator is a ValueError.** It has nothing left, and a loop that silently does nothing is what
  everybody who uses these in Python runs into once. Calling the proc again gives a new one. The same holds after `close()` and for whatever
  else goes through all of it; after a `next()` that has found the end a loop just has no turns.
- A generator that is asked for a value while it is working one out, by itself, raises a RuntimeError.

**A `Generator` is an object** of a class that is there without an import, as builtins are. A class of the program with that name comes first.

| | |
| - | - |
| `g.next()`, `g.next(otherwise)` | the next value. `none`, or `otherwise`, when there is none left, however often one asks |
| `g.close()` | ends it, as `for` does. More than once does no harm |

These are for whoever cannot use a loop: two generators side by side, a header before the rest. After some `next()` a `for` takes what is left.
One that nobody goes through or closes to its end gives back its memory when nobody holds it any more, but its `finally` does not run: machine code could say when,
JavaScript could not.

**Everything else that goes through values takes a generator too**: `[f(x) for x in g]`, `{k: v for ...}`, `[*g]`, `x in g`, and
`__iter__`, which is best written as one:

```omg
class Tree {
    proc __iter__() {
        if self.left != none { for x in self.left { yield x } }
        yield self.value
        if self.right != none { for x in self.right { yield x } }
    }
}
```

Comprehensions and `[*g]` make a list of the values first, so they do not end with a generator that has no end. `x in g` asks for one value
after the other, stops at the first that is equal and ends the generator. `g[0]` and
destructuring do not work: put it into a list.

**Types.** `proc pieces(path: String): Generator`, or `Generator<Bytes>` to say what it yields (ADR 75). That is a promise like the items
of a list: nothing looks at it while the program runs. `omg --check` compares it with each `yield`, and follows what is yielded to the
variable of the loop, to `next()` and into lists, whether it is written or not.

**`yield` is a word only at the beginning of a statement, with a value behind it on the same line.** Before `(`, `[`, `-` and `+` it stays a name in a file that declares
something called `yield`. Without such a declaration that line was an error before (ADR 95), so no program changes.

## How

- The parser turns the body into a proc without parameters inside the proc, and the proc returns `Generator(co_make(that))`. So parameters and their types
  are tested when it is called, not at the first `yield`, and every later part of the compiler sees procs that it knows. `yield` is `co_rest`. A
  parameter that the body declares once more moves into it, because it is one variable in every other proc.
- The class and what `for` calls are OMG, in `compiler.omg`, like the procs for operators. No back end learns anything but coroutines.
- **Only a program that has a `yield` somewhere, in any of its files, has other loops than before.** There a `for` whose source may be a generator
  is two loops: the ordinary one, as fast as ever, and one around it that fetches the next value into a list of one. Around both stands a `finally` that
  ends the generator. A loop over a list so pays once per loop, and nothing per turn. A range, a list that is written there, and the
  result of a builtin are never a generator, and stay as they are.

## Why not something else

- **`proc*` or a word in front of the proc.** One more thing to write, and to forget. The type of the result says it where somebody wants it said.
- **`alloc answer := yield question`**, to send something in. That is what coroutines were used for before there were tasks; OMG has tasks.
- **`yield from other`.** It is `for x in other { yield x }`. It costs a switch for each level, so a walk through a deep tree is better
  written with a list of what is still to do.
- **`(x * x for x in numbers)`.** Looks like brackets around something and means a proc. A list is mostly fine; if not, a proc with a name is.
- **`__next__` and an error that says that it is over**, Python's protocol. Every loop would have to catch an error at its end, in every back end, and
  a class with an `__iter__` that yields does the same in half the lines.
- **Turning the body into a state machine**, as C# and Rust do. Faster by some 50 ns for each value, and `yield` in a `try` in a loop is where such
  compilers have their mistakes. Could be done later for simple bodies without anybody noticing.
- **Lazy comprehensions and `[*g]`.** Each would need the two loops and the `finally`, in the middle of an expression. The only
  difference is the order of what generator and comprehension print, and the memory for the list.

## Consequences

- In a program with generators, `return f(x)` in such a loop is no tail call, as in every `try`.
- Each generator that stands still has a stack of its own: 5 to 6 KB of memory in machine code. Twenty thousand at once take 120 MB; a million are too many.
- `std/` can get `iter` (`take`, `zip`, `chain` and so on) and lines of files that come one by one.
