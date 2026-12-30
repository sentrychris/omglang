# Errors that say where, the debugger, the language server and the formatter

State of 2026-12-30, 02:40 UTC. Work stopped in the middle: one change is written and only partly tested, one is only designed.

## Where it is

Branch `claude/project-thread-yryzwm` on GitHub. Its base is `language-14` (e06b63b92, which is in its history), the language's newest base when work stopped; it is not on `main`.

| Commits | What | State |
| ------- | ---- | ----- |
| 26e9d87a1 to 87b53877b (8) | the debugger in generators and tasks; `omg --profile` counts their time for the procs that run them; a proc without a name is `<proc>` in errors | done, tested |
| 9f2d82f6c | `return f(x)` keeps the frame of its proc, so that a traceback has it (ADR 133, item L81) | **written, only partly tested** |
| fefa441db | `bin/` built from that, checked byte for byte with `scripts/check-bin.sh` | |
| b8b5b2ce5, bef10fd21, 37142d4b6 | formatter: names in a column; "out of memory" says where, with a traceback; `omg --cover` on Windows | done and tested **on an older base** (language-12 with generators); not in the files of this branch |

**The newest commit, 1819b5b07, only joins histories**, so that all of these can be reached. Its files are those of fefa441db. Git takes the three commits of the last row for merged:
get them with `git cherry-pick`, not with `git merge`, and start from fefa441db.

```sh
git fetch origin claude/project-thread-yryzwm
git checkout -b errors fefa441db
git cherry-pick b8b5b2ce5 bef10fd21 37142d4b6   # one at a time: see below
scripts/build.sh && scripts/build.sh                      # twice: the runtime changes
```

Finished before and already part of language-14 or its bases: columns in errors at run time (ADR 90), one language server in OMG for every editor (ADR 91), the debugger on every system
through the interpreter (ADR 92), one style for `omg --fmt` (ADR 104).

## What passed

At 87b53877b, so without the change to `return`:

- Linux x86-64: conformance 1,789 of 1,789, `debugger` 31 of 31, `gdb syntax spec` 393 of 393, 24 random programs on each of the debugger's engines (50,926 stops, 0 wrong).
- GitHub, `debugger driver` on Windows x86-64, Linux on ARM, and Macs with ARM and Intel: two tests of `driver` fail everywhere, also on Linux. Both are wrong expectations of the base:
  "a program can be what another one imports" (a list whose text needs quotes now) and "--test: a test that ends the program is not a pass" (the older of two tests of the same thing; take it out).
  On one Mac `vm-same3` of `debugger` was also ended after 810 seconds without a check. Nobody has looked whether that is a slow machine or a fault.
- The three older commits, on their older base: checked memory (`sanitize`) 232 of 233 (the one was an expected text, repaired since), `rebuild` and `long` pass.

With the change to `return` as it is now: only tests/conformance/traceback.omg on all four ways, chains of 3,000,000 calls on machine code, the interpreter and C, and check-bin.

## What is untested or broken

- **ADR 133 was written in two ways.** The first passed conformance (1,789), `kinds manual docs raw` and the speed comparison. It made `session_test` of the suite `debugger` run for ever, because
  `five()` in its program ends with `? :`, and no call there was a tail call any more. The second, which is committed, looks at the finished code (`cc_end_with_calls` in src/compiler.omg), so
  `return a ? b : f(x)` counts, too. The four calls in that program are tail calls again; the suite itself has not run since.
- Not run with it: all other suites, Windows, ARM, macOS. Speed was not measured again.
- Raw mode (kernel, runtime) keeps the old rule on purpose: `cc_names_open` says that it is raw mode.
- On Macs with Intel 42 conformance programs with coroutines failed through C in a run on language-11 (`<ucontext.h>` wants `_XOPEN_SOURCE`). Another line of work had a repair (equal-4b); not tried again here.

## Next step

1. On fefa441db: `CFLAGS=-O0 tests/run.sh conformance`, then `debugger gdb spec syntax`, then `driver fuzz kinds raw`. `tests/places` is part of `fuzz`; its cases.omg was changed with this.
2. Cherry-pick the three commits. Tried one by one: the first goes on by itself; bef10fd21 meets src/runtime/omg_rt.h and
   src/runtime/x64/windows.omg, 37142d4b6 meets src/omg.omg. Build twice, run `conformance memory fmt driver`.
3. **L80, ADR 130, designed and not begun:** a program that crashes in a C library should say where it was, as errors do. Today `strlen(16)` through std/ffi gives only "Segmentation fault".
   - Machine code on Linux and macOS: at the first `ffi_open`, `ffi_alloc`, `ffi_read` or `ffi_write`, set handlers for SEGV, BUS, ILL, FPE and ABRT where there is none yet, with a stack of their own
     (`sigaltstack`) and `SA_RESETHAND`. `rt_c_call()` keeps its frame in a global, because C does not keep RBP. The handler empties the free lists, takes the room that is put aside for "out of memory",
     writes the traceback and returns, so that the fault happens again and the exit code and the core file stay as they are. A signal sent by somebody else (`si_code` <= 0) has to be sent again. In a thread of a library: only a line.
   - Through C: the same in omg_rt.h, in the way of `omg_no_memory()`.
   - Windows: machine code has no unwind information, so an ordinary filter for unhandled exceptions is probably never reached. One entry with `RtlAddFunctionTable` for the whole code, with a handler, should do. Nobody has tried it.
   - It builds on bef10fd21, so do step 2 first.
4. Format the repository's own programs in one commit with `omg --fmt`, when no other branch waits. Never tests/places/cases.omg and errors.omg: their comments point at columns.

## Traps

- After a change to the runtime build twice before testing. `git checkout` and `git reset` put the old `bin/` back.
- Every new way to ask for memory has to go through the procs that say "out of memory", which must not ask for any themselves.
- tools/debugger/session.omg knows where fields of `Co` in src/runtime/x64/coroutines.omg lie. Never write onto a coroutine's stack from the debugger.
- A new rule or new syntax in the compiler needs the same in tools/lsp (tree.omg, analysis.omg, words.omg), a case in tests/fmt/cases.txt and one in tests/places/cases.omg.
- The suites `debugger` and `sanitize` take long: give them a time limit of their own. `CFLAGS=-O0` makes what goes through a C compiler several times faster.
- More on all of this: docs/handoff/developer-tools.md.
