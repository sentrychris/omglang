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

/* Many blocks of many sizes, small ones and some that are maps of their own. */
static void memory(void) {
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

int main(int argc, char **argv) {
    static jmp_buf back;
    struct utsname u;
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
    fprintf(stderr, "to the other stream\n");
    return 0;
}
