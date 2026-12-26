/* The saves of the handheld (tools/rg35xxsp/omg_bare_saves.h), tried on an
 * ordinary computer: tests/handheld-saves.sh builds this with a folder as the
 * card, and with openat, renameat and fstatat led through that file. */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static struct { pthread_mutex_t lock; char alarm[96]; int hud_new; } bare = { .lock = PTHREAD_MUTEX_INITIALIZER };
static __thread struct { int depth; int64_t took, cpu; } bare_files;
static int64_t bare_us(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000000LL + t.tv_nsec / 1000; }
static int64_t bare_cpu(void) { return 0; }
static void bare_say(const char *how, ...) { (void)how; }

#include "omg_bare_saves.h"

static int bad;
#define CHECK(what, ok) do { if (!(ok)) { printf("FAIL %s (line %d)\n", what, __LINE__); bad++; } else printf("ok %s\n", what); } while (0)

/* What a save looks like: its number, and everything else follows from that. */
static size_t make(uint8_t *p, unsigned number) {
    size_t n = 512 + number * 7919 % 60000;
    memcpy(p, &number, 4);
    for (size_t i = 4; i < n; i++) p[i] = (uint8_t)(number * 31 + i * i % 251);
    return n;
}

/* As the program does it: X.new is written, closed and renamed. */
static int save(const char *to, unsigned number) {
    static uint8_t p[70000];
    char from[600];
    size_t n = make(p, number);
    snprintf(from, sizeof from, "%s.new", to);
    int fd = openat(AT_FDCWD, from, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd < 0) return -1;
    FILE *f = fdopen(fd, "wb");
    size_t wrote = fwrite(p, 1, n, f);
    if (fclose(f) != 0 || wrote != n) return -1;
    return renameat(AT_FDCWD, from, AT_FDCWD, to);
}

/* The number of the save in a file; -1: there is none, -2: it is not whole. */
static int saved(const char *path) {
    static uint8_t is[70000], should[70000];
    int fd = openat(AT_FDCWD, path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return -1;
    ssize_t n = read(fd, is, sizeof is);
    unsigned number = 0;
    close(fd);
    if (n < 4) return -2;
    memcpy(&number, is, 4);
    return number < 100000 && make(should, number) == (size_t)n && memcmp(is, should, (size_t)n) == 0 ? (int)number : -2;
}

static int there(const char *path) { return access(path, F_OK) == 0; }

static void put(const char *path, unsigned number, int mark, size_t cut) {
    uint8_t p[70100];
    size_t n = make(p, number);
    uint32_t end[2] = { (uint32_t)n, bare_sum(p, n) };
    if (mark) { memcpy(p + n, BARE_WHOLE, 8); memcpy(p + n + 8, end, 8); n += 16; }
    FILE *f = fopen(path, "wb");
    if (fwrite(p, 1, n - cut, f) != n - cut) abort();
    fclose(f);
}

int main(void) {
    const char *a = BARE_SAVES "/a.sav", *b = BARE_SAVES "/b.sav";
    struct stat st;

    CHECK("a save is taken", save(a, 1) == 0);
    CHECK("it is there at once", fstatat(AT_FDCWD, a, &st, 0) == 0 && S_ISREG(st.st_mode) && st.st_size == 512 + 7919);
    CHECK("reading it gives it whole", saved(a) == 1);
    bare_keep_wait(NULL);
    CHECK("nothing else is left", there(a) && !there(BARE_SAVES "/a.sav.new"));

    int wrong = 0, last = 0;
    for (unsigned i = 2; i < 400; i++) {
        if (save(a, i) != 0) wrong++;
        if (i % 7 == 0) { int n = saved(a); if (n != (int)i) wrong++; }
        last = (int)i;
    }
    CHECK("many saves right after each other", wrong == 0 && saved(a) == last);

    char many[9][600];
    for (int i = 0; i < 9; i++) snprintf(many[i], sizeof many[i], "%s/many%d.state1", BARE_SAVES, i);
    for (unsigned r = 0; r < 20; r++) for (int i = 0; i < 9; i++) if (save(many[i], r * 9 + (unsigned)i) != 0) wrong++;
    for (int i = 0; i < 9; i++) if (saved(many[i]) != 19 * 9 + i) wrong++;
    CHECK("more files than there is room for in the row", wrong == 0);

    /* The card is full, or what else can go wrong with it. */
    struct rlimit was, small;
    getrlimit(RLIMIT_FSIZE, &was);
    CHECK("before the card fails", save(b, 5) == 0 && saved(b) == 5);
    small = was;
    small.rlim_cur = 100;
    signal(SIGXFSZ, SIG_IGN);
    put(BARE_CARD "/start", 0, 0, 0);
    /* Files in memory have the same limit, so it comes once the thread has them. */
    pthread_mutex_lock(&bare_keep.lock);
    bare_keep.count = 1;
    strcpy(bare_keep.job[0].to, b);
    bare_keep.job[0].data = malloc(70100);
    bare_keep.job[0].n = make(bare_keep.job[0].data, 6);
    setrlimit(RLIMIT_FSIZE, &small);
    pthread_cond_signal(&bare_keep.wake);
    pthread_mutex_unlock(&bare_keep.lock);
    bare_keep_wait(NULL);
    setrlimit(RLIMIT_FSIZE, &was);
    CHECK("the save before is still whole", saved(b) == 5);
    CHECK("the screen says it", strncmp(bare.alarm, "NOT SAVED: ", 11) == 0);
    CHECK("the program hears of it the next time", save(b, 7) == -1);
    bare_keep_wait(NULL);
    CHECK("and that one is saved", saved(b) == 7 && bare.alarm[0] == 0 && save(b, 8) == 0 && saved(b) == 8);

    /* At the next start. */
    put(a, 10, 0, 100);
    put(BARE_SAVES "/a.sav.new", 11, 1, 0);
    put(b, 20, 0, 0);
    put(BARE_SAVES "/b.sav.new", 21, 1, 1);
    put(BARE_SAVES "/c.sav.new", 30, 0, 0);
    bare_keep_repair();
    CHECK("a save that was cut off late is finished", saved(a) == 11 && !there(BARE_SAVES "/a.sav.new"));
    CHECK("one that was cut off early leaves the old one", saved(b) == 20 && !there(BARE_SAVES "/b.sav.new"));
    CHECK("and never makes a file of half a save", !there(BARE_SAVES "/c.sav") && !there(BARE_SAVES "/c.sav.new"));

    /* The program is killed at any moment. (What the card itself does without
     * power is tried in the emulated handheld.) */
    fflush(stdout);
    wrong = 0;
    int late = 0;
    for (unsigned r = 0; r < 60; r++) {
        put(a, 1000, 0, 0);
        pid_t child = fork();
        if (child == 0) {
            memset(&bare_keep.job, 0, sizeof bare_keep.job);
            bare_keep.runs = bare_keep.count = 0;       /* threads do not come along */
            for (unsigned i = 1001;; i++) save(a, i);
        }
        usleep(500 + r * 397 % 9000);
        kill(child, SIGKILL);
        waitpid(child, NULL, 0);
        bare_keep_repair();
        int n = saved(a);
        if (n < 1000) wrong++;
        if (n > 1000) late++;
    }
    CHECK("killed at any moment, there is always a whole save", wrong == 0);
    CHECK("and some of them were new", late > 0);
    return bad != 0;
}
