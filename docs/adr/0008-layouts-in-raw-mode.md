# 8. Raw mode names what is where in memory

2026-12-25. Accepted.

## Context

The runtime and the OMG OS kernel read a field as
`__peek64(p + TASK_STATE)`. There are about 3,100 such loads and stores,
and nothing checks them: the width is chosen again at every place, a
constant of another structure is as good as the right one, and a field
that is moved or made wider is a search through every file. About 780 of
them have the offset as a bare number.

## Decision

`alloc Task := __layout({pid: 8, state: 4, ...})` at the top level says
what is where. `Task(p)` is the address `p` with that knowledge, a
variable set to it keeps it, and `t.state` is then the load or the store
of the right width at the right place. [Raw mode](../12-raw-mode.md#layouts)
has the rules.

It is written with what the language has already: a call, a dict, `.` and
`[]`. The compiler, the editor extension and the formatter do not change.
Only the x86-64 back end knows the meaning, as with every other
intrinsic. It follows the types through the bytecode of each proc and
leaves nothing of them in the program.

## Why not something else

- **A declaration of its own**, `layout Task { pid: u64 }`. It reads
  better by a little. It takes a new keyword from every program, or a rule
  for when it is one, and a change of the grammar in three places for
  something that two programs use.
- **Types on parameters**, `proc wake(t: Task)`. That is the better way to
  say it, and it belongs with the optional types of the whole language
  (backlog L9). Until then `t := Task(t)` does it.
- **Classes.** They exist, but an instance is a dict on the heap, which is
  what raw mode is there to do without.
- **Room between fields as C puts it.** Half of what the kernel describes
  is laid down by hardware or by another system, where a compiler's own
  rule is a mistake that is hard to see. Here the fields follow each other,
  `_` is room, and the size can be stated and is checked.

## Consequences

- Code that uses layouts can only be built by an `omg` that has them, so
  the runtime and the kernel can start once this is in `bin/`.
- `__peek` and `__poke` stay, for memory that has no fields.
- Numbers are loaded without a sign, as before. A field that needs one has
  to extend it itself, until a need for signed fields shows up.
- An index is not checked when the program runs. Raw mode checks nothing.
