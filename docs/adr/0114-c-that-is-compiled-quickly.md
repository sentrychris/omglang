# 114. The C of a program is made to be compiled quickly

2026-12-29. Accepted; built.

## Context

On a system without machine code of its own a program is built through C. A program of 260 lines,
`tests/work/keep.omg`, was 76,006 lines of C, and gcc 13 took 47 seconds for it. `omg` itself took 13 minutes. Reading
the C is a quarter of a second of that: the time goes with the number of branches in each function, and faster than it.

## Decision

- **An operation looks at a value where it is.** `a + b` for two variables has no count to add and to take back.
- **A proc with a `try` is two functions**, so that the one that does the work has no `setjmp` in it and is written like
  all others, with typed variables in registers.
- **What the top level makes is data**: lists and dicts of constants, procs, classes. One proc of the runtime goes through it.
- **What is rare is in the runtime once**, and not at each place where it could happen: calling an object, a value in a
  field, a value that is no proc.
- **gcc shares one program among the processors** (`-flto=auto`), where a small program shows first that it can.

| gcc 13 `-O3`, 4 processors | lines of C before | now | seconds before | now | with one processor |
| --- | --- | --- | --- | --- | --- |
| `tests/work/keep.omg` | 76,006 | 57,433 | 47 | 9 | 21 |
| `src/omg.omg` | 604,920 | 486,595 | 785 | 84 | 343 |
| `examples/habits.omg` | 562,557 | 406,213 | not measured | 81 | 231 |

(785 seconds were measured with another compilation beside it, which took 439 seconds for the C as it was then
where it takes 343 now, alone. clang 18 takes 11 seconds for `keep.omg`, before 20 to 25.)

Programs do not run slower for it. The 14 in `benchmarks/runtime` take 87 % of the time they took, on average, with gcc
as with clang: SHA-256 and JSON a little more than half, calls and errors four fifths, and none more than 4 % longer than
before, which is as much as the same program differs from run to run. `omg` built this way compiles itself in 3.2 seconds,
before 4.0, and `keep` copies 277 MB in 9 seconds, before 13.

## Why not something else

- *`-O2` or `-O1`.* `-O2` takes as long as `-O3`. `-O1` takes half, and programs get slower.
- *Helpers such as `omg_dec` and `omg_add` as functions that are called.* It would save much more time (tried with the C of
  before), and every loop would pay for it.
- *Several C files, compiled beside each other.* It would work with clang as well. But all that the runtime keeps in
  variables would have to be shared between them, and `--emit-c` promises one file. Open.
- *Splitting what is left of the top level.* Its share is small now.

## Consequences

- A new instruction or builtin writes one line of C where it is used if it can, and leaves the rest to `omg_rt.h`.
- A new instruction that the top level uses to make things, once for each proc or class, belongs into `setup_runs`
  too, if it cannot fail.
- A new kind of slot in `emit_body_fast` says in `val_of`, `drop_of` and `mat_to_val` who has the value.
- `make` and gcc's own plugin for the linker are used if they are there, and nothing fails without them.
