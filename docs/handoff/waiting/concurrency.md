# Tasks: doing several things at once (L62, ADR 76)

State of 2026-12-30, 02:35 UTC. Read first: `docs/adr/0076-tasks.md` (the decision), `docs/spec/14-tasks.md` (the rules), `docs/engineering/2026-12-29-tasks.md` (how it is built, and the measurements).

## Where it is

- Branch **`claude/project-thread-vbjbok`** = 20c0fd1af. Its tip is a merge that only ties things together: **take its first parent, 1d1e2a241**. `git log --first-parent` shows the work.
- 1d1e2a241 has: `stack-8` (628b2f819, all language changes that waited at that time, not on `main`), nine commits with repairs of std/tasks and random programs of tasks (up to bcd51e913, by another thread), 17 commits of mine, and a rebuilt `bin/` that `scripts/check-bin.sh` confirms byte for byte.
- To move only my commits to a newer base: `git rebase --onto NEW bcd51e913 9bd8a6ed6` on a branch of your own (9bd8a6ed6 is the last one before `bin/`), then `scripts/build.sh` twice.
- The third parent of the tip, **258a390e6, is not in the work: it fails on a real Windows** (below).
- The first set (tasks, workers, crews, copies, the debugger, `renew`) is already below stack-8.

## What the 17 commits do

- Through C: epoll and kqueue. Windows: the driver of the sockets (AFD) instead of WSAPoll. Thousands of connections without slowing down.
- Names of computers are looked up while other tasks go on, on Windows, macOS and through C as well.
- std/tasks: time limits that nobody reached leave nothing behind; `tasks.background()` and `tasks.Promise()`. The latter changes one sentence of ADR 76: not every task belongs to a group any more.
- std/workers: a new version of a server takes over only when all its copies can answer (`workers.ready()`, option `ready_ms`), and one that crashed is started again with pauses.
- macOS: `tcp_accept` with too many files open hangs up on nobody.
- C: an error raised where a coroutine stands names its line. Machine code: a traceback has the proc around a loop over a generator again (a fault of stack-8, from ADR 109).
- A byte list that was read keeps the room of its bytes, not of what was asked for. A server with 10,000 connections has 83 MB, before 153.
- `benchmarks/servers.omg` (the same server in OMG, Go, Node, Python, Erlang), `examples/talk.omg`.

## What was tested

| Where | State | Result |
| --- | --- | --- |
| Linux x86-64 | 1d1e2a241 | `tasks_test` in machine code, C and the interpreter, under Wine too; conformance `tasks` in machine code and the interpreter. **No whole suite has run on exactly this state.** |
| Linux x86-64 | with 258a390e6, before the nine repairs were put below | process, spec, cycles, ffi, manual, docs passed. conformance and macos failed only in `generator_deep`; that is repaired since, and only that program was run again. |
| Real ARM | as above | process, ffi, memory passed |
| Real Windows | as above | process, ffi, memory: 88 of 91. The three are `console_test`, because of 258a390e6 |
| Real Mac, Intel | on the base before (language-12) | process: `tasks_test` and the servers passed. `local_test`, `confine_test`, `console_test` (interpreter) failed, see below |
| Random programs of tasks | with the nine repairs and 258a390e6 | 60, none wrong. They know nothing of `background`, `Promise`, sockets, processes and `fork()` |

Not run on the new state: memory, debugger, lsp, builtins, http, driver, syntax, repl, fuzz, standalone, os-boot, `npm test` in `vscode/`, a real Mac with ARM.

## Broken or open

1. **A line that is typed at a console of Windows holds up all other tasks.** docs/spec/13-differences.md says so ([differs.waiting]). 258a390e6 has a thread read the line. On a real Windows the first line never arrives: `tasks.within(20000, stdin_readline)` ends with a TimeoutError in all three ways to run, after one letter was shown at most. Why is not known. Wine does not show it. If it is repaired, take the rule out, and the same sentence in docs/spec/14-tasks.md, std/tasks.omg and the engineering note.
2. On macOS, not from this work: a call to a file that is no socket gives `NetError` and not `NetError.Refused` (`local_test`); `confine_test` expects kinds of errors without parts; `console_test` in the interpreter is too slow for its limit.
3. A coroutine that stands still and is held only by its own stack in a circle is not found by the search for circles in this branch. The work on pauses and memory in large programs has a repair, which is not in here.
4. Nobody has tried std/http together with `workers.ready()`.

## Traps

- **`_wake()` in std/tasks is only for whom something has come.** In the interpreter, C and JavaScript a sleep ends when its task goes on, whatever the time is. After a change to std/tasks: `bin/omg tests/fuzz/tasks.omg bin/omg DIR 1 60 --vm --js` (half a minute).
- A builtin during which other procs can run belongs into `RUNS_PROCS` in `backend.omg`, and looks at handles and pointers only after it waited. A builtin that waits goes through `rt_co_polled` / `rt_co_awaits`, in C `omg_wait_many()`.
- A `bi_*` proc may not store into its parameters.
- A better way that falls back to the old one in silence hides its faults. AFD did not run for an hour that way.
- `os_wide()` and other helpers of raw mode want `TEXT + S_DATA`.
- The debugger reads fields of `Co` in `coroutines.omg` by their offsets (0, 48, 72, 112, 120).
- Build twice after a change to the runtime. Do not copy all of `std/` to `bin/std/`: `ui.omg` is left out on purpose.
- No file named `con`, `aux` or `nul` with any ending: Windows cannot check the repository out.
- Many connections on Windows need more ports: `netsh int ipv4 set dynamicport tcp start=10000 num=55000`.

## Next step

Run `tests/run.sh language` on 1d1e2a241 (or after the rebase), and `scripts/try.sh` for Windows, ARM and a Mac. If that is green, the work can go to `main` with the rest of stack-8. Then the console of Windows, and `background` and `Promise` in the random programs.

For the records: CHANGELOG needs no line for repairs of tasks, which have been in no release; new are tasks, workers and what is listed above. STATUS rated concurrency 2 of 5 before all this.
