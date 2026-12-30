# The debugger (`omg-debug`, tools/debugger), as it stood on 30 December 2026, 02:30 UTC

Items L51 and L70, ADR 65 and ADR 92. How it is built, and its traps in full:
`docs/handoff/developer-tools.md` and `tools/debugger/README.md`.

## Where the work is

| What | Where on GitHub | Base |
| ---- | --------------- | ---- |
| The debugger on every system | on `main` since 30 December (pull request 215) | |
| Later repairs of the engine for machine code | pull request 218, `claude/project-thread-abcpic` | 215 |
| The same, with `tests/os-develop.sh` repaired | `claude/joined-step-2-17985920981467` (1a52ea904), no pull request | the language's second step |
| The same for the language's next version | `claude/project-thread-kesg8v`: 697d5b597, 8f02f246a, 08a6dd2a7 | e06b63b92 ("language-14") |
| Generators and tasks | `claude/project-thread-kesg8v`, last parent of its head: 4096b4f9a | 56c909056, on dd07c9e14 ("named-12") |

`claude/project-thread-kesg8v` is made to be read and picked from, not to be merged as a whole: it joins several lines of history.
Its files are those of the fourth row. The commits of the fifth row are in its history only.

## What is done

- Two engines behind `tools/debugger/engine.omg`. `session.omg` runs machine code through `omg-trace` (Linux and OMG OS on x86-64).
  `interpreter.omg` and `guest.omg` run the program in `src/vm.omg`, on every other system and with `--vm`.
- Both the command and the debug adapter for editors (`--dap`) work with both.

## What passed

| Where | Suite `debugger` |
| ----- | ---------------- |
| Windows, Linux on ARM, Mac with Intel (GitHub's machines) | passed, run 52628531517 |
| Mac with ARM (GitHub's machine) | passed, run 52628537503, all 16 |
| Linux x86-64, both engines | passed on 215 with the repairs, on the second step, on language-14, and with generators |

- The runs on GitHub are of 215 with the first repairs. The later ones ran on Windows only in part (run 52638989099, the first three), and not on ARM or macOS.
- `os-develop` (OMG OS in QEMU): all 12 on the second step and on language-14.
- With generators and tasks (4096b4f9a) all cases of the debugger pass in `os-develop`; its case `lsp` fails there for two reasons.
  The disk lacks files (08a6dd2a7 repairs that). And the suite `lsp` fails on that base in one check about arguments with names, on Linux too.
  That is in the language server or its test, and nobody has looked for the cause here.

## Not tried, or not done

- Ctrl+C in a real Windows console. Only signals on Linux were tested. Nothing has been written for it yet.
- Debugging from VS Code on Windows and macOS. `npm run try` in `vscode/` was run on Linux only.
- The debugger on the larger programs in `tests/work`.
- Generators and tasks on language-14. 14c498db1 meets it in `src/vm.omg`, `tools/debugger/guest.omg`, `session.omg`, `tables.omg` and
  `tests/debugger/cases/tasks.*`, because 6ce9f7fbc taught the debugger about tasks in another way. Another thread was asked to join the two; see whether it did.

## Traps

- A program can stop between any two instructions. At the first and last ones of a proc RBP is still the caller's, so a frame is counted from `cfa - 16`.
  When you join generators with language-14, keep `engine.Frame(p, look, cfa - 16, cfa)` in `frames()`, not `bp`.
- `settle` in `tools/debugger/raw/trace.omg` and `mg_tcall` in `src/backends/native-x64.omg` belong together: a call at the end of a proc has its way back only in RCX.
- Never write onto the stack of a coroutine. The way back is a breakpoint at the return address.
- After a change in `tools/debugger/raw` run `os-develop` too: OMG OS has fewer ptrace calls than Linux. It takes seven minutes.
- `os-develop` gives up when four minutes pass without a new line in its log, so a slow case looks like one that hangs.
- A new builtin that waits, or that shows a program its connections, signals or path, needs a case in `done` and its name in `WATCHED` in `guest.omg`.
  A new instruction that jumps, calls or catches has to be known to `reached` in `code.omg`.
- Some branches have a `bin/` that is older than their `src/` (named-12 and what stands on it). Run `scripts/build.sh` twice before you test there.
- macOS has bash 3.2: `$(case x in pat) ...)` is a syntax error, and what is started with `&` ignores Ctrl-C for good.

## Next step

1. Get 218 merged (215 is), then the second step. That brings the debugger and all its repairs to main.
2. Put 697d5b597, 8f02f246a and 08a6dd2a7 on language-14, and join generators and tasks with 4096b4f9a.
3. Then Ctrl+C on Windows: start `omg-debug` with `process_start(argv, {pty: [40, 120]})`, send `"\x03"`, and look for the stop. `tests/process/console_test.omg` uses such a console already.
