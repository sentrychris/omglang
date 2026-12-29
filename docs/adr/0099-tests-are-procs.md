# 99. Tests are procs whose names begin with `test_`

2026-12-29. Accepted.

## Context

`omg --test` ran each file `*_test.omg` as a program, and a file had passed when its program ended with
exit code 0. Whoever knows pytest, Go or Jest writes a file with procs `test_...` and expects that they
run. They did not: nothing called them, the program ended at once, and `omg --test` said PASS. One such file, written as a
newcomer would, even called a check that does not exist, and passed.

A tool that says that tests passed which never ran is worse than none.

What was there, `test.suite("name")` with `t.eq(...)` and a `t.finish()` at the end, has two more
traps. Without the last line nothing fails. And it names a check that failed by its number or its label,
not by its line; the first error that nobody caught ends all checks behind it.

## Decision

**A proc without parameters at the top level of a file `*_test.omg` whose name begins with `test_` is a
test.** `omg --test` runs each by itself. An error ends that test and no other one.

**A check raises an AssertionError.** `test.eq(actual, expected)`, `ne`, `check`, `approx` and `raises` of
`std/test` say both values, for long ones also the place where they begin to differ. `facts` is a check
as well. `test.skip(why)` leaves a test that cannot run here.

**What failed is shown with its line**, and with those of the calls that led there. For that there is a
builtin, `traceback()`: where the error came from that an `except` block has caught. Programs that go on after an
error, a server above all, need the same for their logs.

**A proc that something else in its file names is no test.** 54 files in this repository have procs
`test_...` and call them. They go on as they are, and nothing runs twice.

**A file without such procs is one test**, as before: the program runs, and its exit code says how it
went. `test.suite` stays.

**`--only TEXT`** runs those with this text in their names, and **`--all`** says what passed too. The last line keeps
its form, `6 test(s): 3 passed, 2 failed`, because scripts read it. It counts tests now, and not files.

**What did not come to its end has failed.** A test that calls `exit(0)` ends the process of its file, and everything behind it with it; the
exit code alone would make that a green run. And one that never ends would hold up all others without a word. So each file notes which test runs. If the process ends
meanwhile, that test has failed and is named. If a test takes longer than `--timeout SECONDS`, 600 when nothing is said and 0 for no limit, it is stopped
and named; after 10 seconds a line says that it is still running.

**The toolchain knows only which procs are tests.** Running them and saying how it went is a proc of
`std/test`, `run(module)`, in OMG, which any program can call with a module of its own. Each file runs in a
process of its own, so that one that crashes or never closes a file does not harm the others.

## Why not something else

- *A word of the language, `test "name" { ... }`, as in Zig and D.* It would have to be read by the compiler,
  every back end, the formatter and the editor. A proc can be called by hand and needs none of that.
- *Failing files with `test_` procs that nobody calls.* It would be honest, and would tell people that what they
  wrote everywhere else is wrong here.
- *`facts a == b` that says both values*, as pytest does. Good, and possible: the compiler sees both
  sides. It is a change to what `facts` compiles to on all four ways, and stays open.
- *Tests beside each other on several processors.* Files could; what they print would have to be kept
  apart first. Open, until somebody waits for their tests.

## Consequences

- `traceback()` is one more builtin on the interpreter, in machine code, C and JavaScript. A built program
  names its files from its own folder, as its tracebacks do.
- A test file cannot have a proc `test_...` that is neither called nor meant as a test.
- `raise(err)` inside a check makes a new error, so a helper that catches and raises should use `raise()`.
