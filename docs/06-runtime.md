# 06 · The runtimes

A built program carries a runtime: the code for values, memory,
strings, lists, dictionaries, builtins and errors. OMG has three, one
per back end.

| Back end | Runtime | Written in |
| -------- | ------- | ---------- |
| Machine code (`omg --build`) | `src/runtime/x64/*.omg` | OMG |
| C (`--target c`, `--emit-c`) | `src/runtime/omg_rt.h` | C |
| JavaScript (`--emit-js`) | `src/runtime/omg_rt.js` | JavaScript |

They implement the same language and are held to the same answers by
the conformance corpus. This page covers the first two: the
machine-code runtime, which is the one you are using on Linux and
Windows, and then the C runtime in detail.

# Part 1: the machine-code runtime

## The files

| File | Lines | What is in it |
| ---- | ----: | ------------- |
| `core.omg`     | ~2550 | Memory, reference counts, NUL-safe strings, output, errors, frame unwinding and tracebacks, closures, lists, dicts, equality, checked arithmetic, indexing, start-up |
| `float.omg`    | ~780  | Floats to text and back, exactly, using its own big-number arithmetic |
| `builtins.omg` | ~3710 | Every builtin, one `bi_` proc each, and the table `call_builtin` uses |
| `ciphers.omg`  | ~830 | What `std/crypto` stands on: `_omg_digest` and `_omg_cipher`, around the loops that `backends/digests.omg` and `backends/ciphers.omg` write ([ADR 123](adr/0123-secrets-in-constant-steps.md)) |
| `linux.omg`    | ~2790 | The `os_*` procs on Linux system calls, a window by speaking X11 to the display's socket, and sound by speaking to the sound server's |
| `windows.omg`  | ~1850 | The same `os_*` procs on `kernel32.dll` and `ws2_32.dll`, a window through `user32.dll` and `gdi32.dll`, and sound through `winmm.dll` |
| `macos.omg`    | ~700  | What `linux.omg` asks of the system, on macOS: a proc for each system call, on the functions of `libSystem` |
| `elementary.omg` | ~330 | Logarithms, powers and angles, for ARM. x86-64 has instructions for them |

The same files make the runtime for 64-bit ARM. Where Linux differs there, a
constant in capitals has another value (`LINUX` in
[`arm64.omg`](../src/backends/arm64.omg)): `OS_ARM64` is 1, and `ST_MODE`,
`O_DIRECTORY` and others are what they are there.

`omg` joins `core`, `float`, `builtins` and one of the system files
into a single unit, compiles it with the ordinary compiler, and hands
the bytecode to the back end along with your program. Only the procs
your program can reach end up in the executable.

## Raw mode

The runtime cannot be written in ordinary OMG, because ordinary OMG
*needs* the runtime: you cannot implement lists with lists. So the
back end compiles these files under different rules, called raw mode:

- Every value is one 64-bit word with no tag: an integer, a pointer,
  or the bits of a float. `true` is 1; `false` and `none` are 0.
- `+ - *` wrap around; `//` and `%` are the machine's signed division.
- A string literal is the address of a static string object.
- A top-level `alloc NAME := 123` in capitals is a compile-time
  constant; any other top-level name is a 64-bit global.
- The name of a proc, used as a value, is its address.
- Memory, the operating system and float arithmetic are reached
  through reserved names: `__peek8/16/32/64`, `__poke8/16/32/64`,
  `__memcpy`, `__syscall`, `__fadd`, `__i2f`, and so on. On Windows,
  `__import("kernel32.dll!WriteFile")` names a system function and
  `__wincallN` calls it.
- Lists, dicts, indexing, builtins, closures, `emit`, `try` and
  `raise` do not exist and are refused at build time.

So the syntax is OMG and the meaning is close to C without types:

```omg
# Append a value; the list takes over its count.
proc rt_list_push(l, tag, v) {
    alloc n := __peek64(l + L_LEN)
    alloc cap := __peek64(l + L_CAP)
    if n == cap {
        alloc ncap := cap * 2
        if ncap < 4 { ncap := 4 }
        alloc ni := rt_alloc(ncap * 16)
        if cap > 0 {
            __memcpy(ni, __peek64(l + L_ITEMS), n * 16)
            rt_free(__peek64(l + L_ITEMS), cap * 16)
        }
        __poke64(l + L_ITEMS, ni)
        __poke64(l + L_CAP, ncap)
    }
    alloc it := __peek64(l + L_ITEMS) + n * 16
    __poke64(it, v)
    __poke64(it + 8, tag)
    __poke64(l + L_LEN, n + 1)
    return 0
}
```

The full rules, every reserved name, and how to build a program of
your own this way are in [12-raw-mode.md](12-raw-mode.md). These files
cannot be run by the VM or built by the other back ends.

## Values

A value of your program is two words: a tag and a payload.

| Tag | Type | Payload |
| --: | ---- | ------- |
| 0 | Int | the integer |
| 1 | Float | the bits of the double |
| 2 | Bool | 0 or 1 |
| 3 | None | 0 |
| 4 | (unset) | a variable nothing has been stored into |
| 8 | Str | pointer to the object |
| 9, 10, 11 | List, Dict, Closure | pointer to the object |
| 12 | Cell | a captured variable |
| 13 | Byte list | pointer to the object |

Tags of 8 and above are heap objects, and every heap object starts
with its reference count. The layouts (offsets in bytes) are at the
top of `core.omg`:

- **String**: count, length in characters, length in bytes, cached
  hash, then the UTF-8 data and a trailing NUL. Because both lengths are
  stored, strings preserve embedded NUL bytes (`\0` / `chr(0)`), and
  `chr` / `ascii` cover the full Unicode scalar range `0..0x10FFFF`
  (excluding UTF-16 surrogates).
- **List**: count, length, capacity, pointer to the items (16 bytes
  each: payload, tag). Supports in-place `append`, `list_pop`, and
  `list_truncate` (dropping reference counts of truncated slots).
- **Byte list**: the same four words, and the pointer is to one byte
  per item. Having the length and the pointer where a list has them
  lets compiled code share the bounds check between the two. Also
  supports in-place `append`, `list_pop`, and `list_truncate`.
- **Dict**: count, length, capacity, entries (key, hash, value), an
  index for hashing, and how many entries are in use. The index has the
  numbers of the entries, in one, two or four bytes each, as few as will
  do, and two masks in the dict say where one is and how wide it is
  (`rt_index_put`).
  Keys are texts. One that is a whole number of up to 18 characters has
  the number itself for a hash (`rt_number_hash`), which no other text
  has, so `d[42]` and `has_key(d, 42)` find their entry without making a
  text; only a new key needs one. All other texts have FNV-1a.
  Small dicts are scanned and have no index. Entries keep insertion
  order. `dict_delete` (`rt_dict_delete`) closes the gap in a small
  dict; in an indexed one it leaves a hole, an entry whose key is 0, so
  that nothing moves and the index stays right. `rt_dict_refit` closes
  the holes when they outnumber the keys or the entries run out, which
  keeps every operation constant time on average. Code that walks a dict
  goes up to `D_USED` and skips holes; `D_LEN` counts the keys.
- **Closure**: count, code address, name, number of parameters, and
  one cell pointer per captured variable.

Signed 64-bit integer arithmetic (`+`, `-`, `*`, unary `-`, `abs`, `//`,
`pow`) is overflow-checked across all four runtimes: overflow raises
`ValueError` (`rt_err_overflow` here), and `INT64_MIN % -1` is `0`.

Runtime procs take a value as two arguments (`t, v`) and return a
payload in RAX, leaving the tag in the global `rt_tag` when the type
of the result is not fixed.

## Memory

There is no `malloc`. `rt_alloc(size)` hands out blocks in size
classes (multiples of 16 up to 1024 bytes, powers of two above, and for
the entries of dicts three more between two of those) and `rt_free(p,
size)` takes them back by size, so no block carries a header. Small classes are carved from chunks obtained from the system
(`mmap` on Linux, `VirtualAlloc` on Windows); a block of 256 KiB or
more is mapped and unmapped on its own, up to a sixteenth larger than
asked for. On Windows the runtime chooses the addresses itself, from a random
one between 16 and 24 TiB on, so that a copy of the program finds them free
([decision 71](adr/0071-copies-on-windows.md)). A program that asks for as much as it has just given back, such
as for a picture that it makes again and again, keeps blocks of that size
from then on (`rt_big_free`). On Linux a list of 1 MiB or more grows without
being copied, because the system moves its pages (`rt_regrow`), and memory
for 4 MiB or more is asked for in large pages (`os_heap`), but not for byte lists
(`rt_alloc_bytes`).

Memory is reclaimed by reference counting, strings included. A value
in a variable or on the operand stack owns one count; moving a value
moves the count, copying takes a new one, and the count reaching zero
frees the object and releases what it holds (`rt_destroy`), one object
after another and not inside each other, so that how deeply a value is
nested does not matter. Literals are static and marked immortal.

Counts alone never free values that hold each other, such as a parent
and a child that know each other. `rt_collect` finds those. It takes away
from each count what other lists, dicts, closures and cells hold; what
is left over is held by the program, and everything that cannot be reached
from there is freed. So that it can visit them all, these four live in
pages of their own (`rt_node_alloc`). It runs when enough of those four
were asked for, or when the program's memory has grown much, and only where the
program is about to make a list, a dict or a cell. A page whose values have been
there for a while is old, and most searches pass over the old pages: they take 1
to 3 ms, however much the program holds. [ADR 18](adr/0018-values-that-hold-each-other.md)
says what was weighed and what it costs. The C runtime does the same in
`omg_collect`, always for all values.

## Errors and tracebacks

An error is a string, `"Kind: message"`. `try` pushes a handler
(address, stack pointer, frame pointer) onto a small stack. Before
jumping to the handler, `rt_throw` calls `rt_unwind_frames(__rbp(),
target_bp, sp)`, which walks the chain of saved frame pointers up to the
catching frame. For each managed frame it looks up the layout of the
parameters and local slots (`np`, `nslots`, `locals_base`) in the
executable's function table and calls `rt_drop` on every one that is
owned. A second table says what the frame's expression was working with:
for every call that can raise, by its return address, which entries of the
machine stack hold a count (`mg_note_held` in the back end,
`rt_unwind_held` in the runtime). It is read only when an error is caught
and costs about 1% of the size of a program. Raising then resets the stack
and frame pointers and jumps to the handler; with no handler left, the runtime
prints a traceback and exits with 1.

Nothing is recorded while the program runs to make tracebacks
possible. When an error goes uncaught, the runtime walks the chain of
saved frame pointers and looks each return address up in tables the
back end wrote into the executable: which proc, which file, which
line. The output is the same Python-style trace as everywhere else:

```
Traceback (most recent call last):
  File "/path/to/foo.omg", line 12, column 6, in <top-level>
  File "/path/to/foo.omg", line 7, column 9, in helper
ValueError: something went wrong
```

An error that is caught and goes on, through `finally`, past an `except` for
other kinds or with `raise()`, keeps the places it came through:
`rt_trail_note` writes down the 32 innermost return addresses when an error is
caught, and `rt_again` says that the next one is the same. The traceback shows
the frames that are still there and behind them these.
The C and JavaScript runtimes and the VM do the same (`omg_trail`, `vm_trail`).

Recursion is bounded by the machine stack. Every proc compares the
stack pointer with a limit on entry, and running out is an ordinary
`RuntimeError: maximum recursion depth exceeded` that `try` can catch,
not a crash. The stack is 64 MiB on both systems.

## Output and files

`emit` collects its text in a buffer and writes it at the end of each
call, so a line is one write and stays in order with standard error.
File reads and writes go straight to the system; there is no buffering
layer in between.

## Floats

Arithmetic is SSE2; `sin`, `cos`, `tan`, `log` and `pow` use the x87
instructions. Printing gives the fewest digits that read back as the
same double, and of those the nearest to it; parsing is correctly
rounded. `float.omg` tries the quick way first: up to 15 digits, scaled
with one multiplication or division and read back to see if they are
enough, which they are for nearly every number people write. Only when
they are not does it use whole-number arithmetic of arbitrary size (Steele
and White's method), which is slow next to the published fast algorithms
but short and easy to check.

## The system layer

Everything above is written against about sixty procs named `os_*`:
`os_open`, `os_read`, `os_write_all`, `os_alloc`, `os_getcwd`,
`os_subprocess`, `os_tcp_connect`, `os_read_key` and so on.
`linux.omg` implements them with system calls made directly
(`__syscall`), `windows.omg` with calls into `kernel32.dll` and
`ws2_32.dll`. The `os_win_*` procs behind the `window_` builtins and
the `os_snd_*` procs behind the `audio_` builtins are where the two
differ in kind: on Linux there is no system call for a window or for
sound, so `linux.omg` carries a small X11 client and a small client
for the sound server ([10-video.md](10-video.md)). On macOS `linux.omg` is
used as well: there the back end turns each system call in it into a call of
the proc of that name in `macos.omg`
([ADR 33](adr/0033-machine-code-for-macos.md)). Porting the runtime to another system means
a file like one of these, and teaching the back end that
system's executable format.

## Start-up

The entry point of an executable is a few instructions written by the
back end: save the initial stack pointer, call `rt_start`, run the
program's top-level code, flush output, exit. `rt_start` initialises
the system layer and the heap, marks every global as unset, and fills
in `args`, `module_file` and `current_dir`.

## Known limits

- TCP is IPv4 only. On Linux a name that is not in `/etc/hosts` is
  looked up by the runtime's own DNS client, which asks the name
  servers of `/etc/resolv.conf` over UDP (two seconds a try, each
  server twice); it does not know search domains, and a system that
  resolves names some other way (mDNS, a VPN's own resolver that is
  not in that file) is not followed. Windows uses the system resolver.
- `pow` and the trigonometric functions come from x87 and can differ
  from a C library in the last digit. They are the nearest float almost
  always, `sin`, `cos` and `tan` for angles of any size.
- `bytes_to_string` does not check that its input is valid UTF-8.
- The executable records the full paths of its source files, for
  tracebacks.

# Part 2: the C runtime (`omg_rt.h`)

`src/runtime/omg_rt.h` is what a program built with `--target c`
carries. About 4,860 lines of C (C99 plus a few GNU extensions that
GCC and Clang share), inlined into every generated C file. It compiles
for Linux, macOS and other Unixes, and for Windows with MinGW-w64; the
Windows side is described in [08-windows.md](08-windows.md).

## What it provides

| Layer                 | Examples                                  |
| --------------------- | ----------------------------------------- |
| Value representation  | `Value`, `omg_int`, `omg_str_n`, `omg_none` |
| Heap structures       | `OmgStr`, `OmgList`, `OmgBytes`, `OmgDict`, `OmgClosure` |
| Refcounting           | `omg_inc`, `omg_dec`, `omg_assign`        |
| Operators             | `omg_add`, `omg_mul`, `omg_eq`, `omg_index` (checked int64 overflow) |
| String operations     | `omg_str_concat`, `omg_str_index`, `omg_str_slice`, `omg_builtin_str_find2`, `omg_builtin_list_join` |
| Collection mutations  | `omg_builtin_append`, `omg_builtin_list_pop1`, `omg_builtin_list_truncate`, `omg_builtin_dict_delete` |
| Closure cells         | `omg_cell_new`, `omg_cell_get`, `omg_cell_set` |
| Exception handling    | `OmgBlock`, `omg_panic`, `omg_raise`      |
| Source map + frames   | `omg_src_files`, `omg_frame_stack`, `omg_emit_traceback` |
| Builtins              | `omg_builtin_int`, `omg_builtin_chr`, `omg_builtin_file_open`, etc. |
| Process control       | `omg_builtin_subprocess`, `omg_builtin_exit`, `omg_builtin_getpid` |
| I/O                   | `omg_emit`, file table                    |
| Platform layer        | `omg_os_fopen`, `omg_os_getcwd`, `omg_os_time_ms`, `omg_start` |

## The Value type

```c
typedef enum {
    OMG_INT, OMG_BOOL, OMG_FLOAT,
    OMG_UNSET,  /* a variable slot nothing has been stored into */
    OMG_NONE,
    /* from here on: a pointer to an object that starts with its count */
    OMG_STR, OMG_CLOSURE, OMG_LIST, OMG_DICT, OMG_BYTES
} omg_tag;

typedef struct {
    omg_tag tag;
    union {
        int64_t i;
        struct OmgStr *s;
        int b;
        struct OmgClosure *c;
        struct OmgList *l;
        struct OmgDict *d;
        struct OmgBytes *y;
        int *rc;    /* the count, first in every object */
        double f;
    } v;
} Value;
```

A tagged union, 16 bytes on x86-64 (8-byte tag + 8-byte payload).

Primitives (`int`, `float`, `bool`, `none`) are stored inline.
Heap types (`str`, `closure`, `list`, `bytes`, `dict`) are pointers —
the actual data lives on the heap.

**Strings are `OmgStr` values**: length-tracked, NUL-safe structs with a
reference count, like every heap value. The strings written in a program
are static structs that the generated code points to; their count is
`OMG_RC_STATIC`, which `omg_inc` and `omg_dec` leave alone, so a literal
costs no allocation. All others are allocated (`omg_str_alloc_raw`) and
freed when the last reference goes.

**A sum can take the place of its left side.** `a + b` makes a new
value, but in `x := x + b` the old value of `x` often has no other
holder, which its count tells. Then `rt_add_onto` (x86-64) and
`omg_add_onto` (C) write `b` at its end instead of copying it. A list
has room to grow there. On x86-64 so has a string, since blocks come in
size classes; in C its text moves to memory of its own that doubles
(`omg_str_extend`). Nobody can see the difference except by the clock:
a loop of n such sums takes n steps and not n².
Machine code does the same for `o.text := o.text + b`, `xs[i] += b` and a
variable that closures share. There the place where the sum goes next holds
the old value as well, so `rt_add_into` looks whether it is that one, and
counts it. Nothing may go wrong between the sum and the store then, so the
owner must not be frozen and the item has to be there.

## Refcounting

OMG uses a CPython-style transfer-ownership protocol. The rules:

```
  Operation              omg_inc?    Notes
  ─────────────────      ─────────   ──────────────────────────
  Push fresh value (rc=1)  no        omg_int(7), omg_list_build(...)
  Push existing (LOAD)     yes       Stack and var both own
  Pop and discard          dec       omg_dec(stack[--sp])
  Pop and transfer         no        sp--; new owner inherits
  Binop                    dec both  After computing result
  Call a builtin           dec all   The builtin borrows its arguments
  Store to slot            transfer  omg_assign(&slot, popped)
```

### Why `omg_assign`?

Naive `slot = value` would leak the old occupant. `omg_assign` does the
right thing:

```c
static void omg_assign(Value *slot, Value v) {
    Value old = *slot;
    *slot = v;
    omg_dec(old);    // ← release the previous owner
}
```

Every store goes through this.

### Why transfer instead of "always inc"?

Saves an inc/dec round-trip per push. The stack is the hot path; eliminating
half its refcount traffic is a significant win.

### What about strings?

They are counted like the rest. `omg_inc` and `omg_dec` do nothing for
the tags without a heap object (`OMG_INT`, `OMG_BOOL`, `OMG_FLOAT`,
`OMG_NONE`, `OMG_UNSET`), which come first in `omg_tag` so that one
comparison tells. Every heap object starts with its count, so one
`omg_inc` serves them all.

```c
typedef struct OmgStr {
    int rc;             /* OMG_RC_STATIC for a literal */
    size_t len;
    size_t chars;       /* cached UTF-8 codepoint count */
    const char *data;   /* always NUL-terminated at data[len] */
} OmgStr;
```

Because `OmgStr` tracks its byte length explicitly and all string
operations compare and copy by `len` (`memcmp` / `memcpy`), embedded NUL
bytes (`\0` / `chr(0)`) are preserved across strings, slices, dict keys,
`str_find`, `list_join`, and binary/text I/O — matching the VM, x86-64,
and JavaScript runtimes. `chr(n)` and `ascii(c)` support the full
Unicode scalar range `0..0x10FFFF` (excluding UTF-16 surrogates
`0xD800..0xDFFF`) across all four runtimes.

## Heap structures

### Lists and byte lists

```c
typedef struct OmgList {
    int rc;
    int len;
    int cap;
    Value *items;
} OmgList;

typedef struct OmgBytes {
    int rc;
    int len;
    int cap;
    unsigned char *data;
} OmgBytes;
```

Dynamic arrays that double capacity on push. Each `OmgList` slot
`items[i]` is an owning slot — `omg_dec`'d when the list is freed or
shrunk in place by `list_truncate` (`list_pop` transfers the removed
element's ownership to the caller). `OmgBytes` packs integers `0..255`
at one byte each and supports the same in-place `append`, `list_pop`,
and `list_truncate` operations.

### Dicts

```c
typedef struct {
    char *key;          /* owned; NULL marks a hole */
    size_t klen;
    uint64_t hash;      /* the number, or FNV-1a of the key */
    Value val;
} OmgDictEntry;

typedef struct OmgDict {
    int rc;
    int len;            /* keys in the dict */
    int used;           /* entries in use, holes included */
    int cap;
    OmgDictEntry *entries;
    uint32_t *index;    /* NULL while the dict is small enough to scan */
    uint32_t mask;
    int frozen;
    int has_class;      /* the key __class__ was set: methods can be found */
} OmgDict;
```

The same design as the x86-64 runtime's: entries in insertion order, an
open-addressing hash index once there are more than eight, and holes for
deleted keys that `omg_dict_refit` closes in bulk, and whole numbers are
looked up without a text of them (`omg_dict_find_val`). Keys are NUL-safe
copies; values are owning slots. `omg_builtin_dict_delete` calls
`omg_dec` on the removed value; frozen dicts raise `FrozenWriteError`.

### Closures

```c
typedef struct OmgClosure {
    int rc;
    OmgFn fn;
    const char *name;    // bare source name (no __mod_N__ prefix), for tracebacks
    Value *captured;     // heap array of 1-element cells (OMG_LIST values)
    int cap_count;
} OmgClosure;
```

Captured slots are **cells** (1-element `OMG_LIST` values), not raw
`Value`s. The closure shares each cell with the enclosing frame, so a
parent's `STORE_LOCAL` and the closure's `LOAD` see the same storage
(Python/JS-style by-reference capture). See `omg_cell_new` /
`omg_cell_get` / `omg_cell_set` for the cell helpers.

`name` is the bare display name used when this closure is invoked
indirectly via `CALL_VALUE` — without it, a traceback would show the
mangled `__mod_2__tick` instead of `tick`.

`OmgFn` is the C function pointer for the OMG proc:

```c
typedef Value (*OmgFn)(Value *captured, int cap_count, int argc,
                       Value a0,  Value a1,  ...,  Value a30, Value a31);
```

Every compiled proc starts with two checks. `argc` is compared with the
proc's parameter count (`omg_arity_error`): direct calls are checked by
the compiler, but a call through a value is not, and without the check a
missing argument would be read as whatever happened to be in the slot.
Then `OMG_STACK_CHECK(file, line)` compares the frame address with a limit that
`omg_stack_init` computed at start-up from `RLIMIT_STACK` (which it first
raises to 64 MiB on Linux where the hard limit allows). On macOS the size
of the main thread's stack is written into the executable: `omg --build --target c`
asks the linker for 64 MiB (`-Wl,-stack_size,0x4000000`; without it there
are 8), and the runtime asks the system how much there is. On Windows the program runs on a thread
created with a 64 MiB stack, and the limit comes from asking the system
where that stack ends (`VirtualQuery`). Past the limit the proc
raises `RuntimeError: maximum recursion depth exceeded` instead of
running off the end of the stack, so runaway recursion is an ordinary,
catchable error rather than a segfault.

A closure that names itself (a nested proc that recurses) finds itself
through `omg_closure_self`, which rebuilds the closure value from the
`captured` array the proc was entered with. The closure cannot simply
capture itself: its captures are collected before it exists, and a
closure that owned a reference to itself would never be freed.

Args are passed inline rather than as an array, so cc -O3 can sibling-call
optimize tail calls. There are six of them (`OMG_MAX_ARITY`), and the ones a proc
does not use are `none`. For a program with more than six
somewhere the C back end writes that many into every such function (`c_width` in
`native-c.omg`).

## Exception handling and tracebacks

### The data structures

```c
typedef struct OmgBlock {
    jmp_buf *jb;           // setjmp target of the proc with the `try`
    int number;            // of the `try` in its proc
    int saved_sp;          // operand stack depth at SETUP_EXCEPT
    int saved_frame_top;   // call-frame depth at SETUP_EXCEPT
    ...                    // and what omg_give_back needs
} OmgBlock;

static OmgBlock *omg_block_stack;   // grows when it has to
static int omg_block_top = 0;

static Value omg_pending_error;   // set by raise/panic, read by handler

// User-visible call-frame stack for traceback rendering. CALL /
// CALL_VALUE push a frame; RET pops; TCALL rewrites the top frame's
// name in place. Independent of OmgBlock — exception unwinding
// truncates it back to the saved depth.
typedef struct OmgFrame {
    const char *name;        // bare proc name (no __mod_N__ mangling)
    uint32_t call_file_idx;  // file containing the CALL/CALL_VALUE
    uint32_t call_line;      // line of the call instruction
} OmgFrame;
#define OMG_MAX_FRAMES 1024
static OmgFrame omg_frame_stack[OMG_MAX_FRAMES];
static int omg_frame_top = 0;     // how many calls run, also when that is more
```

The transpiler also emits a per-program source-file table and threads
two globals, `omg_current_file_idx` and `omg_current_line`, so any
panic site has full file/line context. Each is rewritten before an
instruction whose file or line differs from the previous one's. Both
are rewritten after every call, because the callee leaves the position
of its own last statement behind, and at every jump target (a loop
head, the start of an `except` block), because control arrives there
from somewhere else. The JS back end does the same.

### How `try` becomes C

A proc with a `try` is two functions. The first puts its variables into its
[row](#what-an-error-gives-back) and calls `setjmp`, once. The second does the
work, and is called again when an error comes back to one of its `try`s:

```c
static Value omg_d43(Value omg_a0) {
    Value *const omg_row = OMG_ROW_NEW();
    omg_row[0] = omg_a0;
    ...
    jmp_buf omg_jb;
    int omg_at = 0;
    if (setjmp(omg_jb) != 0) omg_at = omg_caught;   // omg_throw restored omg_frame_top
    return omg_t43(omg_row, &omg_jb, omg_at);
}

OMG_NOINLINE static Value omg_t43(Value *const omg_row, jmp_buf *const omg_jb, const int omg_at) {
    Value v_text = omg_row[0];
    int64_t v_pos = omg_row[3].v.i;
    ...
    switch (omg_at) {
        case 1: sv0 = omg_pending_error; goto handler_label_1;
    }
```

So the second has no `setjmp` in it, which would keep the C compiler from having
its variables in registers, and it works with them as every other proc does. Each
store to one goes to the row too, so they are as they were when it is called again.
A proc that is written with a stack in memory has the `setjmp` and the `switch` in
one function, and its variables in the row alone.

Each `try { body } except err { handler }` is then only a number on the
block stack:

```c
omg_block_open(omg_jb, 1, 0, omg_row);     // SETUP_EXCEPT
// try body
...
omg_block_close();                         // POP_BLOCK on clean exit
```

With a `setjmp` for every `try`, gcc needed minutes for a proc with a
hundred of them: its time grows much faster than their number.

### How `panic`/`raise` work

`omg_panic(prefix, msg)` is the universal entry point for runtime errors:

```c
static void omg_panic(const char *prefix, const char *msg) {
    const char *full = omg_format_error(prefix, msg);
    if (omg_block_top > 0) {
        omg_pending_error = omg_str(full);
        OmgBlock *b = omg_block_stack[--omg_block_top];
        // Restore the frame stack to its depth at SETUP_EXCEPT so a
        // later uncaught panic doesn't include frames unwound by this
        // catch.
        omg_frame_top = b->saved_frame_top;
        longjmp(b->jb, 1);
    }
    // Uncaught: print a Python-style traceback via omg_emit_traceback
    // when the program has a source map, otherwise fall back to the
    // bare "Kind: msg" line (handwritten C harnesses with no map).
    if (omg_src_files != NULL) {
        omg_emit_traceback(full);
    } else {
        fprintf(stderr, "%s\n", full);
    }
    exit(1);
}
```

If a try block is active, `longjmp` transfers control to the most recent
`SETUP_EXCEPT`. Otherwise the program emits a traceback and exits 1.

Of more than 40 calls it shows the 20 outermost and the 20 innermost and says how
many there are between them (`TRACE_ENDS`; the same in the other runtimes, but the
C runtime records 1,024 frames only and does not know the innermost of more).
Where `omg` runs a program from its source, `rt_trace_source` adds the line itself
from the file, as `source_line` in `omg.omg` does for the VM.

Every recoverable error path in the runtime goes through this — division
by zero, index out of range, type mismatch in arithmetic, etc. So
`try { ... } except err { ... }` catches all of them.

### The traceback format

`omg_emit_traceback(fullmsg)` walks `omg_frame_stack` and prints a
Python-style trace identical to what the VM and the machine-code
runtime produce:

```
Traceback (most recent call last):
  File "main.omg", line 5, column 6, in <top-level>
  File "main.omg", line 12, column 25, in outer
  File "main.omg", line 17, column 14, in inner
IndexError: index 5 out of range for length 0
```

The first frame's call site is labelled `<top-level>`; subsequent
frames take their *caller's* display name (i.e. `frames[i-1].name`).
The site line uses `omg_current_file_idx` / `omg_current_line`, which
are the globals the transpiler updated at the most recent instruction.

### Undefined names

A variable slot that nothing has been stored into holds `OMG_UNSET`, a
tag no OMG value ever has. `LOAD` and `STORE` of such a slot raise
`UndefinedIdentError: name`, as the VMs do, where they used to read `0`
and to create the variable silently. Globals start out as
`OMG_UNSET_INIT`, locals as `omg_unset()`, and a boxed variable (one that
a nested proc captures) goes through `omg_cell_load` / `omg_cell_store`,
which make the same check on the slot that should hold the cell. A
`CALL` to a name that is not in the function table compiles to
`omg_undefined("name")`, so it too fails only if it is reached.

Which names are parameters, locals, captured or global is decided by
the scope analysis in `backend.omg` (`analyze_all_functions`), which
follows the same rules as the compiler: a name belongs to the nearest
enclosing proc that declares it before the nested proc is defined.
`native-c.omg` and `native-js.omg` both import that one module, so the
C and JavaScript output always agree on what a name refers to.

### What an error gives back

`longjmp` leaves the C functions between the error and the `try` as they are,
and what their variables own with them. The x86-64 runtime walks its frames
(`rt_unwind_frames`) and gives back all they hold. C has no way to do that,
the variables may be in registers. So in a program that has a `try` or an
`ffi_callback`, each proc that can end in an error keeps what it owns in a
**row** as well: `OMG_ROW` in `omg_rt.h`, on a second stack (`omg_rows`) beside
the one of C.

```c
static Value omg_d3(Value v_names, int64_t v_i) {
    Value *const omg_row = OMG_ROW_NEW();  /* 0 names */
    omg_row[0] = v_names;
    Value sv0, sv1;
    OMG_ROW(1, 2, 0);              // one variable, two values of expressions
    sv0 = omg_attr_nh(v_names, "first", 5, 2023457369u);
    omg_row[1] = sv0;
    OMG_HOLD(1LL);                 // it is there now: bit 0
    ... omg_index(v_names, omg_int(v_i)) ...
    OMG_ROW_END();
```

- `omg_throw` calls `omg_give_back`, which goes through the rows above the
  `try` and does `omg_dec` for the variables and for what `OMG_HOLD` names.
- A row belongs to its proc. A call takes over its arguments, so the caller
  says before it that it no longer holds them. Who raises an error between
  the two gives them back: `omg_drop_args` when their number is wrong.
- A builtin borrows its arguments and must not `omg_dec` them before it raises.
  What it has made itself by then nobody else knows: it has to free that before
  the error.
- Procs work with C variables and only write to the row. One with a `try` reads
  them from there again after an error ([above](#how-try-becomes-c)).
- What a variable has and an operation only looks at is not in the row a second time.
- The rows lie one after the other and not in the C stack: no variable has its
  address taken, and `return f(x)` stays a jump.
- What is a plain number in C needs no place in a row, a proc without values and
  a program without `try` no row at all.

## Checked integer arithmetic and comparisons

All four runtimes (VM, x86-64, C, and JavaScript) enforce identical
64-bit signed integer overflow and comparison semantics:

- `omg_add`, `omg_sub`, `omg_mul`, `omg_neg`, `abs`, floor division
  (`INT64_MIN // -1`), and integer `pow` use checked arithmetic
  (`__builtin_add_overflow`, `__builtin_sub_overflow`,
  `__builtin_mul_overflow`, and `INT64_MIN` guards) and raise
  `ValueError` on overflow; `INT64_MIN % -1` evaluates to `0`.
- Cross-type Int/Float equality and ordering compare exact mathematical
  values even above `2^53`, Booleans are rejected by ordering operators
  with `TypeError`, and IEEE `NaN` evaluates `false` for `< <= > >= ==`
  and `true` for `!=`.

## File I/O and path resolution

```c
static const char *omg_cwd_str = ".";  // initialized from getcwd() in main()

static const char *omg_resolve_path(const char *p) {
    // Absolute paths pass through; relative paths get joined with omg_cwd_str.
}
```

`main()` populates `omg_cwd_str` from `getcwd()` at startup. Whenever the
program does `current_dir := ...`, the transpiler emits an extra line to
sync `omg_cwd_str` (see `STORE` in `native-c.omg`).

File handles use a small static table:

```c
static OmgFileEntry omg_file_table[OMG_MAX_FILES];   // 256 slots
```

`file_open` and `open_dir` return a 1-based handle (0 is always invalid).
`file_close` frees the slot.

## Output buffering

`main()` calls `setvbuf(stdout, NULL, _IOLBF, 0)` to force line-buffering
on stdout. Without this, stdout would be block-buffered when piped, causing
stderr (unbuffered) to "jump" ahead of stdout in merged output and diverge
from every other way of running the program.

## Float formatting

A Float prints with the fewest digits that read back as the same number,
and with the nearest of those when there are several: `0.1`, not
`0.10000000000000000555`. It is written in plain decimal from `0.0001` up
to (not including) `1e+17`, outside of that with an exponent of at least
two digits (`1e-05`, `1.5e+300`), and a whole number ends in `.0`. All
four ways of running a program do the same, with their own code, and
`tests/conformance/float_text.omg` holds them to it.

C's `printf` has no such format. `omg_float_digits` first looks for a
whole number of up to 15 digits and a power of ten that give this double,
which finds the answer for nearly every number people write. For the rest
it asks for one more digit at a time with `%.*e` and takes the first text
that `strtod` reads back as the same number.

## How big is everything?

The same programs, built both ways on Linux:

| Program                  | `omg --build` | `--target c` |
| ------------------------ | ------------: | -----------: |
| Three lines, one `emit`  | 22 KB         | 22 KB (plus libc) |
| `examples/maze_solver.omg` (80 lines) | 42 KB | 64 KB |
| `src/compiler.omg` (~4,600 lines) | ~450 KB | ~950 KB |
| `omg.omg` and its imports (the whole toolchain) | 2.4 MB | |

A machine-code executable is static and complete: its 22 KB floor is
the part of the runtime that start-up, `emit` and error reporting
need, and nothing is loaded at run time. A C-built one is linked
against the system's C library. Beyond the floor, size scales with how
much OMG you've got: for `omg` itself almost all of it is generated
code for the compiler, the VM and the back ends. Every proc is in the
file twice, a fast version and a careful one
([04-pipeline.md](04-pipeline.md) says why), which is about a third of
the size of a large program.

## Read next

- [05-extending.md](05-extending.md) — practical guide to adding new opcodes
  and builtins
- [07-debugging.md](07-debugging.md) — diagnosing problems
- The source: [src/runtime/x64/core.omg](../src/runtime/x64/core.omg) and
  [src/runtime/omg_rt.h](../src/runtime/omg_rt.h) are well-commented
  and worth reading directly.
