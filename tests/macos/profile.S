/* A library call can use x20 for anything between saving and restoring
 * it. Give the profiler time to interrupt it with no stack at x20. */
.text
.p2align 2
#ifdef __APPLE__
.globl _profile_work
_profile_work:
#else
.globl profile_work
profile_work:
#endif
    mov x9, x20
    mov x20, #1
    mov x0, #0x10000000
1:
    subs x0, x0, #1
    b.ne 1b
    mov x20, x9
    mov x0, #42
    ret
