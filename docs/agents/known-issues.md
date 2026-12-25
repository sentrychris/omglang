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
| Recursion depth | 1,048,576 calls | one to two million small frames | about 800,000 small frames on Linux (fewer on macOS, whose stack is 8 MB) | engine's limit (about 4,000) |
| Tail calls (`return f(...)`) | top-level and static-import procs outside `try` | yes | top-level and static-import procs outside `try` | no |
| Sockets, pty | yes | yes | yes | no (raise) |
| Window, sound | yes (when `omg` is x64-built) | yes | no (ValueError) | no (raise) |
| Native C FFI (`ffi_*`) | matches host `omg` build (full on Windows & C builds; memory ops & callbacks on static Linux ELF) | Windows: full (all 10 builtins incl. callbacks); static Linux ELF: `ffi_alloc`/`ffi_free`/`ffi_read`/`ffi_write`/`ffi_callback`/`ffi_callback_free` work natively (`ffi_open`/`ffi_sym` raise ValueError → use `--target c`) | full (all 10 builtins on Windows, Linux, macOS; `-ldl` on POSIX) | no (ValueError) |

Deep recursion fails cleanly everywhere with a catchable RuntimeError,
and so does comparing two values that contain themselves.
The text after the error kind differs between back ends; tests compare
kinds only. 64-bit Int overflow, strict arithmetic and ordering,
embedded NUL bytes in strings, and full Unicode `chr`/`ascii` now
match across all four back ends (`tests/conformance/parity_wave1.omg`).

## Limits of the x86-64 runtime

- No TLS in the runtime (the browser does TLS in OMG) and no
  `tcp_shutdown`.
- Native C FFI on static Linux x86-64 ELF: `ffi_alloc`, `ffi_free`,
  `ffi_read`, `ffi_write`, `ffi_callback`, and `ffi_callback_free` work
  natively, while `ffi_open` and `ffi_sym` raise a catchable `ValueError`
  pointing to `--target c` because static Linux ELF executables have no
  `PT_INTERP`/dynamic loader (use `--target c` for full shared-library +
  callback support). Windows x86-64 builds (and `bin/omg.exe`) and
  `--target c` builds on all OSes support full C FFI across all 10
  builtins (up to 6 typed arguments, static 64-slot re-entrant callback
  trampolines, zero `libffi`, zero RWX/W^X JIT).
- `pow`, `sin`, `cos`, `tan` and `log` use x87 instructions and can
  differ from a C library or a JavaScript engine in the last digit;
  `tan(1.0)` differs by one ulp between the Linux and Windows runtimes.
  Tests print such results rounded. The larger the angle, the fewer
  digits of `sin`, `cos` and `tan` are right: all at 10^9, seven at
  10^12, one at 10^18. A float literal with more than 19 significant
  digits may be one ulp off.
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
- Reference counting: cycles are never freed.
- A built executable contains the absolute paths of its sources (for
  tracebacks), so builds are byte-identical only within one checkout.
  CI checks `bin/` by source-hash stamp for that reason.
- A raw-mode runtime proc may not have 500 or more locals.

## Windows

- `fork` and `pty_*` raise ValueError.
- Raw-mode keyboard input (`stdin_set_raw`, `stdin_read_key`) on a real
  console has never been tested automatically, and Ctrl-C stopping the
  HTTP server has been tested only under Wine. Ask the maintainer to
  try it rather than claiming it works.
- The browser's window has only been run headless under Wine.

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
- A proc named like a builtin is never called; the builtin wins.

## Memory

- In C builds a caught error leaves more behind than in x86-64 builds:
  also the parameters and variables of the procs between the `raise` and
  the `except`. A server that catches an error for every request grows.

## Not implemented

Planned work, with its order and size, is in
[BACKLOG.md](../../BACKLOG.md). Also missing, and not planned yet:

- HTTP server: TLS, HTTP/2, WebSockets, compression, more than one
  core.
- Video: smooth playback above 640x360, fragmented MP4, macOS.
- Browser: SVG, WebP, HTTP/2, `:hover`, animations, `@font-face`,
  IPv6; JavaScript modules, BigInt, Intl.

A machine-code back end for ARM64 or macOS is not planned.
