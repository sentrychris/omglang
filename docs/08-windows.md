# 08 · Windows

The native `omg` runs on Windows as an ordinary program, `omg.exe`. It
is the same toolchain as on Linux (the same OMG source, built by its
own back end, for x86-64 or for ARM), with every command: run, REPL, `--check`,
`--compile`, `--build`, `--emit-c`, `--emit-js`, `--disasm`. No WSL, no
Cygwin, no C compiler, no Rust.

## What you need

| To do this                                  | You need |
| ------------------------------------------- | -------- |
| Run programs, use the REPL, `--check`, `--compile`, `--disasm`, `--emit-c`, `--emit-js` | nothing: `bin\omg.exe` is checked in |
| `--build` (make an `.exe` out of a program) | nothing: `omg.exe` writes the executable itself |
| Rebuild `omg.exe` itself                    | nothing |
| `--build --target c` (go through C instead) | a C compiler: GCC or Clang from MinGW-w64, on `PATH` |

The last row is optional. `--target c` is the route OMG takes on
systems its machine-code back end does not cover, and it is there on
Windows as a second opinion. If you want it, any MinGW-w64
distribution works:

```powershell
# WinLibs (a standalone GCC)
winget install BrechtSanders.WinLibs.POSIX.UCRT

# or MSYS2, then add C:\msys64\ucrt64\bin to PATH
pacman -S mingw-w64-ucrt-x86_64-gcc
```

`omg` looks for `gcc`, then `clang`, then `cc`. Microsoft's `cl.exe`
is not supported: the C runtime uses GNU C (`__builtin_frame_address`,
`__attribute__`), which GCC and Clang share and MSVC does not have.

## Using it

```powershell
git clone https://github.com/sentrychris/omglang
cd omglang

bin\omg.exe --check examples\prime_sieve.omg  # static-check (no run)
bin\omg.exe examples\prime_sieve.omg          # run
bin\omg.exe                                   # REPL
bin\omg.exe --build hello.omg                 # writes hello.exe
.\hello.exe
bin\omg.exe --build hello.omg hello --target linux-x64   # a Linux program, from Windows
bin\omg.exe --emit-js hello.omg hello.js  # then: node hello.js
```

Say `omg.exe`, not `omg`, when you run it from the repository:
`bin\omg` with no extension is the Linux binary, which sits
in the same folder.

To have `omg` on your `PATH`, copy `omg.exe` and the `x64` folder
beside it into one folder that is on it (and `omg_rt.h`,
`raw_rt.h` and `omg_rt.js` too, if you use `--target c`, `--emit-c` or
`--emit-js`).
`omg` reads these runtime files from the folder it lives in and builds
them into what it generates, so they travel together.

```powershell
Set-Alias omg "$PWD\bin\omg.exe"   # or just an alias, for this session
```

An executable made by `--build` is one file of a few tens of
kilobytes. It imports from `kernel32.dll` (and `ws2_32.dll` if it uses
TCP, `user32.dll` and `gdi32.dll` if it opens a window, `winmm.dll` if
it plays sound), which are part
of Windows, and from nothing else: no C runtime DLL, no OMG. You can copy it to another machine as it is.

When such a program is started with a double click, Windows opens a terminal for it. One that
lives in a window of its own has no use for that:

```powershell
omg --build --window game.omg      # writes game.exe
```

It has no output and no input then, unless whoever starts it gives it some (`game.exe > log.txt`), and
what it `emit`s is gone. An error that ends it comes in a box with the traceback. Programs that it starts with
`process_start` and a stream of their own get no terminal either; others still open one. On Linux and
macOS `--window` changes nothing, so the line can stay the same.

`--icon game.png` gives it a picture, for Explorer, the taskbar and its own window: a square PNG of 256 x 256
pixels (512 or 1024 are made smaller), or an `.ico`, which goes in as it is. A program for the terminal can have one too.
From a PNG `omg` makes the sizes that Windows asks for, from 16 to 256 pixels.

### Giving it to others

A program that a browser has downloaded is asked about by Windows the first time: "Windows protected your PC", and under
*More info* there is *Run anyway*. That goes for every program without a signature, whatever it is written in. To say who made it you need a
certificate for signing code, which costs money, and Microsoft's `signtool`:

```powershell
signtool sign /fd SHA256 /tr http://timestamp.digicert.com /td SHA256 /sha1 THUMBPRINT game.exe
```

What `omg --build` writes can be signed like any other program, also with `--icon` and `--debug`, and so can
`omg.exe`. Sign last: the signature is about the finished file. (Tried on Windows Server 2025 with a certificate of
our own, without a time stamp. Defender, which looked through seven programs and `omg.exe` there, found nothing.)

## Rebuilding the toolchain

After changing anything in `src\`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build.ps1
```

or, from Git Bash, `scripts/build.sh`, which is the same build. Both
are one command underneath, run twice so that the `omg.exe` that ends
up in `bin\` is the new source built by itself:

```powershell
bin\omg.exe --build src\omg.omg bin\omg.exe
```

It takes a few seconds. A third run would write the same bytes.

The `omg.exe` that is checked in is not built on Windows. `build.sh`
on Linux writes it next to the Linux binary with
`--target windows-x64`, because the back end does not depend on the
system it runs on. CI checks on a real Windows machine that the
checked-in `omg.exe` runs and builds programs, and that it rebuilds
itself there, twice, to the same bytes.

## What is different on Windows

OMG programs are meant to behave the same everywhere. These are the
places where Windows shows through.

| Area | On Windows |
| ---- | ---------- |
| `fork()` | Works, though Windows has no such thing: the program starts itself once more and takes over the memory of the first ([how](adr/0071-copies-on-windows.md)). So a copy takes as long as starting a program, and longer the more memory there is. After `ffi_open` or `ffi_alloc`, and through C, it raises `ProcessError.Unsupported`. |
| `tcp_listen("fd:3", 0)`, `tcp_connect("fd:3", 0)` | `NetError.Unsupported`: a program cannot be started with sockets that are open already, as `fds` is not there either. So `renew` of `workers.copies` does nothing. |
| `interrupted()` | Counts Ctrl-C and Ctrl-Break in the console, where elsewhere it counts SIGINT and SIGTERM, and that the console's window is closed, the user logs off or Windows shuts down. After one of these three Windows gives the program about five seconds to put its work away and end; without `interrupted()` it ends at once. A `tcp_poll` in progress notices within a tenth of a second. |
| Sockets | The `tcp_*` builtins, `tcp_poll` included, behave as elsewhere, so the [HTTP server](09-http-server.md) serves many connections at once here too. |
| A window | The `window_` builtins work as on Linux. An executable that uses them imports `user32.dll` and `gdi32.dll` beside `kernel32.dll`; others do not. While the user drags or resizes a window the program waits inside `window_poll`. See [10-video.md](10-video.md). |
| Sound | The `audio_` builtins work as on Linux, through the `waveOut` functions of `winmm.dll`, which only an executable that uses them imports. See [10-video.md](10-video.md#sound). |
| `pty_spawn` and what goes with it, `process_start` with `pty` | Work from Windows 10 1809 on; before that they raise `ProcessError.Unsupported`. Windows draws what the program writes and sends on what has changed on its screen, so escape sequences arrive in Windows' words and not in the program's, and not always one for one. When the program has ended, `pty_read` still gives what is left, then `false`; what the program itself has started and left running ends with the terminal. `pty_resize` for 0, 1 and 2 is `SystemError.Unsupported`. |
| `terminal_settings` | Raises `SystemError.Unsupported`: a console has other settings. `terminal_size` knows the console by 0, 1 and 2, not by a path. |
| Paths | `/` and `\` both work as separators (in `std/path` too, but only on Windows: elsewhere `\` is a letter of a name), and `C:\dir` and `\\server\share` are absolute. `current_dir` and `executable_path()` are spelled the way Windows spells them, with backslashes. The path of a file or a folder may be longer than 260 characters; the one of a program that is started, and of the folder it starts in, may not. |
| Files | Always bytes. Nothing turns `\n` into `\r\n` on the way out or back on the way in, for files or for standard input and output. |
| Text | Strings are UTF-8. Paths, command lines and arguments are converted to and from UTF-16 where they meet Windows, so non-ASCII file names and arguments work. |
| Console | Output is UTF-8 and ANSI escape sequences are switched on, so colours and cursor movement work in the classic console as well as in Windows Terminal. The console's previous code page is put back when the program ends. |
| `subprocess(argv)` | The program is looked up on `PATH`, with `.exe` added if needed. Arguments are quoted the way Windows programs expect to parse them. A batch file needs `["cmd", "/c", "script.bat"]`. |
| `process_start`, `process_stop` | As `subprocess()`. Windows has no way to ask a program to end that every program hears, so `process_stop` ends it at once; the exit code is 143, or 137 with `force`, as on Linux. With `group: true` the program gets a console process group of its own, which Ctrl-C does not reach and Ctrl-Break does. There are no descriptors above 2 to hand on, so a handle in `fds` raises ValueError. |
| `process_signal`, `process_event`, `signal_action`, `signals_seen`, `terminal_group` | Windows has no signals. `process_signal` knows `"TERM"` and `"KILL"`, which end a process at once, and `"0"`, which looks whether it is there; any other raises `ProcessError.Unsupported`. `process_event` only tells that a program has ended. Nothing can be ignored, and nothing counted but what `interrupted()` counts, once it was called: `signals_seen()` calls Ctrl-C `"INT"`, and the end of the console or of Windows `"TERM"`. `terminal_group()` is `none`; so a number as `group`, and `ignore`, raise `ProcessError.Unsupported` in `process_start`, and `foreground` is `group: true`. |
| `process_exec` | Windows cannot put a program in the place of another. This one starts it, does nothing but wait, and ends with its exit code; so it has another number, and both are there. |
| `process_confine`, `shared_make`, `shared_open`, `shared_remove` | Raise `Unsupported`. A program cannot give up its rights here while it runs, and memory for programs that were started apart is not there yet. |
| `process_nice`, `process_limit`, `make_fifo`, `disk_sync` | Raise `Unsupported`: there is nothing like them. |
| `file_sync` | For a file that is open for writing. For a folder it does nothing: NTFS keeps a journal of the names. |
| `process_kill` | Ends one process at once, as `process_stop` does. A negative number, elsewhere a process group, is `ProcessError.Unsupported`. |
| `sleep_ms`, and waiting with a limit | To about a millisecond, from version 1803 of Windows 10 on. Before that, Windows waits in steps of 15.6 ms. |
| `clock_adjust` | Raises `SystemError.Unsupported`: Windows steers its clock itself. |
| `umask` | Always 0: Windows has nothing like it. |
| `system_authorities` | What the user, the administrator and the company trust and refuse. Windows fetches many of its own authorities only when they are first needed, so the list is never whole. |
| `user_ids`, `file_set_owner`, `tcp_peer_user`, `process_start` with `user` | Raise `Unsupported`: users have no numbers on Windows. |
| `file_info`, `chmod` | The only permission Windows keeps is the one to write, for files: `chmod(path, 0o444)` takes it away and `0o644` gives it back, and all other bits are left out. So `mode` is `0o666`, `0o444` for a file that is read-only, and `0o777` for a directory. A directory mounted at a path counts as a link. `uid`, `gid` and `rdev` are 0, and `block_size` is always 4096. `dev` is the serial number of the volume. A file that may not even be looked at has `dev` and `inode` 0. |
| Files in use | A file that a program has open can be read, written, renamed, replaced and removed by others, as elsewhere, from version 1809 of Windows 10 on. Before that, and on disks that are not NTFS, a file that is open cannot be replaced, and one that is removed keeps its name until it is closed. Programs that are not in OMG may keep others from their files: then it is `FileError.Busy`. |
| `disk_space` | `files` and `files_free` are 0: Windows has no such limit. |
| `make_link` | Needs the right to make links, which administrators have and everybody has in Developer Mode; otherwise it raises `FileError.Denied`. A link to a directory is taken away with `remove_dir`, one to a file with `file_remove`. |
| `/dev/stdin`, `/dev/stdout`, `/dev/stderr` | `file_open` knows these three names. No other path below `/dev` means anything here. |
| `"unix:<path>"` sockets | Work on Windows 10 (version 1803) and later. The programs at both ends have to be on the same machine. |
| `--build` | Adds `.exe` to the output name if it is missing. |
| Recursion in a built executable | The executable asks Windows for a 64 MiB stack, which is good for several hundred thousand nested calls, as on Linux. Past that it raises `RuntimeError: maximum recursion depth exceeded`. |

What Windows does not have raises an error that can be caught, `Unsupported` of
its [group](agents/language.md#errors-of-the-system): `except e: ProcessError.Unsupported`
or `except e: ProcessError`. A program that cannot be started is a `ProcessError` on every
system.

## How the port is put together

Two pieces, both OMG:

- [`src/backends/native-x64.omg`](../src/backends/native-x64.omg)
  writes the file. The machine code for your program is the same on
  both systems; for Windows it is wrapped as a PE image with one code
  section, one data section and an import table listing exactly the
  system functions the program reaches.
- [`src/runtime/x64/windows.omg`](../src/runtime/x64/windows.omg) is
  the system layer of the runtime: about sixty `os_*` procedures
  (open, read, write, directory listing, clock, sleep, subprocess,
  sockets, console, a window, sound) written against `kernel32.dll` and, for
  TCP, `ws2_32.dll`, for a window `user32.dll` and `gdi32.dll`, and for sound `winmm.dll`. [`linux.omg`](../src/runtime/x64/linux.omg) next to it
  is the same interface on Linux system calls. The rest of the runtime
  (values, memory, strings, builtins, errors) is shared and knows
  nothing about either system.

What the Windows layer does that Linux has no need of: converts
between UTF-8 and UTF-16 at every call that takes a name, switches the
console to UTF-8 and ANSI at start-up and puts it back at exit, splits
the command line into arguments itself, and translates console key
events into the escape sequences a Unix terminal sends, so that
raw-mode programs (the games) see the same bytes on both.

The driver ([`omg.omg`](../src/omg.omg)) asks the runtime it was built
with which system it is on (`windows-x64` or `windows-arm64`, say) and builds
for that unless `--target` says otherwise.

`--target c` still has its own Windows port, inside
[`src/runtime/omg_rt.h`](../src/runtime/omg_rt.h): a platform layer of
`omg_os_*` functions on the wide-character APIs, a `setjmp` and `longjmp`
of its own that restore registers and leave the stack alone (Windows' own
walks it, on ARM whatever it is asked for),
and the program run on a 64 MiB thread.

## Testing

CI runs two jobs on `windows-latest` on every push. One runs the whole
of `tests/run.sh` against `omg.exe` under Git Bash — including
`tools/test-all.omg` (both interpreted and built, using a cross-platform
scratch directory): it first checks that the checked-in `omg.exe` runs
and builds a program, then rebuilds it from its own source with
`build.sh` and again with `build.ps1`. The other takes every compiler
off `PATH` and runs `tests/standalone.sh`: the self-rebuild, byte for
byte, and the conformance corpus, interpreted and built.

To run the suite yourself, use Git Bash:

```sh
scripts/build.sh
tests/run.sh
```

`node` on `PATH` adds the JavaScript checks, and `gcc` adds the ones
for `--target c`; both are skipped without them.

`tests/process/console_test.omg` types lines, letters of several languages, arrows and
Ctrl-C into programs that have a console of their own. Wine has too little of such consoles,
so there it is skipped.
