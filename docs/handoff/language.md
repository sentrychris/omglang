# Handing over: the language, its compiler and runtimes

2026-12-26. For whoever continues `src/`, `std/`, `bin/` and `vscode/`. Read
[changing-omg.md](../agents/changing-omg.md) and [toolchain.md](../agents/toolchain.md)
first. This page has what they do not say.

## Where things stand

Everything that was begun is finished and in the repository. The last two pull
requests brought:

- Objects with shapes ([ADR 36](../adr/0036-objects-have-shapes.md)), short searches for
  garbage, faster texts and lists, types written in `std/`.
- `bin/` that anybody can build again byte for byte, and a check for it in CI
  ([ADR 39](../adr/0039-binaries-anybody-can-check.md)).
- Debug information for Windows (`--build --debug`).
- Programs at another address each time ([ADR 40](../adr/0040-programs-anywhere-in-memory.md)).
- `std/time` and `time_zone()`: dates and time zones.
- `std/deflate`, `std/zlib`, `std/gzip` and `std/zstd` pack and unpack. Before, Zstandard could only be unpacked.
- Names of procs in executables for Linux, for gdb, perf and crash reports. `strip`
  takes them out: 90 KB in `omg`, 4 KB in the smallest program.
- Errors with kinds of their own: `raise("ConfigError", text)`, `except err: KeyError | IndexError`,
  `raise()`, and tracebacks that keep where an error began
  ([ADR 42](../adr/0042-errors-have-kinds.md)).

## Since 0.2.0

L44. In `json`, `bytes`, `csv` and `regex`, handle malformed input with
`except err: ValueError`, unsupported types with `TypeError` and byte reads
or writes outside the buffer with `IndexError`. The tests in
[`stdlib_data`](../../tests/conformance/stdlib_data.omg) include an offset
of 2^63 − 1. Adding the width to it used to overflow in the check itself.
The standard library now uses `raise(kind, text)` in place of the VM's
private helpers. In the tools and the formatter, `raise()` after cleanup
keeps the original kind and message. `std/workers` still reports which
item failed in a new RuntimeError.

### Profiling on macOS

L45. A library may use x20 for its own work until it returns. Interrupting
[one that puts 1 there](../../tests/macos/profile.S) used to crash the
profiler in the ARM64 stand-in. The signal handler now checks the interrupted
address against both the runtime and the code that `native_start` installs,
then checks the stack bounds. Outside OMG it records the time and address
without reading a stack. Keep the bounds in the profiler's own block because
starting the program clears the runtime globals.

`tests/run.sh macos` also checks that the caller of an OMG proc still shows
up. On a Mac, `OMG_MAC_PROFILES=1000 tests/run.sh macos` repeats the two
cases from the backlog, sleeping and writing 256 KiB, checking each exit,
the output and the report. This is the count on GitHub.

### Memory and rights of programs

L47. `shared_make`, `shared_open` and `shared_remove` are segments of System V, because the X
server's MIT-SHM takes nothing else without handing over files. `munmap` of a whole
segment lets go of it on Linux and OMG OS; macOS wants `shmdt`, so the runtime tries that first
there. Linux still gives a segment to those who ask after it was removed, as long as
somebody has it; `shared_open` looks at its mode (`SHM_DEST`) and refuses. A name that
`alloc [id, bytes] := shared_make(n)` puts at the top level of a program keeps the bytes until the program
ends, because the list that came back stays in a variable that nobody sees. In a proc
they go with the proc. That is so with all lists that are taken apart like this.

L50. A window that holds such bytes and knows itself is let go of when the runtime looks for circles, and
it looks when enough bytes were asked for. Shared bytes come from the system, past the places that count
(`rt_big_asked`, `omg_block`), so their makers count them: `rt_bytes_at` and the drop in `core.omg`,
`omg_bytes_shared`, `omg_segment` and `omg_unshare` in `omg_rt.h`. Memory that comes into the runtime by
another way needs the same.

L48. `process_confine()` ([ADR 45](../adr/0045-a-program-gives-up-its-rights.md)). `random_bytes`
through C opened `/dev/urandom` each time, which fails then: it asks `getrandom` now. qemu-aarch64
has no seccomp, so the filter for ARM is tried on GitHub's ARM machines only.

### Byte lists have a type

L49. `Bytes` ([ADR 13](../adr/0013-optional-types.md)) is for loops over pixels, samples and
packets: write `px: Bytes` for the parameter, or `alloc px: Bytes := picture.px`. In a syntax tree
`List` has the bits 32 and 256 now and `Bytes` 256 alone; in `EXPECT` 32 still means every list, so
bytecode without `Bytes` is the same as before. `--check` knows for most builtins whether they give or
take a list of bytes, and [tables.omg](../../tests/types/tables.omg) compares that with what
they do.

### Types in the toolchain

L37. Nearly every proc in `src/` says what it takes and gives. What a type may be was written down by
a compiler that notes the kind of each argument and result while the suites run, compared with what
`kinds.omg` proves, and then tried: the omg with types makes the same bytes of the programs in this
repository as the one without, and says nothing new about damaged ones. Rules that came out of it:

- A proc that gives nothing has no result type. Neither has one that gives what a proc it was handed gives.
- `false` often stands for "there is none" in the compiler. Write `Bool | List` then, and look at
  where the variable starts: `alloc x := false ... return x` is not seen by `--check`.
- What holds values of the guest in `vm.omg` has no type.
- An empty case in a syntax tree is `false`, a target can be a name or a pattern: `Bool | String | List`.

omg became 327 kB smaller (4.6 %) and as fast as before.

L61. [Decision 75](../adr/0075-types-for-whole-programs.md) is built in steps; the first is `type NAME := TYPE`,
`proc(Int): Int` as a type, and types of names in patterns, `for` and comprehensions. The compiler puts what a name
means into the bytecode (`cc_opened`), and an `EXPECT` tests it, so no runtime knows of names. `cc_file_types` has the types of
each file from the start, and of a file that is imported before it is compiled, because its types may be used above the import.
A node of a type holds `[kinds, names, items, values, text, line, proc, file]`. `src/types.omg` and `src/flow.omg` keep the words
that were written (`must be Pet`) beside what they mean. A comprehension says what is in it only where it stands.

The second step is types of fields. The compiler makes no new instruction for them: `cc_emit_field_types` stores a frozen dict
`__types__` (`__static_types__` for the class's own) with name -> `[[kinds, classes, "Dog.legs must be Int"], ...]`,
those of the class above first. The runtimes look there: a class with such a dict is marked, an object that gets
such a class is too (`TYPED` in `core.omg`, `OMG_TYPED` in `omg_rt.h`, `__omg_types` in `omg_rt.js`), and only a store into a dict with a mark
looks further. In machine code a place that stores notes the shape of the object and a mask of tags that fit (`rt_types_note`), and
compares those the next time. A class that is made later in the same block puts itself into the lists that wait for it (`cc_ahead`).
In `src/flow.omg` what is read out of a field with a type is cut down to that type (`fit_field`), also of an object that anybody may have changed.

The third is interfaces, and types behind `is`. For the runtimes an interface is a list of names: where the list of classes of
`_omg_fits(value, kinds, classes)` has a class, it can have a list of texts, and a dict fits when it has them all, itself or as methods.
The compiler makes those lists once, when the program begins (`cc_make_interfaces`), and loads them like variables. `x is TYPE` is the same call; `1024` in
the kinds stands for `x is y`, where `y` has to be a class. In machine code `rt_fits_one` notes the answer for the shape of the object and what
was asked in 256 rows. Whatever can change such an answer without another shape (a method that is stored in a class, `__parent__`) has to call `rt_fits_changed`.
`src/types.omg` compares what is said about members (`misfit`), and `src/flow.omg` what is there for certain (`surely_fits`) and
what may be (`may_have`): `--check` speaks up only where a name is missing for certain or a promise is broken for certain. An interface that speaks of itself makes
such questions go round in circles, so they stop at what they are asking already.

The fourth is type parameters. The compiler keeps which are known where it is (`cc_type_params`), tests a `T` as its bound and `Stack<Int>` as `Stack`, and puts
the types in only for what `type` names. No back end knows of them. All the work is in `src/types.omg`: see
[what it does](../agents/toolchain.md#srctypesomg-which-kinds-of-value-can-there-be). `tests/fuzz/params.omg` writes programs with type parameters
that are right because of how they are made, and puts a mistake into every second one: `fuzz --params 1` says when `--check` misses it, or complains without one.

`tools/lib` has them too, for what 35 suites give its procs. Where a list of bytes is asked for, the
type is `[Int]`, because plain lists of numbers work as well. Loops that are worth it take `Bytes`
and are handed one: `bytes_of` in `std/deflate/unpacking.omg`. That and the types made gzip 19 % faster, md5sum 12 %
and sha512sum 8 % (12 MB, the least of five runs). For SHA-256, CRC-32, xz and bzip2 it changed nothing
that could be measured.

`tools/ui` has 1,130, from what the programs of the desktop and their tests give it, and its widgets say
what a program may hand them. Without a type are widgets themselves (a parameter can be any class),
`lists.omg`, whose class `List` has the name of a type, and results that nobody asks for: `paint()`
of one widget gave 0 and that of another nothing, because the last call in it did. What the tests did not
show was found by looking for a comparison that the type rules out (`pad == "dots"` with `pad: Bool`),
for a parameter that gets another kind later (`x += (w - tw) / 2` with `x: Int`), and for a `return` that
hands on what another proc gives.

## Next, in this order

1. Of the 1,800 `except` blocks in the repository nearly all take every error. Where one means a
   missing key or a missing file, say so.
2. Interfaces and type parameters ([ADR 75](../adr/0075-types-for-whole-programs.md)); tasks and generators, which are made
   of the coroutines that every back end has now ([ADR 76](../adr/0076-tasks.md)).
3. Compression, TLS and HTTP are in `tools/lib`, not in `std/`.
4. Speed: `rt_index` with a dict and a text, `length(self.x)`, `list_pop` and `has_key` in place,
   growing in place for variables that closures share and for fields. Kernels for ARM
   go through C.

Smaller things that are known and not repaired:

- `tcp_listen` on Windows lets two programs listen at one port.
- `std/url` gives an IPv6 host with its brackets.
- JavaScript says `Infinity` where the others say `inf` in the text of an error.
- `omg FILE` does not give back a text or a byte list of 256 KiB and more that only the program's end
  frees.
- An object that holds its own coroutine is never given back once that has begun and not ended: about 6 KB for each in
  machine code. The search for values that hold each other does not look into a stack that stands still.
- A chain of files that import the next one in both branches of an `if` doubles the program with each file: 126 MB of
  bytecode for 18 of them (`cc_put_module`, since ADR 108).
- `omg --test --only TEXT` that fits no test ends with 0. `omg --build a.omg a.omg` writes over the source, `omg --build` to a
  device sets its mode, and through a link it cannot replace a program that is running.
- 1,000 comprehensions in one proc take machine code 20 s, 4,000 `defer` in blocks of one proc the compiler 5 s.
- `co_fail(c, "")` goes on in the interpreter as `co_run` does, and is an error elsewhere.
- `install.ps1`: an update that is refused when `bin` has moved already leaves no omg; running it again puts it there.
  `fish_add_path` stays when omg is uninstalled.
- `pty_write` to a closed terminal raises in machine code and returns -1 through C.
- `--check` says of `alloc f := b[name]` and `f()` that an Int cannot be called, where `b: {Int}` is an object
  that has such a method.
- One call of a name with `__` that raw mode does not have turns off the look for names that nothing
  declares; `--check` still finds them.
- `module.name` inside a proc that has the `import` itself is not looked at before the program runs.
- `P += 3` and `[P] := [1]` at the top level, where `P` is a type, fail when the program gets there, with a
  hint that cannot be followed.
- `std/regex` without case: a letter with more than two forms (`Σ σ ς`) finds one of the others only. A
  pattern with thousands of different sets takes gigabytes. `{3}` with nothing before it is text.
- The examples `access_log`, `duplicates` and `site` end with a traceback at a line without a date, a file
  that may not be read, and a folder that is called `x.md`.

## What nobody has tried

- Debug information for Windows: tried with gdb in Wine. The gdb on GitHub's
  Windows has no Python, so its test is skipped there. Not tried in a debugger from Microsoft
  (it is DWARF, not PDB).
- Machine code for macOS and for Linux on ARM runs on GitHub's machines and in emulators, nowhere
  else. Windows, sound and lldb on macOS were seen on GitHub's Macs with Intel processors, not on one with ARM.
- Windows itself is GitHub's Windows Server and Wine. No desktop version was tried by a test.

## How mistakes were found

The suites find less than these. Use them after every change to the compiler or a runtime.

- **Random programs** ([tests/fuzz](../../tests/fuzz/README.md)). All ways to run a program share one
  compiler, so only `reference.omg`, an interpreter of its own, can show that the compiler is
  wrong. A change to what programs mean needs the same change there. After a new optimisation run
  `fuzz programs --loops 12 --ways built,c` and add a mistake to `mistakes.omg` that it has to find.
- **A runtime that watches its memory**: `tests/run.sh memory`. For the search for garbage make it
  search far more often and run whole suites with that `omg`. Tests that limit memory or say
  "leave no memory behind" fail with it and are no mistakes.
- **Raw mode**: `tests/raw/check/random.omg`.
- **OMG OS** loads what the ELF writer makes. A change there needs `ffi`, `apps`, `sanitize` and
  `os-boot`: twice a mistake showed up only in one of them.
- **Count instructions** (`valgrind --tool=callgrind`), time swings by a factor of 2.
- **Other systems from Linux**: `qemu-aarch64 -s 70000000 -L /usr/aarch64-linux-gnu PROGRAM`, Wine
  (two test runs at once disturb each other), and `tests/run.sh macos`, which runs programs for
  macOS on Linux. Tests that read `/proc/self` fail in emulators.

## Traps

- `bin/` goes into the last commit of a pull request, built until its bytes repeat:
  `scripts/build.sh` twice or three times, then `scripts/check-bin.sh --since origin/main`.
- `src/` may use only what the `bin/omg` beside it knows. New syntax: build, commit
  `bin/`, use it in the next pull request.
- Two people changing `src/` at once cannot merge `bin/`. One at a time.
- Suites use the `bin/` of their tree, the ones for OMG OS even when `OMG_NATIVE` is set. Test a
  change on a copy of the tree.
- One `omg` may compile several programs (`tools/os/build_os.omg`). State in a back end is emptied
  for each, state of the parser in `compile_reset()`.
- A variable in a register over a new intrinsic: tell `overwrites` in `homes.omg` what it destroys.
- A new system call needs its number for ARM (`SYSCALLS` in `arm64.omg`) and a `mac_` proc in
  `macos.omg`. A new builtin with arguments that may be left out needs a line in
  `_omg_builtins_spare` of `omg_rt.js`.
- `time_set` and `clock_adjust` change the clock of the machine. Try them only in a virtual one.
- `omg` from before pull request 158 deletes from the root of the disk when `files.remove_tree`
  gets an empty path. Never run the tests of `std/files` with one.
- `std/crypto` stands on `_omg_digest` and `_omg_cipher` ([ADR 123](../adr/0123-secrets-in-constant-steps.md)). A loop in
  `src/backends/ciphers.omg` is written once for x86-64 and ARM with the steps of `kernels.omg`; test it in QEMU
  with `-cpu max` and `-cpu cortex-a53`, which has none of the special instructions, and compare it with OpenSSL
  (`CRYPTO_CASES=6000 LIBRARY=crypto tests/run.sh library`).
- Nothing may put an address into the output of a back end, only distances.
- CI's Linux machines differ by a factor of 2. A test counts silence, not total time.
