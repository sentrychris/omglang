# Speed and memory of compiled programs (L52)

State of 2026-12-30, 02:45 UTC. All of it is in `src/backends/` and `src/runtime/x64/`.

## Branch and base

`claude/project-thread-hhhti3` on GitHub, head `64f60d242`. It stands on `628b2f819` ("stack-8", the newest joined state of the
language that was not on main yet), which is in its history. `bin/` in it is that of an older base: run
`scripts/build.sh` twice before you test anything. The merge commits in it only join my own earlier trials; what counts is:

| Commit | What | State |
| --- | --- | --- |
| `ab549d616` | what can only be a dict is not asked if it is one | done |
| `e74d788ad` | small methods and constructors without a call ([ADR 132](https://github.com/sentrychris/omglang/blob/claude/project-thread-hhhti3/docs/adr/0132-objects-without-the-runtime.md)) | done |
| `4ae23bcc8` | objects and their new fields made without the runtime (`.object`, `.add`) | done |
| `1fe20c4d1` | small texts, lists and dicts let go of without the runtime (`.free`) | **has a fault, do not merge** |
| `8e6d4ed4a` | the compiler skips steps that find nothing (needed, asks, small, backend) | tried little, see below |
| `64f60d242` | a repair of tests/memory.sh, and scripts in `benchmarks/speed-tools/` | the repair was not run on ARM again |

Joined before that, in the history of `628b2f819`: small procs without a call (ADR 109), fields found together (ADR 96), and the rounds before.

## The fault

`1fe20c4d1` crashes `tests/conformance/shown_inside.omg` when the runtime looks for circles at every seventh chance
(suite `cycles`, "machine code: 202 of the language's tests"), on Linux, Windows and ARM. The base and the three commits before it
pass the same program. It dies in `.free` (`gen_free` in `native-x64.omg`): the value taken from `rt_dying` is 1, which is
a count and no address. So something wrote a count into a value that waits in that chain. My guess, not checked: a value handed to
`rt_destroy` leaves the chain behind when it is a text, and the search for circles then runs while others still wait.
With the ordinary runtime the corpus showed no crash, which does not make it safe.

To see it: `tests/run.sh cycles` (one minute).

## Measured

Instructions with callgrind on x86-64, base against the four commits: objects -21.4%, trees -19.2%, errors -7.8%, dicts -4.5%,
strings -4.4%, words -4.2%, nbody -1.4%, json -1.0%, the other six of `benchmarks/runtime` within 0.2%. An object with three
fields made, used and let go of: 868 before, 670 after the second commit, 475 after the third, 384 after the fourth (counted on the older base).
Time was not measured in a way that says more. `bin/omg` grows from 10,944,536 to 11,030,536 bytes.

`omg FILE` with `import "std/tls"` needs 0.76 s before the first line runs (0.74 s on the base), with std/http 0.16 s, without imports 0.002 s.
`8e6d4ed4a` takes the instructions for the first from 4,185 to 3,815 million; its time was not measured.

## What ran

- The four commits: each builds itself to the same bytes. The corpus as machine code on Linux: only `small_methods` differed, whose test did not fit the
  newest language; it was repaired and is the same on the interpreter, in machine code, C, JavaScript and ARM under QEMU.
- GitHub, run 52648996112 (kinds conformance raw memory builtins cycles regression spec): Windows 5 of 2,391 failed, ARM 6 of 2,428. The fault above on both.
  `generator_deep` (3 checks) gives the same with the base. The ARM memory check failed because of the test's own script (`64f60d242`). "The program ends and says
  where that was" (Windows: case 2 as JavaScript; ARM: case 11) was not compared with the base.
- `tests/run.sh language --part 1/4` on Linux: 28 of 2,732 failed: tools/lsp does not build on the base either (`allocate` in `tools/lsp/analysis.omg`), which
  explains the 22 of the language server; `generator_deep` as above; "the library does not have what they say is called otherwise", "the modules" (omg-pkg) and "the program ends and
  says where that was" were not looked at. **Parts 2 to 4 did not run.**
- `8e6d4ed4a`: builds itself to the same bytes, and gives the same machine code as before for every program of the corpus and the benchmarks. No suite ran.
- Random programs (about 1,600) and planted mistakes only ran on the older base, before arguments with names, generators and tasks.
- macOS, sanitize, os-boot: not run.

## Traps

- `omg foo.omg` uses the runtime inside omg. To test a changed runtime, use `--build`. A change to the runtime needs omg built twice.
- `.object`, `.add` and `.free` know what nodes, entries and free blocks look like, as `core.omg` does. `rt_by_hand` and `rt_made_by_hand` set to -1 turn them off.
- `.add` uses R8 to R11, so the value it stores may not lie there.
- `src/backends/small.omg` hides variables as `proc:name`, and calls with names have more than 65535 as their number of arguments (`be.arg_count`).
- A new guess gets a mistake in `tests/fuzz/mistakes.txt`; lines quoted there have to fit the source.
- ARM code may never use x18.
- `nb.sh`, `mkin.sh` and `wt.sh` in `benchmarks/speed-tools` empty the folder that is their first argument.

## Next

1. Repair `.free`, or leave `1fe20c4d1` out and merge the three before it. Then `tests/run.sh language`, Windows and ARM.
2. Start time. Where it goes for std/tls: about a quarter reading and compiling, a quarter leaving out what is not needed, half making machine code. The methods `__str__` in
   std/crypto put 10,004 questions about operators into the bytecode. Idea, nothing of it written: keep the finished machine code in the user's cache folder, used only when omg and
   all files read are the same by content, and only if the folder belongs to the user and nobody else can write to it.
3. Objects with more than eight fields (they need an index, and `.add` gives up), the inner list of `grid[y][x]`, borrowed parameters.
4. Size of the code of large programs, and a comparison with C, Go, Node and Python that others can run (`benchmarks/languages.omg`).
