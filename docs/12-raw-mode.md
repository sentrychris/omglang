# Raw mode

Raw mode is the part of OMG for code that has nothing underneath it. A
value is one 64-bit word, memory is reached by address, and nothing is
allocated, counted or checked for you. The runtime of machine code
([06-runtime.md](06-runtime.md)) and the OMG OS kernel (`tools/os/`)
are written in it.

The syntax is ordinary OMG and the ordinary compiler parses it. It becomes
machine code for x86-64 or [64-bit ARM](#on-64-bit-arm), or
[C](#through-c-for-other-processors) for another processor. The VM and JavaScript cannot run a raw-mode program.

## A program

`omg --build --raw` turns a raw-mode file into a Linux executable with
nothing in it but what the program reaches:

<!-- omg: part -->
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
bin/omg --build --raw hello.omg hello    # on any system; --target linux-arm64 for ARM
./hello                                  # on Linux
```

`main` may take one parameter: the address the process's stack started
at, where Linux puts the argument count, then the argument pointers.
What `main` returns is the exit code.

A kernel is built by calling `generate_bare` in
[`native-x64.omg`](../src/backends/native-x64.omg) instead, which gives
a flat image for a load address. [`build_os.omg`](../tools/os/build_os.omg)
does that.

With `--debug` as well the executable has debug information, and gdb
shows lines, variables and the calls ([07](07-debugging.md#looking-at-a-machine-code-executable)).
A variable with a [layout](#layouts) is a C pointer to a struct there:
`print *task` shows its fields, `print task->next->pid` follows them.

For a kernel, call `debug_wanted(true, current_dir)` before
`generate_bare`. The result then has `elf` beside `bytes`: a file with
the same code and what a debugger wants to know about it. The image
itself does not change. With QEMU:

```sh
qemu-system-x86_64 -drive format=raw,file=omgos.img -S -gdb tcp:127.0.0.1:1234
gdb -ex 'target remote 127.0.0.1:1234' -ex 'hbreak kernel_main' kernel.elf
```

`bt` in the [dispatcher](#interrupts-in-a-kernel-image) goes on through
the interrupt to the code that was interrupted.

## On 64-bit ARM

`--target linux-arm64` writes machine code for ARM, and on an ARM computer
that is what is written without it. The program does the same as on x86-64:
what overflows, how `//` cuts (and that a division by zero ends it), the bits
of floats. Worth knowing:

- `__syscall` takes the numbers of x86-64 and calls the system by the ones
  of ARM. What ARM Linux has only under another name (`open`, `fork`, `poll`,
  `readlink`...) gives -38 (`ENOSYS`): use `openat`, `clone`, `ppoll`,
  `readlinkat`. Structs of the system can have their fields elsewhere
  (`stat`), and so can flags (`O_DIRECTORY`).
- Other processors see what one writes in any order, unless there is an
  atomic operation or `__mfence()` in between. x86-64 is stricter.
- After code was written to memory call `__sync_code(p, n)` before it runs.
- `__fsin` and its like are procs of the runtime there and not in a raw-mode
  program: an error when it is built. So is what only x86-64 has.
- There is no kernel image for ARM (`generate_bare`).

## Through C, for other processors

```sh
omg --build --raw --target c hello.omg hello    # for the processor of this computer
omg --emit-c --raw hello.omg hello.c            # only the C
```

For a processor that has no machine code back end, or a kernel for ARM.
What overflows, how `//` cuts and the bits of floats are the same through C.
The C file needs no library and no other file. For a compiler for another computer, take the flags from
the top of [`raw_rt.h`](../src/runtime/raw_rt.h):

```sh
aarch64-linux-gnu-gcc -O2 -w -ffreestanding -fno-builtin -fno-strict-aliasing \
    -fno-stack-protector -fno-tree-loop-distribute-patterns \
    -mno-outline-atomics -nostdlib -static hello.c -o hello -lgcc
```

- `__syscall` takes the numbers of x86-64 and turns those of the 17 commonest
  calls into the ones of ARM; any other gives -38 (`ENOSYS`) there.
- An x86-64 processor shows its writes to other processors in the order in
  which they were made, an ARM one does not. With `-DRAW_ORDERED` every
  `__peek`, `__poke` and global variable keeps that order on ARM too. Use
  it for a program with threads that was written for x86-64.
- Not there: `__fsin` and the others that need a C library (`__fcos`,
  `__ftan`, `__flog`, `__fpow` and the three with `_turns`), `__unwind`, `__switch`,
  calls of Windows and C functions, and what only a kernel for x86-64
  does (ports, control and model-specific registers, descriptor tables).
  These are errors when the C is written. `__fxsave`, `__fxrstor`,
  `__fninit` and `__cpuid` are there on x86-64.
- `--debug` is only for machine code. The C has `#line`, so give your C
  compiler `-g` and gdb shows the lines of the OMG program, once it is told
  the folder of that: `directory FOLDER`.

These are there only through C, for what has no intrinsic. The text is a
string literal in the program:

| Call | What it does |
| ---- | ------------ |
| `__asm0("text")` | an instruction, or a few with `\n` between them, that takes nothing |
| `__asm1("text", v)` | the same with one value, which is `%0` in the text, a 64-bit register |
| `__mrs("name")` | read a system register of ARM |
| `__msr("name", v)` | write one |

A kernel calls `generate` in
[`raw-c.omg`](../src/backends/raw-c.omg) itself:

```
rawc.generate(parsed, ["kernel_main", "on_interrupt"], "", "#include \"raw_rt.h\"")
```

It gives the C for those procs and what they reach. They are functions of
C under their own names, with one `uint64_t` for each parameter, for the
start and the interrupts that are written in assembler. Call
`raw_globals()` before any of them: it gives the globals their values.
`__sym("name")` is the address of a symbol of the linker there.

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
- `for i in a..b` works. Lists, dicts, builtins, closures, `emit`,
  `try`, `defer`, `yield`, `raise` and `import` do not exist here and are refused when the
  program is built. `.field` and `[i]` work on an address with a
  [layout](#layouts). A program in several files is joined into one
  before it is compiled, as `build_os.omg` does.
- A proc may not have 500 or more locals.

Arguments are pushed left to right, the caller removes them, and the
result comes back in RAX. A proc brings back what was in RBX and R12 to
R15; machine code that is called with `__icall` has to do the same. All
other registers can be overwritten.

The variables of a proc that are used most are in registers and have no
address, except those that `__addr` is asked for. With `--debug` all of
them are in the frame, where the debugger finds them.

A proc of a line or two, without a loop, costs no call: what it does is
put in place of the call, also when it calls others like it. So give a
field or a test of a bit a name of its own where that reads better.
`--debug` keeps these calls. A proc whose address is taken is there as
well, and `__rsp`, `__rbp` and the like always mean the proc they are
written in, because one that uses them stays a call. Four or more tests of
one variable for different numbers, one after the other or as `elif`, are
one jump.

## Layouts

A layout says what is where in a piece of memory, so that a program can
write `t.state` and not `__peek32(t + TASK_STATE)`:

<!-- omg: part -->
```omg
;;;omg
alloc NAME_MAX := 24
alloc Regs := __layout({rax: 8, rip: 8, flags: 4, _: 4}, 24)
alloc Task := __layout({
    pid: 8,
    state: 4,
    mask: 4,
    name: [1, NAME_MAX],     # 24 bytes
    regs: Regs,              # inside the task
    waits: [Regs, 2],        # two of them, one after the other
    next: "Task"             # the address of another one
})

proc wake(slot) {
    alloc t := Task(slot)
    if t.state == 2 { t.state := 1 }
    t.regs.flags |= 512
    t.name[0] := 87
    return t.next.pid
}
```

- A field is 1, 2, 4 or 8 bytes, a layout, the name of a layout as a
  text (8 bytes, an address), or a list of one of these and a count. The
  fields follow each other with nothing in between. `_` is room that has
  no name, and may be there more than once.
- The number after the dict is the size it has to have; the build fails
  when the fields take another. Leave it out where nothing outside the
  program depends on it. Numbers can be constants above the layout.
- `Task(p)` is the address `p` and costs nothing. A variable or a
  parameter that is set to one keeps the layout, in the whole proc, also
  when it is set to a plain address later; a parameter gets one with
  `t := Task(t)`. A global has the layout of its initialiser:
  `alloc current := Task(0)`.
- Loading a number widens it with zeros, as `__peek` does, and storing
  one keeps its low bits. What is larger than 8 bytes, a layout or a
  list, gives its address; copy it with `__memcpy`.
- `[i]` counts elements and not bytes. On the address of a layout it
  gives the `i`-th of several: `Task(table)[3].pid`. A number past the
  end of a list is an error when the program is built, a variable is not
  checked.
- `Task.state` is where the field is, 8 here, for what needs an address:
  `__xadd(t + Task.count, 1)`. `__sizeof(Task)` is the size, and can be
  the value of a constant.

It is the same machine code as with `__peek` and `__poke`, and checked
when the program is built: a field that does not exist, or a plain
address where a layout is needed, is an error with its line.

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
| `__sizeof(Layout)` | the size of a [layout](#layouts) in bytes |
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
| `__sync_code(p, n)` | the `n` bytes at `p`, which were just written, can be run from now on. x86-64 sees that by itself |

<!-- omg: part -->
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
| `__fsqrt(x)` `__fsin(x)` `__fcos(x)` `__ftan(x)` `__flog(x)` `__fpow(x, y)` | what they say. The three of an angle are good up to about 2^31 |
| `__fsin_turns(f, g, k)` `__fcos_turns` `__ftan_turns` | the same of `k + f + g` quarter turns, with a whole `k` and two doubles that together are between -0.5 and 0.5, for an angle of which the full turns are taken off already |

### Calls and the stack

| Call | What it does |
| ---- | ------------ |
| `__syscall(n, a, b, c, d, e, f)` | a Linux system call; always seven arguments |
| `__icall0(f)` ... `__icall6(f, ...)`, `__icall8`, `__icall10` | call the proc at an address |
| `__rsp()` `__rbp()` | the stack and frame pointers |
| `__unwind(rsp, rbp, to, rdx, rax)` | set those registers and jump |
| `__switch(save, sp, start)` | go over to another stack: writes to the word at `save` where this one stands, and goes on where `sp`, such a word, stands. With a `start` that is not 0 `sp` is the top of a new stack, and `start` the address of a proc that is called there and never returns |
| `__sym("name")` | the address of something the back end lays out: `code`, `data`, `bss` in a program; `kernel_code`, `kernel_data`, `kernel_bss`, `isr_table`, `isr_common` in a kernel image |
| `__brk()` | a breakpoint (`int3`) |

`__import` and `__wincallN` call Windows and are for the Windows
runtime, `__import` and `__ccall` the library of macOS for the one there;
`__ffi_call`, `__ffi_cb_addr` and `__ffi_cb_call_omg` are part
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
| `__fninit()` | the x87 as it is at the start, with all 64 bits of precision |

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

`tests/run.sh raw` builds and runs the programs in `tests/raw/`, as machine
code and through C, and random procs, which have to print what they print as
ordinary OMG. On x86-64 those for 64-bit ARM run as well if `qemu-user` is
installed, and through C if `gcc-aarch64-linux-gnu` is too. It checks the bytes
of the instructions only a kernel may execute, and the interrupt stubs of a
kernel image. Nothing in it executes a privileged instruction.
