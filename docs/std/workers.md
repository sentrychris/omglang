<!-- Made from std/workers.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/workers

Spread work over the processors of the machine.

  import "std/workers" as workers

  proc primes_below(n) { ... }
  alloc counts := workers.map(primes_below, [10000, 20000, 30000, 40000])

`map` gives what `[primes_below(x) for x in list]` gives, in the same
order. It starts copies of this program, one for each processor (fork),
which see everything the program has at that moment and work on their
own from there: what `work` changes, it changes in its copy. Only what
it returns comes back. So there is nothing to lock.

It is worth it when the work takes much longer than moving the results:
a copy is started in about a third of a millisecond, and results travel
at some hundred megabytes a second. On Windows a copy takes as long as
starting a program, and longer for one that has much memory.

What `work` returns can be anything that value_to_bytes takes: no procs,
and objects only of the classes that are named in the options. An error
in `work` is an error of `map`: a RuntimeError with the number of the
item and what was wrong, for the first item that has one.

  workers.map_with(work, items, {workers: 2, classes: [Point]})

  workers   how many copies, at most one for each item
  classes   of the objects in the results

Where programs cannot copy themselves (JavaScript, through C on Windows,
and on Windows after ffi_open), and with one worker, the work is done here,
one item after the other, with the same result.

| | |
| --- | --- |
| [`count`](#count) | How many processors this program may use. |
| [`map`](#map) |  |
| [`map_with`](#map_with) |  |

## count

```omg
workers.count(): Int
```

How many processors this program may use.

## map

```omg
workers.map(work: Proc | Dict, items: List): List
```

## map_with

```omg
workers.map_with(work: Proc | Dict, items: List, options: Dict): List
```
