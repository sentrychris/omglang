# 100. `omg --cover` counts statements, in the program itself

2026-12-29. Accepted; built.

## Context

`omg --test` says which tests passed. It does not say what they never looked at: a branch for a case that no test
has can be wrong for years. Every language that people build large programs in answers that (`go test -cover`,
`coverage.py`, `c8`), and OMG had nothing.

## Decision

    omg --cover shop.omg 3 cakes            # run a program, and say what of it never ran
    omg --test --cover .                    # the same for what all tests ran together

      ran  statements  file
      83%       10/12  parts/area.omg
                       never ran: 3:33, 11

**What is counted is statements that somebody wrote.** `if x { return 1 }` is two, so the line is not "ran" when only
the `if` did: `3:33` is the statement at column 33 of a line of which another one ran. Declarations of procs, classes
and types and imports are not counted, and neither is what the compiler leaves out because it can never run
(`if false { ... }`).

**The program notes it by itself.** The compiler puts a test in front of each statement: is this the first time? Then
the number of the statement is written to a file, before the statement runs. So it is known what ran however the program
ends: by an error, `exit`, a signal, or a crash. It is a few instructions of the bytecode that exist already, so it
works the same as machine code and on the interpreter, on every system, and with no change to a back end or a runtime.

**The program behaves as without it.** Its output, its exit code and its tracebacks are the same; all programs of the
language's tests are compared that way (tests/conformance.sh). It costs little: a loop that does nothing else but count takes twice as long,
because after the first time only one element of a list is read.

**It tells of the program's own files**, by their names from the folder one is in. The standard library is left out unless
`--std` asks for it, and packages of others are, always. `--test --cover` leaves out the test files too.

**`--at-least 80` fails when less ran**, for those who build with it. **`--lcov FILE`** writes what editors and services
read. That format knows whole lines only, so there a line ran when all of its statements did.

## Why not something else

- *Asking the interpreter which instructions it ran.* No change to the program, but slow for exactly the large test runs
  that one wants to measure, and what is tested is then not what is delivered.
- *Counting how often each statement ran.* That is what `--profile` is for, better: it says what took the time. Here it
  would make every statement of a loop slower for ever, not only once.
- *Counting branches as well*, an `if` without `else` whose condition was never false. More honest still, and possible:
  the condition is one more place to note. Open, until somebody misses it.
- *Colours in a copy of the source.* Editors do that with the lcov file.

## Consequences

- A new kind of statement needs nothing for this. A statement that the compiler makes of others must not have the place
  of one that was written, unless it is that one in another form.
- A program that starts itself again, or another one with `omg`, is not followed there.
- Raw mode has no such thing: it has no files.
