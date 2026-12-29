/* A library call can use some registers for anything between saving and
 * restoring them: x20 on ARM, which holds the stack of the program's own code,
 * and on x86-64 rbx and rbp, by which its frames are found. Give the profiler time
 * to interrupt it while nothing of use is in them. */
.text
.p2align 2
#ifdef __APPLE__
.globl _profile_work
_profile_work:
#else
.globl profile_work
profile_work:
#endif
#ifdef __x86_64__
    push %rbx
    push %rbp
    mov $1, %ebx
    mov $1, %ebp
    mov $0x10000000, %eax
1:
    dec %eax
    jne 1b
    pop %rbp
    pop %rbx
    mov $42, %eax
    ret
#else
    mov x9, x20
    mov x20, #1
    mov x0, #0x10000000
1:
    subs x0, x0, #1
    b.ne 1b
    mov x20, x9
    mov x0, #42
    ret
#endif
