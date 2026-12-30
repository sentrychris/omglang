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
| Items of a list or byte list | what memory holds | what memory holds | 2,147,483,647 (keys of a dict: 536,870,912) | about 110,000,000 in a list (Node) |
| Tail calls (`return f(...)`) | top-level and static-import procs outside `try` | yes | top-level and static-import procs outside `try` | only a proc that calls itself |
| Sockets, pty | yes | yes | yes | no (raise) |
| Window, sound | yes (when `omg` is x64-built) | yes | no (raise) | no (raise) |
| Native C FFI (`ffi_*`) | full; on Linux with the C library of the system | full; on Linux with the C library of the system | full (all 10 builtins on Windows, Linux, macOS; `-ldl` on POSIX), except that on Windows `ffi_callback` with fractions knows only the usual signatures, and 8 at once of each | no (raise) |

Through C the holders of one value are counted with 32 bits: a program with 34 GB
of lists that all hold the same list goes wrong. Nothing looks for that.
`list_repeat`, `bytes_repeat` and `bytes_shared` raise SystemError.Limit when
there is no room for what they are asked for. Everywhere else a program without
memory ends with "out of memory" and exit code 1, which cannot be caught. The
traceback above it says where that was. Only Node has the last word itself when
its memory is used up, and says nothing of the program's lines.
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
  only musl, and the other way round.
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
- Values that hold each other are freed by a search now and then, and the
  program stands still for a step of it, for 1 to 8 ms at most. Longer only when one
  single ring of very many values goes, such as a tree of a million parts that
  know their parents ([ADR 110](../adr/0110-the-search-goes-in-small-steps.md)). To let go of a large
  structure without circles takes its time at once, too.
- The interpreter can let go of large blocks in circles too late: `segments_test` in the suite `process` fails
  there more often than not (end of [ADR 110](../adr/0110-the-search-goes-in-small-steps.md)).
- An object that holds a coroutine which stands still and knows the object is given back, but not when the
  coroutine is in calls so deep that its stack has more than 64 KB (through C 4,096 values).
- A raw-mode runtime proc may not have 500 or more locals.

## Windows

- `terminal_settings` raises `SystemError.Unsupported`, and through C `fork` and `tcp_pair` `Unsupported` of their group as
  well. As machine code `fork` raises it after `ffi_open` or `ffi_alloc`. A copy has no
  locks of files, no window and no sound of the program's
  ([ADR 71](../adr/0071-copies-on-windows.md)).
- Wine has too little of pseudo consoles for `tests/process/console_test.omg`; only a real
  Windows shows what is typed. `pty_resize` was not seen to work in Wine either.
- Ctrl-C stopping the HTTP server has been tested only under Wine.
- The browser's window has only been run headless under Wine.

## macOS

- Raw programs (`omg --build --raw`) are for Linux.
- What browsers download has to be let through by hand
  ([macOS](../01-quickstart.md#macos)).

## Behaviour that is intended

- A nested proc that uses an enclosing local declared further down is
  a SyntaxError; mutual recursion between nested procs is not
  expressible.
- `subprocess` of a program that cannot be started raises a ProcessError
  everywhere.
- Module exports are value snapshots.

## Not implemented

Planned work, with its order and size, is in
[BACKLOG.md](../../BACKLOG.md). Also missing, and not planned yet:

- HTTP server: TLS, HTTP/2, WebSockets, compression, more than one
  core.
- Video: smooth playback above 640x360, fragmented MP4.
- Browser: text in SVG, HTTP/2, animations, IPv6; BigInt, Intl.
