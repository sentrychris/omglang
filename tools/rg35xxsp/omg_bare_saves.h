/*
 * omg_bare_saves.h: files that must not be lost with the power
 *
 * The program writes a save as X.new and renames that to X. On the FAT of a card
 * a rename is several steps, and a handheld is switched off at any moment, so
 * here it is something else:
 *   1. X.new gets a mark at its end that says it is whole, and goes to the card.
 *   2. Its content is written over X, and that goes to the card.
 *   3. X.new is removed.
 * Whatever is cut off, one of them is whole, and when the card is found the next
 * time a whole X.new becomes X (bare_keep_repair).
 *
 * A card can take long for that, and games save while they run. So the program
 * writes X.new into memory only (__wrap_openat), and a thread does all that has to
 * do with the card, one save after the other. Who wants to read such a file
 * meanwhile waits for the thread.
 *
 * What the card does not take stays in memory and is tried again until it does, or
 * until something newer has the same name; who reads the file gets that. The screen
 * says so as long as it lasts. */
#define BARE_SAVES BARE_CARD "/save/omgos"
#define BARE_WHOLE "OMGWHOLE"

#define BARE_JOBS 4
#define BARE_AGAIN 2000000              /* us until a save that failed is tried again */
#define BARE_LAST_TRIES 6000000         /* so long at the end */
static struct {
    pthread_mutex_t lock;
    pthread_cond_t wake, done;
    pthread_t thread;
    int runs, count;
    /* wrong: why it failed the last time; again: when to try it, in us */
    struct { char to[512]; uint8_t *data; size_t n; int busy, wrong; int64_t again; } job[BARE_JOBS];
    int mem;                            /* the file that the program writes now */
    char mem_for[520];
} bare_keep = { .lock = PTHREAD_MUTEX_INITIALIZER, .wake = PTHREAD_COND_INITIALIZER, .done = PTHREAD_COND_INITIALIZER, .mem = -1 };

extern int syncfs(int fd);          /* only declared for those that define _GNU_SOURCE */
extern int memfd_create(const char *name, unsigned how);
extern int __real_renameat(int from_at, const char *from, int to_at, const char *to);
extern int __real_fstatat(int at, const char *path, struct stat *st, int how);
extern int __real_openat(int at, const char *path, int how, ...);
extern int __real_unlinkat(int at, const char *path, int how);

/* CRC-32 as in zip. */
static uint32_t bare_sum(const uint8_t *p, size_t n) {
    uint32_t c = ~0u;
    while (n--) {
        c ^= *p++;
        for (int i = 0; i < 8; i++) c = c >> 1 ^ (c & 1 ? 0xEDB88320u : 0);
    }
    return ~c;
}

static int bare_write_all(int fd, const uint8_t *p, size_t n) {
    while (n > 0) {
        ssize_t k = write(fd, p, n);
        if (k < 0 && errno == EINTR) continue;
        if (k <= 0) { if (k == 0) errno = EIO; return -1; }
        p += k;
        n -= (size_t)k;
    }
    return 0;
}

/* All of a file, with room for the mark; NULL: errno says why. */
static uint8_t *bare_read_all(int fd, size_t *n) {
    struct stat st;
    if (fstat(fd, &st) != 0) return NULL;
    uint8_t *p = malloc((size_t)st.st_size + 16);
    *n = 0;
    while (p && *n < (size_t)st.st_size) {
        ssize_t k = read(fd, p + *n, (size_t)st.st_size - *n);
        if (k < 0 && errno == EINTR) continue;
        if (k <= 0) { if (k == 0) errno = EIO; free(p); return NULL; }
        *n += (size_t)k;
    }
    return p;
}

/* Over what is there and not to a new place, so the card's table stays as it is. */
static int bare_write_over(const char *to, const uint8_t *p, size_t n) {
    int fd = open(to, O_WRONLY | O_CREAT | O_CLOEXEC, 0644), wrong = 0;
    if (fd < 0) return -1;
    if (bare_write_all(fd, p, n) != 0 || ftruncate(fd, (off_t)n) != 0 || fsync(fd) != 0 || syncfs(fd) != 0) wrong = errno;
    if (close(fd) != 0 && !wrong) wrong = errno;
    errno = wrong;
    return wrong ? -1 : 0;
}

static int bare_is_whole(const uint8_t *p, size_t n) {
    uint32_t said[2];
    if (n <= 16 || memcmp(p + n - 16, BARE_WHOLE, 8) != 0) return 0;
    memcpy(said, p + n - 8, 8);
    return said[0] == n - 16 && said[1] == bare_sum(p, n - 16);
}

/* What is left of the save before: X.new is whole when X may be half written, and is
 * then the only good one. Afterwards nobody needs X.new any more. 0, or what went
 * wrong; `how` is what was found: 0 nothing, 1 it was finished, 2 X was not touched,
 * 3 nobody can read it: it is kept under another name, somebody may still want it. */
static int bare_keep_finish(const char *to, int *how) {
    char from[520], aside[520];
    size_t n = 0;
    snprintf(from, sizeof from, "%s.new", to);
    snprintf(aside, sizeof aside, "%s.lost", to);
    *how = 0;
    int fd = open(from, O_RDONLY | O_CLOEXEC);
    if (fd < 0 && errno == ENOENT) return 0;
    uint8_t *p = fd < 0 ? NULL : bare_read_all(fd, &n);
    int wrong = p ? 0 : errno;
    if (fd >= 0) close(fd);
    if (p) {
        *how = bare_is_whole(p, n) ? 1 : 2;
        if (*how == 1 && bare_write_over(to, p, n - 16) != 0) wrong = errno;
        free(p);
        return wrong;
    }
    if (wrong != EIO) return wrong;
    *how = 3;
    return rename(from, aside) == 0 ? 0 : errno;
}

/* 0, or what went wrong. `p` has room for the mark. */
static int bare_keep_now(const char *to, uint8_t *p, size_t n) {
    int64_t begin = bare_us();
    char from[520];
    uint32_t size = (uint32_t)n, sum = bare_sum(p, n);
    int how, wrong = bare_card_gone();
    snprintf(from, sizeof from, "%s.new", to);
    memcpy(p + n, BARE_WHOLE, 8);
    memcpy(p + n + 8, &size, 4);
    memcpy(p + n + 12, &sum, 4);
    if (!wrong) wrong = bare_keep_finish(to, &how);
    if (!wrong && bare_write_over(from, p, n + 16) != 0) {
        wrong = errno;
        if (wrong == ENOENT && (mkdir(BARE_CARD "/save", 0755) == 0 || errno == EEXIST) && mkdir(BARE_SAVES, 0755) == 0)
            wrong = bare_write_over(from, p, n + 16) != 0 ? errno : 0;
    }
    if (!wrong && (bare_write_over(to, p, n) != 0 || unlink(from) != 0)) wrong = errno;
    if (wrong) bare_say("%s IS NOT SAVED: %s", to, strerror(wrong));
    else bare_say("saved %s, the card took %lld ms", to, (long long)(bare_us() - begin) / 1000);
    return wrong;
}

/* What was cut off the last time. */
static void bare_keep_repair(void) {
    DIR *d = opendir(BARE_SAVES);
    struct dirent *e;
    if (!d) return;
    while ((e = readdir(d))) {
        char from[600], to[500];
        size_t n = strlen(e->d_name);
        int how;
        if (n < 5 || n > 400 || strcmp(e->d_name + n - 4, ".new") != 0) continue;
        snprintf(to, sizeof to, "%s/%.*s", BARE_SAVES, (int)(n - 4), e->d_name);
        snprintf(from, sizeof from, "%s.new", to);
        int wrong = bare_keep_finish(to, &how);
        if (!wrong && how != 3 && unlink(from) != 0) wrong = errno;
        if (wrong) bare_say("cannot finish %s: %s", to, strerror(wrong));
        else if (how == 1) bare_say("the last save was cut off: finished %s", to);
        else if (how == 2) bare_say("the last save was cut off early: %s stays as it was before", to);
        else bare_say("nobody can read %s: it is %s.lost now", from, to);
    }
    closedir(d);
}

/* With the lock: the newest job for this file; -1: none. */
static int bare_keep_exact(const char *path) {
    for (int i = bare_keep.count - 1; i >= 0; i--)
        if (strcmp(path, bare_keep.job[i].to) == 0) return i;
    return -1;
}

static void bare_keep_drop(int i) {
    free(bare_keep.job[i].data);
    bare_keep.count--;
    memmove(&bare_keep.job[i], &bare_keep.job[i + 1], sizeof bare_keep.job[0] * (size_t)(bare_keep.count - i));
}

static const char *bare_card_words(int wrong) {
    switch (wrong) {
    case ENOENT: case EIO: case ENODEV: case ENXIO: case ENOMEDIUM: return "the card does not answer";
    case ENOSPC: return "the card is full";
    case EROFS: return "the card can only be read";
    default: return strerror(wrong);
    }
}

/* With the lock: what the screen says about it. */
static void bare_keep_tell(void) {
    int wrong = 0;
    for (int i = 0; i < bare_keep.count; i++) if (bare_keep.job[i].wrong) wrong = bare_keep.job[i].wrong;
    pthread_mutex_lock(&bare.lock);
    if (wrong) snprintf(bare.alarm, sizeof bare.alarm, "NOT SAVED: %s", bare_card_words(wrong));
    else if (strncmp(bare.alarm, "NO", 2) == 0) bare.alarm[0] = 0;       /* also NO CARD */
    bare.hud_new = 1;
    pthread_mutex_unlock(&bare.lock);
}

/* With the lock, for when only time helps. */
static void bare_keep_pause(void) {
    pthread_mutex_unlock(&bare_keep.lock);
    usleep(50000);
    pthread_mutex_lock(&bare_keep.lock);
}

static void *bare_keeper(void *none) {
    (void)none;
    pthread_mutex_lock(&bare_keep.lock);
    for (;;) {
        int i = 0;
        while (i < bare_keep.count && bare_keep.job[i].again > bare_us()) i++;
        if (i == bare_keep.count) {
            if (i) bare_keep_pause();
            else pthread_cond_wait(&bare_keep.wake, &bare_keep.lock);
            continue;
        }
        bare_keep.job[i].busy = 1;
        char to[sizeof bare_keep.job[0].to];
        strcpy(to, bare_keep.job[i].to);
        uint8_t *data = bare_keep.job[i].data;
        size_t n = bare_keep.job[i].n;
        pthread_mutex_unlock(&bare_keep.lock);
        int wrong = bare_keep_now(to, data, n);
        pthread_mutex_lock(&bare_keep.lock);
        for (i = 0; !bare_keep.job[i].busy; i++) { }        /* others may have gone */
        bare_keep.job[i].busy = 0;
        bare_keep.job[i].wrong = wrong;
        bare_keep.job[i].again = bare_us() + BARE_AGAIN;
        int newer = bare_keep_exact(to);
        if (wrong && newer != i) bare_keep.job[newer].wrong = wrong;
        if (!wrong || newer != i) bare_keep_drop(i);
        bare_keep_tell();
        pthread_cond_broadcast(&bare_keep.done);
    }
    return none;
}

/* Wait until what is on its way to this file is there, or until it failed once. X.new
 * and X.bak belong to X. */
static void bare_keep_wait(const char *path) {
    pthread_mutex_lock(&bare_keep.lock);
    for (;;) {
        int i = 0;
        while (i < bare_keep.count && (bare_keep.job[i].wrong ||
               (path && strncmp(path, bare_keep.job[i].to, strlen(bare_keep.job[i].to)) != 0))) i++;
        if (i == bare_keep.count) break;
        pthread_cond_wait(&bare_keep.done, &bare_keep.lock);
    }
    pthread_mutex_unlock(&bare_keep.lock);
}

/* At the end of the program: what failed gets a few more tries. */
static void bare_keep_end(void) {
    int64_t end = bare_us() + BARE_LAST_TRIES;
    pthread_mutex_lock(&bare_keep.lock);
    for (int i = 0; i < bare_keep.count; i++) bare_keep.job[i].again = 0;
    while (bare_keep.count && bare_us() < end) bare_keep_pause();
    pthread_mutex_unlock(&bare_keep.lock);
    bare_keep_wait(NULL);
    if (bare_keep.count) bare_say("%d SAVES ARE LOST: the card does not take them", bare_keep.count);
}

/* A file in memory with what could not be saved; -1: the card has the newest. */
static int bare_keep_open(const char *path) {
    int fd = -1;
    pthread_mutex_lock(&bare_keep.lock);
    int i = bare_keep_exact(path);
    if (i >= 0 && (fd = memfd_create("save", 1)) >= 0 &&
        (bare_write_all(fd, bare_keep.job[i].data, bare_keep.job[i].n) != 0 || lseek(fd, 0, SEEK_SET) != 0)) { close(fd); fd = -1; }
    pthread_mutex_unlock(&bare_keep.lock);
    return fd;
}

int __wrap_openat(int at, const char *path, int how, ...) {
    va_list more;
    va_start(more, how);
    int allowed = how & O_CREAT ? va_arg(more, int) : 0;
    va_end(more);
    int64_t wall = bare_us(), cpu = bare_cpu();
    size_t n = strlen(path);
    int fd = -1;
    if (at == AT_FDCWD && (how & O_ACCMODE) == O_WRONLY && how & O_TRUNC && n > 4 && n < sizeof bare_keep.mem_for &&
        strcmp(path + n - 4, ".new") == 0 && (fd = memfd_create("save", 1 /* MFD_CLOEXEC */)) >= 0) {
        if (bare_keep.mem >= 0) close(bare_keep.mem);
        bare_keep.mem = fcntl(fd, F_DUPFD_CLOEXEC, 0);
        strcpy(bare_keep.mem_for, path);
        if (bare_keep.mem < 0) { close(fd); fd = -1; }
    }
    if (fd < 0) {
        if (at == AT_FDCWD) bare_keep_wait(path);
        if (at == AT_FDCWD && (how & O_ACCMODE) == O_RDONLY) fd = bare_keep_open(path);
        if (fd < 0) fd = __real_openat(at, path, how, allowed);
    }
    bare_files.took += bare_us() - wall;
    bare_files.cpu += bare_cpu() - cpu;
    return fd;
}

/* A save that is on its way is there: nobody has to wait to hear that. */
int __wrap_fstatat(int at, const char *path, struct stat *st, int how) {
    pthread_mutex_lock(&bare_keep.lock);
    int i = at == AT_FDCWD ? bare_keep_exact(path) : -1, same = i >= 0;
    if (same) {
        memset(st, 0, sizeof *st);
        st->st_mode = S_IFREG | 0644;
        st->st_nlink = 1;
        st->st_size = (off_t)bare_keep.job[i].n;
    }
    pthread_mutex_unlock(&bare_keep.lock);
    return same ? 0 : __real_fstatat(at, path, st, how);
}

/* Also what has not got to the card yet, and the X.new of a try that failed. */
int __wrap_unlinkat(int at, const char *path, int how) {
    int had = 0;
    if (at == AT_FDCWD && !(how & AT_REMOVEDIR)) {
        pthread_mutex_lock(&bare_keep.lock);
        for (int i; (i = bare_keep_exact(path)) >= 0; had = 1) {
            if (bare_keep.job[i].busy) pthread_cond_wait(&bare_keep.done, &bare_keep.lock);
            else bare_keep_drop(i);
        }
        if (had) bare_keep_tell();
        pthread_cond_broadcast(&bare_keep.done);
        pthread_mutex_unlock(&bare_keep.lock);
    }
    if (had) {
        char from[600];
        snprintf(from, sizeof from, "%s.new", path);
        __real_unlinkat(at, from, 0);
    }
    int r = __real_unlinkat(at, path, how);
    return r != 0 && had && errno == ENOENT ? 0 : r;
}

int __wrap_renameat(int from_at, const char *from, int to_at, const char *to) {
    int64_t wall = bare_us(), cpu = bare_cpu();
    size_t n = strlen(from), k = strlen(to), size = 0;
    if (from_at != AT_FDCWD || to_at != AT_FDCWD || n != k + 4 || k >= sizeof bare_keep.job[0].to ||
        strncmp(from, to, k) != 0 || strcmp(from + k, ".new") != 0) return __real_renameat(from_at, from, to_at, to);
    int fd = -1, wrong = 0;
    if (bare_keep.mem >= 0 && strcmp(from, bare_keep.mem_for) == 0) {
        fd = bare_keep.mem;
        bare_keep.mem = -1;
        lseek(fd, 0, SEEK_SET);
    } else {
        fd = open(from, O_RDONLY | O_CLOEXEC);      /* there was no file in memory */
    }
    uint8_t *p = fd < 0 ? NULL : bare_read_all(fd, &size);
    if (!p) wrong = errno ? errno : ENOMEM;
    if (fd >= 0) close(fd);
    if (p && !bare_keep.runs && pthread_create(&bare_keep.thread, NULL, bare_keeper, NULL) == 0) {
        bare_keep.runs = 1;
        atexit(bare_keep_end);
    }
    if (p && bare_keep.runs) {
        pthread_mutex_lock(&bare_keep.lock);
        int i;
        for (;;) {
            i = bare_keep_exact(to);
            if (i >= 0 && !bare_keep.job[i].busy) break;            /* this one is newer */
            i = bare_keep.count;
            if (i < BARE_JOBS) break;
            for (i = 0; i < bare_keep.count && bare_keep.job[i].wrong; i++) { }
            if (i == bare_keep.count) { wrong = bare_keep.job[0].wrong; break; }
            pthread_cond_wait(&bare_keep.done, &bare_keep.lock);
        }
        if (wrong) {
            free(p);                    /* no room, and the card takes nothing: the program tries again */
        } else {
            if (i < bare_keep.count) free(bare_keep.job[i].data);
            else bare_keep.job[bare_keep.count++].wrong = 0;
            strcpy(bare_keep.job[i].to, to);
            bare_keep.job[i].data = p;
            bare_keep.job[i].n = size;
            bare_keep.job[i].busy = 0;
            bare_keep.job[i].again = 0;
            pthread_cond_signal(&bare_keep.wake);
        }
        pthread_mutex_unlock(&bare_keep.lock);
    } else if (p) {
        wrong = bare_keep_now(to, p, size);
        free(p);
    }
    bare_files.took += bare_us() - wall;
    bare_files.cpu += bare_cpu() - cpu;
    errno = wrong;
    return wrong ? -1 : 0;
}
