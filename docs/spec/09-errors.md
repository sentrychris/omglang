# 9. Errors

## What an error is

**[errors.error]** An error has a kind and a text. It ends blocks and calls from the inside to the outside until a `try` takes it. When none does the program ends: the traceback goes to the error output and the exit code is 1.

```omg
;;;omg
proc f() { return [][0] }
emit "before"                   # before
f()                             # IndexError
```

**[errors.kinds]** A kind is one or more names with dots between them, from the general to the particular. The language itself raises these. Each [built-in function](12-builtins.md) says what it raises.

| Kind | When |
| ---- | ---- |
| `SyntaxError` | the text is no program; it does not begin |
| `ModuleImportError` | an import that cannot be found, or that leads back to itself; it does not begin |
| `UndefinedIdentError` | a name that nothing declares: it does not begin; or one that has no value yet |
| `TypeError` | a value of a kind that an operator, a function or a type does not take; a wrong number of arguments |
| `ValueError` | a value of the right kind that does not go: a number that is too large, a text that is no number |
| `IndexError` | an index that is not there |
| `KeyError` | a key, field or method that is not there |
| `ZeroDivisionError` | a division by zero |
| `AssertionError` | `facts` with something that does not count as true |
| `FrozenWriteError` | a store into a module, a class or a dict from `freeze` |
| `RuntimeError` | `panic` and `raise` without a kind; calls that are too deep |
| `FileError`, `NetError`, `ProcessError`, `SystemError` | what [the system refuses](#errors-of-the-system) |

```omg
;;;omg
alloc tries := [proc() { return [] + 1 }, proc() { return int("x") }, proc() { return [][0] }, proc() { return {}.a }, proc() { return 1 % 0 },
    proc() { facts none }, proc() { dict_delete(freeze({}), "a") }, proc() { panic("oh") }]
for f in tries {
    try { f() } except e { emit e[0:str_find(e, ":")] }
}
```

```output
TypeError
ValueError
IndexError
KeyError
ZeroDivisionError
AssertionError
FrozenWriteError
RuntimeError
```

**[errors.text]** As a value an error is a String: the kind, `: ` and its text. The text behind the kind is for people. It is not the same in all ways to run a program and changes with versions.

```omg
;;;omg
try { raise("ConfigError", "no port") } except e { emit e }     # ConfigError: no port
```

## Raising

**[errors.raise]** `raise(kind, text)` raises an error of any kind; nothing declares it. `raise(text)` and `panic(text)` raise a RuntimeError. The text is the [text](02-values.md#how-values-are-shown) of whatever value stands there. A kind that is no String is a TypeError, and one that is
written out and is not names with dots between them a SyntaxError.

```omg
;;;omg
try { raise("Door.Closed", 5) } except e { emit e }     # Door.Closed: 5
try { panic([1]) } except e { emit e }          # RuntimeError: [1]
raise("ConfigError.Missing", "no port")         # ConfigError.Missing
```

```omg
;;;omg
raise("not a kind", "text")     # SyntaxError
```

**[errors.again]** `raise()` in a block behind `except` raises the error again that this block took, with its kind, its text and the place where it began. Anywhere else, also in a proc that is written in the block, it is a RuntimeError.

```omg
;;;omg
try {
    try { raise("A.B", "x") } except _ {
        try { panic("another") } except _ { }
        raise()
    }
} except e { emit e }           # A.B: x
raise()                         # RuntimeError
```

## Taking

**[errors.except]** `except e: K` takes an error whose kind is `K` or begins with `K` and a dot, `except e: K | L` those of both, and `except e` every one but a CancelledError ([tasks](14-tasks.md)). Of several the first that fits takes it, and only that block is carried out. If none fits the error goes on. Behind an `except` that takes every error
another is a SyntaxError.

```omg
;;;omg
proc which(kind) {
    try { raise(kind, "") } except _: Door.Closed { return 1 } except _: Door | Window { return 2 } except _ { return 3 }
}
emit [which("Door.Closed"), which("Door.Open"), which("Window"), which("Doorway")]      # [1, 2, 2, 3]
```

**[errors.caught]** `e` is a variable like one from `alloc e`, in the block or proc that the `try` stands in, and holds the error as a String. `_` makes none.

```omg
;;;omg
proc f() {
    try { raise("A", "x") } except e { }
    return e
}
emit f()                        # A: x
```

**[errors.what]** Errors of the program's own blocks, of the procs that they call and of built-in functions can be taken. What cannot: an error before the program runs, `exit` and `exit_with_error`, and that there is [no memory](11-memory.md) left.

```omg
;;;omg
emit "the end"                  # the end
try { exit(0) } except _ { emit "never" }
```

## `finally`

**[errors.finally]** The block behind `finally` is carried out whenever the `try` ends: when its block or that of an `except` comes to its end, by `return`, `break` or `continue`, and by an error that goes on. The value behind `return` is worked out before it. `exit` ends the program without it.

```omg
;;;omg
proc f(x) {
    alloc n := 1
    try {
        if x { return n }
        [][0] |> print
    } except _: IndexError { return "caught" } finally {
        n := 2
        emit "finally"
    }
}
emit [f(true), f(false)]
```

```output
finally
finally
[1, "caught"]
```

**[errors.finally-leaves]** A `return`, `break` or `continue` that leads out of the block behind `finally`, or an error that does, takes the place of what was going on: an error that was under way is gone, and so is the value of a `return`. *This may change before 1.0*: do not leave a `finally`.

```omg
;;;omg
proc f() { try { panic("lost") } finally { return 1 } }
proc g() { try { panic("lost") } finally { raise("SecondError", "") } }
emit f()                        # 1
g()                             # SecondError
```

## Errors of the system

**[errors.system]** What the system refuses has one of four groups for its kind, and behind a dot, where it is known, what a program would act on. The words are the same on every system. A later version may give a part to an error that had only the group, so `except` for the group takes all that ever come.

| Group | Of |
| ----- | -- |
| `FileError` | paths, files, folders, disks; `read_file`; `emit` and `print` when the disk is full |
| `NetError` | connections, UDP, names of hosts; pipes and terminals behind `tcp_read` and `tcp_write` |
| `ProcessError` | starting programs, waiting for them, signals |
| `SystemError` | the clock, terminals, shared memory, windows, sound, foreign libraries |

| Part | Means |
| ---- | ----- |
| `NotFound` | nothing has that name: a file, a program, a process, a host |
| `Exists` | something has that name already |
| `Denied` | this user or this program may not |
| `WrongKind` | something else is there: a folder and not a file or the other way round, no program, no terminal |
| `NotEmpty` | a folder with something in it |
| `Full` | the disk is full, or the share of this user |
| `Busy` | somebody uses it: a file, an address with a port |
| `OtherDisk` | a file cannot be renamed to another disk |
| `Limit` | too many open files or programs, no memory |
| `Refused` | nobody listens there |
| `Closed` | the other end is gone |
| `Unreachable` | no way leads there |
| `Timeout` | it took longer than allowed |
| `Damaged` | the disk or the device cannot be read |
| `Unsupported` | this system, or this way to run a program, does not have it |

```omg
;;;omg
proc settings(path) {
    try { return read_file(path) } except _: FileError.NotFound { return "none yet" }
}
emit settings("there is no such file")          # none yet
read_file(".")                  # FileError.WrongKind
```

**[errors.arguments]** A wrong argument is no error of the system: a handle that was closed, a mode that there is not and a negative size are a ValueError, another kind of value a TypeError.

```omg
;;;omg
file_open("x", "sideways")      # ValueError
```

**[errors.library]** The modules of the standard library use the same kinds, and these below them: `NetError.Tls` and `NetError.Http` for what a server says wrongly, `DatabaseError` with `Constraint` and `Busy`.

Not tested: these modules come with their own tests.
