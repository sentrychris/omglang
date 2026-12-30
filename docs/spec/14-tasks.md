# 14. Tasks

A program can do several things at once: [`std/tasks`](../std/tasks.md) starts them, and says when they have ended. These rules hold for every program that uses it. Why it is so and not otherwise: [ADR 76](../adr/0076-tasks.md).

**[tasks.one]** Of all tasks of a program one runs, and it runs until it waits. Only then can another go on. What tasks have together therefore changes only where one of them waits, and never in the middle of a statement that does not.

```omg
;;;omg
import "std/tasks" as tasks
alloc n := 0
tasks.group(proc(g) {
    for i in 0..3 {
        g.start(proc() { for k in 0..1000 { n := n + 1 } })
    }
})
emit n                          # 3000
```

**[tasks.waits]** These functions wait: `sleep_ms`, `tcp_accept`, `tcp_connect`, `tcp_read`, `tcp_write`, `tcp_poll`, `udp_recv`, `dns_lookup`, `process_wait`, `process_event`, `stdin_readline`, and what `std/tasks` calls waiting. When there is nothing to wait for they may go on at once, and `sleep_ms(0)`, or with less, and `tasks.pause()` let every other task go on that can. All other functions hold up all tasks until they return, files, `subprocess` and libraries in C among them. [Where more of them do](13-differences.md) differs.

```omg
;;;omg
import "std/tasks" as tasks
alloc order := []
tasks.group(proc(g) {
    g.start(proc() { for x in ["a", "b"] { append(order, x) tasks.pause() } })
    g.start(proc() { for x in [1, 2] { append(order, x) tasks.pause() } })
})
emit order == ["a", 1, "b", 2]  # true
```

**[tasks.order]** Tasks that can go on do so in the order in which that came to be. For those that wait for a time that is the order of their times; for what the system tells of several connections at once it is left open.

```omg
;;;omg
import "std/tasks" as tasks
alloc order := []
tasks.group(proc(g) {
    for ms in [30, 1, 15] { g.start(proc() { sleep_ms(ms) append(order, ms) }) }
})
emit order                      # [1, 15, 30]
```

**[tasks.group]** Every task belongs to a group, but for those of `tasks.background`. `tasks.group(work)` returns what `work` returned, and not before `work` and all tasks of the group have ended.

```omg
;;;omg
import "std/tasks" as tasks
alloc ended := false
emit tasks.group(proc(g) {
    g.start(proc() { sleep_ms(5) ended := true })
    return "first"
})                              # first
emit ended                      # true
```

**[tasks.errors]** An error that a task does not take cancels the others of its group. When they have ended `group` raises it, with its kind and the place where it began. The text of errors that come after it is added to its text, so none is lost.

```omg
;;;omg
import "std/tasks" as tasks
tasks.group(proc(g) {
    g.start(proc() { sleep_ms(60000) })
    g.start(proc() { raise("TeaError", "the pot is empty") })
})                              # TeaError
```

**[tasks.background]** `tasks.background(work)` gives a task that belongs to no group. It goes on while others wait, no matter which group or time limit it was begun in, and it does not keep the program from ending: then it ends where it stands, without `finally` and `defer`. Its error is raised by its `result()`; when nobody waits for that as it ends, it is said on standard error. While no task runs, `result()`, and what waits in channels, locks and promises, may be called outside of tasks as long as there is a task in the background.

```omg
;;;omg
import "std/tasks" as tasks
alloc n := 0
alloc counter := tasks.background(proc() { loop true { n := n + 1 sleep_ms(1) } })
tasks.group(proc(g) { sleep_ms(20) })
alloc before := n
tasks.group(proc(g) { sleep_ms(20) })
emit n > before                 # true
counter.cancel()
emit tasks.background(proc() { sleep_ms(1) return "done" }).result()   # done
```

**[tasks.promise]** `tasks.Promise()` is a value that is not there yet. The first `give(value)` or `fail(error)` counts, and `result()` waits for it and gives that value or raises that error, to as many tasks as ask.

```omg
;;;omg
import "std/tasks" as tasks
alloc p := tasks.Promise()
emit tasks.group(proc(g) {
    g.start(proc() { sleep_ms(1) p.give("tea") })
    return p.result()
})                              # tea
emit p.give("toast")            # false
```

**[tasks.cancel]** To cancel a task raises a CancelledError in it where it waits, or where it waits next, and then in each further wait. What does not wait is not interrupted. `finally` and `defer` are carried out as with every error, and `tasks.shielded(ms, work)` lets them wait once more, so long.

```omg
;;;omg
import "std/tasks" as tasks
alloc order := []
tasks.group(proc(g) {
    alloc t := g.start(proc() {
        try { sleep_ms(60000) } finally {
            try { sleep_ms(1) } except _: CancelledError { append(order, "again") }
            tasks.shielded(1000, proc() { sleep_ms(1) append(order, "in order") })
        }
    })
    sleep_ms(1)
    t.cancel()
})
emit list_join(order, ", ")     # again, in order
```

**[tasks.not-taken]** An `except` that names no kinds does not take a CancelledError. One that names it does. A CancelledError that is raised where nobody has cancelled anything is an error like any other: `tasks.group` raises it.

```omg
;;;omg
try { raise("CancelledError", "enough") } except _: CancelledError { emit "by name" }   # by name
try { raise("CancelledError", "enough") } except e { emit e }                           # CancelledError
```

**[tasks.within]** `tasks.within(ms, work)` returns what `work` returns. When that takes longer, `work` is cancelled, also when it only pauses, and when it has ended there is a TimeoutError.

```omg
;;;omg
import "std/tasks" as tasks
emit tasks.within(60000, proc() { sleep_ms(1) return "in time" })       # in time
tasks.within(5, proc() { sleep_ms(60000) })                             # TimeoutError
```

**[tasks.depth]** In a task as many calls can go into each other as [chapter 11](11-memory.md) promises, though fewer than outside of tasks. More are a RuntimeError of that task.

```omg
;;;omg
import "std/tasks" as tasks
proc deep(n) { return n == 0 ? 0 : 1 + deep(n - 1) }
emit tasks.map([5000], deep)    # [5000]
```

**[tasks.copies]** All tasks of a program run on one processor. Several are used by copies of the program, which have no variables together: `workers.map`, `workers.crew` and `workers.copies` of [`std/workers`](../std/workers.md). In a copy that `fork()` makes in a task, this task goes on and no other. In no copy do those in the background go on, and their `result()` is a RuntimeError there.

```omg
;;;omg
import "std/workers" as workers
alloc n := 1
emit workers.map([1, 2, 3], proc(x) { n := n + 1 return x * x })        # [1, 4, 9]
```
