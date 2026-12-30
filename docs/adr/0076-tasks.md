# 76. Programs do several things at once with tasks, which are switched where they wait

2026-12-29. Accepted. Built in all back ends and in the interpreter; what `omg --check` is to say about the builtins below is not. The
figures are from the prototype.

## Context

A program can wait for many connections with `tcp_poll`, in a loop that keeps what each of them was
about. Everything else holds the program up: `sleep_ms`, a name that is looked up, a program that is waited
for. Whoever wants two of these at once writes a state machine. For several processors there are copies
of the program ([decision 16](0016-workers-are-copies.md)).

What others do:

| | How | What is hard about it |
| - | --- | --------------------- |
| Go | light threads on all processors, shared memory | data races; one that nobody ends stays for ever; an error in one ends the program |
| JavaScript, Python | `async` and `await` | two kinds of procs, and the plain ones cannot wait; an error that nobody awaits is lost or only printed; `except Exception` once swallowed cancelling |
| Erlang | light processes that share nothing, watched by others | everything sent is copied; another way to write programs |
| Lua | coroutines; the program brings the loop | every library has another loop |

Our values are counted without locks, so two threads in one heap are out of the question (decision 16).

## Decision

**A task is a proc with a stack of its own. Another one goes on only while it waits.** There is no `async`:
a proc that reads from a connection is written as always, and works in a task and outside of one.

```omg
import "std/tasks" as tasks

alloc pages := tasks.group(proc(g) {
    alloc a := g.start(proc() { return fetch(first) })
    alloc b := g.start(proc() { return fetch(second) })
    return [a.result(), b.result()]
})
alloc answer := tasks.within(2000, proc() { return fetch(slow) })     # or a TimeoutError
```

**Where another task can run** is a list: `sleep_ms`, `tcp_read`, `tcp_write`, `tcp_accept`, `tcp_connect`,
`tcp_poll`, `udp_recv`, `dns_lookup`, `process_wait`, `process_event`, `stdin_readline`, and in
`std/tasks` whatever waits (`result`, `pause`, `group`, `within`, channels, locks). Each of them only when
it has to wait or, for `pause`, always. Between two such calls nobody else changes a shared list. Everything else
holds everybody up: files on a disk, `file_read` and `file_write` of anything, `emit`, and working something out.
**The list is closed**, because one more old builtin in it would change programs without a word: only
new builtins, and new options of old ones, can come to it.

**The order.** `g.start` does not run the task; that happens when the one who started it waits. Tasks go on
in the order in which they became ready. Which of two connections became ready first, when the system reports both at once, is open.

**A task belongs to a group, and a group ends when all its tasks have.** So none is forgotten, and no
error is lost:

- When the proc that was given to `group` returns, `group` waits for the tasks that still run, and then gives what
  that proc returned.
- The first error in a group, in one of its tasks or in that proc, cancels all the others. When they have ended,
  `group` raises that error, with its traceback. Errors that come after it are added to its text.
- `tasks.serve(listener, handler, options)` does not end with an error of a connection: it ends that connection, and
  goes to a proc that may be given, or to standard error. To end in order, close the listener, cancel the tasks of the connections
  that have nothing to do (`tasks.current()`), and wait for the others.
- When every task waits and nothing can wake them, that is a RuntimeError in the oldest that waits for something else than the
  end of a task, with the line where it stands.
- A task that was cancelled before it began begins all the same and gets the error at its first wait. What it was given, such as a
  connection that it has to close, would be forgotten otherwise.

**One way out of that: `tasks.background(work)`**, for what belongs to an object and not to a call. A client whose one connection many tasks share (Redis,
PostgreSQL, HTTP/2) has to read in a task of its own: when each task reads its own answer, one that is cancelled in between leaves its answer to the next one, and 7,658 of
7,769 answers went to somebody else in a trial. A library cannot have a group for that, as whoever opens a group waits for it. In Trio the caller hands in the
group, which every library then asks for; Python has `create_task`, whose errors are lost and which must be kept somewhere so that it is not thrown away. Here such a task is kept by `std/tasks`, its error goes to
those who wait for it or, when nobody does, to standard error, and it does not keep the program from ending. It goes on also after the group in which it was begun, and in
a program that has no tasks otherwise whenever that waits for one. `tasks.Promise` is what such a client gives to whoever asks.

**Cancelling is an error that is raised where the task waits**, of the kind `CancelledError`. `finally` runs.
**An `except` without kinds does not take it**; one that names it does. Otherwise the 3,800 of them in this
repository would make tasks that cannot be stopped. A cancelled task gets it again at each further wait, but
for `tasks.shielded(ms, work)`, for what still has to be said to the other side. `t.cancel()` ends one task,
`within` a piece of work, and they can be nested: only the one whose time is up raises `TimeoutError`. (`except err: TimeoutError`
does not take the `NetError.Timeout` of a builtin with a limit of its own; write both.) A task that takes its cancelling and
returns a value has ended as any other, and `result()` gives the value. Of one that ended by it, `result()` is a ValueError. An error
raised in `finally` meanwhile takes the place of the cancelling, as elsewhere, and is an error of that task.

**What was begun is not left half done without a word.** `file_write` does not wait, so it is whole or
never began. After a `tcp_write` that was cancelled nobody knows how much was sent: close the connection.

**Several processors stay copies.** `workers.crew(work)` keeps its copies, so that a job costs a message and
not a start, and waiting for the answer is a wait like any other. `workers.copies(work, n)` is for servers:
n copies accept from one listener, and one that crashes is started again. They share nothing else. In a task, `fork()` copies the
program with that task alone; `fork(keep)` says which connections the copy has.

**A running server becomes a newer version of itself without turning anybody away** (`renew` of `copies`). At a signal it starts its own
program once more and hands it the listening sockets. The former copies leave when all of the new one can answer, and not before: a copy that serves says so by itself, any other with
`workers.ready()`. So nobody waits for a copy that still opens its database, and a version of which one copy cannot begin changes nothing. The first process stays as the parent of all later ones: whoever watches it, such as
systemd, sees one service with one number. The other way, that the new process takes over and the old one ends, needs a file with the
number and a manager that reads it. That two versions work beside each other for as long as the last requests take is a rule for whoever changes a database
between them.

**Underneath is one mechanism, coroutines,** which generators (decision 84) use as well.
Builtins: `co_make(proc)`, `co_run(c)`, `co_fail(c, error)`, `co_value(c[, more])`, `co_rest(value)`, `co_wait(until)`,
`co_ready(ms)`. They belong to the runtime and `std/`, are not promised, and `omg --check` says so where a program uses them. The value is a proc (`type_of` 7) that equals only itself and cannot be written as bytes or JSON.
The loop, timers, groups and channels are OMG, in `std/tasks`, once for all back ends. How each back end does it, and
the answers to what was asked about it: [tasks, from the inside](../engineering/2026-12-29-tasks.md).

## What it costs

One processor of a Xeon with 2.1 GHz, `wrk` on the three others, two seconds each, runs differ by a fifth. A server that
answers every request with 13 bytes, requests a second:

| Connections | tasks | `tcp_poll` | Go 1.27 | Node 22 | Python 3.13 | Erlang 25 |
| ----------- | ----- | ---------- | ------- | ------- | ----------- | ------ |
| 100 | 129,000 | 67,000 | 153,000 | 114,000 | 83,000 | 79,000 |
| 1,000 | 85,000 | 74,000 | 102,000 | 68,000 | 54,000 | 42,000 |
| 10,000 | 55,000 | | 50,000 | 47,000 | 22,000 | 38,000 |
| Memory at 10,000, MB | 154 | | 78 | 70 | 83 | 101 |

Over to a coroutine and back: 66 to 87 ns (Lua 89, Go's `iter.Pull` 111, a generator in Python 133, in JavaScript 16). A
task that waits takes 7 KB, and 15 with a connection and what the server keeps for it. A program without tasks
gets one comparison in each builtin that waits.

## Why not something else

- **`async` and `await`.** All of `std/` would exist twice, or only for tasks. It is easier to build in
  JavaScript, and harder to use in every program.
- **Threads.** Counting with locks costs every program, also those with one thread, and shared lists would need
  rules that we could only write down and not check.
- **Taking the processor away from a task that calculates.** Then any two lines could have another task between them. A
  crew is for long calculations.
- **Callbacks.** An error has nobody above it to go to, and `finally` means nothing.
- **Tasks without a group**, as in Go. Whoever wants one for the whole program puts a group around the program.

## Consequences

- **Can break a program** that raises a `CancelledError` of its own and takes it with an `except` without kinds: it
  goes on to the next one that names it. `omg --check` names each `raise("CancelledError", ...)` outside of `std/`.
- A proc that waits looks like any other. Each one in `std/` says so in its comment.
- A task can call 20,000 procs deep, the program itself 1,300,000. Beyond that is the RuntimeError of today.
- C and JavaScript need more work for it than machine code: JavaScript gets the procs that can wait twice, in programs
  that make tasks only.
- A cancelled task that goes on calculating is not stopped before its next wait.
