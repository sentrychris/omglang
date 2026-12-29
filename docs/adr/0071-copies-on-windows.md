# 71. Copies of a program on Windows: started anew, with the memory of the first

2026-12-29. Accepted; built, tested in Wine.

## Context

Work on several processors is done by copies of the program
([decision 16](0016-workers-are-copies.md)), and so are films decoded. Windows starts programs and does
not copy them. So there everything ran on one processor. Decision 16 named a way out: a new program that
gets the items sent and finds the proc by its name. But a proc that holds variables has no name, and what
the program had worked out before would be missing. Every program that calls `fork()` would need a second
way of working.

## Decision

**`fork()` works on Windows, for machine code and on the interpreter.** The program starts itself once
more. Before the new one does anything, it reads the memory of the first and puts it at the same
addresses: the heap, the globals, the stack. Then it takes over the registers and is where the first one
was. Cygwin has done it like this for decades. Here it is simpler, because the whole runtime is our own
and keeps nothing in the heap of a C library. The code is `os_fork` and `os_fork_back` in
`src/runtime/x64/windows.omg`.

**The runtime chooses its addresses itself.** The copy can only be made if nothing lies where the memory
of the first belongs, and where the libraries of Windows put theirs is a matter of chance. So the memory of
an OMG program begins at a random place between 16 and 24 TiB, where Windows puts nothing by itself. Only
the stack is where Windows wants it. If that is taken in the copy, it ends before it has done
anything, and another one is started, up to six times.

**What belongs to a library is not copied.** Sockets are handed over the way Windows has for it
(`WSADuplicateSocketW`), files and pipes are inherited, shared memory is a section that both have in
view. After `ffi_open` or `ffi_alloc` there is something in the process that nobody but that library
knows. Then `fork()` is a `ValueError`, as it was before, and `std/workers` does the work alone.

**`tcp_pair()` is two sockets that call each other** on this machine. A stranger who calls in between is
sent away. When the other program is ended by force, Windows calls that a broken connection; for a pair it
is the end, as elsewhere.

## Why not something else

- *A way of its own for `std/workers`*, with the work sent to a new program: see above. The films would
  have needed a third.
- *`NtCreateUserProcess` without a file* copies a process inside the kernel. It is not documented, the
  copy is not known to the rest of Windows, and it cannot use the console or sockets.
- *Memory written into a new process from outside* is what malicious programs do, and what
  virus scanners look for. Here a program reads the one that started it, over a handle that it was given
  for that.
- *Through C* it cannot be done: there the values are in the heap of the C library.

## Consequences

- A copy costs as much as starting a program and copying its memory. In Wine that is 75 ms, where starting
  any program takes 53, and 1.7 ms for each megabyte; on Linux a copy takes less than a millisecond. So on
  Windows `std/workers` is worth it for work of some tenths of a second. On a real Windows nothing was
  measured yet.
- A program without `fork` is two instructions larger.
- A window and sound stay with the first program, and so do the samples of `--profile`.
- Every program that ends on Windows closes its sockets one by one now. Before, the other end was told that
  the connection broke, and could lose what was written last.
