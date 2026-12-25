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
    if (!bare_option("omg.screen", which, sizeof which)) return;
    bare_option("omg.sure", sure, sizeof sure);
    if (strcmp(sure, "1") == 0) return;
    const char *other = strcmp(which, "a") == 0 ? "b" : "a";
    bare_choose_screen(other, 0);
    BareBuffer *b = &bare.buf[0];
    uint32_t *mem = (uint32_t *)b->mem;
    int stride = (int)(b->pitch / 4), l = 0, r = 0;
    int64_t begin = bare_us();
    for (int left = -1;;) {
        int now = 45 - (int)((bare_us() - begin) / 1000000);
        if (now <= 0) break;
        if (now != left) {
            char line[64];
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
            bare_changed(b);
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

static struct { int64_t last_cpu, last_wall, sum, most, frames, late, begin; } bare_cost;

static long bare_number(const char *path) {
    long v = 0;
    FILE *f = fopen(path, "re");
    if (f) { if (fscanf(f, "%ld", &v) != 1) v = 0; fclose(f); }
    return v;
}

static void bare_note_frame(void) {
    struct timespec t;
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t);
    int64_t cpu = (int64_t)t.tv_sec * 1000000 + t.tv_nsec / 1000, wall = bare_us();
    if (bare_cost.last_cpu && wall - bare_cost.last_wall < 200000) {
        int64_t d = cpu - bare_cost.last_cpu;
        bare_cost.sum += d;
        bare_cost.frames++;
        if (d > bare_cost.most) bare_cost.most = d;
        if (wall - bare_cost.last_wall > 25000) bare_cost.late++;
    }
    bare_cost.last_cpu = cpu;
    bare_cost.last_wall = wall;
    if (bare_cost.frames >= 600) {
        bare_say("600 pictures in %lld ms: %lld us of processor time each, %lld at most, %lld came late; %ld MHz, %ld degrees",
                 (long long)((wall - bare_cost.begin) / 1000), (long long)(bare_cost.sum / bare_cost.frames),
                 (long long)bare_cost.most, (long long)bare_cost.late,
                 bare_number("/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq") / 1000,
                 bare_number("/sys/class/thermal/thermal_zone0/temp") / 1000);
        bare_cost.sum = bare_cost.most = bare_cost.frames = bare_cost.late = 0;
        bare_cost.begin = wall;
    }
    if (bare_cost.begin == 0) bare_cost.begin = wall;
}

/* === The machine ========================================================== */

static void bare_light(int on) {
    DIR *d = opendir("/sys/class/backlight");
    if (!d) return;
    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        if (e->d_name[0] == '.') continue;
        char path[320];
        snprintf(path, sizeof path, "/sys/class/backlight/%s/bl_power", e->d_name);
        int fd = open(path, O_WRONLY | O_CLOEXEC);
        if (fd >= 0) { if (write(fd, on ? "0" : "4", 1) < 0) { } close(fd); }
    }
    closedir(d);
}

static void bare_brightness(int percent) {
    DIR *d = opendir("/sys/class/backlight");
    if (!d) return;
    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        if (e->d_name[0] == '.') continue;
        char path[320];
        int most = 0;
        snprintf(path, sizeof path, "/sys/class/backlight/%s/max_brightness", e->d_name);
        FILE *f = fopen(path, "re");
        if (f) { if (fscanf(f, "%d", &most) != 1) most = 0; fclose(f); }
        snprintf(path, sizeof path, "/sys/class/backlight/%s/brightness", e->d_name);
        f = most > 0 ? fopen(path, "we") : NULL;
        if (f) { fprintf(f, "%d\n", most * percent / 100); fclose(f); }
        bare_say("light %s: %d of %d", e->d_name, most * percent / 100, most);
    }
    closedir(d);
}

static void bare_copy_out(FILE *out, const char *path) {
    char buf[4096];
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return;
    fprintf(out, "--- %s\n", path);
    ssize_t n;
    while ((n = read(fd, buf, sizeof buf)) > 0)
        for (ssize_t i = 0; i < n; i++) fputc(buf[i] ? buf[i] : ' ', out);
    fputc('\n', out);
    close(fd);
}

static void bare_copy_dir(FILE *out, const char *dir, const char *const *names) {
    DIR *d = opendir(dir);
    if (!d) return;
    struct dirent *e;
    while ((e = readdir(d)) != NULL) {
        if (e->d_name[0] == '.') continue;
        for (int i = 0; names[i]; i++) {
            char path[512];
            snprintf(path, sizeof path, "%s/%s/%s", dir, e->d_name, names[i]);
            bare_copy_out(out, path);
        }
    }
    closedir(d);
}

/* Registers as the kernel's drivers have set them. Our own kernel will have
 * to set the same ones, and this shows what is right on this very machine.
 * Only blocks that are switched on and can be read without side effects:
 * no FIFO, nothing that clears itself. */
static void bare_registers(FILE *out) {
    static const struct { uint32_t at, bytes; const char *what; } parts[] = {
        { 0x03001000, 0x1000, "clocks (CCU)" },
        { 0x0300B000, 0x0400, "pins (PIO)" },
        { 0x07010000, 0x0320, "clocks of the always-on part (PRCM)" },
        { 0x07022000, 0x0100, "pins of the always-on part" },
        { 0x0300A000, 0x0100, "brightness (PWM)" },
        { 0x06510000, 0x0100, "screen paths (TCON top)" },
        { 0x06511000, 0x0200, "screen timing (TCON LCD0)" },
        { 0x01008000, 0x0100, "display engine clocks" },
        { 0x01008100, 0x0040, "display engine top" },
        { 0x01280000, 0x0200, "display engine mixer" },
        { 0x01100000, 0x0200, "display engine plane 0" },
        { 0x05096000, 0x0004, "sound codec, first register" },
    };
    int fd = open("/dev/mem", O_RDONLY | O_SYNC | O_CLOEXEC);
    if (fd < 0) { fprintf(out, "no /dev/mem: %s\n", strerror(errno)); return; }
    for (size_t i = 0; i < sizeof parts / sizeof parts[0]; i++) {
        uint32_t page = parts[i].at & ~4095u, in = parts[i].at & 4095u;
        size_t len = (in + parts[i].bytes + 4095u) & ~4095u;
        void *p = mmap(NULL, len, PROT_READ, MAP_SHARED, fd, page);
        fprintf(out, "--- %08x %s\n", parts[i].at, parts[i].what);
        if (p == MAP_FAILED) { fprintf(out, "cannot be read: %s\n", strerror(errno)); continue; }
        fflush(out);
        const volatile uint32_t *r = (const volatile uint32_t *)((const uint8_t *)p + in);
        for (uint32_t o = 0; o < parts[i].bytes; o += 16) {
            uint32_t v[4] = {0};
            for (uint32_t k = 0; k < 4 && o + k * 4 < parts[i].bytes; k++) v[k] = r[o / 4 + k];
            if (v[0] | v[1] | v[2] | v[3])
                fprintf(out, "%08x: %08x %08x %08x %08x\n", parts[i].at + o, v[0], v[1], v[2], v[3]);
        }
        munmap(p, len);
    }
    close(fd);
}

static void bare_kernel_log(const char *path) {
    int n = klogctl(10, NULL, 0);           /* how large it is */
    if (n <= 0) return;
    char *buf = (char *)malloc((size_t)n);
    if (!buf) return;
    n = klogctl(3, buf, n);                 /* all of it */
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd >= 0) {
        if (n > 0 && write(fd, buf, (size_t)n) < 0) bare_say("cannot write %s: %s", path, strerror(errno));
        fsync(fd);
        close(fd);
    }
    free(buf);
}

static void bare_facts(const char *path) {
    FILE *f = fopen(path, "we");
    if (!f) return;
    static const char *const files[] = {
        "/proc/version", "/proc/cmdline", "/proc/device-tree/model", "/proc/device-tree/compatible",
        "/proc/cpuinfo", "/proc/meminfo", "/proc/partitions", "/proc/interrupts", "/proc/asound/cards",
        "/proc/bus/input/devices", "/sys/devices/system/cpu/online",
        "/sys/devices/system/cpu/cpu0/cpufreq/scaling_available_frequencies",
        "/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq",
        "/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor",
        "/sys/kernel/debug/clk/clk_summary", "/sys/kernel/debug/regulator/regulator_summary",
        "/sys/kernel/debug/dri/0/state", "/sys/kernel/debug/gpio", NULL };
    for (int i = 0; files[i]; i++) bare_copy_out(f, files[i]);
    static const char *const power[] = { "type", "status", "capacity", "voltage_now", "current_now", "online", NULL };
    bare_copy_dir(f, "/sys/class/power_supply", power);
    static const char *const heat[] = { "type", "temp", NULL };
    bare_copy_dir(f, "/sys/class/thermal", heat);
    fflush(f);
    fsync(fileno(f));
    bare_registers(f);
    fflush(f);
    fsync(fileno(f));
    fclose(f);
}

static int bare_mount_card(void) {
    mkdir("/mnt", 0755);
    mkdir(BARE_CARD, 0755);
    mkdir("/mnt/sdcard", 0755);
    int mine = 0;
    for (int turn = 0; turn < 100 && !mine; turn++) {
        static const char *const names[] = { "mmcblk0p1", "mmcblk1p1", "mmcblk2p1", "vda1", "vdb1", NULL };
        for (int i = 0; names[i]; i++) {
            char dev[32];
            snprintf(dev, sizeof dev, "/dev/%s", names[i]);
            if (access(dev, F_OK) != 0) continue;
            if (!mine && mount(dev, BARE_CARD, "vfat", MS_NOATIME, "utf8,flush,errors=continue") == 0) {
                if (access(BARE_CARD "/omgos/card.txt", F_OK) == 0) { mine = 1; bare_say("card %s", dev); continue; }
                umount(BARE_CARD);
            }
        }
        if (!mine) usleep(100000);
    }
    /* The second slot, for games: whatever file system Windows gave it. */
    if (mine) {
        static const char *const second[] = { "mmcblk1p1", "mmcblk2p1", "mmcblk0p1", NULL };
        for (int i = 0; second[i]; i++) {
            char dev[32];
            snprintf(dev, sizeof dev, "/dev/%s", second[i]);
            if (access(dev, F_OK) != 0) continue;
            if (mount(dev, "/mnt/sdcard", "exfat", MS_NOATIME, "") == 0 || mount(dev, "/mnt/sdcard", "vfat", MS_NOATIME, "utf8,flush") == 0) {
                if (access("/mnt/sdcard/omgos/card.txt", F_OK) == 0) { umount("/mnt/sdcard"); continue; }
                bare_say("second card %s", dev);
                break;
            }
        }
    }
    return mine;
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

static void bare_end(int again) {
    /* The log is a file on the card: let go of it, or the card stays in use
     * and Windows wants to repair it. */
    int nowhere = open("/dev/null", O_WRONLY | O_CLOEXEC);
    fflush(stdout);
    if (chdir("/") < 0) { }
    dup2(nowhere, 1);
    dup2(nowhere, 2);
    sync();
    static const char *const cards[] = { "/mnt/sdcard", BARE_CARD, NULL };
    for (int i = 0; cards[i]; i++)
        if (umount(cards[i]) < 0 && errno == EBUSY) mount(NULL, cards[i], NULL, MS_REMOUNT | MS_RDONLY, NULL);
    sync();
    reboot(again ? RB_AUTOBOOT : RB_POWER_OFF);
    for (;;) pause();
}

__attribute__((constructor)) static void omg_first_program(void) {
    if (getpid() != 1) return;
    mkdir("/dev", 0755); mkdir("/proc", 0755); mkdir("/sys", 0755); mkdir("/tmp", 0777);
    mount("dev", "/dev", "devtmpfs", 0, "");
    mount("proc", "/proc", "proc", 0, "");
    mount("sys", "/sys", "sysfs", 0, "");
    mount("debug", "/sys/kernel/debug", "debugfs", 0, "");
    mount("tmp", "/tmp", "tmpfs", 0, "");
    int c = open("/dev/console", O_RDWR | O_CLOEXEC);
    if (c >= 0) { dup2(c, 0); dup2(c, 1); dup2(c, 2); }
    int fd = open("/proc/cmdline", O_RDONLY | O_CLOEXEC);
    if (fd >= 0) { ssize_t n = read(fd, bare_cmdline, sizeof bare_cmdline - 1); if (n > 0) bare_cmdline[n] = 0; close(fd); }
    bare_say("OMG OS for the RG35XXSP, first card");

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
    } else {
        bare_say("THE CARD WAS NOT FOUND. A photo of this screen helps.");
    }

    for (int tries = 0; tries < 3; tries++) {
        pid_t child = fork();
        if (child == 0) {
            setsid();
            if (have_card && chdir(BARE_CARD "/omgos") < 0) bare_say("no omgos on the card");
            setenv("HOME", "/tmp", 1);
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
            if (have_card && t - noted > 20000000) { noted = t; sync(); }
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
