<!-- Made from std/sqlite.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/sqlite

Databases in one file each, with the SQLite of the system.

```omg
import "std/sqlite" as sqlite

alloc db := sqlite.open("shop.db")
db.run("CREATE TABLE orders (id INTEGER PRIMARY KEY, name TEXT, total REAL)")
db.run("INSERT INTO orders (name, total) VALUES (?, ?)", ["Ada", 12.5])    # 1
db.query("SELECT name, total FROM orders WHERE total > ?", [10])    # [{name: "Ada", total: 12.5}]
db.close()
```

std/postgres has the same calls. What a program must know of SQL is not
explained here: https://sqlite.org/lang.html does that.

Values never stand in the text of a statement, where a value from somebody
else could become a part of it. They go beside it: a list for ? (the first
value for the first one, or for ?1, ?2 the one with that number), or a dict
for names (:name, @name or $name, each with the key "name"). There have to be
exactly as many as the statement wants, otherwise it does not run.

- Int: INTEGER, all 64 bits.
- Float: REAL, exactly. NaN is a ValueError: SQLite would store NULL.
- String: TEXT, any Unicode, also with a zero character in it.
- Bytes: BLOB. Any other list is a TypeError, as is a dict.
- Bool: INTEGER 1 or 0, and an Int comes back.
- none: NULL.

What comes back is of the kind that SQLite has stored, and that depends on the
type of the column: 1 in a REAL column is 1.0, and "12" in an INTEGER column
is 12.

An error from SQLite has one of these kinds:

- DatabaseError.Constraint: a rule of the database was broken, which is UNIQUE, NOT NULL,
  CHECK, a foreign key, or RAISE in a trigger.
- DatabaseError.Busy: another program is writing, or another task of this one is in a
  transaction, and the time to wait (timeout_ms) was not enough. The same transaction can be tried again.
- DatabaseError alone: everything else, such as wrong SQL, no such table, a full disk,
  a damaged file.

so `except err: DatabaseError` catches all of them, and db.last_error tells more
about it. A file that cannot be opened is a FileError, one that is not there a
FileError.NotFound. What a program itself does wrong is a ValueError or a TypeError.

It needs the library: libsqlite3.so.0 on Linux (the package libsqlite3-0 or
sqlite-libs), and what macOS and Windows bring along. OMG OS and JavaScript
cannot load libraries. Without the library, open() is a SystemError.NotFound.

Which SQL there is, its version decides, and systems bring versions of different
ages: RETURNING, for example, needs SQLite 3.35 from 2021. `sqlite.version()` says
which one it is.

One program can have a file open several times, and several programs can have
the same one. But a copy of the program (fork, std/workers) cannot use what the
original has open, and gets a ValueError when it tries. It has to open the file
itself, and the original must have closed it before if it was in WAL mode or in
the middle of a transaction.

In a program with tasks (std/tasks, the handlers of std/http) all of them can use one
open database. A transaction belongs to the task that began it with transaction(), and what the
others want to write waits until it has ended, so nobody writes into the transaction of somebody
else, nor sees what is undone later. So a transaction should be short: one that
waits for another computer lets everybody wait who wants to write. While another program is
writing, only the task that wants to write too waits, and the others go on. SQLite itself
does not wait: a long SELECT holds up all tasks for as long as it takes.

Servers should open with the option `wal`. Then reading waits for nobody: neither for a transaction
of another task, whose changes it does not see before the end, nor for other programs.

Not there: procs of OMG that SQL can call. The library's call for it has more
arguments than ffi_call can pass.

| | |
| --- | --- |
| [`open`](#open) | Open a database: a file, or ":memory:" for one that is gone when it is closed. |
| [`version`](#version) | The version of SQLite, such as "3.45.1". |
| [`quote_name`](#quote_name) | A name of a table, a column or an index as SQL writes it, whatever is in it. |
| [`Database`](#database) | An open database. open() makes one. |
| [`Database.query`](#databasequery) | All rows of a SELECT, each a dict with the names of the columns as its keys, in their order. |
| [`Database.rows`](#databaserows) | As query(), but each row is a list with the values in the order of the columns. |
| [`Database.one`](#databaseone) | The first row, or none when there is none. |
| [`Database.value`](#databasevalue) | The first column of the first row, or none when there is no row. |
| [`Database.each`](#databaseeach) | Call `work` with one row after the other, each a dict as from query(). |
| [`Database.run`](#databaserun) | Run a statement, and return how many rows an INSERT, UPDATE or DELETE has changed. |
| [`Database.script`](#databasescript) | Run several statements that stand behind each other, with ; between them. |
| [`Database.transaction`](#databasetransaction) | Call `work`, and do all that it changes in the database or nothing: an error in it undoes everything, and goes on. |
| [`Database.prepare`](#databaseprepare) | A statement that is used many times, with other values each time. |
| [`Database.last_id`](#databaselast_id) | The number of the row that was added last with this connection: its INTEGER PRIMARY KEY, if the table has one. |
| [`Database.changes`](#databasechanges) | How many rows the last INSERT, UPDATE or DELETE has changed: what run() returned, also when it was query() or script() that did it. |
| [`Database.tables`](#databasetables) | The names of the tables, sorted. |
| [`Database.quote_name`](#databasequote_name) | The same as sqlite.quote_name(), for code that does not know which kind of database it was given. |
| [`Database.backup`](#databasebackup) | Copy the whole database into another file, as it is at this moment, also while other programs use it. |
| [`Database.close`](#databaseclose) | Let go of the file. |
| [`Statement`](#statement) | A statement that Database.prepare() made ready. |
| [`Statement.query`](#statementquery) | All rows, each a dict. |
| [`Statement.rows`](#statementrows) | All rows, each a list. |
| [`Statement.one`](#statementone) | The first row, or none. |
| [`Statement.value`](#statementvalue) | The first column of the first row, or none. |
| [`Statement.each`](#statementeach) | Call `work` with one row after the other. |
| [`Statement.run`](#statementrun) | Run it, and return how many rows were changed. |
| [`Statement.columns`](#statementcolumns) | The names of the columns that it gives, also when two are the same. |
| [`Statement.close`](#statementclose) | Let go of it. |

## open

```omg
sqlite.open(path: String, options: Dict := {}): Database
```

Open a database: a file, or ":memory:" for one that is gone when it is closed.
A file that is not there is made. Returns a Database.

Options, all of them optional:

- read_only: true only reads. The file has to be there.
- create: with false, a file that is not there is a FileError.NotFound.
- timeout_ms: how long to wait while another program is writing, or another task is in a
  transaction, before there is a DatabaseError.Busy. Usually 5000.
- foreign_keys: with false SQLite does not look whether a REFERENCES is right.
- wal: with true others can read while one program writes ("write-ahead log").
  This stays with the file, and there are two more beside it while it is open. It
  is not for a file on another computer. false goes back. Left out, the file
  stays as it is. For ":memory:" it means nothing.
- library: the path of the library to use, instead of the system's.

Raises a FileError when the file cannot be opened, a SystemError.NotFound when
there is no library, a ValueError when an option does not exist, a DatabaseError
when the file is no database, and a DatabaseError.Busy when `wal` cannot be
changed because others use the file.

```omg
alloc db := sqlite.open(":memory:")
db.value("SELECT 6 * 7")    # 42
db.close()
sqlite.open("not-there.db", {create: false})    # FileError.NotFound
```

## version

```omg
sqlite.version(library: String? := none): String
```

The version of SQLite, such as "3.45.1". Raises a SystemError.NotFound when
there is no library, so this is also how to find out whether there is one. `library` is the
option of open().

```omg
sqlite.version()[:2]    # "3."
```

## quote_name

```omg
sqlite.quote_name(name: String): String
```

A name of a table, a column or an index as SQL writes it, whatever is in it.
Values do not need this: they go beside the statement.

```omg
sqlite.quote_name("order")    # "\"order\""
sqlite.quote_name("5\" disk")    # "\"5\"\" disk\""
```

For the name of a column that comes from somebody else, look first whether there
is such a column: SQLite takes a name in quotes that it does not know for a text,
and gives no error.

## Database

```omg
sqlite.Database(path: String, options: Dict := {})
```

An open database. open() makes one. Fields that a program can read:

- path: as it was given.
- version: of SQLite, such as "3.45.1".
- read_only: true also when the program may not write to the file.
- last_error: what SQLite said the last time that it had an error, or none.

last_error is a dict:

- code, name: such as 2067 and "SQLITE_CONSTRAINT_UNIQUE", as SQLite calls them.
- message: what the text of the error says too.
- table, column, constraint: what the message names, otherwise none.
- columns: all of them, for a rule about several together. `column` is none then.
- sql: the statement, without its values. Of script() what was left of the text.
- place: sql[place:] begins with what was wrong in it. none when that is not known.

```omg
alloc db := sqlite.open(":memory:")
db.run("CREATE TABLE users (email TEXT UNIQUE)")
db.run("INSERT INTO users VALUES (?)", ["ada@example.org"])
try {
    db.run("INSERT INTO users VALUES (?)", ["ada@example.org"])
} except _: DatabaseError.Constraint {
    # tell the user that this address is taken
}
db.last_error.column    # "email"
db.last_error.name    # "SQLITE_CONSTRAINT_UNIQUE"
db.close()
```

## Database.query

```omg
query(sql: String, values: List | Dict := []): [Dict]
```

All rows of a SELECT, each a dict with the names of the columns as its keys,
in their order. A statement that gives no rows gives [].

```omg
alloc db := sqlite.open(":memory:")
db.query("SELECT 1 AS id, 'Ada' AS name UNION SELECT 2, 'Linus'")
    # [{id: 1, name: "Ada"}, {id: 2, name: "Linus"}]
db.query("SELECT :a + :b AS sum", {a: 1, b: 2})    # [{sum: 3}]
db.query("SELECT ?", [])    # ValueError
db.close()
```

When two columns have one name, the first has it as its key and the next ones
are "id:1", "id:2", as SQLite itself calls them in a table that is made of
such rows. rows() does without names.

All rows are in memory at once. each() has one after the other.

## Database.rows

```omg
rows(sql: String, values: List | Dict := []): [List]
```

As query(), but each row is a list with the values in the order of the
columns.

```omg
alloc db := sqlite.open(":memory:")
db.rows("SELECT 1 AS id, 2 AS id")    # [[1, 2]]
db.close()
```

## Database.one

```omg
one(sql: String, values: List | Dict := []): Dict?
```

The first row, or none when there is none.

```omg
alloc db := sqlite.open(":memory:")
db.one("SELECT 1 AS a WHERE ? > 5", [3]) == none    # true
db.close()
```

## Database.value

```omg
value(sql: String, values: List | Dict := [])
```

The first column of the first row, or none when there is no row.

```omg
alloc db := sqlite.open(":memory:")
db.value("SELECT count(*) FROM sqlite_master")    # 0
db.close()
```

## Database.each

```omg
each(sql: String, values: List | Dict, work: Proc | Dict)
```

Call `work` with one row after the other, each a dict as from query(). Only
one of them is in memory. An error in `work` ends it, and goes on.

`work` can use the database, but what it changes in the same table may or may
not be seen by the rows that follow.

`work` can also wait, for a slow visitor of a server for example. With the option `wal`
that is in nobody's way: the rows are those from when it began, and the file beside the database
("shop.db-wal") grows until it has ended. Without `wal` no other program can write as long, unless
there are fewer than 1000 rows: so many are read in advance in a task. Then read a part at a time,
with "WHERE id > ? ORDER BY id LIMIT 1000".

```omg
alloc db := sqlite.open(":memory:")
alloc sum := 0
db.each("VALUES (1), (2)", [], proc(row) { sum += row.column1 })
sum    # 3
db.close()
```

## Database.run

```omg
run(sql: String, values: List | Dict := []): Int
```

Run a statement, and return how many rows an INSERT, UPDATE or DELETE has
changed. What triggers and foreign keys changed besides is not counted. For
every other statement it is 0.

```omg
alloc db := sqlite.open(":memory:")
db.run("CREATE TABLE t (a)")    # 0
db.run("INSERT INTO t VALUES (?), (?)", [1, 2])    # 2
db.run("DELETE FROM t WHERE a > 5")    # 0
db.close()
```

Every statement by itself is a transaction, and the disk has to have it before
this returns. Many of them are much faster in one transaction().

## Database.script

```omg
script(sql: String)
```

Run several statements that stand behind each other, with ; between them.
They have no values. Each is a transaction by itself, unless the text says
BEGIN and COMMIT or this is called in transaction(). An error ends it: what
was before stays done, except for a transaction that the text began.

```omg
alloc db := sqlite.open(":memory:")
db.script("CREATE TABLE a (x); CREATE TABLE b (y); -- two of them")
db.tables()    # ["a", "b"]
db.close()
```

In a task all of it is one turn, and a transaction that the text begins has to end in it.

## Database.transaction

```omg
transaction(work: Proc | Dict, kind: String := "immediate")
```

Call `work`, and do all that it changes in the database or nothing: an error
in it undoes everything, and goes on. Returns what `work` returns.

```omg
alloc db := sqlite.open(":memory:")
db.run("CREATE TABLE accounts (name TEXT, cents INTEGER CHECK (cents >= 0))")
db.run("INSERT INTO accounts VALUES ('ada', 100), ('bob', 0)")
proc pay(from, to, cents) {
    db.transaction(proc() {
        db.run("UPDATE accounts SET cents = cents + ? WHERE name = ?", [cents, to])
        db.run("UPDATE accounts SET cents = cents - ? WHERE name = ?", [cents, from])
    })
}
pay("ada", "bob", 30)
pay("ada", "bob", 500)    # DatabaseError.Constraint
db.rows("SELECT cents FROM accounts")    # [[70], [30]]
db.close()
```

One in another is a savepoint: an error in the inner one undoes only that, if
the outer one catches it.

`kind` says what is reserved at the beginning:

- "immediate": the right to write, which one program has at a time. So waiting for
  others happens here or never, and `work` does not fail in the middle because of
  them. This is the usual one.
- "deferred": nothing. For a `work` that only reads, and has to see the same state
  all the time. If it writes all the same, there can be a DatabaseError.Busy at once.
- "exclusive": the whole file, so that nobody can read it either.

A database that is only read has nothing to reserve, and the inner ones have
what the outer one has. In `work` there must be no BEGIN, COMMIT or ROLLBACK:
after one, every statement is a DatabaseError until `work` has ended.

In a program with tasks (std/tasks, the handlers of std/http) the transaction belongs to the
task that called this, and to those of groups that `work` opens. What other
tasks want from this database waits until it has ended, at most timeout_ms: then it
is a DatabaseError.Busy. Only with `wal` they can read meanwhile. So do not wait for other computers or people in it. When
the task is cancelled in `work`, everything is undone, as after an error.

## Database.prepare

```omg
prepare(sql: String): Statement
```

A statement that is used many times, with other values each time. Returns a
Statement, which takes memory until close() of it or of the database. The calls
above keep the last statements ready as well, so this is hardly faster. But when
the statement is wrong, the error comes here and not later.

```omg
alloc db := sqlite.open(":memory:")
alloc add := db.prepare("SELECT ? + ?")
add.value([1, 2])    # 3
add.value([3, 4])    # 7
add.close()
db.close()
```

## Database.last_id

```omg
last_id(): Int
```

The number of the row that was added last with this connection: its INTEGER
PRIMARY KEY, if the table has one. 0 before the first.

```omg
alloc db := sqlite.open(":memory:")
db.run("CREATE TABLE t (id INTEGER PRIMARY KEY, a)")
db.run("INSERT INTO t (a) VALUES ('x')")
db.last_id()    # 1
db.close()
```

## Database.changes

```omg
changes(): Int
```

How many rows the last INSERT, UPDATE or DELETE has changed: what run()
returned, also when it was query() or script() that did it.

## Database.tables

```omg
tables(): [String]
```

The names of the tables, sorted. Those that SQLite has for itself, those that
are only there for this connection (TEMP) and views are left out.

## Database.quote_name

```omg
quote_name(name: String): String
```

The same as sqlite.quote_name(), for code that does not know which kind of
database it was given.

## Database.backup

```omg
backup(path: String)
```

Copy the whole database into another file, as it is at this moment, also while
other programs use it. An older copy there is replaced as a whole or, after an
error, not at all. In WAL mode others can write in the meantime; otherwise they
wait. Not in a transaction.

Copying the file itself instead can give half of a change.

```omg
alloc db := sqlite.open("a.db")
db.run("CREATE TABLE t (a)")
db.backup("copy.db")
db.close()
alloc copy := sqlite.open("copy.db")
copy.tables()    # ["t"]
copy.close()
```

## Database.close

```omg
close()
```

Let go of the file. A transaction that is not finished is undone, and
statements of prepare() end with it. Closing twice is fine. In a copy of the
program (fork) this only forgets what the original has open.

## Statement

```omg
sqlite.Statement(db: Database, sql: String)
```

A statement that Database.prepare() made ready. It has the calls of the database
without the text of the statement, which is in the field `sql`.

```omg
alloc db := sqlite.open(":memory:")
db.run("CREATE TABLE points (x, y)")
alloc add := db.prepare("INSERT INTO points VALUES (:x, :y)")
db.transaction(proc() {
    for i in 0..100 { add.run({x: i, y: i * i}) }
})
add.close()
db.value("SELECT max(y) FROM points")    # 9801
db.close()
```

## Statement.query

```omg
query(values: List | Dict := []): [Dict]
```

All rows, each a dict. See Database.query.

## Statement.rows

```omg
rows(values: List | Dict := []): [List]
```

All rows, each a list. See Database.rows.

## Statement.one

```omg
one(values: List | Dict := []): Dict?
```

The first row, or none. See Database.one.

## Statement.value

```omg
value(values: List | Dict := [])
```

The first column of the first row, or none. See Database.value.

## Statement.each

```omg
each(values: List | Dict, work: Proc | Dict)
```

Call `work` with one row after the other. See Database.each.

## Statement.run

```omg
run(values: List | Dict := []): Int
```

Run it, and return how many rows were changed. See Database.run.

## Statement.columns

```omg
columns(): [String]
```

The names of the columns that it gives, also when two are the same. [] for a
statement that gives no rows.

```omg
alloc db := sqlite.open(":memory:")
alloc both := db.prepare("SELECT 1 AS id, 2 AS id")
both.columns()    # ["id", "id"]
both.query()    # [{id: 1, "id:1": 2}]
db.close()
```

## Statement.close

```omg
close()
```

Let go of it. Closing twice is fine, and so is closing the database before.
