# 3. Names

## Declaring

**[names.declare]** `alloc x := value` makes a variable and gives it a value. `x := value` gives one that is there another value.

```omg
;;;omg
alloc x := 1
x := 2
emit x                          # 2
```

**[names.unknown]** A name that nothing in the file declares where it could be seen, and that is no [built-in function](12-builtins.md), is an UndefinedIdentError before the program runs, wherever it stands. So
is `m.name` for a [module](10-modules.md) that has no such name.

```omg
;;;omg
alloc x := 1
x := 2
emit x                          # 2
proc never_called() { y := 3 }  # UndefinedIdentError, before it runs
```

**[names.unset]** A name that is declared and has no value yet when it is used is an UndefinedIdentError at that moment.

```omg
;;;omg
emit "it begins"                # it begins
emit x                          # UndefinedIdentError
alloc x := 1
```

**[names.what]** Names are declared by `alloc`, `proc`, `class`, `import`, `type`, `for`, `except`, the parameters of a proc and the names in a comprehension. They all share one space:
a proc and a variable cannot both be called `x` in one place.

```omg
;;;omg
proc x() { return 1 }
x := 5                          # a proc's name is a variable like others
emit x + 1                      # 6
```

**[names.once]** At the top level of a file a name is declared once. A second time is a SyntaxError, also in a block. Only `alloc` may stand again in another block, if neither of the two is in the other:
the branches of an `if`, two loops, a `try` and its `except`. It is the same variable, and gets another value.

```omg
;;;omg
alloc x := 1
if x == 1 { alloc y := "one" } else { alloc y := "more" }
emit y                          # one
for i in 0..3 { alloc y := i }
emit y                          # 2
```

```omg
;;;omg
if 1 in [1] { alloc x := 1 }
alloc x := 2                    # SyntaxError
```

```omg
;;;omg
if 1 in [1] { proc f() { return 1 } } else { alloc f := 2 }     # SyntaxError
```

**[names.again]** In a proc `alloc` may declare a name again, in the same block too. It gives the variable another value; whoever holds the variable from before, a nested proc, keeps that one.

```omg
;;;omg
proc f() {
    alloc x := 1
    alloc first := proc() { return x }
    alloc x := 2
    return [first(), x]
}
emit f()                        # [1, 2]
```

## Where a name is known

**[names.file]** What is declared at the top level of a file is known in the whole file, in procs too, and in no other file but through
[`import`](10-modules.md).

```omg
;;;omg
alloc count := 0
proc more() { count += 1 }
more()
more()
emit count                      # 2
```

**[names.proc]** What is declared in a proc, its parameters too, is known in this proc and in the procs in it. Each call has variables of its own.

```omg
;;;omg
proc f(n) {
    alloc mine := n
    if n > 0 { f(n - 1) }
    return mine
}
emit f(3)                       # 3
```

```omg
;;;omg
proc f() { alloc mine := 1 }
emit mine                       # UndefinedIdentError, before it runs
```

**[names.blocks]** A block is no place of its own: what is declared in an `if`, a loop or a `try` is known behind it, if the program came by there.

```omg
;;;omg
for i in 1..4 { alloc last := i * 10 }
emit [i, last]                  # [3, 30]
```

**[names.comprehension]** The names of a [comprehension](04-expressions.md) are known only in it, and hide others with the same name there.

```omg
;;;omg
alloc x := "outside"
emit [x * 2 for x in 1..4]      # [2, 4, 6]
emit x                          # outside
```

**[names.hide]** A name that a proc declares is its own in the whole proc, also above the declaration and when that is in a branch that does not run. It never means the variable of the same
name outside. Until it has a value, a use is an UndefinedIdentError.

```omg
;;;omg
alloc x := "outside"
proc f(set) {
    if set { alloc x := "inside" }
    return x
}
emit f(true)                    # inside
emit f(false)                   # UndefinedIdentError
```

**[names.builtin]** The names of [built-in functions](12-builtins.md) can be declared like others. Where one is, it means what was declared, whether it is read
or called. In the text of a proc before a variable of its own is declared, and at the top level before one of the file is, it means the function.
`raise`, `panic` and `traceback` are such names too, and no words of the language.

```omg
;;;omg
proc f() {
    alloc length := length("four") - 1
    return length
}
proc g(abs) { return abs(-1) }
emit [f(), length("four")]                      # [3, 4]
emit g(proc(x) { return "mine" })               # mine
alloc floor := floor(2.5)
emit floor                                      # 2
emit floor(3.5)                                 # TypeError
```

**[names.wildcard]** `_` is a name like others. Only in a [pattern](05-statements.md) it takes nothing, and a proc may have several parameters of this name, of which the last is the one that `_` means.

```omg
;;;omg
proc third(_, _, c) { return c }
alloc [a, _, _] := [1, 2, 3]
emit [third(7, 8, 9), a]        # [9, 1]
```

## Before a declaration

**[names.procs-first]** The procs of the top level of a file can be called above the line where they stand, and their names used as values there. Variables and classes are there from their declaration on.

```omg
;;;omg
emit twice(4)                   # 8
alloc table := {twice: twice}
proc twice(n) { return n * 2 }
emit table.twice(5)             # 10
emit later                      # UndefinedIdentError
alloc later := 1
```

**[names.procs-given]** When a file gives the name of a proc another value somewhere, each use of the name means what it holds at that moment.

```omg
;;;omg
proc f(n) { return n < 2 ? n : f(n - 1) + f(n - 2) }
alloc plain := f
alloc calls := 0
f := proc(n) {
    calls += 1
    return plain(n)
}
emit [f(5), calls]              # [5, 15]
```

**[names.above]** A nested proc can use only what the proc around it declares above. What is declared further down is a SyntaxError.

```omg
;;;omg
proc outer() {
    proc inner() { return late }                # SyntaxError
    alloc late := 1
    return inner()
}
```

## What a nested proc holds

**[names.hold]** A nested proc shares the variables of the procs around it: it sees later changes, and what it gives them they see. They live as long as somebody holds the nested proc.

```omg
;;;omg
proc counter() {
    alloc n := 0
    return [proc() { n += 1 }, proc() { return n }]
}
alloc [more, now] := counter()
more()
more()
emit now()                      # 2
```

**[names.turns]** In a proc an `alloc` makes a new variable each time that it runs, and so do the names of a `for` and of a comprehension in each turn. So what a proc made in one turn holds, no other turn changes.

```omg
;;;omg
proc makers() {
    alloc out := []
    for i in 0..3 {
        alloc double := i * 2
        append(out, proc() { return [i, double] })
    }
    return [f() for f in out]
}
emit makers()                   # [[0, 0], [1, 2], [2, 4]]
```

**[names.turns-top]** At the top level of a file there is one variable for each name, and what is made there in a loop sees its last value.

```omg
;;;omg
alloc out := []
for i in 0..3 { append(out, proc() { return i }) }
emit [f() for f in out]         # [2, 2, 2]
```

**[names.self-call]** A nested proc can call itself. Two of them cannot call each other, since each would have to stand below the other; procs at the top level can.

```omg
;;;omg
proc sum(xs) {
    proc from(i) { return i == length(xs) ? 0 : xs[i] + from(i + 1) }
    return from(0)
}
emit sum([1, 2, 3])             # 6
```
