# Raw mode

Raw mode is the part of OMG for code that has nothing underneath it. A
value is one 64-bit word, memory is reached by address, and nothing is
allocated, counted or checked for you. The x86-64 runtime
([06-runtime.md](06-runtime.md)) and the OMG OS kernel (`tools/os/`)
are written in it.

The syntax is ordinary OMG and the ordinary compiler parses it. Only the
x86-64 back end can build it: the VM, the C back end and the JavaScript
back end cannot run a raw-mode program.

## A program

`omg --build --raw` turns a raw-mode file into a Linux x86-64
executable with nothing in it but what the program reaches:

```omg
;;;omg
alloc STR_BYTES := 16       # where a string keeps its length in bytes
alloc STR_DATA := 32        # and where the bytes start

proc say(text) {
    return __syscall(1, 1, text + STR_DATA, __peek64(text + STR_BYTES), 0, 0, 0)
}

proc main() {
    say("Hello from raw mode\n")
    return 0
}
```

```sh
bin/omg --build --raw hello.omg hello    # on any system
./hello                                  # on Linux x86-64
```

`main` may take one parameter: the address the process's stack started
at, where Linux puts the argument count, then the argument pointers.
What `main` returns is the exit code.

A kernel is built by calling `generate_bare` in
[`native-x64.omg`](../src/backends/native-x64.omg) instead, which gives
a flat image for a load address. [`build_os.omg`](../tools/os/build_os.omg)
does that.

## The rules

- Every value is one 64-bit word: an integer, an address, or the bits of
  a float. `true` is 1; `false` and `none` are 0. A condition holds when
  the word is not 0.
- `+ - *` wrap around. `//` and `%` are the processor's signed division,
  which cuts towards zero (`-7 // 2` is `-3`, where ordinary OMG gives
  `-4`), and division by zero is a processor exception. `>>` keeps the
  sign. Comparisons are signed.
- A top-level `alloc NAME := <integer literal>` in capitals is a
  compile-time constant. Any other top-level name is a 64-bit global.
  Globals are given their values before `main` runs.
- A string literal is the address of a static string object: its
  length in bytes is at 16 and its bytes are at 32, followed by a zero.
- A float literal is its bits. `+` on two floats adds the bits, so use
  `__fadd` and the rest.
- The name of a proc, used as a value, is its address.
- `for i in a..b` works. Lists, dicts, indexing, builtins, closures,
  `emit`, `try`, `raise` and `import` do not exist here and are refused
  when the program is built. A program in several files is joined into
  one before it is compiled, as `build_os.omg` does.
- A proc may not have 500 or more locals.

Arguments are pushed left to right, the caller removes them, and the
result comes back in RAX. Generated code does not touch RBX or R12 to
R15.

## Intrinsics

An intrinsic is called like a proc and becomes an instruction or a few.
One with no result gives 0. The wrong number of arguments is an error
when the program is built.

### Memory

| Call | What it does |
| ---- | ------------ |
| `__peek8(p)` `__peek16(p)` `__peek32(p)` `__peek64(p)` | the value at an address, widened with zeros |
| `__poke8(p, v)` `__poke16(p, v)` `__poke32(p, v)` `__poke64(p, v)` | store the low bits of `v` |
| `__memcpy(to, from, bytes)` | copy forwards; `__memcpy32` and `__memcpy64` count words of 4 and 8 bytes |
| `__memset(to, byte, bytes)` | fill; `__memset32(to, word, count)` fills with 4-byte words |
| `__memcmp(a, b, bytes)` | -1, 0 or 1, comparing unsigned bytes |
| `__addr(name)` | the address of a global, a local or a parameter. A local's address is good until its proc returns |

### Atomic operations

Each works on the 64-bit word at `p`, is a full memory barrier, and
gives the word as it was before.

| Call | What it does |
| ---- | ------------ |
| `__xchg(p, v)` | store `v` |
| `__xadd(p, v)` | add `v` |
| `__cmpxchg(p, expected, v)` | store `v` if the word is `expected`. It was stored if the result equals `expected` |
| `__mfence()` | only the barrier |

```omg
proc lock(p) {
    loop __xchg(p, 1) != 0 {
        __pause()
    }
    return 0
}
```

### Numbers

| Call | What it does |
| ---- | ------------ |
| `__udiv(a, b)` `__umod(a, b)` `__ult(a, b)` | unsigned `//`, `%` and `<` |
| `__lsr(a, n)` | shift right, filling with zeros |
| `__mulhi(a, b)` | the high 64 bits of the unsigned product |
| `__fadd` `__fsub` `__fmul` `__fdiv` | arithmetic on two doubles, given and returned as their bits |
| `__flt` `__fle` `__feq` | comparisons of two doubles. All are 0 when either is NaN |
| `__i2f(n)` `__f2i(x)` | between Int and double; `__f2i` cuts towards zero |
| `__f64_to_f32(x)` `__f32_to_f64(x)` | between the bits of a double and of a single |
| `__fsqrt(x)` `__fsin(x)` `__fcos(x)` `__ftan(x)` `__flog(x)` `__fpow(x, y)` | what they say |

### Calls and the stack

| Call | What it does |
| ---- | ------------ |
| `__syscall(n, a, b, c, d, e, f)` | a Linux system call; always seven arguments |
| `__icall0(f)` ... `__icall6(f, ...)`, `__icall8`, `__icall10` | call the proc at an address |
| `__rsp()` `__rbp()` | the stack and frame pointers |
| `__unwind(rsp, rbp, to, rdx, rax)` | set those registers and jump |
| `__sym("name")` | the address of something the back end lays out: `code`, `data`, `bss` in a program; `kernel_code`, `kernel_data`, `kernel_bss`, `isr_table`, `isr_common` in a kernel image |
| `__brk()` | a breakpoint (`int3`) |

`__import` and `__wincallN` call Windows and are for the Windows
runtime; `__ffi_call`, `__ffi_cb_addr` and `__ffi_cb_call_omg` are part
of the runtime's foreign function calls.

### The processor

These need a kernel, except for the last three rows.

| Call | What it does |
| ---- | ------------ |
| `__inb(port)` `__inw` `__inl`, `__outb(port, v)` `__outw` `__outl` | port input and output |
| `__insw(port, to, count)` `__outsw(port, from, count)` | `count` 16-bit words between a port and memory |
| `__io_wait()` | a write to port 0x80, for slow devices |
| `__cli()` `__sti()` `__hlt()` | interrupts off, interrupts on, wait for one |
| `__yield()` | `int 0x20` |
| `__lidt(p)` `__lgdt(p)` `__ltr(selector)` | load the descriptor tables and the task register |
| `__rdmsr(n)` `__wrmsr(n, v)` | model-specific registers, as one 64-bit value |
| `__read_cr0()` `__read_cr2()` `__read_cr3()` `__read_cr4()` | control registers |
| `__write_cr0(v)` `__write_cr3(v)` `__write_cr4(v)` | |
| `__invlpg(p)` | forget the translation of one page |
| `__swapgs()` | exchange the GS base with `KERNEL_GS_BASE` |
| `__fxsave(p)` `__fxrstor(p)` | the x87 and SSE state, 512 bytes at a multiple of 16 |
| `__cpuid(leaf, subleaf, p)` | stores EAX, EBX, ECX and EDX at `p` |
| `__rdtsc()` `__get_rflags()` `__pause()` | |

## Interrupts in a kernel image

When `generate_bare` is given the name of a dispatcher, the image has a
stub for each of the 256 interrupt vectors, and `__sym("isr_table")` is
an array of their addresses. A stub pushes 0 where the processor has not
pushed an error code, pushes the vector, and jumps to `isr_common`,
which saves the fifteen general registers and calls the dispatcher with
the address of the frame:

| Offset | |
| -----: | --- |
| 0 to 112 | R15, R14, R13, R12, R11, R10, R9, R8, RBP, RDI, RSI, RDX, RCX, RBX, RAX |
| 120 | vector |
| 128 | error code |
| 136 to 168 | RIP, CS, RFLAGS, RSP, SS |

The dispatcher returns the address of the frame to go back to. That is
the one it was given, or another task's. Code of your own that builds
such a frame can jump to `__sym("isr_common")` once the vector and the
error code are pushed. SSE registers are not saved: a kernel whose tasks
use floats has to do that with `__fxsave` and `__fxrstor`.

## Tests

`tests/run.sh raw` builds and runs the programs in `tests/raw/`, checks
the bytes of the instructions only a kernel may execute, and checks the
interrupt stubs of a kernel image. Nothing in it executes a privileged
instruction.
