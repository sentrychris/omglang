# 11. Memory and limits

**[memory.kept]** A List, Dict, String, Proc or object is there as long as something of the program holds it: a variable that can still be used, an item, a call that is under way. Then its memory is given back, also when values hold each other in a circle. When that happens is left open, and a program cannot see it.

Tested with `tests/cycles.sh` and `tests/memory.sh`. How long a program stands still for it is no part of the language; `benchmarks/pauses.omg` measures it.

**[memory.nothing-runs]** Nothing of the program runs when a value is given back. What the system gave, a file or a connection, stays until it is closed or the program ends; [`defer`](05-statements.md) closes it in time.

Not tested: there is no way to ask for it in a program.

**[memory.out]** When there is no memory left for a value, the program ends with the message `out of memory` and the exit code 1. That is no error that `try` could take, and `finally` is not carried out. What the program has written before is not lost, and above the message stands the traceback, as with an error that nobody takes: it names the line that needed the memory. Under Node only a String that would be longer than one can be there ends like this. When its own memory is used up, Node ends the program with a message of its own.

Tested with `tests/places/memory.omg`, 22 ways to use up the memory, and `tests/long.sh`.

**[memory.asked]** `list_repeat`, `bytes_repeat` and `bytes_shared` are asked for a number of items at once, and that number may have come from anywhere. When the system has no room for so many, that is a `SystemError.Limit`, nothing was taken, and the program goes on. So it is for a range as a value, `alloc xs := 0..n`. For less than 16 MB, or less than 1 GB for a range, [memory.out] may hold instead, and so it does when a system promises more memory than it has.

```omg
;;;omg
proc room(n) {
    try { return length(bytes_repeat(0, n)) } except _: SystemError.Limit { return "too much" }
}
emit room(1000)                 # 1000
emit room(1 << 60)              # too much
try { alloc xs := 0..(1 << 60) } except _: SystemError.Limit { emit "too many" }   # too many
```

**[memory.depth]** Calls that are too deep are a RuntimeError, which can be taken like others. At least 5,000 calls of small procs go into each other in every way to run a program. The same holds for values that are in each other when they are shown, compared or written as bytes.

```omg
;;;omg
proc deep(n) { return n == 0 ? 0 : 1 + deep(n - 1) }
emit deep(5000)                 # 5000
proc endless(n) { return 1 + endless(n) }
try { endless(1) } except _: RuntimeError { emit "too deep" }   # too deep
```

**[memory.sizes]** How long a String, List or Dict can be is limited by the memory only. If it is there, a program can count on 100,000,000 items in a List, 500,000,000 bytes in a byte list or a String, and 16,000,000 keys in a Dict. JavaScript does not go far beyond that; the other ways go to 2,000,000,000, and for a Dict to 500,000,000.

Not tested: it takes more memory than the machines have on which the tests run.

**[memory.compile]** Expressions and blocks can stand in each other at least 5,000 deep, and a proc can have 3,000 parameters and 20,000 variables. Where the compiler gives up, that is a SyntaxError with its line, and never a wrong program.

Tested with `tests/spec/limits.omg`.
