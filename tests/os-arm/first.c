/* first.c: what tests/os-arm.sh asks of the kernel before all else, as a C
 * program: the C library, what a processor has of its own (signals, faults, the
 * registers for fractions, code that was just written), and threads. It prints a
 * line for each, "ok" or "FAIL". The same runs on Linux. */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <pthread.h>
#include <sched.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/epoll.h>
#include <sys/mman.h>
#include <sys/rseq.h>
#include <sys/sem.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/time.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static volatile int got;
static volatile double keep;
static int *volatile nowhere = (int *)8;

static void is(const char *what, int right) {
    printf("%s %s\n", right ? "ok  " : "FAIL", what);
    fflush(stdout);
}

/* It uses the registers for fractions, which are the program's again after it. */
static void on(int sig, siginfo_t *info, void *context) {
    (void)info, (void)context;
    double x = 1;
    for (int i = 0; i < 50; i++) x *= 1.5;
    keep = x;
    got = sig;
}

static void handle(int sig, int flags) {
    struct sigaction a = { .sa_sigaction = on, .sa_flags = SA_SIGINFO | flags };
    sigaction(sig, &a, 0);
}

static void *count(void *from) {
    static __thread int mine;
    for (int i = 0; i < 100000; i++) mine++;
    return (void *)(mine + (long)from);
}

/* How a program ends that does this. */
enum { LEAVES, FAULTS, NO_INSTRUCTION, FAULTS_AGAIN_AND_AGAIN };

static int ended(int how) {
    int status = -1;
    pid_t p = fork();
    if (p == 0) {
        if (how == LEAVES) _exit(42);
        if (how != FAULTS_AGAIN_AND_AGAIN) signal(SIGSEGV, SIG_DFL);
        if (how == NO_INSTRUCTION) __asm__ volatile(".inst 0");
        *nowhere = 1;
        _exit(0);
    }
    if (how == FAULTS_AGAIN_AND_AGAIN) {
        usleep(50000);
        kill(p, SIGKILL);
    }
    waitpid(p, &status, 0);
    return status;
}

static void files(void) {
    struct stat st;
    int fd = open("x", O_RDWR | O_CREAT | O_TRUNC, 0640);
    is("a file is made", fd >= 0 && write(fd, "hello", 5) == 5);
    is("fstat", fstat(fd, &st) == 0 && st.st_size == 5 && (st.st_mode & 0777) == 0640 && st.st_nlink == 1);
    close(fd);
    is("stat", stat("x", &st) == 0 && st.st_size == 5 && S_ISREG(st.st_mode) && st.st_blksize == 4096);
    is("O_DIRECTORY", open("x", O_RDONLY | O_DIRECTORY) < 0 && errno == ENOTDIR && open(".", O_RDONLY | O_DIRECTORY) >= 0);
    is("O_NOFOLLOW", symlink("x", "l") == 0 && open("l", O_RDONLY | O_NOFOLLOW) < 0 && errno == ELOOP);
}

static void signals(void) {
    handle(SIGUSR1, 0);
    handle(SIGSEGV, 0);
    register double d8 __asm__("d8") = 3.25;
    __asm__ volatile("" : "+w"(d8));
    raise(SIGUSR1);
    __asm__ volatile("" : "+w"(d8));
    is("a handler runs", got == SIGUSR1);
    is("and leaves the registers as they were", d8 == 3.25);

    int status = ended(LEAVES);
    is("a program ends", WIFEXITED(status) && WEXITSTATUS(status) == 42);
    is("one that faults ends by that", WTERMSIG(ended(FAULTS)) == SIGSEGV);
    is("one with something that is no instruction too", WTERMSIG(ended(NO_INSTRUCTION)) == SIGILL);
    is("one that faults for ever can be ended", WTERMSIG(ended(FAULTS_AGAIN_AND_AGAIN)) == SIGKILL);

    /* A read that a signal interrupts goes on. */
    int ends[2];
    char c = 0;
    handle(SIGUSR1, SA_RESTART);
    got = 0;
    if (pipe(ends) != 0) return;
    pid_t p = fork();
    if (p == 0) {
        usleep(50000);
        kill(getppid(), SIGUSR1);
        usleep(50000);
        _exit(write(ends[1], "b", 1) != 1);
    }
    is("a call goes on after a signal", read(ends[0], &c, 1) == 1 && c == 'b' && got == SIGUSR1);
    waitpid(p, &status, 0);
}

/* The line of /proc/self/maps with this address: how many bytes from there on, and what
 * may be done with them. */
static long mapped(const void *at, char how[5]) {
    char line[500];
    unsigned long from, to;
    long left = 0;
    FILE *f = fopen("/proc/self/maps", "r");
    while (f && fgets(line, sizeof line, f))
        if (sscanf(line, "%lx-%lx %4s", &from, &to, how) == 3 && from <= (unsigned long)at && (unsigned long)at < to) {
            left = to - (unsigned long)at;
            break;
        }
    if (f) fclose(f);
    return left;
}

static void memory(void) {
    static char zeros[100000];                  /* behind what the file has of the program */
    char how[5] = "";
    is("the zeros of a program are in its maps", mapped(zeros + 50000, how) >= 50000 && strcmp(how, "rw-p") == 0);
    char *p = malloc(3000000);
    memset(p, 7, 3000000);
    is("memory", p[2999999] == 7);
    free(p);
    is("fractions", fabs(sqrt(2) * sqrt(2) - 2) < 1e-12);

    /* mov w0, #42; ret. Then other code at the same place. */
    unsigned *code = mmap(0, 4096, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    int right = 1;
    for (int i = 40; i < 44; i++) {
        mprotect(code, 4096, PROT_READ | PROT_WRITE);
        code[0] = 0x52800000 | (unsigned)i << 5;
        code[1] = 0xD65F03C0;
        mprotect(code, 4096, PROT_READ | PROT_EXEC);
        __builtin___clear_cache((char *)code, (char *)code + 8);
        right &= ((int (*)(void))code)() == i;
    }
    is("code that was made here runs", right);
}

static void threads(void) {
    pthread_t t[4];
    long sum = 0;
    for (long i = 0; i < 4; i++) pthread_create(&t[i], 0, count, (void *)i);
    for (int i = 0; i < 4; i++) {
        void *r;
        pthread_join(t[i], &r);
        sum += (long)r;
    }
    is("threads, each with variables of its own", sum == 400006);

    int ends[2], e = epoll_create1(0);
    struct epoll_event want = { EPOLLIN, { .u64 = 0x1122334455667788 } }, had[4] = { 0 };
    is("epoll", pipe(ends) == 0 && epoll_ctl(e, EPOLL_CTL_ADD, ends[0], &want) == 0 && write(ends[1], "a", 1) == 1
        && epoll_wait(e, had, 4, 1000) == 1 && had[0].data.u64 == want.data.u64 && had[0].events == EPOLLIN);

    struct timespec t0, t1;
    clock_gettime(CLOCK_MONOTONIC, &t0);
    usleep(50000);
    clock_gettime(CLOCK_MONOTONIC, &t1);
    is("sleeping takes as long as it says", (t1.tv_sec - t0.tv_sec) * 1000000000L + t1.tv_nsec - t0.tv_nsec >= 50000000);
}

/* Its struct has the time and the count at other places than that of x86-64. */
static void semaphores(void) {
    struct semid_ds all;
    union { int val; struct semid_ds *buf; } arg = { .buf = &all };
    int id = semget(IPC_PRIVATE, 3, 0600);
    memset(&all, 0, sizeof all);
    int r = semctl(id, 0, IPC_STAT, arg);
    is("semaphores", r == 0 && all.sem_nsems == 3 && all.sem_otime == 0 && labs(time(0) - all.sem_ctime) < 5
        && (all.sem_perm.mode & 0777) == 0600);
    semctl(id, 0, IPC_RMID);
}

/* Pieces of code that begin again when their thread had to leave the processor. The C
 * library has told the kernel about the place for it, one in each thread. */
static struct rseq *place(void) {
    return (struct rseq *)((char *)__builtin_thread_pointer() + __rseq_offset);
}

#define PIECE() \
    ".pushsection .data.rel.ro, \"aw\"\n .balign 32\n 3: .long 0, 0\n .quad 1f, 2f - 1f, 4f\n .popsection\n" \
    "5: adrp x9, 3b\n add x9, x9, :lo12:3b\n str x9, [%[at], #8]\n 1:\n"
#define PIECE_ENDS(sign) "2: b 6f\n .inst " #sign "\n"

static volatile long rounds, goes_on, was_at, was_in;

/* It never ends, unless it is left. */
static int spin(struct rseq *at) {
    long where;
    __asm__ volatile(
        "adr %[where], 4f\n str %[where], %[goes]\n" PIECE()
        "7: ldr x10, %[rounds]\n add x10, x10, #1\n str x10, %[rounds]\n b 7b\n"
        PIECE_ENDS(0xd428bc00) "4: \n 6:\n"
        : [where] "=&r" (where), [rounds] "+m" (rounds), [goes] "=m" (goes_on)
        : [at] "r" (at) : "x9", "x10", "memory");
    return 7;
}

/* Where it goes on is not signed as the kernel was told. */
static void spin_unsigned(struct rseq *at) {
    __asm__ volatile(PIECE() "7: b 7b\n" PIECE_ENDS(0xd428bc01) "4: \n 6:\n"
        : : [at] "r" (at) : "x9", "memory");
}

static long counters[64][8];

static void add_here(struct rseq *at) {
    __asm__ volatile(PIECE()
        "ldr w10, [%[at]]\n add x10, %[counters], x10, lsl #6\n ldr x11, [x10]\n add x11, x11, #1\n"
        "mov w12, #50\n 7: subs w12, w12, #1\n b.ne 7b\n str x11, [x10]\n"
        PIECE_ENDS(0xd428bc00) "4: b 5b\n 6:\n"
        : : [at] "r" (at), [counters] "r" (counters) : "x9", "x10", "x11", "x12", "cc", "memory");
}

static void *add_often(void *from) {
    for (int i = 0; i < 100000; i++) add_here(place());
    return from;
}

static void sees(int sig, siginfo_t *info, void *context) {
    (void)info;
    was_at = ((ucontext_t *)context)->uc_mcontext.pc;
    was_in = place()->rseq_cs;
    got = sig;
}

static void pieces(void) {
    struct rseq *at = place();
    cpu_set_t one, all;
    is("the C library has a place for pieces", __rseq_size != 0 && at->cpu_id == (unsigned)sched_getcpu());
    sched_getaffinity(0, sizeof all, &all);
    CPU_ZERO(&one);
    CPU_SET(0, &one);
    sched_setaffinity(0, sizeof one, &one);
    pid_t p = fork();
    if (p == 0) for (;;) rounds++;
    is("a piece is left when another has its turn", spin(at) == 7 && rounds > 0 && at->rseq_cs == 0 && at->cpu_id == 0);
    kill(p, SIGKILL);
    waitpid(p, 0, 0);

    struct sigaction a = { .sa_sigaction = sees, .sa_flags = SA_SIGINFO };
    struct itimerval often = { { 0, 20000 }, { 0, 20000 } }, never = { { 0, 0 }, { 0, 0 } };
    sigaction(SIGALRM, &a, 0);
    got = 0;
    setitimer(ITIMER_REAL, &often, 0);
    while (!got) spin(at);
    setitimer(ITIMER_REAL, &never, 0);
    is("a handler sees where it goes on", was_at == goes_on && was_in == 0);

    int status = 0;
    p = fork();
    if (p == 0) {
        setitimer(ITIMER_REAL, &often, 0);
        spin_unsigned(at);
        _exit(1);
    }
    waitpid(p, &status, 0);
    is("not without the sign", WIFSIGNALED(status) && WTERMSIG(status) == SIGSEGV);
    sched_setaffinity(0, sizeof all, &all);

    pthread_t t[4];
    long sum = 0;
    for (int i = 0; i < 4; i++) pthread_create(&t[i], 0, add_often, 0);
    for (int i = 0; i < 4; i++) pthread_join(t[i], 0);
    for (int i = 0; i < 64; i++) sum += counters[i][0];
    is("counters for each processor, without a lock", sum == 400000);
    is("barriers for those pieces", syscall(SYS_membarrier, 128, 0, 0) == -1 && syscall(SYS_membarrier, 256, 0, 0) == 0
        && syscall(SYS_membarrier, 128, 0, 0) == 0);
}

int main(int argc, char **argv) {
    struct utsname u;
    if (argc == 1) {
        is("its processor is called aarch64", uname(&u) == 0 && strcmp(u.machine, "aarch64") == 0);
        memory();
        files();
        signals();
        threads();
        semaphores();
        pieces();
        execl(argv[0], argv[0], "again", "a b", (char *)0);
    }
    is("a program starts another in its place", argc == 3 && strcmp(argv[2], "a b") == 0);
    puts("the end");
    return 0;
}
