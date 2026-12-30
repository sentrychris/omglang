# 109. Small procs without a call, in machine code

2026-12-29. Accepted.

## Context

A call of a proc takes about 22 instructions besides what the proc does: the
arguments go on the stack, a frame is made and taken down, variables are
cleared, and nothing of what was known about a value in a register survives it.
The compiler made 18.5 million calls to compile itself, 14% of all it did.
Nearly half went to a dozen procs of one to three lines (`tok_kind`, `is_alpha`,
`place_at`). Good code is made of such procs, so a language that makes them dear
teaches people to write long ones.

## Decision

`src/backends/small.omg` puts the code of small procs in place of their calls. It
works on the bytecode, before the back end works anything out, so all that is
known of the values around the call counts inside as well, and x86-64 and ARM get
it from one place.

**What can stand in place of a call**: up to 60 instructions, without loops, `try`,
closures or variables that a closure shares. It may call others.

**Which calls are chosen** (`choose`). Nobody knows how often a proc runs before it
does. What counts is from how many places it is called, eight times for each loop
around the call, and more if the proc there is itself called from many. That over the
size of the copy gives the order, and copies are made until the program has grown by
2% of its instructions (and 600 in any case, so that small programs get all they can
use). A proc that is called in one place only costs nothing: it is left out itself.

**Nobody can tell the difference.** Arguments are worked out in the same order and
keep the value they had; a variable of the caller stands in for a parameter only
where nothing in between can change it. What the small proc held is let go of where it
would have ended (`LET_GO`, an instruction that only this back end knows). And
tracebacks show the proc: the place of an instruction that came from one has the
number of a file behind the last real one, which stands for its name, its file and
the place of the call, and that can be such a place again. `traceback()`, errors
that are raised again and `omg --profile` read the same rows. A program built with
`--debug` has all its calls.

## Measured

Instructions, counted with callgrind on x86-64, before and after:

| | |
| - | - |
| loops around one small proc (four of them) | 1.8 to 2.4 times fewer |
| the compiler compiling itself to bytecode | 2,822 M, 2,728 M (-3.3%) |
| a page of the browser | -1.3% |
| `benchmarks/runtime/errors` | -15% |
| the other 13 programs there | -1.1% to +0.2%, they have few such calls |
| `omg` itself | 5% more machine code besides the new pass, and building it takes 7% longer |

## Why not something else

- *By size alone.* Everything up to 14 instructions, up to 60 in loops: 3% fewer
  instructions in the compiler for 11% more code. The order above gives as much for half of that.
- *With arguments that the caller only lends*, so that nothing is counted up and down:
  measured with a marked compiler before it was built. 2 to 3%, and every proc
  would have needed two kinds of parameters. Put off.
- *Recursive procs once into themselves*: not tried. `calls` in the benchmarks would gain,
  few real programs would.
- *In all back ends.* C compilers and JavaScript engines do this themselves.

## Consequences

- An instruction that is new to the bytecode can stand in a small proc only if it is in
  `FITS`. Those that jump, catch errors or make closures have to stay out.
- Code of the runtime that reads places has to go through `rt_trace_deep` and
  `rt_trace_line`. `rt_trail` holds places and not addresses, one for each frame.
- `RecursionError` comes later than it would, or earlier where a frame has grown.
  Its depth was never promised.
