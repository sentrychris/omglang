# 63. A worker of a page is a process of its own

Accepted, December 2026.

## Context

Pages use workers (`new Worker()`) for what takes long: searching, colouring programs, maps, the puzzles that some logins set.
They are only of use when they run at the same time as the page, and the page can end one that hangs.
Our engine has one heap and one global object in a program, and OMG has no threads that share values.
Each page has a process without rights already ([49](0049-pages-without-rights.md)), a page in a frame too
([53](0053-a-page-in-a-frame-is-a-page-of-its-own.md)).

## Decision

**A worker is a process of its own**, started as that of a page is ([crew.omg](../../tools/browser/crew.omg)). It becomes a worker by the first
message ([worker.omg](../../tools/browser/worker.omg)). `terminate()` ends the process, and so nothing that a script does can hold it up.

**It belongs to the origin of the page that made it, and has less.** The browser writes down who made it, and judges by that all that the worker asks
for. It never asks the worker. Most messages of a page are none that a worker may send ([guard.omg](../../tools/browser/guard.omg), `OF_WORKERS`,
`ASKED_BY_WORKERS`): whoever adds a message that workers need has to add it there. A worker from a `data:` address is of no origin.

**All talk goes through the browser, as between frames.** A `Worker` and the global object in it are the two ends of a channel of
[wires.omg](../../tools/browser/wires.omg), and [posts.omg](../../tools/browser/posts.omg) packs and checks the values.

**The global object is that of a page with all taken away that is not on a list** ([scope.omg](../../tools/browser/scope.omg)). The list is what Chromium
has in a worker. What is new in `dom.omg` is not there in a worker until somebody writes its name into the list. That is the side on which
a mistake does no harm.

**What the processes of one origin share is looked for, not kept in the browser** ([relays.omg](../../tools/browser/relays.omg)). A `blob:` address
is known to the process that made it. When another one wants it, the browser asks all of this origin, and passes the bytes on.

**There is an end to all of it**: 16 to 128 processes by the memory of the computer, 1,000 workers that wait for their turn, 100 MB of
scripts that wait with them, and 2 GB of memory for all workers of a page together. The browser stops listening to
a worker as long as its page has 20 MB from it unread.

**A worker that no script can reach, and that has nothing left to do, is ended** ([posts.omg](../../tools/browser/posts.omg), `gc_step()`). Pages make
workers and forget them, and each would hold a process and one of the 128 places. The collector finds the forgotten ones. Such a worker is asked to
say when it is idle, and how much it has heard and said. When that agrees with what its maker knows, nothing is on its way, and the next
collection ends it, unless one that still has something to say leads to it.

## Why not something else

- **Workers in the process of the page**, one turn each: a page would still stand still while one works, and `terminate()` could not end one that
  hangs. The engine keeps its state in the variables of its modules, so there cannot be two of it in one program.
- **`fork` of the page** starts faster, but the worker would then have all that is in the page in its memory, and Windows has none.
- **A direct line between a page and its worker** saves the way through the browser. Two processes without rights would then
  talk with nobody listening, and nobody could say how much is on the way.
- **The browser keeps all blobs**, as others do. Then a page fills the memory of the browser, and most blobs never leave their page.

## Consequences

- A worker costs 11 to 23 ms and about 14 MB. A thousand messages there and back take 0.2 s; Chromium needs a third of that.
- Nothing is shared: there is no `SharedArrayBuffer`, and buffers that are handed over are copied all the same.
- Several workers have no order among each other. Tests must not expect one.
- A `SharedWorker` would be a worker with several makers in one window. Windows are programs of their own ([41](0041-a-window-is-a-program.md)), so it would
  not be shared between them, and that is what sites want it for.
