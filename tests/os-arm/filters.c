/* tests/os-arm/filters.c
 *
 * Filters for system calls (seccomp) with the numbers, the registers and the
 * architecture of 64-bit ARM. It says what it finds, and tests/os-arm.sh compares
 * that with what Linux for ARM has said (filters.expected).
 */
#define _GNU_SOURCE
#include <errno.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <ucontext.h>
#include <unistd.h>

/* A call with all of its registers, and where its svc stands. */
long bare(long nr, long a, long b, long c, long d, long e, long f);
extern char bare_at[];
asm(".globl bare\n.globl bare_at\n"
    "bare:       mov x8, x0\n mov x0, x1\n mov x1, x2\n mov x2, x3\n mov x3, x4\n mov x4, x5\n mov x5, x6\n"
    "bare_at:    svc #0\n ret\n");

#define LOAD(what) BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, what))
#define SAY(what)  BPF_STMT(BPF_RET | BPF_K, what)
#define IS(k, yes, no) BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, k, yes, no)

static long filter(struct sock_filter *f, int n, unsigned flags) {
    struct sock_fprog p = { n, f };
    prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0);
    long r = syscall(SYS_seccomp, SECCOMP_SET_MODE_FILTER, flags, &p);
    return r < 0 ? -errno : r;
}
#define FILTER(...) ({ struct sock_filter f[] = { __VA_ARGS__ }; filter(f, sizeof f / sizeof f[0], 0); })

static void seen(int nr, siginfo_t *info, void *context) {
    ucontext_t *u = context;
    printf("  signal %d, code %d, errno %d, call %d, arch %#x, at the svc's end %d\n", nr, info->si_code, info->si_errno,
        info->si_syscall, info->si_arch, info->si_call_addr == (void *)(bare_at + 4));
    printf("  x0 %lld, x1 %lld, x8 %lld, pc at the svc's end %d\n", (long long)u->uc_mcontext.regs[0], (long long)u->uc_mcontext.regs[1],
        (long long)u->uc_mcontext.regs[8], u->uc_mcontext.pc == (uint64_t)bare_at + 4);
    if (u->uc_mcontext.regs[1] == 21) u->uc_mcontext.regs[0] = 99;
}

static void in_child(const char *name, void (*what)(void)) {
    printf("%s\n", name);
    fflush(stdout);
    pid_t child = fork();
    if (child == 0) {
        what();
        fflush(stdout);
        _exit(0);
    }
    int how;
    waitpid(child, &how, 0);
    if (WIFSIGNALED(how)) printf("  ended by signal %d\n", WTERMSIG(how));
    else printf("  ended with %d\n", WEXITSTATUS(how));
}

static void numbers(void) {
    /* Each number says itself back, as an error. */
    struct sock_filter f[] = {
        LOAD(nr), IS(SYS_getppid, 0, 1), SAY(SECCOMP_RET_ERRNO | 173),
        IS(SYS_ptrace, 0, 1), SAY(SECCOMP_RET_ERRNO | 117),
        IS(SYS_nanosleep, 0, 1), SAY(SECCOMP_RET_ERRNO | 101),
        IS(SYS_clone3, 0, 1), SAY(SECCOMP_RET_ERRNO | 435),
        IS(290, 0, 1), SAY(SECCOMP_RET_ERRNO | 290),
        IS(400, 0, 1), SAY(SECCOMP_RET_ERRNO | 400),
        IS(5000, 0, 1), SAY(SECCOMP_RET_ERRNO | 1111),
        IS(0x40000000, 0, 1), SAY(SECCOMP_RET_ERRNO | 2222),
        IS(0xFFFFFFFF, 0, 1), SAY(SECCOMP_RET_ERRNO | 3333),
        /* What x86-64 calls getppid, ptrace and nanosleep */
        IS(110, 0, 1), SAY(SECCOMP_RET_ERRNO | 7),
        IS(35, 0, 1), SAY(SECCOMP_RET_ERRNO | 8),
        SAY(SECCOMP_RET_ALLOW),
    };
    printf("  put there: %ld\n", filter(f, sizeof f / sizeof f[0], 0));
    long nrs[] = { SYS_getppid, SYS_ptrace, SYS_nanosleep, SYS_clone3, 290, 400, 5000, 0x40000000, -1, 110, 35, 0x1000 + 173, 0x100000000 + SYS_getppid, 999 };
    for (unsigned i = 0; i < sizeof nrs / sizeof nrs[0]; i++)
        printf("  call %ld: %ld\n", nrs[i], bare(nrs[i], 1, 0, 0, 0, 0, 0));
    printf("  getpid still says the truth: %d\n", (int)bare(SYS_getpid, 0, 0, 0, 0, 0, 0) == getpid());
}

static void arguments(void) {
    printf("  put there: %ld\n", FILTER(LOAD(nr), IS(SYS_getppid, 1, 0), SAY(SECCOMP_RET_ALLOW),
        LOAD(args[0]), IS(11, 0, 13), LOAD(args[1]), IS(12, 0, 11), LOAD(args[2]), IS(13, 0, 9), LOAD(args[3]), IS(14, 0, 7),
        LOAD(args[4]), IS(15, 0, 5), LOAD(args[5]), IS(16, 0, 3), LOAD(arch), IS(AUDIT_ARCH_AARCH64, 0, 1), SAY(SECCOMP_RET_ERRNO | 77),
        SAY(SECCOMP_RET_ERRNO | 78)));
    printf("  all as they are: %ld\n", bare(SYS_getppid, 11, 12, 13, 14, 15, 16));
    printf("  another first one: %ld\n", bare(SYS_getppid, 1, 12, 13, 14, 15, 16));
    printf("  another last one: %ld\n", bare(SYS_getppid, 11, 12, 13, 14, 15, 1));
}

static void where_it_is(void) {
    uint64_t at = (uint64_t)bare_at + 4;
    printf("  put there: %ld\n", FILTER(LOAD(nr), IS(SYS_getppid, 0, 5), LOAD(instruction_pointer), IS((uint32_t)at, 0, 2),
        SAY(SECCOMP_RET_ERRNO | 5), SAY(SECCOMP_RET_ALLOW), SAY(SECCOMP_RET_ERRNO | 6), SAY(SECCOMP_RET_ALLOW)));
    printf("  from here: %ld\n", bare(SYS_getppid, 0, 0, 0, 0, 0, 0));
}

static void traps(void) {
    struct sigaction a = { .sa_sigaction = seen, .sa_flags = SA_SIGINFO };
    sigaction(SIGSYS, &a, 0);
    printf("  put there: %ld\n", FILTER(LOAD(nr), IS(SYS_getppid, 3, 0), IS(5000, 2, 0), IS(-1, 1, 0), SAY(SECCOMP_RET_ALLOW), SAY(SECCOMP_RET_TRAP | 55)));
    printf("  and then: %ld\n", bare(SYS_getppid, 1000, 2, 3, 4, 5, 6));
    printf("  and then: %ld\n", bare(SYS_getppid, 1000, 21, 3, 4, 5, 6));
    printf("  and then: %ld\n", bare(5000, 1001, 2, 3, 4, 5, 6));
    printf("  and then: %ld\n", bare(-1, 1002, 2, 3, 4, 5, 6));
}

static void trapped(void) {
    FILTER(LOAD(nr), IS(SYS_getppid, 0, 1), SAY(SECCOMP_RET_TRAP), SAY(SECCOMP_RET_ALLOW));
    bare(SYS_getppid, 0, 0, 0, 0, 0, 0);
}

static void kills(void) {
    FILTER(LOAD(nr), IS(SYS_getppid, 0, 1), SAY(SECCOMP_RET_KILL_PROCESS), SAY(SECCOMP_RET_ALLOW));
    bare(SYS_getppid, 0, 0, 0, 0, 0, 0);
}

static void nobody_asked(void) {
    /* Without a debugger there is no such call. */
    FILTER(LOAD(nr), IS(SYS_getppid, 0, 1), SAY(SECCOMP_RET_TRACE | 1), SAY(SECCOMP_RET_ALLOW));
    printf("  says %ld\n", bare(SYS_getppid, 0, 0, 0, 0, 0, 0));
}

static void several(void) {
    printf("  put there: %ld", FILTER(LOAD(nr), IS(SYS_getppid, 0, 1), SAY(SECCOMP_RET_ERRNO | 30), SAY(SECCOMP_RET_ALLOW)));
    printf(" %ld", FILTER(LOAD(nr), IS(SYS_getppid, 0, 1), SAY(SECCOMP_RET_ERRNO | 20), SAY(SECCOMP_RET_ALLOW)));
    printf(" %ld\n", FILTER(LOAD(nr), IS(SYS_getppid, 0, 1), SAY(SECCOMP_RET_LOG), SAY(SECCOMP_RET_ALLOW)));
    printf("  the last one that says so counts: %ld\n", bare(SYS_getppid, 0, 0, 0, 0, 0, 0));
    pid_t child = fork();
    if (child == 0) _exit(bare(SYS_getppid, 0, 0, 0, 0, 0, 0) == -20 ? 3 : 4);
    int how;
    waitpid(child, &how, 0);
    printf("  a child has them too: %d\n", WEXITSTATUS(how));
}

static void strict(void) {
    fflush(stdout);
    if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_STRICT) != 0) _exit(9);
    bare(SYS_write, 1, (long)"  read, write and exit are left\n", 32, 0, 0, 0);
    bare(SYS_getppid, 0, 0, 0, 0, 0, 0);
}

static void strict_end(void) {
    fflush(stdout);
    prctl(PR_SET_SECCOMP, SECCOMP_MODE_STRICT);
    bare(SYS_exit, 5, 0, 0, 0, 0, 0);
}

static void wrong(void) {
    struct sock_filter end[] = { LOAD(nr) };
    struct sock_filter far[] = { BPF_STMT(BPF_LD | BPF_W | BPF_ABS, sizeof(struct seccomp_data)), SAY(SECCOMP_RET_ALLOW) };
    struct sock_filter half[] = { BPF_STMT(BPF_LD | BPF_W | BPF_ABS, 2), SAY(SECCOMP_RET_ALLOW) };
    printf("  without an end %ld, too far %ld, in between %ld, none %ld\n", filter(end, 1, 0), filter(far, 2, 0), filter(half, 2, 0), filter(end, 0, 0));
    for (unsigned what = SECCOMP_RET_KILL_PROCESS, i = 0; i < 8; i++) {
        static const unsigned all[] = { SECCOMP_RET_KILL_PROCESS, SECCOMP_RET_KILL_THREAD, SECCOMP_RET_TRAP, SECCOMP_RET_ERRNO, SECCOMP_RET_TRACE, SECCOMP_RET_LOG, SECCOMP_RET_ALLOW, 0x12340000 };
        what = all[i];
        printf("%s %#x %ld", i ? "," : "  known:", what, bare(SYS_seccomp, SECCOMP_GET_ACTION_AVAIL, 0, (long)&what, 0, 0, 0));
    }
    printf("\n");
}

int main(void) {
    setvbuf(stdout, 0, _IOLBF, 0);
    in_child("numbers", numbers);
    in_child("arguments", arguments);
    in_child("where it is", where_it_is);
    in_child("a signal for the program", traps);
    in_child("a signal that it does not know", trapped);
    in_child("the end", kills);
    in_child("a debugger that is not there", nobody_asked);
    in_child("several", several);
    in_child("only the simplest calls", strict);
    in_child("and its end", strict_end);
    in_child("what is not allowed", wrong);
    printf("the end\n");
    return 0;
}
