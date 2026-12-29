/* A C program, for what a C library does on its own account: memory, streams,
 * directories, the time, starting programs. tests/os-boot.sh links it statically
 * with the C library of the machine it runs on, runs the same file on Linux and
 * on OMG-OS, and compares what the two print. */
#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <poll.h>
#include <setjmp.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

extern char **environ;

static void at_end(void) { printf("the end\n"); }

static int by_name(const void *a, const void *b) {
    return strcmp(*(char *const *)a, *(char *const *)b);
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

/* Many blocks of many sizes, small ones and some that are maps of their own. */
static void memory(void) {
    static char zeros[100000];                  /* behind what the file has of the program */
    char how[5] = "";
    int there = mapped(zeros + 50000, how) >= 50000;
    printf("zeros of the program: in its maps %d, %s\n", there, how);
    enum { N = 400 };
    static unsigned char *at[N];
    static size_t size[N];
    unsigned seed = 1, bad = 0;
    for (int round = 0; round < 20000; round++) {
        seed = seed * 1103515245u + 12345u;
        int i = (seed >> 16) % N;
        if (at[i]) {
            if (at[i][0] != (unsigned char)i || at[i][size[i] - 1] != (unsigned char)i) bad++;
            free(at[i]);
            at[i] = NULL;
        } else {
            size[i] = 1 + (seed >> 8) % (round % 100 ? 3000 : 300000);
            at[i] = malloc(size[i]);
            if (!at[i]) { bad++; continue; }
            memset(at[i], i, size[i]);
        }
    }
    for (int i = 0; i < N; i++) free(at[i]);
    printf("blocks that were damaged: %u\n", bad);
    char *more = realloc(calloc(1000, 100), 5000000);
    printf("grown: %d %d\n", more != NULL, more ? more[99999] : -1);
    free(more);
}

static void files(void) {
    struct stat st;
    char line[100];
    printf("mkdir: %d\n", mkdir("clib", 0755));
    FILE *f = fopen("clib/lines", "w+");
    if (!f) { printf("fopen: %s\n", strerror(errno)); return; }
    for (int i = 0; i < 2000; i++) fprintf(f, "line %d of the file, %.3f\n", i, sqrt(i));
    fseek(f, 0, SEEK_SET);
    int n = 0;
    while (fgets(line, sizeof line, f)) n++;
    printf("%d lines, the last one is %s", n, line);
    fseek(f, -10, SEEK_END);
    printf("the end is %s", fgets(line, sizeof line, f));
    printf("at %ld\n", ftell(f));
    fclose(f);
    printf("stat: %d, ", stat("clib/lines", &st));
    printf("%lld bytes\n", (long long)st.st_size);
    printf("rename: %d\n", rename("clib/lines", "clib/b"));
    const char *names[] = { "clib/c", "clib/a" };
    for (int i = 0; i < 2; i++) close(open(names[i], O_CREAT | O_WRONLY | O_CLOEXEC, 0600));
    DIR *d = opendir("clib");
    char *found[10];
    n = 0;
    for (struct dirent *e; (e = readdir(d)) && n < 10;) found[n++] = strdup(e->d_name);
    closedir(d);
    qsort(found, n, sizeof *found, by_name);
    for (int i = 0; i < n; i++) printf("  %s\n", found[i]);
    printf("rmdir: %s\n", rmdir("clib") ? strerror(errno) : "gone");
    remove("clib/a"); remove("clib/b"); remove("clib/c");
    printf("remove: %d\n", remove("clib"));
    printf("fopen: %s\n", fopen("clib/a", "r") ? "?" : strerror(errno));
}

static void programs(const char *self) {
    int fds[2], status;
    pid_t pid;
    char text[100] = "";
    char *args[] = { (char *)self, "child", NULL };
    posix_spawn_file_actions_t what;
    fflush(stdout);
    if (pipe2(fds, O_CLOEXEC)) return;
    posix_spawn_file_actions_init(&what);
    posix_spawn_file_actions_adddup2(&what, fds[1], 1);
    int err = posix_spawn(&pid, self, &what, NULL, args, environ);
    close(fds[1]);
    ssize_t n = read(fds[0], text, sizeof text - 1);
    close(fds[0]);
    printf("posix_spawn: %d, it said %zd bytes: %s", err, n, text);
    printf("waitpid: %d, ", waitpid(pid, &status, 0) == pid);
    printf("exit code %d\n", WEXITSTATUS(status));
    printf("a program that is not there: %s\n", strerror(posix_spawn(&pid, "/none", NULL, NULL, args, environ)));
    fflush(stdout);
    pid = fork();
    if (pid == 0) abort();
    waitpid(pid, &status, 0);
    printf("aborted: signal %d\n", WIFSIGNALED(status) ? WTERMSIG(status) : -1);
}

static void times(void) {
    struct timespec a, b, nap = { 0, 30000000 };
    struct timeval tv;
    clock_gettime(CLOCK_MONOTONIC, &a);
    printf("nanosleep: %d\n", nanosleep(&nap, NULL));
    printf("poll: %d\n", poll(NULL, 0, 20));
    clock_gettime(CLOCK_MONOTONIC, &b);
    double ms = (b.tv_sec - a.tv_sec) * 1e3 + (b.tv_nsec - a.tv_nsec) / 1e6;
    printf("at least 50 ms: %d\n", ms >= 49.9 && ms < 5000);
    gettimeofday(&tv, NULL);
    printf("the same time: %d\n", labs((long)(time(NULL) - tv.tv_sec)) <= 1);
    time_t then = 1000000000;
    char text[40];
    strftime(text, sizeof text, "%Y-%m-%d %H:%M:%S", gmtime(&then));
    printf("a time: %s\n", text);
}

static volatile sig_atomic_t signals_seen, last_signal;
static sigjmp_buf out_of_it;
static char *volatile nowhere;

static void count_it(int sig) { signals_seen++; last_signal = sig; }

static void look(int sig, siginfo_t *info, void *context) {
    (void)context;
    last_signal = sig;
    signals_seen = info->si_addr == nowhere && info->si_code == SEGV_MAPERR;
    siglongjmp(out_of_it, 1);
}

/* Until the stack is full. */
static int deeper(int n) {
    volatile char block[4000];
    block[0] = (char)n;
    return n < 0 ? 0 : deeper(n + 1) + block[0];
}

static void on_full_stack(int sig) {
    (void)sig;
    siglongjmp(out_of_it, 1);
}

static void handle(int sig, void (*handler)(int), int flags) {
    struct sigaction act;
    memset(&act, 0, sizeof act);
    act.sa_handler = handler;
    act.sa_flags = flags;
    if (sigaction(sig, &act, NULL) != 0) printf("sigaction: %s\n", strerror(errno));
}

static void signals(void) {
    int fds[2], status;
    char text[20] = "";
    sigset_t set, old;
    struct sigaction act;
    pid_t pid;

    printf("signal: %d\n", signal(SIGUSR1, count_it) == SIG_DFL);
    raise(SIGUSR1);
    raise(SIGUSR1);
    printf("handled: %d, the last was %s\n", signals_seen, strsignal(last_signal));

    /* An alarm while a program reads: with sigaction the read is cut short, with
     * signal() it goes on. */
    if (pipe(fds) != 0) return;
    signals_seen = 0;
    handle(SIGALRM, count_it, 0);
    ualarm(50000, 0);
    ssize_t n = read(fds[0], text, sizeof text);
    printf("read: %zd %s, alarms: %d\n", n, strerror(errno), signals_seen);
    signal(SIGALRM, count_it);
    pid = fork();
    if (pid == 0) {
        usleep(200000);
        _exit(write(fds[1], "at last", 7) != 7);
    }
    ualarm(50000, 0);
    n = read(fds[0], text, sizeof text);
    printf("read: %zd %.7s, alarms: %d\n", n, text, signals_seen);
    waitpid(pid, NULL, 0);
    alarm(1);
    printf("sleep was cut short: %d\n", sleep(3) > 0);

    sigemptyset(&set);
    sigaddset(&set, SIGUSR1);
    sigprocmask(SIG_BLOCK, &set, &old);
    signals_seen = 0;
    raise(SIGUSR1);
    printf("held back: %d", signals_seen);
    printf(", sigsuspend: %d %s", sigsuspend(&old), strerror(errno));
    printf(", then: %d\n", signals_seen);
    sigprocmask(SIG_SETMASK, &old, NULL);

    /* Out of a handler with a jump, from a fault and from a stack that is full. */
    memset(&act, 0, sizeof act);
    act.sa_sigaction = look;
    act.sa_flags = SA_SIGINFO;
    sigaction(SIGSEGV, &act, NULL);
    nowhere = (char *)0x1234;
    for (int i = 0; i < 3; i++) {
        signals_seen = 0;
        if (sigsetjmp(out_of_it, 1) == 0) printf("%d\n", *nowhere);
        else printf("caught: %d\n", signals_seen);
    }
    stack_t alt;
    memset(&alt, 0, sizeof alt);
    alt.ss_size = 65536;
    alt.ss_sp = malloc(alt.ss_size);
    sigaltstack(&alt, NULL);
    handle(SIGSEGV, on_full_stack, SA_ONSTACK);
    if (sigsetjmp(out_of_it, 1) == 0) printf("%d\n", deeper(0));
    else printf("the stack was full\n");
    signal(SIGSEGV, SIG_DFL);

    /* Ends that a parent sees. */
    pid = fork();
    if (pid == 0) abort();
    waitpid(pid, &status, 0);
    printf("abort: %d\n", WIFSIGNALED(status) ? WTERMSIG(status) : -1);
    handle(SIGCHLD, count_it, SA_RESTART);
    signals_seen = 0;
    pid = fork();
    if (pid == 0) _exit(5);
    waitpid(pid, &status, 0);
    printf("child: %d, SIGCHLD: %d\n", WEXITSTATUS(status), signals_seen);
    signal(SIGCHLD, SIG_DFL);

    /* What is handled is not in the next program, what is ignored is. */
    signal(SIGUSR1, count_it);
    signal(SIGUSR2, SIG_IGN);
    pid = fork();
    if (pid == 0) {
        char *const argv[] = { "uclib", "signals", "again", NULL };
        execve("/proc/self/exe", argv, environ);
        _exit(127);
    }
    waitpid(pid, &status, 0);
    printf("the next program: %d\n", WEXITSTATUS(status));
    signal(SIGUSR2, SIG_DFL);
    close(fds[0]);
    close(fds[1]);
}

/* Signals all the time, while the program computes with numbers of every kind and
 * writes a file. */
static void under_fire(void) {
    struct itimerval every = { { 0, 10000 }, { 0, 10000 } }, never = { { 0, 0 }, { 0, 0 } };
    double sum = 0;
    unsigned long whole = 0;
    int bad = 0;
    char block[1000];
    signals_seen = 0;
    signal(SIGALRM, count_it);
    setitimer(ITIMER_REAL, &every, NULL);
    for (int round = 0; signals_seen < 40; round++) {
        FILE *f = fopen("fire.tmp", "w+");
        if (!f) { bad++; break; }
        for (int i = 0; i < 50; i++) {
            memset(block, round + i, sizeof block);
            if (fwrite(block, 1, sizeof block, f) != sizeof block) bad++;
        }
        rewind(f);
        for (int i = 0; i < 50; i++) {
            if (fread(block, 1, sizeof block, f) != sizeof block || block[999] != (char)(round + i)) bad++;
        }
        fclose(f);
        sum = 0;
        whole = 0;
        for (int i = 1; i < 20000; i++) { sum += 1.0 / i; whole = whole * 31 + i; }
        if (whole != 6815359206200444688UL || sum < 10.480678 || sum > 10.480679) bad++;
    }
    setitimer(ITIMER_REAL, &never, NULL);
    unlink("fire.tmp");
    printf("under fire: %d mistakes, sum %.10f\n", bad, sum);
}

int main(int argc, char **argv) {
    static jmp_buf back;
    struct utsname u;
    if (argc == 3) {
        struct sigaction a, b;
        sigaction(SIGUSR1, NULL, &a);
        sigaction(SIGUSR2, NULL, &b);
        return (a.sa_handler == SIG_DFL) + 2 * (b.sa_handler == SIG_IGN);
    }
    if (argc == 2) {
        printf("%s, %s\n", argv[1], getenv("PATH") ? "with a PATH" : "without a PATH");
        return 7;
    }
    setvbuf(stdout, NULL, _IOLBF, 0);           /* in the same order everywhere */
    atexit(at_end);
    printf("numbers: %d %5.2f %g %a\n", -42, 3.14159, 1e100, 0.1);
    printf("uname: %d %s\n", uname(&u), u.machine);
    printf("a page: %ld, a clock tick: %ld\n", sysconf(_SC_PAGESIZE), sysconf(_SC_CLK_TCK));
    if (setjmp(back) == 0) longjmp(back, 1); else printf("back again\n");
    memory();
    files();
    programs(argv[0][0] == '/' ? argv[0] : "/proc/self/exe");
    times();
    signals();
    under_fire();
    fprintf(stderr, "to the other stream\n");
    return 0;
}
