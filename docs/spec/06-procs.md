# 6. Procs

**[procs.call]** `f(a, b)` calls what `f` is: a Proc, [a class](07-classes.md) or a Dict with something to call under `__call__`. Anything else is a TypeError. Its parameters are new variables with the values, in their order.

```omg
;;;omg
proc change(n, xs) {
    n := 100
    append(xs, n)
}
alloc n := 1
alloc xs := []
change(n, xs)
emit [n, xs]                    # [1, [100]]
emit {__call__: proc(x) { return x + 1 }}(5)    # 6
emit "change"(1, 2)             # TypeError
```

**[procs.parameters]** The parameters of a proc have different names, but `_` may stand there several times. The same name twice is a SyntaxError.

```omg
;;;omg
proc f(a, a) { return a }       # SyntaxError
```

**[procs.count]** A call gives a value for each parameter, no more and no fewer, but for those with a default value. Otherwise it is a TypeError. Where the call names what it calls, it is a SyntaxError before the program runs, also in a line that is never reached: a proc or a class by its name, `module.name` of a file that is imported at the top level, `super.init`, and a built-in function. Of a class that is so only when its name gets no other value and `init` is its own or that of a class above that is known in the same way.

```omg
;;;omg
proc f(a, b) { return a + b }
alloc g := f
emit g(1)                       # TypeError
```

```omg
;;;omg
proc f(a, b) { return a + b }
emit f(1)                       # SyntaxError
```

```omg
;;;omg
import "std/str" as str
if false { emit str.trim("a", 2) }      # SyntaxError
```

**[procs.defaults]** `b := e` gives a parameter a value for calls that leave it out. `e` is worked out in each such call, from left to right, and sees the parameters before it. A name that is the parameter itself or a later one is a SyntaxError, also where a variable around the proc has that name. Behind a parameter with a default value each has one, or it is a SyntaxError.

```omg
;;;omg
proc f(a, b := [], c := length(b)) {
    append(b, a)
    return [b, c]
}
emit [f(1), f(2), f(3, [0])]    # [[[1], 0], [[2], 0], [[0, 3], 1]]
```

**[procs.names]** `name: e` in a call gives the parameter `name` the value of `e`. Such arguments stand behind those without a name, in any order. The values of all arguments are worked out in the order in which they stand, after them the default values of parameters that got none. It works for whatever can be called: a proc, a method, a class with the parameters of its `init`, `super.m(...)`, `x |> f(b: e)`.

```omg
;;;omg
proc size(width, height := width * 2, name := "none") { return f"{name} {width} {height}" }
emit size(1, name: "a")         # a 1 2
alloc seen := []
proc note(x) { append(seen, x) return x }
emit size(height: note(5), width: note(4))      # none 4 5
emit seen                       # [5, 4]
alloc f := size
emit f(name: "b", width: 3)     # b 3 6
class Point { proc init(x, y := 0) { self.x := x self.y := y } }
emit Point(y: 1, x: 2).x        # 2
```

**[procs.names-wrong]** A name that no parameter has, a parameter that gets two values, and one without a default value that gets none are errors: a SyntaxError where a wrong number of arguments [is one](#6-procs), otherwise a TypeError. The same name twice in one call, a name that begins with `_`, and an argument without a name behind one that has a name are a SyntaxError everywhere.

```omg
;;;omg
proc size(width, height := 1) { return [width, height] }
emit size(1, heigth: 2)         # SyntaxError
```

```omg
;;;omg
proc size(width, height := 1) { return [width, height] }
alloc f := size
emit f(1, width: 2)             # TypeError
```

```omg
;;;omg
proc size(width, _height := 1) { return width }
emit size(1, _height: 2)        # SyntaxError
```

**[procs.names-builtin]** The parameters of a built-in function have no names. `length(x: "a")` is a SyntaxError; through a variable it is a TypeError.

```omg
;;;omg
alloc f := length
emit f(x: "a")                  # TypeError
```

**[procs.result]** `return e` ends the call with the value of `e`. `return` alone and the end of the block give `none`.

```omg
;;;omg
proc first(xs) { for x in xs { return x } }
emit [first([7, 8]), first([]) == none]         # [7, true]
```

**[procs.value]** A proc is a value. Each time that a nested proc or one without a name is worked out it is a new one, which holds [the variables around it](03-names.md).

```omg
;;;omg
proc adder(n) { return proc(x) { return x + n } }
alloc five := adder(5)
alloc ten := adder(10)
emit [five(1), ten(1)]          # [6, 11]
```

**[procs.generator]** A proc with a `yield` in its own block, wherever that stands in it, is a generator proc. A call gives values to its parameters and tests their types, and carries out nothing of the block. It gives a new object of the class `Generator`, which every file knows without an import; a name that the program declares comes first. The class has one type parameter, [what is yielded](08-types.md): `Generator<Int>`.

```omg
;;;omg
proc count(to: Int) {
    emit "begins"
    for i in 0..to { yield i }
}
alloc g := count(2)
emit g is Generator
emit g.next()
count("two")                    # TypeError
```

```output
true
begins
0
```

**[procs.yield]** `yield e` gives the value of `e` to whoever asked the generator, which stands still there until it is asked again. `return` and the end of the block end it. `return e` in a generator proc, and a `yield` outside of all procs or in an `init`, is a SyntaxError.

```omg
;;;omg
proc some(n) {
    yield "a"
    if n == 1 { return }
    yield "b"
}
emit [[*some(1)], [*some(2)]]           # [["a"], ["a", "b"]]
```

```omg
;;;omg
proc both() { yield 1 return 2 }        # SyntaxError
```

**[procs.next]** `g.next()` runs the generator on to its next `yield` and gives that value. Once the generator has ended it gives `none`, and `g.next(v)` gives `v`. An error in the block comes out here and ends the generator. Asked by its own block, it raises a RuntimeError.

```omg
;;;omg
proc one() { yield 1 }
alloc g := one()
emit [g.next(), g.next("over"), g.next("over")]         # [1, "over", "over"]
proc bad() { yield 1 raise("ValueError", "no") }
alloc b := bad()
b.next()
try { b.next() } except err { emit err }                # ValueError: no
emit b.next("over")                                     # over
alloc me := none
proc itself() { yield me.next() }
me := itself()
me.next()                                               # RuntimeError
```

**[procs.generator-for]** `for` asks a generator for one value for each turn, and `for i, x in g` counts them from 0. However the loop ends, the generator ends with it, as by `g.close()`; a value behind `return` is worked out before.

```omg
;;;omg
proc count() {
    alloc n := 0
    loop true {
        n += 1
        yield n
    }
}
for i, x in count() {
    if x == 3 { break }
    emit [i, x]
}
```

```output
[0, 1]
[1, 2]
```

**[procs.close]** `g.close()` ends the generator. If it stands at a `yield`, that raises a `CancelledError`, so that `finally` and `defer` are carried out. This error goes no further than `close()`; another one that comes out of the block does, in place of one that is under way. A `yield` on this way out is a RuntimeError. Closed once more, or before its block has begun, nothing happens.

```omg
;;;omg
proc open() {
    try { yield 1 } finally { emit "closed" }
}
for x in open() { break }                               # closed
alloc g := open()
g.close()
g.close()
proc stubborn() {
    try { yield 1 } finally { yield 2 }
}
for x in stubborn() { break }                           # RuntimeError
```

**[procs.generator-once]** A `for`, a comprehension, `[*g]`, `x in g` and `close()` each have the generator for good. Going through it once more is a ValueError. After `next()` they get what is left.

```omg
;;;omg
proc three() { yield 1 yield 2 yield 3 }
alloc g := three()
g.next()
emit [x * 10 for x in g]                                # [20, 30]
for x in g { emit x }                                   # ValueError
```

**[procs.generator-all]** Comprehensions and `[*g]` ask for all values first. `x in g` asks until one is equal, and closes the generator.

```omg
;;;omg
proc two() {
    yield 1
    emit "between"
    yield 2
}
emit 1 in two()
emit [*two()]
```

```output
true
between
[1, 2]
```

**[procs.generator-left]** When a generator that has not ended is held by nobody any more, nothing of its block is carried out, no `finally` either.

Not tested: that something does not happen, at a time that is [left open](11-memory.md).

**[procs.tail]** `return f(x)` for a proc of the top level, outside of a `try` and a `defer`, takes no more room however often it goes on like that. Not in [JavaScript](13-differences.md).

<!-- omg: not in JavaScript -->
```omg
;;;omg
proc down(n) { return n == 0 ? "bottom" : down(n - 1) }
proc count(n) {
    if n == 0 { return "done" }
    return count(n - 1)
}
emit count(3000000)             # done
```

**[procs.depth]** Every other call takes some room until it returns. How deep calls can go is [left open](11-memory.md); when there is no more room it is a RuntimeError.

```omg
;;;omg
proc deeper(n) { return 1 + deeper(n + 1) }
emit deeper(0)                  # RuntimeError
```
