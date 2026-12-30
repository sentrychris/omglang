# 133. `return f(x)` keeps the frame of its proc, but where it goes round in circles

2026-12-30. Accepted; built, not all suites have run on it.

## Context

`return f(x)` gave up the frame of its proc for `f`, so that a proc can go on like that without an end. A proc without a
frame is not in the traceback:

    proc parse_price(text) { return int(text) }
    proc read_row(row) { return parse_price(row.price) }
    proc import_all(rows) { return read_row(rows[1]) }

With a price that is no number the traceback named the top level and `parse_price`, and neither `import_all` nor `read_row`,
where somebody would look for the row. "Prove OMG with real-world programs" found it in the log of a service: a request
failed, and of the two procs of the program between the handler and std/csv there was no trace. Of 5,173 `return` in std/ and
in the programs like those at work about 1,126 are written so. Debugging with gdb and `omg --profile` had the same gap.

## Decision

**A chain without an end has to come back to a proc that it was in before.** There are only so many procs. So the frame is
given up only where `f` can come back to this proc through other calls of this sort; everywhere else `return f(x)` is a
call whose result is given back. What [the specification](../spec/06-procs.md) promises holds as before: such a chain takes no more
room however long it is. The calls between two circles add one frame each, at most as many as there are procs.

The compiler knows all of these calls, because they are only made for procs whose names it can look up. When all code of the
program is there, `cc_end_with_calls` in src/compiler.omg draws the graph of the calls with nothing but a RET behind them,
finds the circles (Tarjan's way), and turns each CALL that is in one into a TCALL. The back ends learn nothing new. Because it
looks at the code and not at the words, `return n == 0 ? x : f(n - 1)` counts too, which took a frame for each turn before.

- A call that leaves out arguments goes through a small proc that nobody has written (`f$1`). That one still gives up its frame,
  and the graph has it as a proc.
- Raw mode is left as it was: there are no tracebacks, and the stacks of a kernel are small.
- In the interactive mode a call of a proc from an earlier line was never one of these.

## Why not something else

- *A line "(calls were left out here)" in the traceback.* It says that something is missing, and not what. And each back end
  would have to count what it gives up, at a cost for every such call.
- *Frames for all, and no promise.* Programs that walk through states with `return next_state(...)` would end with a
  RecursionError after a while.
- *Give up frames only in programs that are built, and keep them in development.* The log of a service is where they are missed.

## Consequences

- A traceback, `traceback()`, the profile, gdb and OMG's debugger show every proc between the top level and the error, but for
  those in a circle, of which they show the last.
- What a proc holds in its variables stays there until the call has come back, as with every other call.
- Speed: the programs of benchmarks/run.omg take as long as before (runtime group; machine code, C, JavaScript and the
  interpreter), measured before `? :` counted. Three small procs that do nothing but hand a number on took 10 ns instead of 8 in machine code, two others 20 instead of 23.
