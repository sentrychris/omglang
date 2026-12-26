/*
 * omg_bare_first.h: the program as the first and only one
 *
 * Included by omg_bare_hal.h. When the kernel starts this program as
 * process 1, the code here runs before main(): it finds the card, begins a
 * log on it, notes what the machine is, and starts the program again as an
 * ordinary process. Process 1 stays behind, writes down what happens and
 * switches the handheld off at the end.
 *
 * Nobody who writes this has the handheld at hand. So everything that can
 * go wrong has to end up in the log or on the screen.
 */

/* === Words on the screen ================================================== */

static void bare_text(uint32_t *mem, int stride, int x, int y, int size, uint32_t color, const char *s) {
    for (; *s; s++, x += 6 * size) {
        int c = (unsigned char)*s;
        if (c < 32 || c > 126 || x < 0 || x + 5 * size > bare.w) continue;
        for (int r = 0; r < 7; r++)
            for (int b = 0; b < 5; b++)
                if (omg_font5x7[c - 32][r] & (0x10 >> b))
                    for (int i = 0; i < size; i++)
                        for (int k = 0; k < size; k++) {
                            int py = y + r * size + i;
                            if (py >= 0 && py < bare.h) mem[py * stride + x + b * size + k] = color;
                        }
    }
}

static void bare_label(uint32_t *mem, int stride, int right, int bottom, const char *s) {
    if (!s[0]) return;
    int w = (int)strlen(s) * 12 + 16, h = 26;
    int x = right ? bare.w - w - 8 : (bare.w - w) / 2;
    int y = bottom ? bare.h - h - 12 : 8;
    if (x < 0) x = 0;
    for (int r = y; r < y + h && r < bare.h; r++)
        for (int c = x; c < x + w && c < bare.w; c++)
            mem[r * stride + c] = bare_mix(mem[r * stride + c], 0x0A0F22, 212);
    bare_text(mem, stride, x + 8, y + 6, 2, 0xE8FCF8, s);
}

/* Written over the game: frames a second, and messages. */
static void bare_hud(uint32_t *mem, int stride) {
    char fps[96], note[96];
    pthread_mutex_lock(&bare.lock);
    memcpy(fps, bare.hud[0], sizeof fps);
    memcpy(note, bare.hud[1], sizeof note);
    pthread_mutex_unlock(&bare.lock);
    bare_label(mem, stride, 1, 0, fps);
    bare_label(mem, stride, 0, 1, note);
}

/* === Is this the right screen? ============================================
 *
 * The handheld was sold with two kinds of screen, and the wrong start-up
 * data leaves it dark. Until somebody says that they can read it, every
 * start takes the other kind than the one before. */

#define BARE_SCREEN_FILE BARE_CARD "/omgos/screen.txt"

static char bare_cmdline[2048];

static void bare_read_cmdline(void) {
    int fd = open("/proc/cmdline", O_RDONLY | O_CLOEXEC);
    if (fd < 0) return;
    ssize_t n = read(fd, bare_cmdline, sizeof bare_cmdline - 1);
    bare_cmdline[n > 0 ? n : 0] = 0;
    close(fd);
}

static int bare_option(const char *name, char *to, size_t room) {
    size_t n = strlen(name);
    for (const char *p = bare_cmdline; (p = strstr(p, name)) != NULL; p += n)
        if ((p == bare_cmdline || p[-1] == ' ') && p[n] == '=') {
            size_t k = strcspn(p + n + 1, " \n");
            if (k >= room) k = room - 1;
            memcpy(to, p + n + 1, k);
            to[k] = 0;
            return 1;
        }
    return 0;
}

static void bare_write_file(const char *path, const char *text) {
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd < 0) { bare_say("cannot write %s: %s", path, strerror(errno)); return; }
    if (write(fd, text, strlen(text)) < 0) bare_say("cannot write %s: %s", path, strerror(errno));
    fsync(fd);
    close(fd);
}

static void bare_choose_screen(const char *which, int sure) {
    char text[64];
    snprintf(text, sizeof text, "screen=%s\nscreen_sure=%d\n", which, sure);
    bare_write_file(BARE_SCREEN_FILE, text);
    sync();
}

static void bare_ask_screen(void) {
    char which[8] = "", sure[8] = "1";
    bare_read_cmdline();
    if (!bare_option("omg.screen", which, sizeof which)) return;
    bare_option("omg.sure", sure, sizeof sure);
    if (strcmp(sure, "1") == 0) return;
    const char *other = strcmp(which, "a") == 0 ? "b" : "a";
    bare_choose_screen(other, 0);
    int l = 0, r = 0;
    int64_t begin = bare_us();
    for (int left = -1;;) {
        int now = 45 - (int)((bare_us() - begin) / 1000000);
        if (now <= 0) break;
        if (now != left) {
            char line[64];
            BareBuffer *b = bare_next_buffer();
            uint32_t *mem = (uint32_t *)b->mem;
            int stride = (int)(b->pitch / 4);
            left = now;
            for (int y = 0; y < bare.h; y++)
                for (int x = 0; x < bare.w; x++) mem[y * stride + x] = 0x0B1020;
            /* Bars of color and a frame: a photo of them shows wrong colors,
             * a shifted picture and a wrong size. */
            static const uint32_t bars[8] = { 0xFFFFFF, 0xFFFF00, 0x00FFFF, 0x00FF00, 0xFF00FF, 0xFF0000, 0x0000FF, 0x808080 };
            for (int y = bare.h - 90; y < bare.h - 30; y++)
                for (int x = 40; x < bare.w - 40; x++) mem[y * stride + x] = bars[(x - 40) * 8 / (bare.w - 80)];
            for (int x = 0; x < bare.w; x++) mem[x] = mem[(bare.h - 1) * stride + x] = 0xFFFFFF;
            for (int y = 0; y < bare.h; y++) mem[y * stride] = mem[y * stride + bare.w - 1] = 0xFFFFFF;
            bare_text(mem, stride, 40, 40, 5, 0x2DD4BF, "OMG OS");
            bare_text(mem, stride, 40, 110, 3, 0xF8FAFC, "Can you read this?");
            bare_text(mem, stride, 40, 160, 3, 0xF8FAFC, "Hold L1 and R1 together.");
            bare_text(mem, stride, 40, 220, 2, 0x9AA6BD, "Otherwise it starts again by itself and");
            bare_text(mem, stride, 40, 244, 2, 0x9AA6BD, "tries the other kind of screen.");
            snprintf(line, sizeof line, "Screen %s   %d seconds left", which, now);
            bare_text(mem, stride, 40, 290, 2, 0x9AA6BD, line);
            bare_show_buffer(b);
        }
        for (int i = 0; i < bare_in.count; i++) {
            struct input_event ev;
            while (read(bare_in.fd[i], &ev, sizeof ev) == (ssize_t)sizeof ev)
                if (ev.type == EV_KEY) {
                    if (ev.code == BTN_TL || ev.code == KEY_Q) l = ev.value;
                    if (ev.code == BTN_TR || ev.code == KEY_E) r = ev.value;
                }
        }
        if (l && r) {
            bare_say("screen %s can be read", which);
            bare_choose_screen(which, 1);
            return;
        }
        usleep(10000);
    }
    bare_say("nobody could read screen %s, starting again with %s", which, other);
    fflush(stdout);
    exit(77);           /* process 1 starts the handheld again */
}

/* === What a frame costs =================================================== */

/* Three things are kept apart for each picture of a game: the program's own
 * work, how long it waited for the card (or worked for it), and whether the
 * picture came late. The build has the linker lead every call that touches
 * files through here. */
static __thread struct { int depth; int64_t took, cpu; } bare_files;

static int64_t bare_cpu(void) {
    struct timespec t;
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t);
    return (int64_t)t.tv_sec * 1000000 + t.tv_nsec / 1000;
}

#define BARE_FILES(type, name, takes, gives)                                  \
    extern type __real_##name takes;                                          \
    type __wrap_##name takes {                                                \
        if (bare_files.depth) return __real_##name gives;                     \
        int64_t wall = bare_us(), cpu = bare_cpu();                           \
        bare_files.depth = 1;                                                 \
        type r = __real_##name gives;                                         \
        bare_files.depth = 0;                                                 \
        bare_files.took += bare_us() - wall;                                  \
        bare_files.cpu += bare_cpu() - cpu;                                   \
        return r;                                                             \
    }
static void bare_keep_wait(const char *path);

extern FILE *__real_fopen(const char *path, const char *how);
FILE *__wrap_fopen(const char *path, const char *how) {
    if (bare_files.depth) return __real_fopen(path, how);
    int64_t wall = bare_us(), cpu = bare_cpu();
    bare_keep_wait(path);
    FILE *f = __real_fopen(path, how);
    bare_files.took += bare_us() - wall;
    bare_files.cpu += bare_cpu() - cpu;
    return f;
}
BARE_FILES(int, fclose, (FILE *f), (f))
BARE_FILES(int, fflush, (FILE *f), (f))
BARE_FILES(size_t, fread, (void *to, size_t size, size_t n, FILE *f), (to, size, n, f))
BARE_FILES(size_t, fwrite, (const void *from, size_t size, size_t n, FILE *f), (from, size, n, f))
BARE_FILES(int, fsync, (int fd), (fd))

/* === Files that must not be lost ========================================== */

/* The program writes a save as X.new and renames that to X. On the FAT of a card
 * a rename is several steps, and a handheld is switched off at any moment, so
 * here it is something else:
 *   1. X.new gets a mark at its end that says it is whole, and goes to the card.
 *   2. Its content is written over X, and that goes to the card.
 *   3. X.new is removed.
 * Whatever is cut off, one of them is whole, and when the card is found the next
 * time a whole X.new becomes X (bare_keep_repair).
 *
 * A card can take long for that, and games save while they run: a thread waits
 * for the card, and the game goes on. Who wants to use such a file meanwhile
 * waits for the thread. */
#define BARE_SAVES BARE_CARD "/save/omgos"
#define BARE_WHOLE "OMGWHOLE"

static struct {
    pthread_mutex_t lock;
    pthread_cond_t wake, done;
    pthread_t thread;
    int runs, busy, failed;
    char from[512], to[512];
} bare_keep = { .lock = PTHREAD_MUTEX_INITIALIZER, .wake = PTHREAD_COND_INITIALIZER, .done = PTHREAD_COND_INITIALIZER };

extern int syncfs(int fd);          /* only declared for those that define _GNU_SOURCE */
extern int __real_renameat(int from_at, const char *from, int to_at, const char *to);
extern int __real_fstatat(int at, const char *path, struct stat *st, int how);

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

/* 0, or what went wrong. */
static int bare_keep_now(const char *from, const char *to) {
    int64_t begin = bare_us();
    int wrong = 0, fd = open(from, O_RDWR | O_CLOEXEC);
    size_t n = 0;
    uint8_t *p = fd < 0 ? NULL : bare_read_all(fd, &n);
    if (p) {
        uint32_t size = (uint32_t)n, sum = bare_sum(p, n);
        memcpy(p + n, BARE_WHOLE, 8);
        memcpy(p + n + 8, &size, 4);
        memcpy(p + n + 12, &sum, 4);
        if (bare_write_all(fd, p + n, 16) != 0 || fsync(fd) != 0 || syncfs(fd) != 0) wrong = errno;
        if (!wrong && bare_write_over(to, p, n) != 0) wrong = errno;
        if (!wrong && unlink(from) != 0) wrong = errno;
    } else {
        wrong = errno;
    }
    free(p);
    if (fd >= 0) close(fd);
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
        char from[600], to[600];
        size_t n = strlen(e->d_name), size = 0;
        if (n < 5 || n > 400 || strcmp(e->d_name + n - 4, ".new") != 0) continue;
        snprintf(from, sizeof from, "%s/%s", BARE_SAVES, e->d_name);
        snprintf(to, sizeof to, "%s/%.*s", BARE_SAVES, (int)(n - 4), e->d_name);
        int fd = open(from, O_RDONLY | O_CLOEXEC);
        uint8_t *p = fd < 0 ? NULL : bare_read_all(fd, &size);
        if (fd >= 0) close(fd);
        uint32_t said[2] = { 0, 0 };
        if (p && size >= 16) memcpy(said, p + size - 8, 8);
        if (p && size > 16 && memcmp(p + size - 16, BARE_WHOLE, 8) == 0 && said[0] == size - 16 && said[1] == bare_sum(p, size - 16)) {
            if (bare_write_over(to, p, size - 16) == 0 && unlink(from) == 0) bare_say("the last save was cut off: finished %s", to);
            else bare_say("cannot finish %s: %s", to, strerror(errno));
        } else {
            /* The old one was not touched yet. */
            bare_say("the last save was cut off early: %s stays as it was before", to);
            unlink(from);
        }
        free(p);
    }
    closedir(d);
}

static void *bare_keeper(void *none) {
    (void)none;
    pthread_mutex_lock(&bare_keep.lock);
    for (;;) {
        while (!bare_keep.busy) pthread_cond_wait(&bare_keep.wake, &bare_keep.lock);
        pthread_mutex_unlock(&bare_keep.lock);
        int wrong = bare_keep_now(bare_keep.from, bare_keep.to);
        pthread_mutex_lock(&bare_keep.lock);
        bare_keep.busy = 0;
        bare_keep.failed = wrong;
        pthread_cond_broadcast(&bare_keep.done);
    }
}

/* X itself, X.new and X.bak; NULL: whatever it is. */
static void bare_keep_wait(const char *path) {
    if (!bare_keep.runs) return;
    pthread_mutex_lock(&bare_keep.lock);
    while (bare_keep.busy && (!path || strncmp(path, bare_keep.to, strlen(bare_keep.to)) == 0))
        pthread_cond_wait(&bare_keep.done, &bare_keep.lock);
    pthread_mutex_unlock(&bare_keep.lock);
}

static void bare_keep_end(void) { bare_keep_wait(NULL); }

/* A save that is on its way is there: nobody has to wait to hear that. */
int __wrap_fstatat(int at, const char *path, struct stat *st, int how) {
    if (bare_keep.runs) {
        pthread_mutex_lock(&bare_keep.lock);
        int same = bare_keep.busy && strcmp(path, bare_keep.to) == 0;
        pthread_mutex_unlock(&bare_keep.lock);
        if (same && __real_fstatat(at, bare_keep.from, st, how) == 0) return 0;
    }
    return __real_fstatat(at, path, st, how);
}

int __wrap_renameat(int from_at, const char *from, int to_at, const char *to) {
    int64_t wall = bare_us(), cpu = bare_cpu();
    size_t n = strlen(from), k = strlen(to);
    int wrong = 0;
    if (from_at != AT_FDCWD || to_at != AT_FDCWD || n != k + 4 || n >= sizeof bare_keep.from ||
        strncmp(from, to, k) != 0 || strcmp(from + k, ".new") != 0) return __real_renameat(from_at, from, to_at, to);
    bare_keep_wait(NULL);
    if (!bare_keep.runs && pthread_create(&bare_keep.thread, NULL, bare_keeper, NULL) == 0) {
        bare_keep.runs = 1;
        atexit(bare_keep_end);
    }
    if (bare_keep.runs) {
        pthread_mutex_lock(&bare_keep.lock);
        strcpy(bare_keep.from, from);
        strcpy(bare_keep.to, to);
        wrong = bare_keep.failed;           /* of the time before: the program tries again */
        bare_keep.failed = 0;
        bare_keep.busy = 1;
        pthread_cond_signal(&bare_keep.wake);
        pthread_mutex_unlock(&bare_keep.lock);
    } else {
        bare_files.depth++;
        wrong = bare_keep_now(from, to);
        bare_files.depth--;
    }
    bare_files.took += bare_us() - wall;
    bare_files.cpu += bare_cpu() - cpu;
    errno = wrong;
    return wrong ? -1 : 0;
}

static struct {
    int64_t last_cpu, last_wall, last_took, last_files, begin;
    int64_t work, work_most, card, card_most, over;
    int64_t dry;
    int frames, late, w;
} bare_cost;

static long bare_number(const char *path) {
    long v = 0;
    FILE *f = fopen(path, "re");
    if (f) { if (fscanf(f, "%ld", &v) != 1) v = 0; fclose(f); }
    return v;
}

/* The warmest of the processor's sensors, in degrees; 0: not known. */
static long bare_heat(void) {
    char path[] = "/sys/class/thermal/thermal_zone0/temp";
    long most = 0;
    for (int i = 0; i < 4; i++) {
        path[sizeof "/sys/class/thermal/thermal_zone" - 1] = '0' + i;
        long v = bare_number(path);
        if (v > most) most = v;
    }
    return most / 1000;
}

static void bare_say_cost(int64_t wall) {
    if (bare_cost.frames >= 60)
        bare_say("%d pictures %d wide in %lld ms: %lld us of work each, %lld at most, %lld took more than 16700; "
                 "the card took %lld us in all, %lld at most; %d came late; the sound ran dry %lld times; %ld MHz, %ld degrees",
                 bare_cost.frames, bare_cost.w, (long long)((wall - bare_cost.begin) / 1000),
                 (long long)(bare_cost.work / bare_cost.frames), (long long)bare_cost.work_most, (long long)bare_cost.over,
                 (long long)bare_cost.card, (long long)bare_cost.card_most, bare_cost.late,
                 (long long)(bare_snd.breaks - bare_cost.dry),
                 bare_number("/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq") / 1000, bare_heat());
    bare_cost.work = bare_cost.work_most = bare_cost.card = bare_cost.card_most = bare_cost.over = 0;
    bare_cost.frames = bare_cost.late = 0;
    bare_cost.dry = bare_snd.breaks;
    bare_cost.begin = wall;
}

/* Called with each picture; w: how wide it is. The list and the menus are as
 * wide as the screen and are not counted. */
static void bare_note_frame(int w) {
    int64_t cpu = bare_cpu(), wall = bare_us();
    if (w != bare_cost.w) {
        if (bare_cost.w && bare_cost.w < bare.w) bare_say_cost(bare_cost.last_wall);
        bare_cost.w = w;
        bare_cost.begin = wall;
        bare_cost.dry = bare_snd.breaks;
    } else if (w < bare.w) {
        int64_t card = bare_files.took - bare_cost.last_took;
        int64_t work = cpu - bare_cost.last_cpu - (bare_files.cpu - bare_cost.last_files);
        bare_cost.frames++;
        bare_cost.work += work;
        bare_cost.card += card;
        if (work > bare_cost.work_most) bare_cost.work_most = work;
        if (card > bare_cost.card_most) bare_cost.card_most = card;
        if (work > 16700) bare_cost.over++;
        if (wall - bare_cost.last_wall > 25000) bare_cost.late++;
        if (bare_cost.frames >= 600) bare_say_cost(wall);
    }
    bare_cost.last_cpu = bare_cpu();
    bare_cost.last_wall = bare_us();
    bare_cost.last_took = bare_files.took;
    bare_cost.last_files = bare_files.cpu;
}

static int bare_boot_number(void) {
    int n = 0;
    FILE *f = fopen(BARE_LOGS "/count.txt", "re");
    if (f) { if (fscanf(f, "%d", &n) != 1) n = 0; fclose(f); }
    char text[16];
    snprintf(text, sizeof text, "%d\n", ++n);
    bare_write_file(BARE_LOGS "/count.txt", text);
    return n;
}

__attribute__((constructor)) static void omg_first_program(int argc, char **argv) {
    if (getpid() != 1) return;
    bare_begin();
    int c = open("/dev/console", O_RDWR | O_CLOEXEC);
    if (c >= 0) { dup2(c, 0); dup2(c, 1); dup2(c, 2); }
    bare_say("OMG OS for the RG35XXSP, " BARE_WHICH);

    int have_card = bare_mount_card();
    char base[96], path[128];
    if (have_card) {
        mkdir(BARE_LOGS, 0755);
        int n = bare_boot_number();
        snprintf(base, sizeof base, BARE_LOGS "/start-%03d", n);
        snprintf(path, sizeof path, "%s-program.txt", base);
        int log = open(path, O_WRONLY | O_CREAT | O_TRUNC | O_APPEND | O_CLOEXEC, 0644);
        if (log >= 0) { bare_say("log %s", path); dup2(log, 1); dup2(log, 2); close(log); }
        snprintf(path, sizeof path, "%s-kernel.txt", base);
        bare_kernel_log(path);
        bare_last_time(base);
        bare_keep_repair();
        sync();
    } else {
        bare_say("THE CARD WAS NOT FOUND. A photo of this screen helps.");
    }

    for (int tries = 0; tries < 3; tries++) {
        pid_t child = fork();
        if (child == 0) {
            setsid();
            if (have_card && chdir(BARE_CARD "/omgos") < 0) bare_say("no omgos on the card");
            setenv("HOME", "/tmp", 1);
            /* OMG OS says "--boot" to its first program; the launcher does
             * not know that word. */
            char *alone[] = { argv[0], NULL };
            if (argc > 1) execv(argv[0], alone);
            return;                         /* and main() begins */
        }
        int64_t begin = bare_us(), noted = 0;
        int status = 0, facts = 0;
        pid_t got = 0;
        while (child > 0 && (got = waitpid(child, &status, WNOHANG)) != child) {
            while (got > 0) got = waitpid(-1, NULL, WNOHANG);
            usleep(100000);
            int64_t t = bare_us() - begin;
            /* When the picture is there, note how the hardware is set up;
             * the kernel's words are written out first, in case that stops it. */
            if (have_card && !facts && t > 4000000) {
                facts = 1;
                snprintf(path, sizeof path, "%s-kernel.txt", base);
                bare_kernel_log(path);
                sync();
                snprintf(path, sizeof path, "%s-machine.txt", base);
                bare_facts(path);
            }
            /* What is written gets to the card soon, most of all at the start:
             * whoever sees nothing on the screen switches off. */
            if (have_card && t - noted > (t < 60000000 ? 2000000 : 10000000)) { noted = t; sync(); }
        }
        if (have_card) {
            snprintf(path, sizeof path, "%s-kernel.txt", base);
            bare_kernel_log(path);
        }
        if (WIFEXITED(status) && WEXITSTATUS(status) == 0) { bare_say("the end"); bare_end(0); }
        if (WIFEXITED(status) && WEXITSTATUS(status) == 77) bare_end(1);
        bare_say("the program ended with %s %d", WIFSIGNALED(status) ? "signal" : "code",
                 WIFSIGNALED(status) ? WTERMSIG(status) : WEXITSTATUS(status));
        sync();
        if (c >= 0) dprintf(c, "\nOMG OS stopped with %s %d (try %d of 3). The log is on the card in omgos/logs.\n",
                            WIFSIGNALED(status) ? "signal" : "code",
                            WIFSIGNALED(status) ? WTERMSIG(status) : WEXITSTATUS(status), tries + 1);
        sleep(have_card ? 5 : 20);
    }
    sleep(30);
    bare_end(0);
}
