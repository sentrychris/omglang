# xx. Databases of pages: the page has them in memory, one process writes them down

Accepted, December 2026.

## Context

Scripts keep things in IndexedDB: tables with sorted keys, indexes, cursors and transactions. Several windows,
which are programs of their own ([ADR 41](0041-a-window-is-a-program.md)), can have the same database open, and
a page has no rights and may lie ([ADR 49](0049-pages-without-rights.md)). Whatever is killed, a database has to be as some
committed transaction has left it. Usually a script asks for thousands of things in a row and waits for each.

## Decision

**The page holds a database that it has open, all of it, in its own memory** and answers its scripts from there
([indexed.omg](../../tools/browser/indexed.omg), [shelf.omg](../../tools/browser/shelf.omg)). The other side learns only what a transaction has
changed, when it is committed, as one piece of bytes. It stores that and looks into none of it.

**One process writes, the keeper** ([keeper.omg](../../tools/browser/keeper.omg)). The first window that needs it starts
it (`browser --databases FOLDER`), all windows of this user's folder talk to it, and it ends with the last one. Who the keeper is
says a file `keeper.N` with a port and a secret; the system lets only one make it, and the highest number counts. Private windows and pages that
are of no site have the same thing in the memory of the browser ([stores.omg](../../tools/browser/stores.omg)).

**Pages have a right instead of locks.** For each database either any number of pages may read, or one may do
everything. Who has the right runs as many transactions as it likes, in the order that the standard wants, without asking. It gives
the right back when it is told that another page waits.

**A database is a tape** ([tapes.omg](../../tools/browser/tapes.omg)): a line with the version of the format, then pieces, each with its length,
number and checksums, always added at the end. Reading stops at the first piece that is not whole. When
more than half of it (and 1 MB) no longer counts, the page sends everything as one piece, which becomes a new file that takes the old one's place.

## Why not something else

- **The browser answers each request** (as Chromium does). A cursor over 10,000 records would be 10,000 messages there and back, and
  the browser would have to understand what strangers wrote: keys, ranges, records.
- **Files with locks, and no keeper**, as `keep.omg` has it for cookies. Two windows would have to hear of each other's transactions, wait for each
  other in order, and find out who has died. One process hears that by itself: a connection ends.
- **The browser's process of the first window as the keeper.** It ends when that window is closed.
- **SQL** ([`tools/db`](../../tools/db/README.md)). It answers other questions, and would be read in the process with the rights.

## Consequences

- A database is read whole when it is opened (50 MB take about half a second), and each page that has it open has it in memory. The limit
  of 50 MiB for a site follows from that.
- "complete" is said when the bytes are with the system. With `durability: "strict"` they are on the disk before.
- Two windows that write in turns hand the right over each time: 900 transactions a second each, instead of 3,500 for one alone.
- Pages of one site can spoil each other's databases, as they always can. What a page reads is checked as if a stranger had sent it.
- Workers of the same origin need nothing new: to the keeper they are one more page.
- Whoever changes what is in a piece has to raise `HEAD` in `tapes.omg`. A tape of a later version is left alone, and a page gets an error.
