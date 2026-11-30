# Known issues and differences between back ends

What is known to be wrong, limited, or different depending on how a
program runs. The differences below were reproduced by running the
same program on the VM (`bin/omg f.omg`), as an x86-64 build, through
C, and as JavaScript under node. If you fix one, remove it here and
add a conformance case.

## Differences between ways of running

| Behaviour | VM | x86-64 | C | JavaScript |
| --------- | -- | ------ | - | ---------- |
| Int overflow on `+ - *` | ValueError | ValueError | wraps | wraps |
| none in arithmetic (`n() + 1`) | TypeError | TypeError | treated as 0 | TypeError |
| list in arithmetic (`[1] + 1`) | TypeError | TypeError | a meaningless number | TypeError |
| Bool ordered against Int (`true < 2`) | TypeError | TypeError | TypeError | allowed |
| `chr(n)` above 255 | wraps to a byte | wraps | wraps | that code point |
| `chr(0)` inside a string | kept | kept | ends the string (C strings) | kept |
| `module_file` | path | path | path | `""` (use `args[0]`) |
| Recursion depth | memory only | about a million small frames | about 15,000 (under 2,000 on macOS) | engine's limit |
| Tail calls (`return f(...)`) | top-level procs outside `try` | yes | top-level procs outside `try` | no |
| Sockets, pty | yes | yes | yes | no (raise) |
| Window, sound | yes (when `omg` is x64-built) | yes | no (ValueError) | no (raise) |

Deep recursion fails cleanly everywhere with a catchable RuntimeError.
The text after the error kind differs between back ends; tests compare
kinds only. `tests/conformance.sh` keeps the strictness checks that
only the machine-code runtime passes in a section of their own.

## Limits of the x86-64 runtime

- No TLS in the runtime (the browser does TLS in OMG) and no
  `tcp_shutdown`.
- `pow`, `sin`, `cos`, `tan` and `log` use x87 instructions and can
  differ from libm in the last digit; `tan(1.0)` differs by one ulp
  between the Linux and Windows runtimes. Tests print such results
  rounded. A float literal with more than 19 significant digits may be
  one ulp off.
- `bytes_to_string` does not check that its input is valid UTF-8.
- File reads and writes are not buffered.
- Values held by frames abandoned when an error is caught are leaked.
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

## Rough edges

- The web explorer shows compile errors as
  `RuntimeError: SyntaxError: ...` (a doubled prefix).
- Compiling `src/omg.omg` takes over a second and grows faster than
  linearly with size: the compiler is quadratic in places.
- `tools/test-all.omg` keeps its samples in `/tmp`, so `tests/tools.sh`
  skips it on Windows.
- `README.md` says `read_file` returns `false` on error; it raises
  ModuleImportError for a missing file and returns an empty string for
  a directory.
- `tools/README.md` lists `tools/unix/wc.omg` and an `edit` tool; there
  is no `wc.omg`, and the editor is `tools/nano.omg`.

## Behaviour that is intended

- A nested proc that uses an enclosing local declared further down is
  a SyntaxError; mutual recursion between nested procs is not
  expressible.
- A call to a never-defined proc compiles and fails only when reached.
- `subprocess` of a program that cannot be started raises ValueError
  everywhere.
- Module exports are value snapshots, and procs are exported as
  strings that name them.
- A proc named like a builtin is never called; the builtin wins.

## Not implemented (candidates for work)

Ask the maintainer before starting any of these; they are ideas, not
plans.

- Language: dict key deletion, list shrinking in place, string
  formatting, hex literals, `else if`, compound assignment.
- HTTP server: TLS, HTTP/2, WebSockets, compression, more than one
  core.
- Video: smooth playback above 640x360, fragmented MP4, macOS.
- Browser: SVG, WebP, HTTP/2, `:hover`, animations, `@font-face`,
  IPv6; JavaScript modules, BigInt, Intl.
- x86-64 back end for ARM64 or macOS (the maintainer has said these are
  not of interest for now).
