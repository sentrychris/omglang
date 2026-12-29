# 11. Memory and limits

**[memory.kept]** A List, Dict, String, Proc or object is there as long as something of the program holds it: a variable that can still be used, an item, a call that is under way. Then its memory is given back, also when values hold each other in a circle. When that happens is left open, and a program cannot see it.

Tested with `tests/cycles.sh` and `tests/memory.sh`.

**[memory.nothing-runs]** Nothing of the program runs when a value is given back. What the system gave, a file or a connection, stays until it is closed or the program ends; [`defer`](05-statements.md) closes it in time.

Not tested: there is no way to ask for it in a program.

**[memory.out]** When there is no memory left for a value, the program ends with the message `out of memory` and the exit code 1. That is no error that `try` could take, and `finally` is not carried out.

Not tested: how much memory there is depends on the machine.

**[memory.depth]** Calls that are too deep are a RuntimeError, which can be taken like others. At least 5,000 calls of small procs go into each other in every way to run a program. The same holds for values that are in each other when they are shown, compared or written as bytes.

```omg
;;;omg
proc deep(n) { return n == 0 ? 0 : 1 + deep(n - 1) }
emit deep(5000)                 # 5000
proc endless(n) { return 1 + endless(n) }
try { endless(1) } except _: RuntimeError { emit "too deep" }   # too deep
```

**[memory.sizes]** How long a String, List or Dict can be is limited by the memory only. A program can count on 2,000,000,000 items or bytes in one, if they fit.

Not tested: it takes more memory than the machines have on which the tests run.

**[memory.compile]** Expressions and blocks can stand in each other at least 5,000 deep, and a proc can have 3,000 parameters and 20,000 variables. Where the compiler gives up, that is a SyntaxError, and never a wrong program.

Tested with `tests/spec/limits.omg`.
