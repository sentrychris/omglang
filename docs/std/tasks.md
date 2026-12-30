<!-- Made from std/tasks.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/tasks

Do several things at once: answer many connections, wait for several programs, stop what takes too long.

```omg
import "std/tasks" as tasks

alloc order := []
tasks.group(proc(g) {
    g.start(proc() { sleep_ms(20) append(order, "tea") })
    g.start(proc() { sleep_ms(10) append(order, "toast") })
    append(order, "started")
})
order                                      # ["started", "toast", "tea"]
```

That takes 20 milliseconds and not 30. A task is written like everything else. While it waits, for time, a connection, another program or
another task, the others go on.

**Only where a task waits can another one run.** These wait: `sleep_ms`, `tcp_read`,
`tcp_write`, `tcp_accept`, `tcp_connect`, `tcp_poll`, `udp_recv`, `dns_lookup`,
`process_wait`, `process_event`, `stdin_readline`, and of this module `group`, `within`,
`shielded`, `serve`, `map`, `first`, `pause`, `result()`, and what channels and locks do. Between two
of them nobody else changes a list or a variable that tasks share. So a task that calculates
for a long time holds up the others: let it call `pause()` now and then, or give the work
to other processors with `std/workers`. Reading and writing files does not let others go on, nor
does a proc of a library in C (`std/ffi`) that waits.
A line that is typed at a console of Windows holds them up as well, once it is begun.

**A task belongs to a group, and `group` returns when all its tasks have ended.** So none
is forgotten and no error is lost: the first one cancels the others, and when they have ended
`group` raises it. What has to go on beside all of them, such as the reading of a connection that
many share, is for `background`.

**Cancelling is an error**, a `CancelledError`, that is raised where the task waits. So
`finally` and `defer` clean up as always. An `except` that names no kinds does not take it;
one that takes it by name should end soon, or raise it again.

| | |
| --- | --- |
| [`Task`](#task) | What `start` gives: a task that runs or has ended. |
| [`Task.result`](#taskresult) | What its proc has returned. |
| [`Task.cancel`](#taskcancel) | Tells it to end: a CancelledError is raised where it waits. |
| [`Group`](#group) | What `group` hands to its proc, to start tasks with. |
| [`Group.start`](#groupstart) | A new task that does `work()`. |
| [`Group.cancel`](#groupcancel) | Ends all its tasks, and its proc where that waits the next time. |
| [`group`](#group-1) | Does `work(g)`, which starts tasks with `g.start`, and returns what that returns, once all the tasks have ended. |
| [`within`](#within) | Does `work()` and returns what that returns, if it takes at most so many milliseconds. |
| [`shielded`](#shielded) | The same for what still has to be done after the task was cancelled, such as telling the other side: `work()` can wait once more, for so many milliseconds. |
| [`background`](#background) | A task that belongs to no group and that nobody has to wait for: `work()` goes on beside all others, and a time limit or an end around this call is none for it. |
| [`Promise`](#promise) | A value that is not there yet. |
| [`Promise.give`](#promisegive) | Here it is. |
| [`Promise.fail`](#promisefail) | There will be none: `result()` raises this error, a text as `except` gives it. |
| [`Promise.result`](#promiseresult) | What was given. |
| [`pause`](#pause) | Lets the others go on that can. |
| [`current`](#current) | The task that runs, or `none` outside of tasks. |
| [`until_interrupted`](#until_interrupted) | Waits until somebody wants the program to end: with Ctrl-C, or the system. |
| [`map`](#map) | Does `work(item)` for all of them, at most so many at a time, and returns the results in the order of the items. |
| [`first`](#first) | Does all of these at once and returns what the first to end returns; the others are cancelled. |
| [`serve`](#serve) | Accepts connections and does `handler(connection)` in a task for each, for ever; closes the connection when that has ended. |
| [`Channel`](#channel) | Hands values from one task to another. |
| [`Channel.send`](#channelsend) | Puts a value in, and waits while there is no room. |
| [`Channel.more`](#channelmore) | Is there a value, now or later? |
| [`Channel.receive`](#channelreceive) | The oldest value; waits until there is one. |
| [`Channel.close`](#channelclose) | Nothing more will be sent. |
| [`Lock`](#lock) | For what only one task may do at a time, or only so many: `l.hold(work)` does `work()` when it is its turn, and lets the next one in when that has ended, also with an error. |
| [`Lock.hold`](#lockhold) | Does `work()` when it is its turn, and returns what that returns. |
| [`Lock.take`](#locktake) | Waits for its turn, and keeps the others out until somebody calls `give()`. |
| [`Lock.give`](#lockgive) | Lets the next one in. |

## Task

```omg
tasks.Task(work, scope, group)
```

What `start` gives: a task that runs or has ended. `done` says whether it has.

## Task.result

```omg
result()
```

What its proc has returned. Waits until it has ended. If it ended with an error, this
raises it; if it was cancelled, a ValueError.

## Task.cancel

```omg
cancel()
```

Tells it to end: a CancelledError is raised where it waits. Does not wait until it has.

## Group

```omg
tasks.Group(owner)
```

What `group` hands to its proc, to start tasks with.

## Group.start

```omg
start(work: Proc | Dict): Dict
```

A new task that does `work()`. It begins when whoever starts it waits the next time.

```omg
tasks.group(proc(g) {
    alloc a := g.start(proc() { sleep_ms(5) return 6 })
    alloc b := g.start(proc() { return 7 })
    return a.result() * b.result()
})                                     # 42
```

## Group.cancel

```omg
cancel()
```

Ends all its tasks, and its proc where that waits the next time. This is no error:
`group` returns what the proc has returned, or `none` if it did not come so far.

## group

```omg
tasks.group(work: Proc | Dict)
```

Does `work(g)`, which starts tasks with `g.start`, and returns what that returns, once all the
tasks have ended. The first error, in a task or in `work`, ends all the others, and is
raised here when they have ended; the text of errors that come after it is added to its own.

In a program that has no tasks yet, `group` begins with them. Inside a task it
makes a group in the group.

```omg
tasks.group(proc(g) {
    g.start(proc() { sleep_ms(10000) })
    g.start(proc() { raise("ValueError", "the pot is empty") })
})                                         # ValueError
```

## within

```omg
tasks.within(ms: Int, work: Proc | Dict)
```

Does `work()` and returns what that returns, if it takes at most so many milliseconds.
Otherwise it is cancelled where it waits, and when it has ended there is a TimeoutError.

```omg
tasks.within(1000, proc() { sleep_ms(1) return "done" })     # "done"
tasks.within(5, proc() { sleep_ms(10000) })                  # TimeoutError
```

What does not wait cannot be stopped: a long calculation goes on to its end.

## shielded

```omg
tasks.shielded(ms: Int, work: Proc | Dict)
```

The same for what still has to be done after the task was cancelled, such as telling the
other side: `work()` can wait once more, for so many milliseconds.

```omg
try {
    talk(connection)
} finally {
    tasks.shielded(500, proc() { tcp_write(connection, "bye") })
}
```

## background

```omg
tasks.background(work: Proc | Dict): Dict
```

A task that belongs to no group and that nobody has to wait for: `work()` goes on beside all others, and a time limit or
an end around this call is none for it. Returns the task. `cancel()` ends it, and `result()` gives what it returned, or raises its error.
An error for which nobody waits at that moment is said on standard error, so it is not lost either.

It runs while others wait, as every task. So it stands still while a program that is in no task calculates, or waits
with `sleep_ms` or `tcp_read`. When the program ends, it ends as well, where it stands. In a copy of the
program (`fork`, `std/workers`) it is missing: `result()` is a RuntimeError there.

```omg
alloc n := 0
alloc counter := tasks.background(proc() { loop true { n += 1 sleep_ms(1) } })
tasks.group(proc(g) { sleep_ms(20) })
n > 1                                      # true
counter.cancel()
```

Use a group where you can. This is for what outlives the call that began it, such as the end of a connection that several tasks share.
There one task has to read for all: if each read its own answer, one that is cancelled between question and answer would
leave its answer to the next.

```omg
class Client {
    proc init(socket) {
        self.socket := socket
        self.asked := []               # a promise for each question that was sent, in their order
        self.turn := tasks.Lock()
        self.reader := tasks.background(self._read)
    }
    # For any task, at any time. A time limit around it does no harm to the others.
    proc ask(question) {
        alloc answer := tasks.Promise()
        self.turn.hold(proc() {
            if self.reader.done { raise("NetError.Closed", "this connection is over") }
            append(self.asked, answer)
            # Nobody is to end this in the middle: the other side would get half a question.
            tasks.shielded(5000, proc() { tcp_write(self.socket, question) })
        })
        return answer.result()
    }
    proc _read() {
        defer { for answer in self.asked { answer.fail("NetError.Closed: this connection is over") } }
        loop true {
            alloc some := tcp_read(self.socket, 1)        # here each answer has one byte
            if length(some) == 0 { break }
            alloc answer := list_pop(self.asked, 0)
            answer.give(bytes_to_string(some))
        }
    }
    proc close() {
        self.reader.cancel()
        tcp_close(self.socket)
    }
}
alloc c := Client(tcp_connect("127.0.0.1", 7000))
emit tasks.map(["a", "b", "c"], c.ask)
```

## Promise

```omg
tasks.Promise()
```

A value that is not there yet. One task gives it with `give`, or an error with `fail`; others wait for it with `result()`. The
first `give` or `fail` counts, and `done` says whether there was one.

```omg
alloc p := tasks.Promise()
tasks.group(proc(g) {
    g.start(proc() { sleep_ms(5) p.give("tea") })
    return p.result()
})                                         # "tea"
```

## Promise.give

```omg
give(value): Bool
```

Here it is. `true` if this one counts.

## Promise.fail

```omg
fail(error: String): Bool
```

There will be none: `result()` raises this error, a text as `except` gives it. `true` if this one counts.

```omg
alloc p := tasks.Promise()
p.fail("NetError: they have hung up")
p.result()                             # NetError
```

## Promise.result

```omg
result()
```

What was given. Waits until then.

## pause

```omg
tasks.pause()
```

Lets the others go on that can. For long calculations, and for loops in which nothing waits.

## current

```omg
tasks.current()
```

The task that runs, or `none` outside of tasks. What a task keeps of itself this way lets others
end it with `cancel()`, or wait for it with `result()`.

```omg
tasks.current()                            # none
```

## until_interrupted

```omg
tasks.until_interrupted()
```

Waits until somebody wants the program to end: with Ctrl-C, or the system. From the first call on
such a request no longer ends the program by itself. A server that ends in order:

```omg
tasks.first([proc() { tasks.serve(listener, talk) }, tasks.until_interrupted])
```

A server that reads its settings again at `kill -HUP`, in one more task, and hangs up on nobody:

```omg
signal_action("HUP", "count")
tasks.group(proc(g) {
    g.start(proc() { tasks.serve(listener, talk) })
    g.start(proc() {
        loop true {
            sleep_ms(200)
            if "HUP" in signals_seen() {
                try { settings := json.parse(read_file("settings.json")) } except err { emit "the old settings stay: " + err }
            }
        }
    })
})
```

For a new version of the program itself, see `renew` in `std/workers`.

## map

```omg
tasks.map(items: List, work: Proc | Dict, most: Int := 100): List
```

Does `work(item)` for all of them, at most so many at a time, and returns the results in the order of
the items. For what waits; calculations are for `workers.map`, which has the same form.

```omg
tasks.map([9, 1, 5], proc(ms) { sleep_ms(ms) return ms * 2 })     # [18, 2, 10]
```

## first

```omg
tasks.first(works: List)
```

Does all of these at once and returns what the first to end returns; the others are
cancelled. If the first ends with an error, that is raised.

```omg
tasks.first([proc() { sleep_ms(10000) return "slow" }, proc() { sleep_ms(1) return "fast" }])     # "fast"
```

## serve

```omg
tasks.serve(listener: Int, handler: Proc | Dict, options: Dict := {})
```

Accepts connections and does `handler(connection)` in a task for each, for ever; closes the
connection when that has ended. The listening socket is one from `tcp_listen`.

An error in `handler` ends that connection only. The options are a dict with any of these:

- `most`: no more than so many connections are open at a time. The next ones wait in the
  system's queue until one has ended.
- `failed`: a proc that gets the error and the connection, or `none` when it was
  accepting that failed. Without it errors go to standard error, but for `NetError.Closed`: that people hang up is
  nothing special. An error of `failed` itself ends all.

When the listener is closed with `tcp_close`, `serve` accepts nothing more and
returns when the last connection has ended. To end it at once, cancel its task. To end some
connections before others, let `handler` keep what `current()` gives.

```omg
tasks.serve(tcp_listen("127.0.0.1", 8080), proc(c) {
    loop true {
        alloc some := tcp_read(c, 65536)
        if length(some) == 0 { break }
        tcp_write(c, some)
    }
})
```

## Channel

```omg
tasks.Channel(room: Int := 0)
```

Hands values from one task to another. `send` puts one in, `receive` takes the
oldest out. With `room` for some, `send` waits only while so many lie in it; without, until
somebody has taken the value.

```omg
alloc c := tasks.Channel(10)
c.send("tea")
c.send("toast")
c.close()
c.receive()                                # "tea"
c.more()                                   # true
c.receive()                                # "toast"
c.more()                                   # false
```

## Channel.send

```omg
send(value)
```

Puts a value in, and waits while there is no room. ValueError when the channel is closed. If
the task is cancelled meanwhile, the value is not in it.

## Channel.more

```omg
more(): Bool
```

Is there a value, now or later? Waits until there is one, `true`, or until the channel is closed
and empty, `false`. For loops: `loop c.more() { use(c.receive()) }`.

## Channel.receive

```omg
receive()
```

The oldest value; waits until there is one. ValueError when the channel is closed and empty.

## Channel.close

```omg
close()
```

Nothing more will be sent. What is in it can still be received.

## Lock

```omg
tasks.Lock(most: Int := 1)
```

For what only one task may do at a time, or only so many: `l.hold(work)` does `work()`
when it is its turn, and lets the next one in when that has ended, also with an error.

```omg
alloc l := tasks.Lock()
l.hold(proc() { return "nobody else" })    # "nobody else"
```

What does not wait needs no lock, because no other task runs meanwhile.

## Lock.hold

```omg
hold(work: Proc | Dict)
```

Does `work()` when it is its turn, and returns what that returns.

## Lock.take

```omg
take()
```

Waits for its turn, and keeps the others out until somebody calls `give()`. Where one task does
both, `hold` is safer.

## Lock.give

```omg
give()
```

Lets the next one in.
