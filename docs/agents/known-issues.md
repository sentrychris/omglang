# Known issues and differences between back ends

What is known to be wrong, limited, or different depending on how a
program runs. The differences below were reproduced by running the
same program on the VM (`bin/omg --vm f.omg`), as an x86-64 build, through
C, and as JavaScript under node. If you fix one, remove it here and
add a conformance case.

## Differences between ways of running

`bin/omg f.omg` runs the same machine code as an x86-64 build, in memory,
and so behaves like the x86-64 column. Two things differ:
`executable_path()` is `omg`, and `args[0]` is the program's file. An
`omg` that was built through C runs it on the VM.

| Behaviour | VM | x86-64 | C | JavaScript |
| --------- | -- | ------ | - | ---------- |
| `module_file` | path | path | path | `""` (use `args[0]`) |
| Recursion depth | 1,048,576 calls | one to two million small frames | about 800,000 small frames | engine's limit (about 7,000 in Node) |
| Tail calls (`return f(...)`) | top-level and static-import procs outside `try` | yes | top-level and static-import procs outside `try` | only a proc that calls itself |
| Sockets, pty | yes | yes | yes | no (raise) |
| Window, sound | yes (when `omg` is x64-built) | yes | no (ValueError) | no (raise) |
| Native C FFI (`ffi_*`) | full on Windows and macOS and where omg was built through C; on Linux `ffi_open` and `ffi_sym` raise ValueError | full; on Linux with the C library of the system | full (all 10 builtins on Windows, Linux, macOS; `-ldl` on POSIX) | no (ValueError) |

Deep recursion fails cleanly everywhere with a catchable RuntimeError,
and so does comparing two values that contain themselves.
The text after the error kind differs between back ends; tests compare
kinds only. 64-bit Int overflow, strict arithmetic and ordering,
embedded NUL bytes in strings, and full Unicode `chr`/`ascii` now
match across all four back ends (`tests/conformance/parity_wave1.omg`).

## Limits of the x86-64 runtime

- No TLS in the runtime (the browser does TLS in OMG) and no
  `tcp_shutdown`.
- A program on Linux that loads shared libraries (`ffi_open`) needs the
  system's C library: it is started by the dynamic linker, which is named
  in the file. One built where there is glibc does not run where there is
  only musl, and the other way round. `omg --profile` runs such a program
  without its libraries, so `ffi_open` raises there.
- `pow`, `sin`, `cos`, `tan` and `log` use x87 instructions and can
  differ from a C library or a JavaScript engine in the last digit. Tests
  print such results rounded.
- `bytes_to_string` and `read_file` do not check that their text is
  valid UTF-8. A byte that is not part of a whole character is a
  character on its own (`length`, `s[i]`, `for`, `str_find`), and
  `ascii` of it is the byte. JavaScript has U+FFFD in its place.
- In JavaScript on Windows a file time before 1970 reads as one after
  2106: Node keeps the seconds in 32 bits there.
- File reads and writes are not buffered.
- When an error is caught, the parameters and variables of the procs it
  left are freed. What an expression was still working with is not: the
  first list of `[1, 2] + f()` stays when `f` raises.
- Values that hold each other are freed by a search now and then, and the
  program stands still for it: 1 to 3 ms, and when what it holds has doubled
  about 60 ns for each list, dict, closure and captured variable in use.
  Through C it is always that much
  ([ADR 18](../adr/0018-values-that-hold-each-other.md)).
- A built executable contains the absolute paths of its sources (for
  tracebacks), so builds are byte-identical only within one checkout.
  CI checks `bin/` by source-hash stamp for that reason.
- A raw-mode runtime proc may not have 500 or more locals.
- A text with the name of a proc can be called like the proc, which is how
  imports work inside and nothing to use in a program. What is built expects
  the inner name of a module's proc (`__mod_1__f`) only where the program has
  that text as a whole. One that puts it together from pieces and calls it
  may get a wrong result, or an error because the proc was left out.
  imports work inside and nothing to use in a program. Machine code and C
  expect the inner name of a module's proc (`__mod_1__f`) only where the
  program has that text as a whole; one that puts it together from pieces
  and calls it may get a wrong result.

## Windows

- `fork`, `pty_*` and `terminal_settings` raise ValueError.
- Raw-mode keyboard input (`stdin_set_raw`, `stdin_read_key`) on a real
  console has never been tested automatically, and Ctrl-C stopping the
  HTTP server has been tested only under Wine. Ask the maintainer to
  try it rather than claiming it works.
- The browser's window has only been run headless under Wine.

## macOS

- Windows and sound are not there: `window_open` and `audio_open` raise
  ValueError.
- `omg --build --debug` and raw programs are for Linux.
- On a Mac with an Intel processor `omg` goes through C.
- What browsers download has to be let through by hand
  ([macOS](../01-quickstart.md#macos)).

## Behaviour that is intended

- A nested proc that uses an enclosing local declared further down is
  a SyntaxError; mutual recursion between nested procs is not
  expressible.
- A call to a never-defined proc compiles and fails only when reached
  (use `omg --check` to catch undefined names and static-module
  export/arity errors without running).
- `subprocess` of a program that cannot be started raises ValueError
  everywhere.
- Module exports are value snapshots, and procs are exported as
  strings that name them.

## Memory

- In C builds a caught error leaves memory behind: what the failing
  expression was working with, and the parameters and variables of the procs
  between the `raise` and the `except`, 60 to 500 bytes in the usual case. A
  server that catches an error for every request grows. x86-64 builds and
  the VM in them leave nothing.

## Not implemented

Planned work, with its order and size, is in
[BACKLOG.md](../../BACKLOG.md). Also missing, and not planned yet:

- HTTP server: TLS, HTTP/2, WebSockets, compression, more than one
  core.
- Video: smooth playback above 640x360, fragmented MP4.
- Browser: SVG, HTTP/2, `:hover`, animations, `@font-face`,
  IPv6; JavaScript modules, BigInt, Intl.
