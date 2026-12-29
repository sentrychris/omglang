# 63. Each connection of the browser has a process

Accepted, December 2026.

## Context

A page of today asks for a hundred things. The browser fetched them one after the other, and its window stood still
while it looked up a name, connected, checked certificates (up to 90 ms of arithmetic) or unpacked an answer.
Our language has no threads and no way to connect without waiting. It has `fork`, and sockets that can be asked
whether something has come.

HTTP, HPACK, TLS and certificates are also read by the program that holds the cookies. [ADR 49](0049-pages-without-rights.md) calls
that the next wall.

## Decision

**One process carries one connection** ([carry.omg](../../tools/browser/carry.omg)): it looks up the name, connects,
gives up its rights, does the handshake, looks at the certificates, and from then on speaks HTTP/1.1 ([h1.omg](../../tools/browser/h1.omg)) or HTTP/2
([h2.omg](../../tools/browser/h2.omg)). It is told what to ask for and tells what came. It knows no rules.

**All rules stay in the browser** ([net.omg](../../tools/browser/net.omg)): which request goes next, on which connection, with
which cookies, where a redirect may lead, what a page may read. A transfer there is an object whose `step()` never
waits, so that the window goes on.

**These processes are copies of a small one that was made at the start** ([carriers.omg](../../tools/browser/carriers.omg)),
before the browser has read cookies, history or passwords. Nothing of these is in the memory of somebody who
talks to servers. Handles cannot be given to a process that runs already, so 32 pairs of sockets are made first, and used again.

**Where a program cannot be copied, the same code runs in the program itself**: on Windows, and in programs that
only want to fetch something. Then connecting waits, and all else does not.

**One connection is enough where HTTP/2 is spoken**, unless the server allows fewer than 20 requests at once.
Connections are kept apart by the site of the page in the window and by whether the request says who the user is.

**The page asks early, and is told in order.** It looks through its own text for what it will need
([ahead.omg](../../tools/browser/ahead.omg)). What the page's rules forbid is found out quietly then, and once more when the parser
is there. Answers have numbers, and scripts hear of them in that order.

## Why not something else

- **One process for the whole network.** It would still stand still while it connects, and what one server sends could
  spoil what another one gets.
- **Connecting without waiting, in the runtime.** That would be a new builtin in four back ends, and the arithmetic of TLS
  would still stop the window.
- **A program that is started for each connection.** It has to be set up anew each time; a copy shares what is in memory
  and is there at once.
- **Threads.** The language has none ([ADR 16](0016-workers-are-copies.md)).

## Consequences

- The page of a site hears of things sooner than before and in another order. Whoever adds something that loads
  has to ask with `coming.begin()` and use the answer when it is there, not wait for it; after each wait the page may be another one.
- A new message between the browser and a connection has to be one that a harmful server cannot make too large.
- What a connection says is believed about that server only. It cannot name cookies of others: the browser takes
  the headers and decides by the address that it asked for.
- A window has two processes more, and one for each connection.
- Nobody has tried this on Windows, macOS or OMG OS yet, only written it so that it should go.
