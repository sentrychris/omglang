/*
 * omg_bare_os.h: the parts of omg_bare_hal.h for OMG OS's own kernel
 *
 * Screen: whole pictures written to /dev/fb0; the kernel shows each at the
 * next turn of the screen and makes the writer wait when two are ahead.
 * Sound: /dev/dsp. The kernel mounts cards by itself in /media, under the
 * name of the volume.
 */
#include <sys/soundcard.h>

#define BARE_WHICH "with its own kernel"
#define BARE_NAME "own"

/* === Screen =============================================================== */

static int bare_ioctl(int fd, unsigned long what, void *arg) {
    int r;
    do r = ioctl(fd, what, arg); while (r < 0 && errno == EINTR);
    return r;
}

static int bare_open_screen(void) {
    int w = 0, h = 0;
    FILE *f = fopen("/sys/class/graphics/fb0/virtual_size", "re");
    if (f) { if (fscanf(f, "%d,%d", &w, &h) != 2) w = 0; fclose(f); }
    bare.fd = open("/dev/fb0", O_RDWR | O_CLOEXEC);
    if (bare.fd < 0 || w < 160 || w > 2048 || h < 144 || h > 2048) {
        bare_say("no screen: %d by %d, %s", w, h, bare.fd < 0 ? strerror(errno) : "it opens");
        return 0;
    }
    bare.w = w;
    bare.h = h;
    BareBuffer *b = &bare.buf[0];
    b->pitch = (uint32_t)w * 4;
    b->size = (uint64_t)b->pitch * (uint64_t)h;
    b->mem = (uint8_t *)calloc(1, b->size);
    if (!b->mem) return 0;
    bare.stop = 0;
    bare_say("screen %d by %d", w, h);
    bare_screen(1);                         /* if the program stopped while it slept */
    bare_brightness(75);
    return 1;
}

/* The kernel copies what it is given, so one buffer is enough. */
static BareBuffer *bare_next_buffer(void) { return &bare.buf[0]; }

static void bare_show_buffer(BareBuffer *b) {
    static int said;
    ssize_t n;
    do n = pwrite(bare.fd, b->mem, b->size, 0); while (n < 0 && errno == EINTR);
    if (n != (ssize_t)b->size && !said) { said = 1; bare_say("the screen took %zd of %llu bytes: %s", n, (unsigned long long)b->size, strerror(errno)); }
}

static void bare_close_screen(void) {
    close(bare.fd);
    bare.fd = -1;
    free(bare.buf[0].mem);
    bare.buf[0].mem = NULL;
}

/* === Sound ================================================================ */

static int bare_playing;                /* something was written since the start */

static void bare_open_mixer(void) { bare_set_volume(bare_snd.volume); }

static void bare_give(const char *path, int value) {
    char text[16];
    snprintf(text, sizeof text, "%d", value);
    bare_put(path, text);
}

static void bare_set_volume(int step) { bare_give("/sys/class/sound/card0/volume", step * 10); }

static int bare_open_pcm(int rate, int channels) {
    int fd = open("/dev/dsp", O_WRONLY | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) { bare_say("no sound: %s", strerror(errno)); return 0; }
    int c = channels, r = rate, f = AFMT_S16_LE;
    if (bare_ioctl(fd, SNDCTL_DSP_SETFMT, &f) < 0 || bare_ioctl(fd, SNDCTL_DSP_CHANNELS, &c) < 0
        || bare_ioctl(fd, SNDCTL_DSP_SPEED, &r) < 0 || c != channels || f != AFMT_S16_LE) {
        bare_say("sound: %d a second, %d channels: got %d and %d", rate, channels, r, c);
        close(fd);
        return 0;
    }
    struct audio_buf_info room = {0};
    bare_ioctl(fd, SNDCTL_DSP_GETOSPACE, &room);
    bare_snd.fd = fd;
    bare_playing = 0;
    bare_say("sound %d a second, %d channels, room for %d bytes", r, c, room.bytes);
    return 1;
}

static int64_t bare_queued(void) {
    int bytes = 0;
    if (bare_ioctl(bare_snd.fd, SNDCTL_DSP_GETODELAY, &bytes) < 0 || bytes < 0) return 0;
    return bytes / (2 * bare_snd.channels);
}

static int bare_write_pcm(const int16_t *pcm, int frames) {
    if (bare_playing && bare_queued() == 0) { bare_playing = 0; return -1; }
    ssize_t n = write(bare_snd.fd, pcm, (size_t)frames * 2 * (size_t)bare_snd.channels);
    if (n <= 0) return 0;
    bare_playing = 1;
    return (int)(n / (2 * bare_snd.channels));
}

static void bare_stop_pcm(void) {
    ioctl(bare_snd.fd, SNDCTL_DSP_RESET);
    bare_playing = 0;
}

static void bare_start_pcm(void) { bare_playing = 0; }

/* === The machine ========================================================== */

static int bare_light_is = 75;

static void bare_light(int on) { bare_give("/sys/class/backlight/panel/brightness", on ? bare_light_is : 0); }

/* As Linux has it for screens without DRM: 4 is without power (FB_BLANK_POWERDOWN). */
static void bare_screen(int on) { bare_put("/sys/class/graphics/fb0/blank", on ? "0" : "4"); }

static void bare_brightness(int percent) {
    bare_light_is = percent;
    bare_light(1);
}

static void bare_copy_out(FILE *out, const char *path) {
    char buf[4096];
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return;
    fprintf(out, "--- %s\n", path);
    ssize_t n;
    while ((n = read(fd, buf, sizeof buf)) > 0) fwrite(buf, 1, (size_t)n, out);
    fputc('\n', out);
    close(fd);
}

/* What the kernel has said, one line for each record. */
static void bare_kernel_log(const char *path) {
    char buf[2100];
    int in = open("/dev/kmsg", O_RDONLY | O_NONBLOCK | O_CLOEXEC);
    if (in < 0) return;
    FILE *f = fopen(path, "we");
    if (!f) { bare_say("cannot write %s: %s", path, strerror(errno)); close(in); return; }
    for (;;) {
        ssize_t n = read(in, buf, sizeof buf - 1);
        if (n < 0 && (errno == EPIPE || errno == EINTR)) continue;     /* some were overwritten */
        if (n <= 0) break;
        buf[n] = 0;
        unsigned level, number;
        unsigned long long us;
        const char *text = strchr(buf, ';');
        if (text && sscanf(buf, "%u,%u,%llu", &level, &number, &us) == 3)
            fprintf(f, "[%5llu.%06llu] %s", us / 1000000, us % 1000000, text + 1);
    }
    fflush(f);
    fsync(fileno(f));
    fclose(f);
    close(in);
}

static void bare_facts(const char *path) {
    FILE *f = fopen(path, "we");
    if (!f) return;
    static const char *const files[] = {
        "/proc/version", "/proc/cmdline", "/proc/cpuinfo", "/proc/meminfo", "/proc/stat",
        "/proc/partitions", "/proc/mounts", "/proc/asound/card0/pcm0p/sub0/status",
        "/sys/class/power_supply/battery/capacity", "/sys/class/power_supply/battery/status",
        "/sys/class/power_supply/battery/voltage_now", "/sys/class/power_supply/battery/current_now",
        "/sys/devices/system/cpu/online", NULL };
    for (int i = 0; files[i]; i++) bare_copy_out(f, files[i]);
    fflush(f);
    fsync(fileno(f));
    fclose(f);
}

static char bare_volumes[2][300];       /* where the kernel has put the cards */

/* The launcher knows the cards as /mnt/mmc and /mnt/sdcard. */
static void bare_last_time(const char *base) { (void)base; }

/* Whether what is at /media/... is a card and no stick. /proc/mounts says which disk it is,
 * and the kernel calls those in the two slots "SD slot 1 NAME" (arm/sdmmc.omg). */
static int bare_is_card(const char *dir) {
    char line[512], path[128], model[32] = "";
    FILE *f = fopen("/proc/mounts", "re");
    while (f && fgets(line, sizeof line, f)) {
        char *at = strchr(line, ' '), *end = at ? strchr(at + 1, ' ') : NULL;
        if (!end || strncmp(line, "/dev/", 5) != 0) continue;
        *at++ = 0;
        *end = 0;
        char *to = at;                  /* a blank in a name is written \040 */
        for (char *c = at; *c; c++) {
            if (c[0] == '\\' && c[1] && c[2] && c[3]) { *to++ = (char)((c[1] - '0') * 64 + (c[2] - '0') * 8 + c[3] - '0'); c += 3; }
            else *to++ = *c;
        }
        *to = 0;
        if (strcmp(at, dir) != 0) continue;
        char *name = line + 5;
        name[strcspn(name, "0123456789")] = 0;
        snprintf(path, sizeof path, "/sys/block/%.32s/device/model", name);
        FILE *m = fopen(path, "re");
        if (m) { if (!fgets(model, sizeof model, m)) model[0] = 0; fclose(m); }
        break;
    }
    if (f) fclose(f);
    return strncmp(model, "SD slot ", 8) == 0;
}

/* The kernel puts a card that comes back at the same place. */
static void bare_card_again(void) { }

static int bare_mount_card(void) {
    mkdir("/mnt", 0755);
    int64_t begin = bare_us(), found = 0;
    while (bare_us() - begin < 10 * 1000000LL) {
        DIR *d = opendir("/media");
        struct dirent *e;
        while (d && (e = readdir(d)) != NULL) {
            char dir[300], mark[330];
            if (e->d_name[0] == '.') continue;
            snprintf(dir, sizeof dir, "/media/%s", e->d_name);
            snprintf(mark, sizeof mark, "%s/omgos/card.txt", dir);
            int which = access(mark, F_OK) != 0;
            if (bare_volumes[which][0] || !bare_is_card(dir)) continue;
            snprintf(bare_volumes[which], sizeof bare_volumes[which], "%s", dir);
            const char *as = which ? "/mnt/sdcard" : BARE_CARD;
            if (symlink(dir, as) < 0) bare_say("cannot make %s: %s", as, strerror(errno));
            bare_say("%s %s after %lld ms", which ? "second card" : "card", dir, (long long)(bare_us() - begin) / 1000);
        }
        if (d) closedir(d);
        /* Half a second more for the one in the second slot. */
        if (bare_volumes[0][0] && !found) found = bare_us();
        if (bare_volumes[1][0] || (found && bare_us() - found > 500000)) break;
        usleep(20000);
    }
    return bare_volumes[0][0] != 0;
}

/* The kernel brings up sticks beside the cards. */
static void bare_find_sticks(void) {
    DIR *d = opendir("/media");
    struct dirent *e;
    while (d && (e = readdir(d)) != NULL) {
        char dir[300];
        if (e->d_name[0] == '.') continue;
        snprintf(dir, sizeof dir, "/media/%s", e->d_name);
        if (!bare_is_card(dir)) bare_stick_seen(e->d_name);
    }
    if (d) closedir(d);
}

static int bare_stick_open(const char *name, const char *dir) {
    char at[300];
    snprintf(at, sizeof at, "/media/%s", name);
    mkdir(BARE_STICKS, 0755);
    return symlink(at, dir) == 0;
}

static void bare_stick_close(const char *dir) { unlink(dir); }

static void bare_begin(void) {
    mkdir("/tmp", 0777);
}

static void bare_end(int again) {
    /* The log is a file on the card: let go of it, so that the volume can be
     * closed in good order. */
    int nowhere = open("/dev/null", O_WRONLY | O_CLOEXEC);
    fflush(stdout);
    if (chdir("/") < 0) { }
    dup2(nowhere, 1);
    dup2(nowhere, 2);
    sync();
    for (int i = 0; i < 2; i++)
        if (bare_volumes[i][0]) umount(bare_volumes[i]);
    int fd = open("/proc/sysrq-trigger", O_WRONLY | O_CLOEXEC);
    if (fd >= 0 && write(fd, again ? "b" : "o", 1) < 0) { }
    for (;;) pause();
}

/* The kernel stops when its first program ends, and then the other system comes. */
static void bare_give_up(void) {
    sync();
    _exit(1);
}
