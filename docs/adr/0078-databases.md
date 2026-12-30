# 78. Databases: SQLite through its own library, PostgreSQL by its protocol

2026-12-29. Accepted.

## Context

Most programs that somebody uses at work keep their data in a database. OMG had none in its
library, and `tools/db` is a small database of its own that no other program can read.

SQLite is a C library, not a protocol. It is on every Mac, in every Windows since version 10
(`winsqlite3.dll`), and in nearly every Linux. Its file format is documented and stable, but what
makes it worth using is the engine: the planner, the journal that survives a power cut, the locks
between processes. PostgreSQL is a server, and its protocol is documented and has been the same
since 2003.

## Decision

**`std/sqlite` calls the system's SQLite** through the foreign function interface. OMG does not
write files in SQLite's format itself. A second engine that is nearly right would damage data, and
to be as good as the first it would need as many tests, and those have grown since the year 2000.

**`std/postgres` speaks the protocol itself**, version 3, with nothing from C: passwords by
SCRAM-SHA-256 or MD5, TLS, parameters apart from the statement, `COPY`, notifications. The protocol
is an object that takes bytes and gives bytes. The connection is one of `std/net`, or anything that
has `read`, `write` and `close`.

**Both are used the same way.** A program that has learnt one knows the other, and code that is
handed a database need not know which it is:

```omg
alloc db := sqlite.open("shop.db")              # postgres.connect("postgres://ada@db/shop")
db.run("INSERT INTO orders (name, total) VALUES (?, ?)", ["Ada", 12.5])
for row in db.query("SELECT id, name FROM orders WHERE total > ?", [10]) { emit row.name }
db.transaction(proc() { db.run("...") db.run("...") })
db.close()
```

| Call | Gives |
| ---- | ----- |
| `query(sql, values := [])` | all rows, each a dict by the names of the columns |
| `one(sql, values := [])` | the first row, or `none` |
| `value(sql, values := [])` | the first column of the first row, or `none` |
| `each(sql, values, proc)` | calls the proc with one row after the other |
| `rows(sql, values := [])` | all rows, each a list |
| `run(sql, values := [])` | how many rows were changed |
| `transaction(proc)` | all or nothing: an error in the proc undoes it and goes on. One in another is a savepoint |
| `prepare(sql)` | a statement that is used many times, with the same calls |

- **Values never stand in the text of a statement.** They go beside it, and there is no proc that
  writes a value as SQL. `quote_name` is there for names of tables, which cannot be a parameter.
- The placeholders are those of the database: `?`, `:name` in SQLite, `$1` in PostgreSQL. To
  translate them, the library would have to read SQL as each database does.
- Values are Int, Float, String, Bool, `none` and `Bytes`. What OMG has no kind for (numeric, dates,
  UUIDs) comes as the text that the database writes, and is never rounded without a word.
- **The kinds of errors are the same**, parts of one kind
  ([ADR 93](0093-kinds-of-errors-have-parts.md)): `DatabaseError` for all that a database says;
  `DatabaseError.Constraint` when one of its rules was broken (something that must be unique, a
  missing row, `NOT NULL`, `CHECK`); `DatabaseError.Busy` when the same transaction can be tried
  again (locked, a deadlock, a serialization failure). A server that is gone is a `NetError`, a file
  that cannot be opened a `FileError`. What the database said, with its code, the table and the
  column, is in `db.last_error` afterwards.
- `query` gives each row as a dict. Where two columns have one name, the second is `"id:1"`, because
  one of them would be lost otherwise. `rows` gives lists, in the order of the columns.
- There have to be exactly as many values as places for them, and a dict has exactly the names that
  the statement has. What is left over is a mistake, and a ValueError.
- A `COMMIT` or `ROLLBACK` inside of `transaction(proc)` ends it behind the back of the library. Every
  statement after that raises, so that nothing is written half of which was meant to be undone.

## A transaction belongs to the task that began it

Added on 2026-12-30, when the handlers of `std/http` began to run in tasks
([ADR 76](0076-tasks.md)). A connection to SQLite has one transaction at a time, and all tasks of a
program use the same connection. While one handler waited inside of `db.transaction(...)`, another
one wrote into that transaction, was told that it was written, and lost it when the first one
failed.

- While a task is in `transaction()`, what other tasks want from this database waits, reading
  included: they would see what may be undone. They go on in the order in which they came. Nobody
  waits longer than `timeout_ms`; then it is a `DatabaseError.Busy`, as when another program writes.
- Tasks of groups that are opened inside of the transaction belong to it, because they end before it
  does. A transaction in a transaction has a turn of the same kind: of two such tasks only one at a
  time is in an inner one. This is what `tasks.with_value` is for.
- A task that is cancelled in its transaction undoes it. One that is cancelled while it waits leaves
  nothing behind.
- `BEGIN` by hand is an error in a task: nobody could say whose transaction it is. A `script()` that
  has `BEGIN` and `COMMIT` in it is one turn.
- While another program is writing, SQLite would hold up the whole program. In a task it is asked to
  answer at once, the task sleeps, and asks again. In a transaction that holds a lock already it does
  not: the other one may be waiting for that lock.

A connection for each task, as in a pool, was the other way. With SQLite only one of them can
write anyway, `:memory:` has only one, and what a program has set with `PRAGMA` or made with
`CREATE TEMP TABLE` would be in one of them and not in the next. For PostgreSQL a pool is right: there each
connection is a process of the server, which works beside the others.

## Consequences

- A program with `std/sqlite` needs the library where it runs, and on Linux the C library as well
  ([known issues](../agents/known-issues.md)). It does not run on OMG OS or as
  JavaScript, and raises a `SystemError.NotFound` there.
- A list of zeros and ones cannot be told from a blob: a byte list is a blob, any other list is a
  TypeError.
- One thread, one connection. `std/workers` opens one in each copy: SQLite forbids to take an open
  one through `fork`, and a server would get the words of two programs mixed up. A copy that uses what
  the original has open gets a ValueError. It cannot open the same file either while the original has
  it open in WAL mode or in a transaction: the locks of a file belong to a process, and closing it in
  one place gives up those of the other.
- What SQLite does with procs of the program (`create_function`) is not there: its call has more
  arguments than `ffi_call` passes.
