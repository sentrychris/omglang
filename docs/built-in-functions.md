# Built-in functions

These are always there, without an `import`. Most programs need the first four groups and the
[library](std/README.md), whose modules do with one call what takes several here. The finer
points of each function, for those who need them, are in
[the exact rules](agents/language.md#builtins).

- [Texts](#texts), [numbers](#numbers), [lists, dicts and bytes](#lists-dicts-and-bytes)
- [What a program prints and reads](#what-a-program-prints-and-reads), [errors](#errors)
- [Files and folders](#files-and-folders), [time and chance](#time-and-chance)
- [Other programs](#other-programs), [the terminal](#the-terminal), [the network](#the-network)
- [Windows and sound](#windows-and-sound), [libraries written in C](#libraries-written-in-c),
  [looking at the program itself](#looking-at-the-program-itself)

A proc of yours may have the name of a built-in function. The name means your proc then.

## Texts

| | |
| --- | --- |
| `length(x)` | how many letters a text has, how many items a list, how many keys a dict |
| `str_find(s, part)` / `str_find(s, part, from)` | where `part` stands in `s`, from the letter `from` on, or `-1` |
| `chr(n)` | the letter with a number: `chr(0x20AC)` is `€` |
| `ascii(c)` | the number of a letter, the other way round. In spite of its name it knows every letter of Unicode |
| `string_bytes(s)` | the bytes of a text in UTF-8, as a [byte list](03-language-tour.md#byte-lists) |
| `bytes_to_string(bytes)` | the text again, from a byte list or a list of numbers |
| `list_join(parts, sep)` | one text out of many, with `sep` between them. For many pieces far quicker than `+` |

```omg
emit length("Zoë")                  # 3
emit str_find("banana", "na")       # 2
emit str_find("banana", "na", 3)    # 4
emit str_find("banana", "x")        # -1
emit list_join(["a", "b"], ", ")    # a, b
emit ascii("a")                     # 97
```

To split, trim, replace and compare texts: [`std/str`](std/str.md).

## Numbers

| | |
| --- | --- |
| `int(x)` / `float(x)` | a whole number, or one with a fraction, from another number or from a text. `int(3.9)` cuts off |
| `floor(x)` / `ceil(x)` | the whole number below or above |
| `round(x)` | the nearest whole number; of two that are as near, the even one |
| `abs(x)` | without the sign |
| `sqrt(x)` | the square root, a Float |
| `pow(a, b)` | the same as `a ** b` |
| `log(x)` | the natural logarithm |
| `sin(x)` / `cos(x)` / `tan(x)` | of an angle in radians |
| `add_wrap(a, b)` / `sub_wrap(a, b)` / `mul_wrap(a, b)` | `+`, `-` and `*` of whole numbers that never fail: what goes over 64 bits is dropped, as in C, Go and Java. For hashes and for random numbers |
| `mul_high(a, b)` | what `mul_wrap` drops: the upper 64 bits of the product, both numbers taken as 0 to 2⁶⁴ - 1 |
| `hex(n)` | a whole number in base 16: `hex(255)` is `ff` |
| `binary(n)` / `binary(n, w)` | in base 2; with `w`, the last `w` digits, with zeros in front |
| `float_bits(s)` | parse a float literal to its IEEE-754 i64 bit pattern |
| `bits_to_float(i)` | inverse: i64 bits → float |

```omg
emit int("42") + 1                  # 43
emit int(3.9)                       # 3
emit floor(-3.5)                    # -4
emit round(2.5)                     # 2     ← to the even one of two that are as near
emit pow(2, 10)                     # 1024
emit sqrt(2)                        # 1.4142135623730951
emit hex(255)                       # ff
emit add_wrap(9223372036854775807, 1)   # -9223372036854775808
```

More of them, and chance: [`std/math`](std/math.md) and [`std/random`](std/random.md).

## Lists, dicts and bytes

| | |
| --- | --- |
| `append(list, item)` | put `item` at the end of this list. It gives nothing back |
| `list_pop(list)` / `list_pop(list, index)` | take the last item out of the list, or the one at `index`, and give it |
| `list_truncate(list, n)` | keep the first `n` items |
| `list_repeat(item, n)` | a new list with `item` in it `n` times; SystemError.Limit when there is not so much memory |
| `dict_keys(d)` | the keys, in the order in which they were put in |
| `has_key(d, k)` | is there such a key? The same as `k in d` |
| `dict_delete(d, k)` | take a key out; `true` if it was there |
| `freeze(d)` | make a dict that nobody can change any more: trying to is a `FrozenWriteError` |

```omg
alloc xs := [3, 1, 2]
append(xs, 5)
emit list_pop(xs)                   # 5
emit list_pop(xs, 0)                # 3
emit xs                             # [1, 2]
alloc ages := {ada: 36, grace: 45}
emit has_key(ages, "ada")           # true
dict_delete(ages, "ada")
emit dict_keys(ages)                # ["grace"]
```

Sorting, searching and the rest: [`std/list`](std/list.md), [`std/dict`](std/dict.md),
[`std/set`](std/set.md).

A [byte list](03-language-tour.md#byte-lists) holds numbers from 0 to 255 in one byte each:

| | |
| --- | --- |
| `to_bytes(x)` | a new byte list from a list of integers 0–255, from the UTF-8 bytes of a string, or a copy of a byte list |
| `bytes_repeat(value, n)` | a new byte list holding `value` (0–255) `n` times; SystemError.Limit when there is not so much memory |
| `bytes_copy(src, from, dst, to, count)` | copy `count` bytes of byte list `src`, from index `from`, into byte list `dst` at index `to` |
| `bytes_find(b, what)` / `bytes_find(b, what, from)` | where a byte (0 to 255), a text or some bytes stand first in the byte list `b`, looking from index `from` on; `-1` if nowhere |
| `value_to_bytes(v)` | any value as a byte list, to send or keep it; objects need `value_to_bytes(v, [Class, ...])` |
| `bytes_to_value(b)` | the value again; `bytes_to_value(b, [Class, ...])` with the same classes |
| `bytes_shared(n)` | a byte list of `n` zeros that this program and the copies that `fork()` makes of it have together; its length cannot change |
| `shared_make(n)`, `shared_open(number)`, `shared_remove(number)` | the same for programs that were started apart: `[number, bytes]`, the bytes of a number, and nobody else may open them (not on Windows) |

## What a program prints and reads

`emit VALUE` is a statement, not a function: it prints any value and ends the line.

| | |
| --- | --- |
| `print(text)` | write a text, and stay on the line |
| `stdin_readline()` | the next line that the user types, or that comes out of a pipe; `false` when there are no more |
| `stdin_read()` | all of it as one text |
| `stdin_read_bytes()` | all of it as a byte list |

```omg
print("1, ")
print("2, ")
emit 3
```

```output
1, 2, 3
```

<!-- input: Ada -->
```omg
print("Your name: ")
alloc name := stdin_readline()
emit f"Hello, {name}!"
```

Questions, colours and tables: [`std/term`](std/term.md). What was written behind the program's
name on the command line is in the list `args`, and [`std/cli`](std/cli.md) reads options.

## Errors

| | |
| --- | --- |
| `panic(msg)` / `raise(msg)` | raise a `RuntimeError` with this text |
| `raise(kind, msg)` | raise an error of another kind: `raise("ValueError", "too long")`. Any name will do, also one with parts: `"ConfigError.Missing"` |
| `raise()` | in an `except` block: raise again what was caught |
| `traceback()` | in an `except` block: where the error came from, the text that would have been printed if nothing had caught it, without its last line |
| `exit_with_error(msg)` | write the text to the error output and end the program with exit code 1. Nothing catches that |

```omg
try {
    raise("ConfigError", "no port")
} except err {
    emit err                        # ConfigError: no port
}
```

How errors are caught, and [which kinds there are](03-language-tour.md#kinds-of-errors): [the
language tour](03-language-tour.md#try--except--finally). [`std/errors`](std/errors.md) takes an
error apart.

## Files and folders

For a whole file:

| | |
| --- | --- |
| `read_file(path)` | the whole file as a text |
| `file_exists(path)` | is there such a file or folder? |
| `file_size(path)` | its length in bytes |
| `file_mtime(path)` | when a file was last changed, in ms since 1970 |
| `file_remove(path)` | delete a file or a link, but no folder; a `FileError.NotFound` if there is none |
| `file_rename(old, new)` | give a file or folder another name or place. A file that has the new name already is replaced |

```omg
import "std/files" as files

alloc notes := files.temp_dir() + "/notes.txt"
files.save(notes, "first\nsecond\n")
emit read_file(notes)
emit file_size(notes)               # 13
file_remove(notes)
emit file_exists(notes)             # false
```

For folders:

| | |
| --- | --- |
| `read_dir(path)` | the names of what is in a folder, sorted |
| `make_dir(path)` | make a folder, and those above it that are missing. It may be there already |
| `is_dir(path)` | is it a folder? |
| `remove_dir(path)` | delete a folder that is empty (`files.remove_tree` deletes one with all that is in it) |
| `open_dir(path)` | a handle for a folder, for programs that must not be led astray by others who write there ([details](agents/language.md#names-in-an-open-folder)) |

`std/files` walks through folders with all that is in them, copies and removes them, and saves a
file so that a power cut leaves the old one or the new one: [`std/files`](std/files.md).
[`std/path`](std/path.md) takes paths apart and joins them.

A file piece by piece:

| | |
| --- | --- |
| `file_open(path, mode)` | open a file and give a handle for it. The mode is `"r"` to read, `"w"` to write a new one, `"a"` to write at the end, `"x"` to make one that must not be there yet; with a `b` behind it, such as `"rb"`, the file is bytes and not text. `"/dev/stdin"`, `"/dev/stdout"` and `"/dev/stderr"` are the streams of the program itself, on every system |
| `file_read(handle)` | all that is left in it: a text, or a byte list |
| `file_read(handle, max)` | at most `max` bytes, to go through a large file in pieces |
| `file_write(handle, data)` | write a text, or in a file of bytes a byte list |
| `file_close(handle)` | say that you are done with it. What was written may reach the file only now |
| `file_sync(handle)` | wait until the disk has what was written |
| `file_truncate(handle, size)` | cut a file to that length, or make it that long with zeros |
| `file_seek(handle, position)`, `file_tell(handle)` | go to a byte of the file, and say at which one it is |

```omg
import "std/files" as files

alloc log := files.temp_dir() + "/log.txt"
alloc h := file_open(log, "a")
file_write(h, "started\n")
file_close(h)
```

And the rest:

| | |
| --- | --- |
| `file_info(path)` | what is there: a dict with `kind` (`"file"`, `"dir"`, `"link"`, `"other"`), `size`, `mtime`, `mode` (permission bits), `uid`, `gid` and `links` (how many names it has), or `none` |
| `file_info(path, true)` | the same for what a link leads to |
| `file_set_mtime(path, ms)` | say when it was last changed |
| `file_set_times(path, read, written)` | set when it was read and written last; `none` leaves one of the two |
| `chmod(path, mode)` | set a file's permission bits (`0o755`, or `493`, is `rwxr-xr-x`); Windows keeps one of them, whether a file may be written |
| `umask()`, `umask(mask)` | the permission bits that new files do not get; with an argument, sets them and returns the ones before |
| `file_set_owner(path, uid, gid)` | whom a file belongs to; `-1` leaves the user or the group as it is (not on Windows) |
| `make_link(target, path)` | make a link at `path` that leads to `target`, which is kept as it is written and need not exist |
| `link_target(path)` | what a link leads to, as it was written |
| `make_hard_link(old, new)` | one more name for the same file |
| `make_fifo(path, permissions)` | a pipe with a name (not on Windows) |
| `disk_space(path)` | the disk that a path is on, in bytes: a dict with `total`, `used` and `free` (what this user can still write) |
| `disk_sync()` | wait until all disks have all that was written (not on Windows) |

- The path `""` names nothing: `file_exists("")` is `false`, and `read_dir("")` a `FileError.NotFound`.
  The folder that the program was started in is `"."`, and its whole path is in `current_dir`.
- What cannot be done is a [`FileError`](03-language-tour.md#kinds-of-errors), also when there is
  no more room: `file_write`, `file_close`, `emit` and `print` raise `FileError.Full` when the
  disk is full. (In JavaScript `emit` cannot raise it. The program ends there with a message and
  exit code 1.)
- Wherever a path stands, `[folder, name]` may stand too, with a `folder` from `open_dir`.

## Time and chance

| | |
| --- | --- |
| `time_ms()` | the time of day, in milliseconds since 1970 |
| `clock_ms()` | milliseconds on a clock that nobody sets: for how long something takes |
| `time_us()`, `clock_us()` | the same two in microseconds |
| `sleep_ms(n)` | wait for `n` milliseconds |
| `time_zone()` | the time zone of the machine, as the variable `TZ` would say it; `std/time` turns it into dates |
| `time_set(ms)` | sets the clock of the machine; only its administrator may |
| `clock_adjust(changes)` | how the system steers its clock, for a program that keeps the time; `{}` only asks. Linux only |
| `random_bytes(n)` | `n` bytes that nobody can guess |
| `system_authorities()` | the certificates that Windows or macOS trusts for servers, and those it refuses: `{trusted, refused}`, each a list of byte lists (DER). Most programs want `std/tls`, not this (not on Linux) |

```omg
alloc before := clock_ms()
sleep_ms(20)
emit clock_ms() - before >= 20      # true
```

Dates: [`std/time`](std/time.md). Dice, shuffled lists and names nobody can guess:
[`std/random`](std/random.md).

## Other programs

[`std/process`](std/process.md) runs a program, feeds it and keeps what it prints. Below it are
these. [Starting programs](03-language-tour.md#starting-programs) in the language tour explains
them.

| | |
| --- | --- |
| `subprocess([cmd, args...])` | run a program and wait for it; gives its exit code. A `ProcessError` if it cannot be started |
| `process_start(argv, options)` | start a program and go on, with its own streams (`stdin: "pipe"`, `stdout: ">log.txt"`, ...), directory (`dir`), environment (`env`), process group (`group`, `foreground`), as another user (`user`), a terminal of its own (`pty`) and more descriptors (`fds`); see [Starting programs](03-language-tour.md#starting-programs) |
| `process_wait(p, ms)` | its exit code once it has ended, or `none` when `ms` have passed first |
| `process_stop(p, force)` | ask it to end, or with `true` end it |
| `process_kill(pid, force)` | the same for any process, by its number, or with `-g` for the process group `g`; `false` when there is none |
| `process_event(p, ms)` | what happened to it: a dict with `what` (`"ended"`, `"killed"`, `"stopped"` or `"continued"`), `code` and `signal`, or `none` when `ms` have passed first |
| `process_signal(pid, name)` | send any signal, by its name (`"TSTP"`, `"CONT"`, `"HUP"`); `false` when there is no such process |
| `process_exec(argv, options)` | become another program, in the same process; returns only by an error |
| `process_nice(pid[, nice])` | how much a process gives way to others, -20 to 19; with `nice`, change it (not on Windows) |
| `process_limit(name[, now, most])` | how much of something (`"open_files"`, `"memory"`, ...) this program may have: `[now, most]`; with both, change it (not on Windows) |
| `process_confine()` | from now on this program can only use what it has open (not on Windows) |
| `fork()`, `fork(keep)` | make a copy of this program, which goes on from here as well: 0 in the copy, and the number of the copy in the one that called it, which `process_wait`, `process_event` and `process_stop` take (for the last 256 that ended; nobody has to wait for one); with a list of handles, the copy has only these of the sockets and pipes that are open; on Windows it takes as long as [starting a program](08-windows.md) ([`std/workers`](std/workers.md) is easier) |
| `signal_action(name[, how])` | what happens when a signal comes, `"default"`, `"ignore"` or `"count"`; with `how`, change it |
| `signals_seen()` | the names of the counted signals that came since the last call |
| `interrupted()` | how many times the program has been asked to stop (Ctrl-C, SIGTERM; on Windows also when its console is closed or the user logs off, and then it has five seconds); from the first call on, those are counted instead of ending it |
| `terminal_group([group])` | the process group that has the terminal, or `none`; with `group`, give it to that one |
| `user_ids()` | who the program runs as: a dict with `uid`, `gid` and `groups` (not on Windows) |
| `getpid()` | the number of this process |
| `env_get(name)` | a variable of the environment, such as `"HOME"`, or `none` |
| `exit(code)` | end the program with this exit code; 0 says that all went well |

## The terminal

| | |
| --- | --- |
| `stdin_set_raw(on)` | with `true`, keys arrive one by one, without Enter, and are not shown |
| `stdin_read_key()` | the next byte that a key has sent, or `false` if none was pressed. It does not wait |
| `terminal_size(t)` | `[rows, columns]` of the terminal behind stdin (0), stdout (1) or stderr (2), or `none` when it is no terminal |
| `terminal_settings(t)`, `terminal_settings(t, changes)` | how it treats keys and output, as the system has it (Unix) |
| `pty_spawn(argv)`, `pty_read(p)`, `pty_write(p, text)`, `pty_resize(p, rows, columns)`, `pty_close(p)` | a program in a terminal of its own, as in a terminal window ([more](03-language-tour.md#starting-programs)) |

`examples/games/` has games that use the first two.

## The network

| | |
| --- | --- |
| `tcp_listen(host, port)` | a listening TCP socket at an IPv4 or IPv6 address, with the port 0 at one that is free; with the host `"unix:<path>"`, one that is a file on this machine; with `"fd:3"`, the one that whoever started this program has [handed to it](09-http-server.md#sockets-that-somebody-hands-over) (not on Windows) |
| `tcp_accept(listener)` | the next connection to it |
| `tcp_connect(host, port)`, `tcp_connect(host, port, ms)` | a connection to somewhere else; with `ms`, an error when nobody has answered by then. `"fd:3"` is a connection that was handed to this program |
| `tcp_pair()` | two sockets that are connected with each other, for a program that forks. Not through C on Windows |
| `tcp_read(h, max)` | up to `max` bytes as a byte list; empty once the other side has closed |
| `tcp_write(h, data)` / `tcp_write(h, data, offset)` | send a string, a byte list or a list of bytes (from `offset` on); returns the number of bytes sent |
| `tcp_close(h)` | close a socket. The number `h` is not given to another one later, so handles can be large: keep what belongs to connections in a dict and not in a list |
| `tcp_peer(h)` | the other end's address, as `"203.0.113.9:53012"` |
| `tcp_local(h)` | the address of this end, also of a listening socket |
| `tcp_peer_user(h)` | who is at the other end of a local socket: a dict with `pid`, `uid` and `gid`; `none` for one over a network |
| `tcp_nonblocking(h, on)` | with it on, `tcp_accept` and `tcp_read` return `false` rather than wait, and `tcp_write` sends what fits |
| `tcp_poll(reads, writes, ms)` | wait until one of these sockets, pipes or files can be read or written, or `ms` pass; returns `[readable, writable]` |
| `udp_open(host, port)` | a handle for single packets at a port of this machine |
| `udp_send(h, data, host, port)` | send a string or bytes as one packet; returns the number of bytes |
| `udp_recv(h, ms)` | the next packet as `[bytes, host, port]`, or `none` when `ms` pass first |
| `dns_lookup(name)` | the addresses of a name as strings, IPv4 first |
| `tcp_finish(h)` | say that nothing more will be written; the answer can still be read |
| `udp_set(h, changes)`, `udp_error(h)` | how far packets go, and what became of them ([details](agents/language.md#network-window-sound)) |

[The page about the HTTP server](09-http-server.md#the-builtins-underneath) shows them at work.

## Windows and sound

For a window with buttons and fields take [`std/ui`](std/ui.md). These are what it is made of.
They work in programs run by `omg` or built to machine code, on Linux, Windows and macOS.
[The video page](10-video.md) shows them at work.

| | |
| --- | --- |
| `window_open(title, w, h)` | open a window `w` x `h` pixels inside; returns a handle. There can be several |
| `window_open(title, w, h, {sharp: true})` | the same in the pixels of the screen, which are smaller on many notebooks. Without it the system enlarges the window there |
| `window_scale()` | how many of those make one pixel of ordinary size, side by side: 1.0, 1.25, 1.5, 2.0 |
| `window_draw(win, pixels, width)` | show a picture: a list with one int per pixel (`red * 65536 + green * 256 + blue`), in rows of `width`; scaled to fit the window |
| `window_poll(win)` | what happened to the window: `false`, `["key", name, held]`, `["move", x, y, held]`, `["down", x, y, button, held]`, `["up", x, y, button, held]`, `["wheel", x, y, turn, held]`, `["resize", w, h]`, `["scale", s]` for a sharp window that came to a screen with another scale, or `["close"]`; never waits |
| `window_title(win, title)` | give the window a new title |
| `window_cursor(win, shape)` | the pointer over the window: `"arrow"`, `"hand"`, `"text"`, `"wait"`, `"move"`, `"size-h"`, `"size-v"`, `"size-down"` or `"size-up"` |
| `clipboard_get(win)` | the text on the system's clipboard, `""` when there is none |
| `clipboard_set(win, text)` | put a text on the system's clipboard |
| `window_close(win)` | close the window |
| `audio_open(rate, channels)` | open the loudspeakers for 16-bit sound, 1 or 2 channels; returns a handle |
| `audio_write(a, samples, from)` | hand over ints from -32768 to 32767, starting at `samples[from]`; takes what there is room for and returns how many; never waits |
| `audio_played(a)` | how many moments of sound have been heard: the clock to show pictures by |
| `audio_pause(a, on)` | hold the sound, or let it go on |
| `audio_close(a)` | stop at once and let go of the device |

## Libraries written in C

[`std/ffi`](std/ffi.md) makes this comfortable. It works on Windows, Linux and macOS, but not in
JavaScript, and on Linux not on the interpreter (`omg --vm`): there it is a `SystemError.Unsupported`.

| | |
| --- | --- |
| `ffi_open(path)` | load a shared library (`.dll` via `LoadLibraryW`, `.so`/`.dylib` via `dlopen` on Linux and macOS); returns handle |
| `ffi_sym(lib, name)` | resolve an exported C symbol address (`GetProcAddress` / `dlsym`) as an int pointer |
| `ffi_call(fn_ptr, sig, args)` | call a C function with up to 6 typed args (`sig` = `"<ret>:<t0>,..."` with `void`, `i8`..`u64`, `f32`, `f64`, `ptr` [`none` → `NULL`, bytes → zero-copy `uint8_t*`], `str`) |
| `ffi_close(lib)` | unload a shared library (`FreeLibrary` / `dlclose`) |
| `ffi_alloc(size)` | allocate `size` bytes of zero-initialized native heap memory; returns int pointer |
| `ffi_free(ptr)` | free memory from `ffi_alloc` (`0` is a no-op) |
| `ffi_read(ptr, kind, offset)` | read typed scalar (`"i8"`..`"u64"`, `"f32"`, `"f64"`, `"ptr"`), `"cstr"`, or int byte count (returns byte list) at `ptr + offset` |
| `ffi_write(ptr, kind, offset, value)` | write typed scalar, `"cstr"`, or `"bytes"` at `ptr + offset` |
| `ffi_callback(sig, fn)` | wrap any OMG proc, closure, or callable object (`__call__`) as a callable native C function pointer matching `sig` (up to 6 typed args; static 64-slot trampoline table, zero `libffi`, zero RWX/W^X JIT; re-entrant for `qsort`, Win32 `WndProc`, `EnumWindows`, C hooks) |
| `ffi_callback_free(cb_ptr)` | release a callback slot and its retained OMG callable (`0` is a no-op; unknown pointer raises `ValueError`) |

## Looking at the program itself

| | |
| --- | --- |
| `type_of(v)` | what kind of value `v` is, as an int: `0` none, `1` bool, `2` int, `3` float, `4` string, `5` list, `6` dict, `7` proc |
| `same(a, b)` | are they one and the same list, dict, object or proc? `==` compares what is in them. Texts, numbers, Bools and `none` are the same when they are of one kind and equal |
| `call_builtin(name, args)` | call a built-in function by its name |
| `executable_path()` | the path of the `omg`, or of the built program, that is running; `false` in a browser |

The rest are not for programs. The compiler and the standard library use them, and they may
change with any version ([decision 76](adr/0076-tasks.md)):

| | |
| --- | --- |
| `co_make(work)` | a coroutine: `work` on a stack of its own, not begun yet |
| `co_run(co, value)` | begins it or lets it go on until it rests, and gives `true` while it is not over |
| `co_fail(co, error)` | lets it go on with an error |
| `co_value(co)`, `co_value(co, more)` | what it gave when it rested or ended; if it ended with an error, raises that, with `more` behind its text |
| `co_rest(value)`, `co_wait(value)` | stand still until the next `co_run`, in a generator and in a task |
| `co_ready(ms)` | waits until tasks can go on that wait for connections and the like, and gives what they were made with |
| `error_taken(error)` | stands at the start of every `except` that a program writes |

Every program also has three names that it did not make:

| | |
| --- | --- |
| `args` | the command line, a list of texts. `args[0]` is the program itself, and what the user wrote begins at `args[1]` |
| `module_file` | the path of the running program |
| `current_dir` | the folder in which it was started. File names without a folder are looked up there |
