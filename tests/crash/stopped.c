/* A program that goes wrong on purpose, for tests/crash.sh: `stopped` is this one, and
 * `stopped.core.gz` what OMG OS had written of it (tests/crash/README.md). It needs no C
 * library, so that nothing of others is in either.
 *
 * main -> goes_through -> looks_at writes to where nothing is, while another thread waits.
 * No proc keeps a frame pointer, so its callers can only be found by the tables that the
 * compiler makes for that. */

static volatile int never;
static char stack[16384] __attribute__((aligned(16)));
static const int numbers[] = {4, 8, 15, 16, 23, 42, 0};

static long call(long nr, long a, long b, long c, long d) {
    long r;
    register long r10 __asm__("r10") = d;
    __asm__ volatile("syscall" : "=a"(r) : "a"(nr), "D"(a), "S"(b), "d"(c), "r"(r10) : "rcx", "r11", "memory");
    return r;
}

__attribute__((noinline)) void waits(volatile int *word) {
    for (;;) call(202, (long)word, 0, 0, 0);            /* futex: until it is not 0 */
}

__attribute__((noinline)) void looks_at(const int *n, int **where) {
    if (*n == 42) **where = *n;
}

__attribute__((noinline)) int goes_through(const int *list, void (*what)(const int *, int **), int **where) {
    int many = 0;
    for (; *list; list++, many++) what(list, where);
    return many;
}

__attribute__((noinline)) int main(void) {
    int *nowhere = (int *)0x18;
    register volatile int *word __asm__("r12") = &never;
    /* The new thread begins behind this call with the other stack. */
    __asm__ volatile(
        "syscall\n\ttest %%eax, %%eax\n\tjnz 1f\n\tmov %%r12, %%rdi\n\tcall waits\n1:"
        : : "a"(56L), "D"(0x10F00L), "S"(stack + sizeof stack), "d"(0L), "r"(word) : "rcx", "r11", "memory");
    struct { long s, ns; } moment = {0, 100000000};
    call(35, (long)&moment, 0, 0, 0);
    return goes_through(numbers, looks_at, &nowhere) + never;
}

__asm__(".globl _start\n.type _start, @function\n_start:\n.cfi_startproc\n.cfi_undefined rip\n"
        "xor %ebp, %ebp\nand $-16, %rsp\ncall main\nmov %eax, %edi\nmov $231, %eax\nsyscall\n"
        ".cfi_endproc\n.size _start, . - _start");
