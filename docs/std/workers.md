<!-- Made from std/workers.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/workers

Spread work over the processors of the machine.

```omg
import "std/workers" as workers

proc primes_below(n) {
    return length([p for p in 2..n if length([d for d in 2..p if p % d == 0]) == 0])
}
workers.map([10, 100, 200], primes_below)  # [4, 25, 46]
```

`map` gives what `[primes_below(x) for x in list]` gives, in the same
order. It starts copies of this program, one for each processor (fork),
which see everything the program has at that moment and work on their
own from there: what `work` changes, it changes in its copy. Only what
it returns comes back. So there is nothing to lock.

It is worth it when the work takes much longer than moving the results:
a copy is started in about a third of a millisecond, and results travel
at some hundred megabytes a second. On Windows a copy takes as long as
starting a program, and longer for one that has much memory.

What `work` returns can be anything that `value_to_bytes` takes: no procs,
and objects only of the classes that are named in the options. An error
in `work` is an error of `map`: a RuntimeError with the number of the
item and what was wrong, for the first item that has one.

`crew` starts copies that stay, for work that comes one piece after the other. `copies` is for servers: each
copy answers connections, and another one takes the place of one that crashes. Such a server can also become a newer
version of itself while people use it.

Where programs cannot copy themselves (JavaScript, through C on Windows,
and on Windows after `ffi_open`), and with one worker, the work is done here,
one item after the other, with the same result.

| | |
| --- | --- |
| [`count`](#count) | How many processors this program may use. |
| [`map`](#map) | What `work` makes of each item, in their order. |
| [`map_with`](#map_with) | The same with options: `workers`, how many copies, at most one for each item, and `classes`, those of the objects in the results. |
| [`crew`](#crew) | Copies of this program that stay and wait for work: one for each processor, or `copies` of them. |
| [`Crew`](#crew-1) | What `crew` gives. |
| [`Crew.ask`](#crewask) | What `work(item)` returns, done by one of the copies; waits until one is free. |
| [`Crew.map`](#crewmap) | What `work` makes of each item, in their order. |
| [`Crew.close`](#crewclose) | The copies end; those that work do so when they are ready. |
| [`listen`](#listen) | The listening socket for this address, as `tcp_listen(host, port)` gives it. |
| [`copies`](#copies) | Does `work(i)` in several copies of this program at once, with 0, 1, 2 and so on for `i`: one for each processor, or `n` of them. |
| [`leaving`](#leaving) | Is this a copy that is to take no more work, since the program is to end or a later version does the work? |
| [`ready`](#ready) | Says that this copy can answer. |

## count

```omg
workers.count(): Int
```

How many processors this program may use. In a container that may use so much of them, such as 1.5, it is
that number, rounded up.

## map

```omg
workers.map(items: List | Proc | Dict, work: Proc | Dict | List): List
```

What `work` makes of each item, in their order.

```omg
workers.map([1, 2, 3], proc(n) { return n * n })  # [1, 4, 9]
```

Up to OMG 0.3 the work came first and the items after it. That still works, here and in
`map_with`.

## map_with

```omg
workers.map_with(items: List | Proc | Dict, work: Proc | Dict | List, options: Dict): List
```

The same with options: `workers`, how many copies, at most one for each item, and
`classes`, those of the objects in the results.

```omg
class Point { proc init(x) { self.x := x } }
workers.map_with([1, 2], Point, {workers: 2, classes: [Point]})[1].x  # 2
```

## crew

```omg
workers.crew(work: Proc | Dict, copies: Int? := none, classes: List := []): Dict
```

Copies of this program that stay and wait for work: one for each processor, or `copies` of them. They see
everything the program has now. Each piece costs a message there and back, some hundredths of a
millisecond, and not a start.

```omg
alloc c := workers.crew(proc(n) { return length([d for d in 2..n if n % d == 0]) == 0 })
c.ask(97)                                  # true
c.map([97, 98, 99])                        # [true, false, false]
c.close()
```

While a task (`std/tasks`) waits for an answer, the others go on. `classes` are those of the objects that
are sent there and back.

## Crew

```omg
workers.Crew(work: Proc | Dict, copies: Int? := none, classes: List := [])
```

What `crew` gives.

## Crew.ask

```omg
ask(item)
```

What `work(item)` returns, done by one of the copies; waits until one is free. An error of `work`
is raised here. If the task is cancelled or its time is up, the copy is stopped in the middle of its
work, and another one takes its place. It sees what the program has then, but for
connections. A RuntimeError if the copy ends by itself.

## Crew.map

```omg
map(items: List): List
```

What `work` makes of each item, in their order. The first error ends the rest and is raised.

## Crew.close

```omg
close()
```

The copies end; those that work do so when they are ready.

## listen

```omg
workers.listen(host: String, port: Int): Int
```

The listening socket for this address, as `tcp_listen(host, port)` gives it. When somebody has handed one to this
program, it is that one: its former version (`renew` of `copies`), or systemd, which opens the sockets of a service
that has a `.socket` file. There the address in that file counts.

```omg
alloc listener := workers.listen("0.0.0.0", 8080)
```

## copies

```omg
workers.copies(work: Proc | Dict, n: Int? := none, options: Dict := {})
```

Does `work(i)` in several copies of this program at once, with 0, 1, 2 and so on for `i`: one for each
processor, or `n` of them. For servers, which share a listening socket:

```omg
alloc listener := workers.listen("0.0.0.0", 8080)
workers.copies(proc(i) { tasks.serve(listener, talk) })
```

The system gives each connection to one of them. What they work with is their own; they share
nothing else.

Returns when `work` has returned in all of them. When a copy crashes or ends with an error, that
is said on standard error, and another one takes its place; one that does not even last a
second, five times in a row, ends all, with a RuntimeError.

When the program is asked to end (Ctrl-C, or by the system), `work` is cancelled in all copies where it waits, as
by `std/tasks`, and `copies` returns when they have ended, after ten seconds at most. They also end when this program is no longer there.
To let them finish what they have begun, say how long that may take, with `leave_ms`.

The options are a dict with any of these:

- `leave_ms`: when the program is asked to end, the copies first stop listening where `listen` listens, and have so
  many milliseconds for the connections that they have. Whoever asks twice does not want to wait: then it ends as above.
- `renew`: a signal, such as `"HUP"`, at which this program is started once more, from its file as it is then. So it can be a new
  version, and it reads its settings again. When all copies of that one are ready (see `ready`), it does the work: it is
  handed the sockets that `listen` gave, and nobody who connects is turned away or waits. The copies here leave as above, with
  30 seconds if `leave_ms` does not say otherwise. If the new one or a copy of it ends before it has come so far, because its
  settings are wrong perhaps, that is said on standard error, and nothing has changed. This program stays for as long as a
  later version works, with the same number, so what has started it need not know of all this. On Windows there
  are no such signals, and nothing happens.
- `command`: what to start then, a list as for `process_start`. Without it, it is this program as it was called.
- `ready_ms`: so long the copies have to become ready, 30 seconds if this does not say otherwise. A new version that takes
  longer has not begun.

```omg
workers.copies(serve, workers.count(), {renew: "HUP", leave_ms: 10000})
```

## leaving

```omg
workers.leaving(): Bool
```

Is this a copy that is to take no more work, since the program is to end or a later version does the work? A server that
keeps connections open for more requests asks this after each answer, and hangs up if so.

## ready

```omg
workers.ready()
```

Says that this copy can answer. A new version of a server (`renew`) does the work when each of its copies has
said so, and this waits until then; meanwhile the former one does it, so that no visitor waits for a copy that still opens a
database or fills a cache.

`tasks.serve` says it by itself as it begins with a socket from `listen`. A program that accepts connections in another way
calls this just before. One that has no socket from `listen` need not: its copies count as ready at once. Not in a copy, or
a second time, this does nothing.

```omg
workers.copies(proc(i) {
    alloc db := sqlite.open("shop.db")
    workers.ready()
    loop not workers.leaving() { answer(tcp_accept(listener), db) }
}, workers.count(), {renew: "HUP"})
```
