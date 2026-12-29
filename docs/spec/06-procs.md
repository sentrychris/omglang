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

**[procs.defaults]** `b := e` gives a parameter a value for calls that leave it out. `e` is worked out in each such call, from left to right, and sees the parameters before it. Behind a parameter with a default value each has one, or it is a SyntaxError.

```omg
;;;omg
proc f(a, b := [], c := length(b)) {
    append(b, a)
    return [b, c]
}
emit [f(1), f(2), f(3, [0])]    # [[[1], 0], [[2], 0], [[0, 3], 1]]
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
