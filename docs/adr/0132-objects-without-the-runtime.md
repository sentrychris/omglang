# 132. Small methods without a call, and small values without the runtime

2026-12-30. Accepted. Goes on from [109](0109-small-procs-without-a-call.md).

## Context

An object with three fields that was made, asked something and let go of took 868
instructions, a dict with the same in it 347. Half of what was between them went to
calls: `Point(1, 2)` calls the proc that makes the object, that calls `init`, and each
method is a call too. ADR 109 left methods out, because which one `p.area()` runs
depends on `p`. The rest went to the runtime, which makes an object, adds each field and
takes the whole apart in procs that can do much more than these need.

## Decision

**The code of a small method stands behind a question.** `RUNS_THIS` asks whether the
value would run just this proc; if not, the call follows as it always was. The place
remembers the last two shapes ([96](0096-fields-of-one-object-are-found-together.md)) for which the
answer was yes and the last one for which it was no, so the question is a comparison
as a rule. Up to three procs are asked for one after the other, and nothing is done for
names that more than four classes have. `Point(1, 2)` goes the same way, and what
makes the object calls `init` and methods of the parent class by their names, so
these are ordinary calls for ADR 109.

What a program does to its classes while it runs still counts. A method that is replaced, or
an object that has something of its own under the name, has other marks, and `rt_methods_changed`
clears what the places remember.

**Machine code makes and lets go of small values itself.** Four pieces written by hand,
which the x86-64 and ARM back ends share:

| | does what | and leaves to the runtime |
| - | - | - |
| `.object` | makes an object | classes with types for fields, room for more than 8 fields, no free memory of the size, a search for circles is due |
| `.add` | gives an object a new field | another shape than last time, no room, more than 8 fields |
| `.runs` | the question above, for a shape that the place does not know | what is not in the table of methods |
| `.free` | lets go of texts of up to 512 bytes, lists and dicts with room for up to 32 | all else |

`.free` calls nothing. What ends with a list or a dict waits in a chain, and is next.

**Where the whole program says that something can only be a dict, nobody asks.** `kinds.omg`
knew it, and these places did not use it.

## Measured

Instructions, counted with callgrind on x86-64, against ADR 109:

| | before | after |
| - | - | - |
| an object of three fields, made, asked and let go of | 868 | 384 |
| the same as a dict | 347 | 265 |
| `benchmarks/runtime/objects` | 43.9 M | 34.5 M (-21%) |
| `trees` | 97.7 M | 78.9 M (-19%) |
| `errors`, `dicts`, `strings`, `words` | | -8%, -5%, -4%, -4% |
| `nbody`, `json` | | -1.4%, -1.0% |
| the other six programs there | | the same |
| the compiler compiling itself to bytecode | 2,729 M | 2,703 M (-1.0%) |
| the machine code of `omg` | 8.96 MB | 9.05 MB (+1.0%) |

Time was not measured in a way that says more than this: the machine had other work.

## Why not something else

- *One shape for each place.* `objects`, where classes come by turns, took 32% more instructions
  than before all this. With two it takes 21% fewer.
- *A jump through a table of the shape* for any number of classes: a load and a jump that the
  processor has to guess, for what is one class at nearly every place.
- *A stack for objects that never leave their proc.* It would save all of it, and needs to know
  that nothing keeps the object. `kinds.omg` does not follow that. Not ruled out.

## Consequences

- Memory is made and given back in two more places than the runtime. Whoever changes what a
  node, an entry or a list of free blocks looks like changes `.object`, `.add` and `.free` in
  `native-x64.omg` too.
- The runtime that looks after its memory (`tests/memory`) has to see all of it, so it turns
  both off: `rt_by_hand` and `rt_made_by_hand`. What `.free` does is tested without
  it: three million values of each kind under a limit of memory.
- An object with more than eight fields has an index and gains little so far.
