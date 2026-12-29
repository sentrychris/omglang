# 93. A kind of error can have parts, and errors of the system say what they are

2026-12-29. Accepted.

## Context

Whatever a system refuses is a ValueError: a file that is not there, a disk that is full, a file
that belongs to somebody else, a server that does not answer, a program that cannot be started. So is a
wrong argument. `read_file` raises ModuleImportError instead. What went wrong stands only in the text, and
there each system has its own words and numbers, and C and JavaScript have others:

```
ValueError: cannot open '/x': No such file or directory (os error 2)        Linux
ValueError: cannot open 'x': ... (os error 3)                               Windows
ValueError: cannot open '/x': ENOENT: no such file or directory, open '/x'  JavaScript
```

A program that has to know takes the text apart, although the documentation says never to do that. Programs of
this repository do: `tools/lang/errors.omg` with one table for the numbers of Linux and one for those
of Windows, `tools/shell/streams.omg`, `tools/vi/files.omg`, `tools/folders`, and the servers in the tests of
printing, scanning and the web. A server that keeps going when a connection breaks, and
stops when the disk is full, cannot be written without this.

The new modules of `std/` are about to have the opposite trouble. A program that fetches something
would have to list `NetError | TimeoutError | TlsError | HttpError` to catch what the network does, and
forget one. [ADR 42](0042-errors-have-kinds.md) says that no kind includes others.

## Decision

**A kind is one or more names with a dot between them**, from the general to the particular:
`FileError.NotFound`. It is still the front of the text, up to the first `:`.

**`except err: FileError` takes FileError and everything below it**; `except err: FileError.NotFound` that
alone, and what is below it. So nobody has to know all parts to catch a group, and a later version can
say more precisely what happened without breaking a program that catches the group.

```omg
proc settings(path: String): String {
    try {
        return read_file(path)
    } except _: FileError.NotFound {
        return ""                                  # the first start: there are none yet
    }                                              # everything else goes on to whoever called
}
```

`raise("ConfigError.Missing", text)` works for the kinds of a program as well. A kind that is written out
and is not names with a dot between them (`"A..B"`, `"A."`) is a SyntaxError. One that is worked out while
the program runs is taken as it is: the kind of an error is what stands before the first colon of its text.

### Kinds of the system

| Kind | Raised by |
| ---- | --------- |
| `FileError` | everything about paths, files, folders and disks, `read_file`, and `emit` and `print` when the output takes nothing more |
| `NetError` | sockets, names of hosts, and the modules of `std/` that use them |
| `ProcessError` | starting programs, waiting for them, signals |
| `SystemError` | the rest: the clock, terminals, shared memory, windows, sound, foreign libraries |

The second part says what a program would act on. It is the same word in each group, and on each system:

| Part | Means | Linux | Windows |
| ---- | ----- | ----- | ------- |
| `NotFound` | nothing has that name: a file, a program, a process, a host | ENOENT, ESRCH, ENXIO, ENODEV, a host without an address | 2, 3, 15, 53, 67, 123, 126, 161, 1168, 11001, 11004 |
| `Exists` | something has that name already | EEXIST | 80, 183 |
| `Denied` | this user, or this program, may not | EACCES, EPERM, EROFS | 5, 19, 740, 1314 |
| `WrongKind` | a folder where a file should be, or the other way round | EISDIR, ENOTDIR | 267 |
| `NotEmpty` | a folder with something in it | ENOTEMPTY | 145 |
| `Full` | the disk is full, or the share of this user, or the file cannot be so large | ENOSPC, EDQUOT, EFBIG | 39, 112, 1295 |
| `Busy` | somebody uses it: a file, a program that runs, an address with a port | EBUSY, ETXTBSY, EADDRINUSE | 32, 33, 170, 1224, 10048, and 10013 for an address |
| `OtherDisk` | a file cannot be renamed to another disk; copy it | EXDEV | 17 |
| `Limit` | too many open files or programs, or no memory | EMFILE, ENFILE, ENOMEM, EAGAIN of `fork`, ENOBUFS | 4, 8, 14, 1450, 1455, 10024, 10055 |
| `Refused` | nobody listens there | ECONNREFUSED | 1225, 10061 |
| `Closed` | the other end is gone | EPIPE, ECONNRESET, ECONNABORTED, ENOTCONN | 109, 232, 233, 10053, 10054, 10057 |
| `Unreachable` | no way leads there | ENETUNREACH, EHOSTUNREACH, ENETDOWN, EADDRNOTAVAIL | 10049, 10050, 10051, 10065 |
| `Timeout` | it took longer than allowed | ETIMEDOUT, a name server that does not answer | 121, 1460, 10060, 11002 |
| `Damaged` | the disk or the device cannot be read | EIO, EUCLEAN | 21, 23, 1117, 1392, 1393 |
| `Unsupported` | this system, or this way to run a program, does not have it | ENOSYS, EOPNOTSUPP, EAFNOSUPPORT | 50, 120, 10047 |

What is in none of these has the group alone: `FileError: ...`. A later version may give it a part. macOS
has the names of Linux with other numbers above 34, and gives EPERM for a folder that its privacy settings
guard. Windows gives 5 also for a folder that is opened as a file, so there that is `Denied`. Looking up
a host has numbers of its own on each system. In JavaScript what is not there at all raises
`Unsupported` of its group, where it was a RuntimeError in one place and a ValueError in another.

The text behind the kind stays as it is, with the system's words and number, for people and logs.

**A wrong argument stays what it was**: a handle that was closed, a mode that does not exist, a
negative size are a ValueError, another kind of value a TypeError. The line is who can do something about it: whoever wrote
the program, or whoever runs it.

### In the library

`NetError.Timeout`, `NetError.Tls` and `NetError.Http` in place of kinds of their own, `DatabaseError.Constraint`
and `DatabaseError.Busy` below `DatabaseError`. All of them are in one table in
the specification (`docs/spec/09-errors.md`). `std/errors` takes an error apart that a program has as a value:
`kind(err)`, `text(err)`, `is(err, "FileError")`.

## How

The parser makes of `except err: FileError` a comparison of the front with `FileError:` or `FileError.`.
No instruction is new, and an error that is raised costs what it did. A literal kind in `raise` may
have dots. All failures of the system go through one proc in machine code (`rt_os_error`), one macro in C and one function in
JavaScript, which get the group and find the part in a table for the system.

## Why not something else

- **A builtin that gives the last number of the system** (`errno`). It would have the numbers of each system, and it
  speaks of the last error, not of the one that a program holds.
- **Errors as objects with fields.** ADR 42 has the reasons against it, and they still hold.
- **One group `SystemError` for all.** A `try` around reading a file and sending it away would not know
  which of the two went wrong. A program that means all of them writes four names.
- **Flat kinds** (`NotFoundError`, `PermissionError`), as Python has them. Without groups each `except` has to list
  them, and one more kind in a later version breaks programs.

## Consequences

- **Can break a program:** `except err: ValueError` around a call about files does not take its errors any
  more, and a program that compares the front with `ValueError:` neither. It is loud: the error goes on. In
  this repository two tests do so, and no program.
- Programs that look for `(os error 2)` keep working on the systems they work on, and can be made shorter.
- `omg --check` knows the groups and parts, and says when an `except` has one that is nearly one of them.
