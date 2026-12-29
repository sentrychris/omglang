# 91. One language server for every editor

2026-12-29. Accepted.

## Context

OMG had two language servers. The extension for VS Code had one in TypeScript, 11,000 lines
with a lexer, a parser and the rules of the compiler written a second time. `omg-lsp`
(`tools/lsp`), written in OMG, served all other editors and OMG Code. Every change of the
syntax had to be made in both, and what is said about a builtin was written for the one and copied
into the other by a script.

The one in OMG could do more by now. On the same 42 tests and 3,300 random questions the other
had nothing that was missing in it. On `src/compiler.omg` (10,700 lines) the one in TypeScript took
93 ms after each key and 5.4 GB of memory.

An extension has to work on every system where VS Code runs, and without `omg`: somebody who only reads
a program in OMG has none.

## Decision

**`tools/lsp` is the only one.** The one in TypeScript is gone, with its tests.

**The extension carries it as JavaScript.** Its build compiles `tools/lsp/embedded.omg` with `omg --emit-js`.
That is one file for all systems, 0.8 MB. A program in OMG waits where it has to, and Node
cannot wait for a pipe, so the server has a thread of its own, sleeps on a counter in shared memory, and
gets its bytes from the main thread. 190 lines of TypeScript do that, `vscode/server/src/host.ts`.
All waiting in the server is in one file for it, `pipes.omg`.

**What is said about the language is written in OMG**, by hand, in `tools/lsp/words.omg`. The suite `lsp`
runs every example in it.

**The debugger is not in the extension.** `omg-debug` knows how a program looks from the inside, so it
belongs to the `omg` that builds the program. The extension looks for it beside that `omg` first, and
starts it from its source in a repository. On which systems it works it says itself.

## Why not something else

- **The server built as machine code, one for each system in the package.** It is faster:

  | `src/compiler.omg`, middle of 120 | machine code | JavaScript | the old one |
  | - | - | - | - |
  | Problems after a key | 4 ms | 16 ms | 93 ms |
  | Completion after a key | 6 ms | 33 ms | 102 ms |
  | Memory | 81 MB | 286 MB | 5,405 MB |

  But nobody feels 16 ms, a package would grow by 4 MB for each system, systems without a
  back end would have nothing, and macOS stops programs that are not signed. Who wants it names it in
  `omg.server.path`.
- **The `omg-lsp` that lies beside an `omg` of the user, if there is one.** Then the same extension would
  behave differently on two computers, and a new extension could meet an old server.
- **WebAssembly.** OMG has no back end for it.

## Consequences

- New syntax is written twice, in the compiler and in `tools/lsp/tree.omg`, no longer three times. The
  suite compares the two.
- The JavaScript back end has a large program that people use every day. `npm test` runs the suite `lsp` against it.
- Whoever builds the extension needs an `omg` for his system. On Linux and Windows on x86-64 it is
  in `bin/`; elsewhere `scripts/build.sh` makes one.
- The package grew from 756 KB to 1.15 MB, a good part of it `std/` for computers without `omg`.
- A server that starts takes a quarter of a second longer to show the first problems in a large file.
