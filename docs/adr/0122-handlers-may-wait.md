# 122. Handlers of std/http run in tasks and may wait, and WebSockets come to the server's port

2026-12-30. Accepted. Built and tested. Part of [decision 79](0079-the-network-in-the-library.md).

## Context

`std/http` was one loop. While a handler waited for a database, another server or a program, nobody
else was served, so such a handler had to answer later, through a timer and `http.pending()`. That is the state
machine that tasks do away with ([decision 76](0076-tasks.md)). A WebSocket could not begin at the
port of the server at all: `std/websocket` wanted a listener of its own.

One task for each connection, as in Go, would be the simplest server to write. But visitors who are
connected and say nothing would each keep a stack, and the loop with its limits, its order of closing and its fair
turns for large answers exists and is tested.

## Decision

**The loop stays, and only handlers run in tasks.** It reads requests, writes answers, and knows
the limits. A request that is complete is a job. A task takes one job after another, and as long as none of them waits,
one task does them all. When it waits, the next task takes the rest. So a task costs only
who waits: hooks, handlers, the work of `http.stream`, timers, and a proc for the log all may.

- **`app.listen()` runs like this**, by itself or inside a program's own `tasks.group`. `app.poll(ms)`, for
  programs with a loop of their own, calls handlers as before, one after the other. In it a wait still
  holds up everybody.
- **A handler has `handler_timeout_ms`.** Then the visitor gets a 503, and the task is cancelled, as it is when
  the connection breaks. A visitor who has only finished sending may still be listening, so that alone
  cancels nothing.
- **Answers in pieces**: `http.stream(200, headers, proc(out) { out.write(piece) })`. `write` waits while 256 KB
  have not gone out yet, so a visitor who does not read costs no more than that. An error in the middle
  cuts the connection, and the visitor can see that something is missing.
- **WebSockets**: `return websocket.answer(req, proc(w) { ... })`. The connection leaves the loop, with its TLS and
  what has been read already, and belongs to the task of this proc. Before-hooks have run then,
  so a password that is asked for there holds for WebSockets as well.
- **Stopping**: the first signal, or `app.stop()`, takes no new connections and lets work finish for
  `shutdown_timeout_ms`; the second one ends it. WebSockets are told 1001. When somebody closes the listening socket,
  as `std/workers` does for a new version, connections that lie idle get half a second
  for one more request, because it may be on its way already.
- **What the server answers by itself** (400, 408, 431, 503) goes through the after-hooks in a task too. A log
  that is too slow loses lines, says how many, and slows down nobody.

## Why not something else

- **A task for each connection.** A task that waits takes about 20 KB, and an open connection in the loop a
  fraction of that. It was not built, so there is no comparison of its speed.
- **`async` handlers beside plain ones.** Two kinds of procs, which decision 76 has just avoided.
- **Threads or copies for handlers.** What a handler changes would be gone. Several processors are
  used by several servers at one port (`workers.copies`).
- **Everything a handler might do on a thread of its own**: a long calculation still holds up everybody, and so does a
  large file. The page says so, and `workers.crew` is for that.

## Consequences

- Old programs run unchanged, `http.pending()` too. Two handlers can now be under way at the same time: one that
  reads a shared variable, waits, and then writes it, needs a `tasks.Lock`. `std/sqlite` keeps
  transactions of different tasks apart.
- A request costs 9 to 15 % more time of the processor than before, for changing tasks.
  2,000 visitors whose handlers all wait take 21 KB each.
- HTTP/2 (decision 125, being built) comes below the same calls.
