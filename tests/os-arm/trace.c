/* trace.c: a program that looks into others with ptrace, on 64-bit ARM. What it prints
 * does not depend on where anything is in memory, and is the same on Linux: trace.expected
 * is from there. */
#define _GNU_SOURCE
#include <asm/ptrace.h>
#include <elf.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#include <pthread.h>
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/prctl.h>
#include <sys/ptrace.h>
#include <sys/syscall.h>
#include <sys/uio.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#ifndef NT_ARM_SYSTEM_CALL
#define NT_ARM_SYSTEM_CALL 0x404
#endif

extern char steps[], steps_call[], steps_end[], brk_here[], load_here[], store_here[], nap_call[], loop_here[];
asm(".text\n.balign 8\n.globl steps, steps_call, steps_end, brk_here, load_here, store_here, nap_call, loop_here\n"
    "steps:      mov x0, #40\n"
    "            add x0, x0, #2\n"
    "            mov x8, #172\n"                    /* getpid */
    "steps_call: svc #0\n"
    "            mov x0, #0\n"
    "            cbz x0, 1f\n"
    "            nop\n"
    "1:          mov x0, #7777\n"
    "steps_end:  ret\n"
    ".globl three\nthree:\n"
    "brk_here:   brk #0\n"
    "            mov x0, #3\n"
    "            ret\n"
    ".globl touch\ntouch:\n"
    "load_here:  ldr w1, [x0]\n"
    "            add w1, w1, #1\n"
    "store_here: str w1, [x0]\n"
    "            mov x0, x1\n"
    "            ret\n"
    ".globl nap\nnap:\n"                            /* nanosleep(x0, x1) */
    "            mov x8, #101\n"
    "nap_call:   svc #0\n"
    "            ret\n"
    ".globl loop_\nloop_:\n"
    "loop_here:  ldr w1, [x0]\n"
    "            cbz w1, loop_here\n"
    "            ret\n");
long three(void), touch(int *), nap(struct timespec *, struct timespec *), loop_(volatile int *);
long run_steps(void) asm("steps");

static int *shared;                     /* a page that children see too */
static pid_t child;
static struct user_pt_regs regs;
static int cell[8] = { 5, 6, 7, 8 };

#define TRY(call) ({ long r_ = (call); r_ < 0 ? -(long)errno : r_; })

static long set(int what, int type, void *at, size_t n) {
    struct iovec v = { at, n };
    long r = TRY(ptrace(what, child, (void *)(long)type, &v));
    return r < 0 ? r : (long)v.iov_len;
}
static long get_regs(void) { return set(PTRACE_GETREGSET, NT_PRSTATUS, &regs, sizeof regs); }
static long put_regs(void) { return set(PTRACE_SETREGSET, NT_PRSTATUS, &regs, sizeof regs); }
static int number(void) {
    int n = -99;
    set(PTRACE_GETREGSET, NT_ARM_SYSTEM_CALL, &n, 4);
    return n;
}

/* Where an address of our code is. */
static const char *place(uint64_t at) {
    static char text[8][60];
    static int i;
    char *t = text[i++ & 7];
    static const struct { const char *name; char *at; } known[] = {
        { "steps", steps }, { "brk", brk_here }, { "touch", load_here }, { "nap", nap_call }, { "loop", loop_here },
    };
    for (int k = 0; k < 5; k++)
        if (at >= (uint64_t)known[k].at - 8 && at < (uint64_t)known[k].at + 48) {
            long d = (long)(at - (uint64_t)known[k].at);
            /* the nearest one in front */
            if (d < 0 && k > 0 && at >= (uint64_t)known[k - 1].at && at < (uint64_t)known[k - 1].at + 20 && k != 3) continue;
            if (k + 1 < 5 && at >= (uint64_t)known[k + 1].at) continue;
            snprintf(t, 60, "%s%+ld", known[k].name, d);
            return t;
        }
    return "elsewhere";
}

/* Wait for the child and say how it stands. */
static int heard(const char *name) {
    int how;
    pid_t p = waitpid(child, &how, __WALL);
    printf("%s: ", name);
    if (p != child) { printf("nothing, %d\n", errno); return -1; }
    if (WIFEXITED(how)) printf("ended with %d\n", WEXITSTATUS(how));
    else if (WIFSIGNALED(how)) printf("ended by signal %d\n", WTERMSIG(how));
    else {
        siginfo_t info;
        long r = TRY(ptrace(PTRACE_GETSIGINFO, child, 0, &info));
        printf("stands, %#x", how >> 8);
        if (r == 0) {
            printf(", signal %d, code %d", info.si_signo, info.si_code);
            if (info.si_signo == SIGTRAP && info.si_code > 0 && info.si_code < 0x80 && (how >> 8) == SIGTRAP) printf(", at %s%s", place((uint64_t)info.si_addr), (int *)info.si_addr >= cell && (int *)info.si_addr < cell + 8 ? " in cell" : "");
        } else printf(", no siginfo, %ld", r);
        printf("\n");
    }
    fflush(stdout);
    return how;
}
static long go(int how, long sig) { return TRY(ptrace(how, child, 0, sig)); }

static void begin(void (*f)(void)) {
    fflush(stdout);
    child = fork();
    if (child == 0) {
        ptrace(PTRACE_TRACEME, 0, 0, 0);
        raise(SIGSTOP);
        f();
        _exit(9);
    }
    heard("begins");
    TRY(ptrace(PTRACE_SETOPTIONS, child, 0, PTRACE_O_TRACESYSGOOD | PTRACE_O_EXITKILL));
}
static void finish(void) {
    kill(child, SIGKILL);
    waitpid(child, NULL, __WALL);
}

static void info_of_call(void) {
    struct __ptrace_syscall_info i;
    memset(&i, 0x55, sizeof i);
    long r = TRY(ptrace(PTRACE_GET_SYSCALL_INFO, child, sizeof i, &i));
    printf("  info: %ld bytes, op %d, arch %#x, pc %s, sp %s", r, i.op, i.arch, place(i.instruction_pointer), i.stack_pointer == regs.sp ? "right" : "wrong");
    if (i.op == PTRACE_SYSCALL_INFO_ENTRY || i.op == PTRACE_SYSCALL_INFO_SECCOMP) {
        printf(", call %lld (%lld", (long long)i.entry.nr, (long long)i.entry.args[0]);
        for (int k = 1; k < 6; k++) printf(" %lld", (long long)i.entry.args[k]);
        printf(")");
        if (i.op == PTRACE_SYSCALL_INFO_SECCOMP) printf(", says %d", i.seccomp.ret_data);
    }
    if (i.op == PTRACE_SYSCALL_INFO_EXIT) printf(", result %lld, error %d", (long long)i.exit.rval, i.exit.is_error);
    printf("\n");
}

static void show(const char *name) {
    get_regs();
    printf("%s: x0 %lld, x1 %lld, x7 %lld, x8 %lld, call %d\n", name, (long long)regs.regs[0], (long long)regs.regs[1], (long long)regs.regs[7], (long long)regs.regs[8], number());
}

/* === System calls ======================================================== */

static long call7(long nr, long a, long b, long c, long d, long e, long f, long g) {
    register long x8 asm("x8") = nr, x0 asm("x0") = a, x1 asm("x1") = b, x2 asm("x2") = c, x3 asm("x3") = d, x4 asm("x4") = e, x5 asm("x5") = f, x7 asm("x7") = g;
    asm volatile("svc #0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2), "r"(x3), "r"(x4), "r"(x5), "r"(x7) : "memory", "cc");
    return x7 == g ? x0 : -7777;
}
static void many_calls(void) {
    shared[0] = call7(SYS_lseek, 1000, 12, 2, 13, 14, 15, 77);          /* no such file */
    shared[1] = call7(SYS_getpriority, 0, 0, 2, 3, 4, 5, 77);           /* made to something else */
    shared[2] = call7(SYS_getpriority, 0, 0, 2, 3, 4, 5, 77);           /* not made at all */
    shared[3] = call7(SYS_dup, 1000, 1, 2, 3, 4, 5, 77);                /* with another argument */
    shared[4] = call7(SYS_getpriority, 0, 0, 2, 3, 4, 5, 77);           /* with another result */
    shared[5] = call7(290, 1, 2, 3, 4, 5, 6, 77);                       /* a number that has a call */
    shared[6] = call7(400, 11, 2, 3, 4, 5, 6, 77);                      /* and numbers that have none */
    shared[7] = call7(5000, 12, 2, 3, 4, 5, 6, 77);
    shared[8] = call7(-1, 13, 2, 3, 4, 5, 6, 77);
    _exit(3);
}

static void test_calls(void) {
    puts("--- system calls");
    begin(many_calls);
    /* the first ones are the end of raise */
    int how, i = 0, n = 0;
    for (; n < 60; n++) {
        go(PTRACE_SYSCALL, 0);
        waitpid(child, &how, __WALL);
        get_regs();
        if (WIFSTOPPED(how) && number() == SYS_lseek) break;
    }
    printf("found: %d\n", n < 60);
    static const char *names[] = { "lseek", "another call", "no call", "another argument", "another result", "io_uring", "400", "5000", "-1" };
    for (i = 0; i < 9; i++) {
        if (i > 0) { go(PTRACE_SYSCALL, 0); heard(names[i]); }
        show("  begins");
        info_of_call();
        int other = -5;
        if (i == 1) other = SYS_getppid;
        if (i == 2) { other = -1; regs.regs[0] = 1234; }
        if (i == 3) regs.regs[0] = 1;
        if (i == 1 || i == 2) printf("  a new number: %ld\n", set(PTRACE_SETREGSET, NT_ARM_SYSTEM_CALL, &other, 4));
        if (i == 2 || i == 3) printf("  new registers: %ld\n", put_regs());
        if (i == 1) { get_regs(); regs.regs[7] = 88; put_regs(); printf("  now call %d\n", number()); }
        go(PTRACE_SYSCALL, 0);
        heard("  ends");
        get_regs();
        if (i == 1) { printf("  its parent: %d\n", regs.regs[0] == (uint64_t)getpid()); regs.regs[0] = 1; put_regs(); }
        if (i == 3) { printf("  a file: %d\n", (long)regs.regs[0] >= 3); regs.regs[0] = 4; put_regs(); }
        if (i == 4) { regs.regs[0] = 4321; put_regs(); }
        show("  has ended");
        info_of_call();
    }
    go(PTRACE_CONT, 0);
    heard("its end");
    for (i = 0; i < 9; i++) printf(" %d", shared[i]);
    puts("");
}

/* === One instruction after the other ===================================== */

static void one_run(void) { _exit((int)run_steps()); }

static void test_steps(void) {
    puts("--- steps");
    begin(one_run);
    get_regs();
    /* a breakpoint at the beginning */
    long was = ptrace(PTRACE_PEEKTEXT, child, steps, 0);
    printf("a breakpoint: %ld\n", TRY(ptrace(PTRACE_POKETEXT, child, steps, (was & ~0xFFFFFFFFL) | 0xd4200000)));
    go(PTRACE_CONT, 0);
    heard("comes there");
    get_regs();
    printf("pc: %s\n", place(regs.pc));
    ptrace(PTRACE_POKETEXT, child, steps, was);
    for (int i = 0; i < 8; i++) {
        go(PTRACE_SINGLESTEP, 0);
        int how = heard("step");
        if (!WIFSTOPPED(how)) return;
        get_regs();
        printf("  pc %s, x0 %s%lld, call %d, pstate %#llx\n", place(regs.pc), regs.regs[0] == (uint64_t)child ? "pid " : "", regs.regs[0] == (uint64_t)child ? 0 : (long long)regs.regs[0], number(), (long long)regs.pstate);
        if (regs.pc == (uint64_t)steps_call + 4) {
            /* Linux says twice that it has made the call. */
            go(PTRACE_SINGLESTEP, 0);
            waitpid(child, &how, __WALL);
            get_regs();
            printf("  and then pc %s\n", regs.pc == (uint64_t)steps_call + 4 || regs.pc == (uint64_t)steps_call + 8 ? "goes on" : place(regs.pc));
            if (regs.pc == (uint64_t)steps_call + 4) { go(PTRACE_SINGLESTEP, 0); waitpid(child, &how, __WALL); }
        }
    }
    go(PTRACE_CONT, 0);
    heard("its end");
}

/* === Breakpoints, and those of the processor ============================= */

static void with_break(void) { shared[0] = (int)three(); shared[1] = (int)touch(&cell[1]); shared[2] = (int)touch(&cell[2]); _exit(4); }

static void test_breaks(void) {
    puts("--- breakpoints");
    struct user_hwdebug_state hw;
    begin(with_break);
    for (int type = NT_ARM_HW_BREAK; type <= NT_ARM_HW_WATCH; type++) {
        memset(&hw, 0xFF, sizeof hw);
        long r = set(PTRACE_GETREGSET, type, &hw, sizeof hw);
        int some = 0;
        for (int i = 0; i < 16; i++) some |= hw.dbg_regs[i].addr != 0 || hw.dbg_regs[i].ctrl != 0;
        printf("kind %#x: %ld bytes, %d of version %d, something is in them: %d\n", type, r, hw.dbg_info & 255, hw.dbg_info >> 8, some);
    }
    go(PTRACE_CONT, 0);
    heard("its own breakpoint");
    get_regs();
    printf("pc: %s\n", place(regs.pc));
    regs.pc += 4;
    put_regs();

    size_t one = offsetof(struct user_hwdebug_state, dbg_regs[1]), two = offsetof(struct user_hwdebug_state, dbg_regs[2]);
    memset(&hw, 0, sizeof hw);
    hw.dbg_regs[0].addr = (uint64_t)load_here;
    hw.dbg_regs[0].ctrl = 0x1E5;
    printf("a breakpoint of the processor: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_BREAK, &hw, one));
    memset(&hw, 0xFF, sizeof hw);
    set(PTRACE_GETREGSET, NT_ARM_HW_BREAK, &hw, sizeof hw);
    printf("  now: %s, %#x\n", place(hw.dbg_regs[0].addr), hw.dbg_regs[0].ctrl);
    go(PTRACE_CONT, 0);
    heard("comes there");
    get_regs();
    printf("pc: %s\n", place(regs.pc));
    go(PTRACE_CONT, 0);
    heard("goes on, and is still there");
    memset(&hw, 0, sizeof hw);
    printf("none: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_BREAK, &hw, one));
    set(PTRACE_GETREGSET, NT_ARM_HW_BREAK, &hw, sizeof hw);
    printf("  now: %#llx, %#x\n", (long long)hw.dbg_regs[0].addr, hw.dbg_regs[0].ctrl);

    memset(&hw, 0, sizeof hw);
    hw.dbg_regs[0].addr = (uint64_t)&cell[1] & ~7UL;
    hw.dbg_regs[0].ctrl = 0xF << 9 | 2 << 3 | 5;                /* the upper 4 bytes, writing */
    hw.dbg_regs[1].addr = (uint64_t)&cell[2];
    hw.dbg_regs[1].ctrl = 0xF << 5 | 1 << 3 | 5;                /* reading */
    printf("watchpoints: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_WATCH, &hw, two));
    memset(&hw, 0, sizeof hw);
    set(PTRACE_GETREGSET, NT_ARM_HW_WATCH, &hw, sizeof hw);
    printf("  now: %d %#x, %d %#x\n", (int)(hw.dbg_regs[0].addr - (uint64_t)cell), hw.dbg_regs[0].ctrl, (int)(hw.dbg_regs[1].addr - (uint64_t)cell), hw.dbg_regs[1].ctrl);
    go(PTRACE_CONT, 0);
    heard("writes");
    get_regs();
    printf("pc: %s, before it has: %ld\n", place(regs.pc), (long)(ptrace(PTRACE_PEEKDATA, child, &cell[1], 0) & 0xFFFFFFFF));
    hw.dbg_regs[0].ctrl = 0;
    printf("only the second: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_WATCH, &hw, two));
    go(PTRACE_CONT, 0);
    heard("reads");
    get_regs();
    printf("pc: %s\n", place(regs.pc));

    /* What is refused. */
    hw.dbg_regs[1].ctrl = 0xF << 5 | 0 << 3 | 5;
    printf("a watchpoint for running: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_WATCH, &hw, two));
    hw.dbg_regs[1].ctrl = 0x5 << 5 | 1 << 3 | 5;
    printf("one with a hole: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_WATCH, &hw, two));
    hw.dbg_regs[1].ctrl = 0xFF << 5 | 1 << 3 | 5;
    hw.dbg_regs[1].addr |= 4;
    printf("one too long: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_WATCH, &hw, two));
    hw.dbg_regs[1].ctrl = 0xF << 5 | 1 << 3 | 5;
    hw.dbg_regs[1].addr = 0xFFFF800000000000;
    printf("one for the kernel: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_WATCH, &hw, two));
    memset(&hw, 0, sizeof hw);
    printf("none: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_WATCH, &hw, two));
    for (int i = 0; i < 16; i++) { hw.dbg_regs[i].addr = 0x1000; hw.dbg_regs[i].ctrl = 0x1E5; }
    printf("more than there are: %ld\n", set(PTRACE_SETREGSET, NT_ARM_HW_BREAK, &hw, sizeof hw));
    go(PTRACE_CONT, 0);
    heard("its end");
    printf("results: %d %d %d\n", shared[0], shared[1], shared[2]);
}

/* === Registers =========================================================== */

static void with_fp(void) {
    static uint64_t q[64] __attribute__((aligned(16)));
    for (int i = 0; i < 64; i++) q[i] = 0x1111111111111111ull * (i % 16) + i;
    uint64_t tls, fpsr = 0;
    asm volatile("ldp q0, q1, [%0]\n ldp q2, q3, [%0, #32]\n ldp q30, q31, [%0, #480]\n msr fpcr, %1\n brk #0\n"
                 "stp q0, q1, [%0]\n str q31, [%0, #496]\n mrs %1, fpcr\n mrs %2, tpidr_el0"
                 : : "r"(q), "r"(0x01000000L), "r"(0L) : "v0", "v1", "v2", "v3", "v30", "v31", "memory");
    asm volatile("mrs %0, tpidr_el0\n mrs %1, fpcr" : "=r"(tls), "=r"(fpsr));
    shared[0] = q[0] == 0xAAAA, shared[1] = q[3] == 0xBBBB, shared[2] = q[63] == 0x1111111111111111ull * 15 + 63;
    shared[3] = tls == 0x123450, shared[4] = fpsr == 0;
    syscall(SYS_exit_group, 5);
}

static void test_registers(void) {
    puts("--- registers");
    struct user_fpsimd_state fp;
    uint64_t tls[3] = { 1, 1, 1 };
    begin(with_fp);
    go(PTRACE_CONT, 0);
    heard("has its fractions");
    memset(&fp, 0xEE, sizeof fp);
    printf("size: %ld of %zu\n", set(PTRACE_GETREGSET, NT_PRFPREG, &fp, 1000), sizeof fp);
    for (int i = 0; i < 32; i += i == 3 ? 27 : 1) printf("  q%d %016llx%016llx\n", i, (long long)(fp.vregs[i] >> 64), (long long)fp.vregs[i]);
    printf("  fpsr %#x, fpcr %#x, %#x\n", fp.fpsr, fp.fpcr, fp.__reserved[0] | fp.__reserved[1]);
    fp.vregs[0] = 0xAAAA;
    fp.vregs[1] = (__uint128_t)0xBBBB << 64;
    fp.vregs[31] = 0;
    fp.fpcr = 0;
    printf("the first two: %ld\n", set(PTRACE_SETREGSET, NT_PRFPREG, &fp, 32));
    fp.vregs[0] = fp.vregs[1] = 0;
    set(PTRACE_GETREGSET, NT_PRFPREG, &fp, sizeof fp);
    printf("  fpcr is still %#x, q0 %#llx\n", fp.fpcr, (long long)fp.vregs[0]);
    fp.fpcr = 0;
    printf("all: %ld\n", set(PTRACE_SETREGSET, NT_PRFPREG, &fp, sizeof fp));
    printf("the thread's register: %ld, there is something %d, %lld %lld\n", set(PTRACE_GETREGSET, NT_ARM_TLS, tls, sizeof tls), tls[0] > 4096, (long long)tls[1], (long long)tls[2]);
    get_regs();
    printf("lengths: %ld %ld %ld %ld\n", set(PTRACE_GETREGSET, NT_PRSTATUS, &fp, 1000), set(PTRACE_GETREGSET, NT_PRSTATUS, &fp, 16), set(PTRACE_GETREGSET, NT_PRSTATUS, &fp, 12), set(PTRACE_GETREGSET, NT_PRSTATUS, &fp, 0));
    printf("lengths of others: %ld %ld %ld %ld\n", set(PTRACE_GETREGSET, NT_PRFPREG, &fp, 20), set(PTRACE_GETREGSET, NT_PRFPREG, &fp, 21), set(PTRACE_GETREGSET, NT_ARM_TLS, tls, 4), set(PTRACE_GETREGSET, NT_ARM_TLS, tls, 8));
    printf("kinds that are not there: %ld %ld\n", set(PTRACE_GETREGSET, NT_X86_XSTATE, &fp, 64), set(PTRACE_GETREGSET, NT_ARM_VFP, &fp, 64));
    regs.pc += 4;
    struct user_pt_regs good = regs;
    regs.pstate = 0x3C5;
    printf("a kernel's pstate: %ld\n", put_regs());
    regs = good;
    regs.pstate = 0x90000000;
    printf("another pstate: %ld\n", put_regs());
    get_regs();
    printf("  now %#llx\n", (long long)regs.pstate);
    good.regs[20] = good.regs[20];
    regs = good;
    printf("the first ones only: %ld\n", set(PTRACE_SETREGSET, NT_PRSTATUS, &regs, 8 * 8));
    put_regs();
    printf("requests that x86-64 has: %ld %ld %ld %ld %ld\n", TRY(ptrace(PTRACE_PEEKUSER, child, 0, 0)), TRY(ptrace(PTRACE_POKEUSER, child, 0, 0)),
           TRY(ptrace(12, child, 0, &regs)), TRY(ptrace(14, child, 0, &regs)), TRY(ptrace(21, child, 0, 1)));
    tls[0] = 0x123450;
    printf("another register of the thread: %ld\n", set(PTRACE_SETREGSET, NT_ARM_TLS, tls, 8));
    go(PTRACE_CONT, 0);
    heard("its end");
    printf("results: %d %d %d %d %d\n", shared[0], shared[1], shared[2], shared[3], shared[4]);

    puts("a program sent to where the kernel is");
    begin(with_fp);
    go(PTRACE_CONT, 0);
    heard("stands");
    get_regs();
    regs.pc = 0xFFFF800000001000;
    printf("new registers: %ld\n", put_regs());
    go(PTRACE_CONT, 0);
    heard("goes on");
    go(PTRACE_CONT, SIGSEGV);
    heard("its end");
}

/* === Signals in the middle of a call ===================================== */

static volatile int handled;
static void handler(int sig) { handled += sig; }
static void sleeper(int flags) {
    struct sigaction a = { .sa_handler = handler, .sa_flags = flags };
    sigaction(SIGUSR1, &a, NULL);
    struct timespec t = { 0, 300 * 1000 * 1000 }, left = { 77, 0 };
    shared[0] = 1;
    shared[1] = (int)nap(&t, &left);
    shared[2] = handled;
    _exit(6);
}
static void sleeps(void) { sleeper(0); }
static int tube[2];
static void reads(int flags) {
    struct sigaction a = { .sa_handler = handler, .sa_flags = flags };
    char c = 0;
    sigaction(SIGUSR1, &a, NULL);
    shared[0] = 1;
    shared[1] = (int)call7(SYS_read, tube[0], (long)&c, 1, 0, 0, 0, 77);
    shared[2] = handled + c;
    _exit(6);
}
static void reads_again(void) { reads(SA_RESTART); }
static void reads_once(void) { reads(0); }

static void wait_asleep(void) {
    struct timespec t = { 0, 1000 * 1000 };
    while (!shared[0]) nanosleep(&t, NULL);
    t.tv_nsec = 50 * 1000 * 1000;
    nanosleep(&t, NULL);
}

static void test_cut(void) {
    puts("--- a signal in the middle of a call");
    static void (*const which[])(void) = { sleeps, sleeps, reads_again, reads_once, reads_again, sleeps, reads_once };
    for (int i = 0; i < 7; i++) {
        memset(shared, 0, 64);
        if (pipe(tube) != 0) exit(1);
        begin(which[i]);
        go(PTRACE_CONT, 0);
        wait_asleep();
        kill(child, i == 4 ? SIGWINCH : SIGUSR1);
        printf("case %d, ", i);
        heard("asleep");
        get_regs();
        uint32_t code = (uint32_t)ptrace(PTRACE_PEEKTEXT, child, (void *)regs.pc, 0);
        printf("  pc %s, in front of a call %d, x0 is its first argument %d, x8 %lld, call %d\n", place(regs.pc), code == 0xd4000001, which[i] == sleeps ? regs.regs[0] > 4096 : regs.regs[0] == (uint64_t)tube[0], (long long)regs.regs[8], number());
        if (i == 5 || i == 6) {
            /* The program is to do something else first, as when somebody calls a proc of it. */
            struct user_pt_regs was = regs;
            regs.pc = (uint64_t)steps;
            regs.regs[30] = (uint64_t)brk_here;
            put_regs();
            go(PTRACE_CONT, 0);
            heard("  has done something else");
            get_regs();
            printf("  pc %s, x0 %lld\n", place(regs.pc), (long long)regs.regs[0]);
            regs = was;
            put_regs();
        }
        go(PTRACE_SYSCALL, i == 1 ? 0 : i == 4 ? SIGWINCH : SIGUSR1);
        heard("  goes on");
        get_regs();
        int next = number();
        /* Linux has a call of its own for going on with a sleep. */
        if (next == SYS_restart_syscall) next = SYS_nanosleep;
        printf("  next: call %d, x0 %lld\n", next, regs.regs[0] > 4096 || next == SYS_read ? -1 : (long long)regs.regs[0]);
        if (which[i] == reads_again || i == 6) { if (write(tube[1], "\1", 1) != 1) exit(1); }
        go(PTRACE_CONT, 0);
        heard("  its end");
        printf("  results: %d %d\n", shared[1], shared[2]);
        close(tube[0]);
        close(tube[1]);
    }

    puts("a step into a handler");
    memset(shared, 0, 64);
    begin(sleeps);
    go(PTRACE_CONT, 0);
    wait_asleep();
    kill(child, SIGUSR1);
    heard("asleep");
    go(PTRACE_SINGLESTEP, SIGUSR1);
    heard("a step");
    get_regs();
    printf("in the handler: %d, x0 %lld, comes back to the kernel's page %d\n", regs.pc == (uint64_t)handler, (long long)regs.regs[0], regs.regs[30] % 4096 < 4096);
    go(PTRACE_CONT, 0);
    heard("its end");
    printf("results: %d %d\n", shared[1], shared[2]);

    puts("a step out of a call that a signal has cut short");
    memset(shared, 0, 64);
    begin(sleeps);
    go(PTRACE_CONT, 0);
    wait_asleep();
    kill(child, SIGWINCH);
    heard("asleep");
    go(PTRACE_SINGLESTEP, 0);
    heard("a step");
    get_regs();
    printf("pc: %s, x0 %lld\n", place(regs.pc), (long long)regs.regs[0]);
    go(PTRACE_CONT, 0);
    heard("its end");
}

/* === Filters that ask ==================================================== */

static void with_filter(void) {
    struct sock_filter code[] = {
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, 0),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, SYS_getppid, 0, 1),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_TRACE | 55),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, SYS_getpgid, 0, 1),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | 66),
        BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
    };
    struct sock_fprog all = { 6, code };
    prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0);
    if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &all) != 0) _exit(1);
    for (int i = 0; i < 4; i++) shared[i] = (int)call7(SYS_getppid, 1000 + i, 1, 2, 3, 4, 5, 77);
    _exit(7);
}

static void test_filter(void) {
    puts("--- filters that ask");
    memset(shared, 0, 64);
    begin(with_filter);
    TRY(ptrace(PTRACE_SETOPTIONS, child, 0, PTRACE_O_TRACESYSGOOD | PTRACE_O_EXITKILL | PTRACE_O_TRACESECCOMP));
    for (int i = 0; i < 4; i++) {
        go(PTRACE_CONT, 0);
        heard("asks");
        unsigned long says = 0;
        ptrace(PTRACE_GETEVENTMSG, child, 0, &says);
        printf("  says %lu\n", says);
        show("  it stands");
        info_of_call();
        int other = i == 1 ? -1 : i == 2 ? SYS_getpgid : SYS_dup;
        if (i == 1) { regs.regs[0] = -5; put_regs(); }
        if (i > 0) set(PTRACE_SETREGSET, NT_ARM_SYSTEM_CALL, &other, 4);
        if (i == 3) { get_regs(); regs.regs[0] = 1; put_regs(); }
    }
    go(PTRACE_CONT, 0);
    heard("its end");
    printf("results: %d %d %d %d\n", shared[0] == getpid(), shared[1], shared[2], shared[3] > 2);
}

/* === Children, other programs, threads =================================== */

static void *thread(void *arg) { shared[4] = (int)(long)arg; return NULL; }
static void has_children(void) {
    pid_t p = fork();
    if (p == 0) _exit(33);
    waitpid(p, NULL, 0);
    pthread_t t;
    pthread_create(&t, NULL, thread, (void *)44L);
    pthread_join(t, NULL);
    char *args[] = { "/proc/self/exe", "other", NULL };
    execv(args[0], args);
    _exit(8);
}

static void test_children(void) {
    puts("--- children, threads, other programs");
    memset(shared, 0, 64);
    begin(has_children);
    TRY(ptrace(PTRACE_SETOPTIONS, child, 0, PTRACE_O_TRACESYSGOOD | PTRACE_O_EXITKILL | PTRACE_O_TRACEFORK | PTRACE_O_TRACECLONE | PTRACE_O_TRACEEXEC | PTRACE_O_TRACEEXIT));
    pid_t first = child;
    for (int i = 0; i < 2; i++) {
        go(PTRACE_CONT, 0);
        heard(i == 0 ? "a child" : "a thread");
        unsigned long other = 0;
        ptrace(PTRACE_GETEVENTMSG, child, 0, &other);
        if (i == 0) printf("  call %d\n", number());         /* a thread: clone or clone3 */
        child = (pid_t)other;
        heard("  that one");
        get_regs();
        printf("  x0 %lld, call %d\n", (long long)regs.regs[0], number());
        go(PTRACE_CONT, 0);
        heard("  ends");
        go(PTRACE_CONT, 0);
        heard("  its end");
        child = first;
        if (i == 0) { go(PTRACE_CONT, 0); heard("SIGCHLD"); }
    }
    go(PTRACE_CONT, 0);
    heard("another program");
    get_regs();
    int zero = 1;
    for (int i = 1; i < 31; i++) zero &= regs.regs[i] == 0;
    printf("  x0 %lld, the others are 0: %d, call %d, its stack %d\n", (long long)regs.regs[0], zero, number(), (int)(regs.sp & 15));
    go(PTRACE_CONT, 0);
    heard("ends");
    go(PTRACE_CONT, 0);
    heard("its end");
}

/* === One that runs already =============================================== */

static void runs(void) {
    int n = (int)loop_((volatile int *)shared + 8);
    (void)n;
    _exit(12);
}

static void test_seize(void) {
    puts("--- one that runs already");
    memset(shared, 0, 64);
    fflush(stdout);
    child = fork();
    if (child == 0) { shared[0] = 1; runs(); }
    wait_asleep();
    printf("seize: %ld\n", TRY(ptrace(PTRACE_SEIZE, child, 0, PTRACE_O_TRACESYSGOOD)));
    printf("interrupt: %ld\n", TRY(ptrace(PTRACE_INTERRUPT, child, 0, 0)));
    heard("stands");
    get_regs();
    printf("in its loop: %d, call %d\n", regs.pc >= (uint64_t)loop_here && regs.pc <= (uint64_t)loop_here + 4, number());
    if (regs.pc != (uint64_t)loop_here) {       /* it was between the two: to the first one */
        int how;
        go(PTRACE_SINGLESTEP, 0);
        waitpid(child, &how, 0);
        get_regs();
    }
    uint64_t was = regs.pc;
    go(PTRACE_SINGLESTEP, 0);
    heard("a step");
    go(PTRACE_SINGLESTEP, 0);
    heard("a step");
    get_regs();
    printf("where it was: %d\n", regs.pc == was);
    kill(child, SIGSTOP);
    go(PTRACE_CONT, 0);
    heard("SIGSTOP");
    go(PTRACE_CONT, SIGSTOP);
    heard("all of it stands");
    printf("listen: %ld\n", TRY(ptrace(PTRACE_LISTEN, child, 0, 0)));
    kill(child, SIGCONT);
    heard("SIGCONT");
    go(PTRACE_CONT, 0);
    heard("the signal itself");
    printf("detach: %ld\n", TRY(ptrace(PTRACE_DETACH, child, 0, 0)));
    shared[8] = 1;
    heard("its end");

    puts("one that is stepped through all the time");
    memset(shared, 0, 64);
    begin(runs);
    int how = 0, n = 0;
    shared[8] = 1;
    while (n < 5000) {
        go(PTRACE_SINGLESTEP, 0);
        waitpid(child, &how, 0);
        if (!WIFSTOPPED(how) || WSTOPSIG(how) != SIGTRAP) break;
        n++;
    }
    printf("ended with %d, after some steps: %d\n", WEXITSTATUS(how), n > 20);
}

int main(int argc, char **argv) {
    if (argc > 1) return 21;
    setvbuf(stdout, NULL, _IONBF, 0);
    shared = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    test_calls();
    test_steps();
    test_breaks();
    test_registers();
    test_cut();
    test_filter();
    test_children();
    test_seize();
    puts("the end");
    (void)finish;
    return 0;
}
