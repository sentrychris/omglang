/*
 * omg_bare_linux.h: the parts of omg_bare_hal.h for a Linux kernel
 *
 * Screen: DRM with buffers in plain memory. Sound: the ALSA kernel interface.
 */
#include <linux/blkpg.h>
#include <sys/klog.h>
#include <sys/sysmacros.h>
#include <drm/drm.h>
#include <drm/drm_mode.h>
#include <sound/asound.h>

#define BARE_WHICH "first card"
#define BARE_NAME "linux"

/* === Screen =============================================================== */

static int bare_ioctl(int fd, unsigned long what, void *arg) {
    int r;
    do r = ioctl(fd, what, arg); while (r < 0 && (errno == EINTR || errno == EAGAIN));
    return r;
}

static struct {
    uint32_t connector, crtc;
    struct drm_mode_modeinfo mode;
    int shown, next;        /* buffer on the screen, buffer asked for (-1: none) */
} drm = { .shown = -1, .next = -1 };

/* The first connected screen of a card, its best mode and something to
 * drive it. The panel comes before HDMI, because its connector does. */
static int bare_find_screen(int fd) {
    uint32_t cons[16], crtcs[16], encs[16];
    struct drm_mode_card_res res = {0};
    res.connector_id_ptr = (uintptr_t)cons;
    res.crtc_id_ptr = (uintptr_t)crtcs;
    res.encoder_id_ptr = (uintptr_t)encs;
    res.count_connectors = res.count_crtcs = res.count_encoders = 16;
    if (bare_ioctl(fd, DRM_IOCTL_MODE_GETRESOURCES, &res) < 0) return 0;
    if (res.count_connectors > 16) res.count_connectors = 16;
    if (res.count_crtcs > 16) res.count_crtcs = 16;
    for (uint32_t i = 0; i < res.count_connectors; i++) {
        static struct drm_mode_modeinfo modes[64];
        uint32_t props[64], cenc[16];
        uint64_t vals[64];
        struct drm_mode_get_connector con = {0};
        con.connector_id = cons[i];
        if (bare_ioctl(fd, DRM_IOCTL_MODE_GETCONNECTOR, &con) < 0) continue;
        bare_say("connector %u type %u connection %u modes %u",
                 con.connector_id, con.connector_type, con.connection, con.count_modes);
        if (con.connection != 1 || con.count_modes == 0) continue;
        if (con.count_modes > 64) con.count_modes = 64;
        if (con.count_props > 64) con.count_props = 64;
        if (con.count_encoders > 16) con.count_encoders = 16;
        con.modes_ptr = (uintptr_t)modes;
        con.props_ptr = (uintptr_t)props;
        con.prop_values_ptr = (uintptr_t)vals;
        con.encoders_ptr = (uintptr_t)cenc;
        if (bare_ioctl(fd, DRM_IOCTL_MODE_GETCONNECTOR, &con) < 0) continue;
        int best = 0;
        for (uint32_t m = 0; m < con.count_modes && m < 64; m++) {
            bare_say("  mode %ux%u@%u clock %u total %ux%u type 0x%x", modes[m].hdisplay,
                     modes[m].vdisplay, modes[m].vrefresh, modes[m].clock,
                     modes[m].htotal, modes[m].vtotal, modes[m].type);
            /* 60 a second: what the games were made for. */
            if (modes[m].hdisplay == modes[best].hdisplay && modes[m].vdisplay == modes[best].vdisplay
                && abs((int)modes[m].vrefresh - 60) < abs((int)modes[best].vrefresh - 60)) best = (int)m;
        }
        for (uint32_t e = 0; e < con.count_encoders; e++) {
            struct drm_mode_get_encoder enc = { .encoder_id = cenc[e] };
            if (bare_ioctl(fd, DRM_IOCTL_MODE_GETENCODER, &enc) < 0) continue;
            for (uint32_t c = 0; c < res.count_crtcs; c++) {
                if (!(enc.possible_crtcs & (1u << c))) continue;
                drm.connector = con.connector_id;
                drm.crtc = crtcs[c];
                drm.mode = modes[best];
                return 1;
            }
        }
    }
    return 0;
}

static int bare_make_buffer(BareBuffer *b) {
    struct drm_mode_create_dumb mk = { .width = (uint32_t)bare.w, .height = (uint32_t)bare.h, .bpp = 32 };
    if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_CREATE_DUMB, &mk) < 0) return 0;
    b->handle = mk.handle;
    b->pitch = mk.pitch;
    b->size = mk.size;
    struct drm_mode_fb_cmd fb = { .width = mk.width, .height = mk.height, .pitch = mk.pitch,
                                  .bpp = 32, .depth = 24, .handle = mk.handle };
    if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_ADDFB, &fb) < 0) return 0;
    b->fb = fb.fb_id;
    struct drm_mode_map_dumb map = { .handle = mk.handle };
    if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_MAP_DUMB, &map) < 0) return 0;
    void *p = mmap(NULL, mk.size, PROT_READ | PROT_WRITE, MAP_SHARED, bare.fd, (off_t)map.offset);
    if (p == MAP_FAILED) return 0;
    b->mem = (uint8_t *)p;
    memset(p, 0, mk.size);
    return 1;
}

/* Screens that are not read from memory all the time, as an emulator's, are
 * told that a buffer has changed. The handheld's does not need it. */
static void bare_changed(BareBuffer *b) {
    struct drm_mode_fb_dirty_cmd d = { .fb_id = b->fb };
    ioctl(bare.fd, DRM_IOCTL_MODE_DIRTYFB, &d);
}

/* A flip that was asked for is done when its event arrives. */
static void bare_wait_flip(int ms) {
    while (drm.next >= 0) {
        struct pollfd p = { .fd = bare.fd, .events = POLLIN };
        if (poll(&p, 1, ms) <= 0) {
            /* No sign of life from the screen: go on without it. */
            drm.shown = drm.next;
            drm.next = -1;
            return;
        }
        char ev[256];
        ssize_t n = read(bare.fd, ev, sizeof ev);
        for (ssize_t at = 0; at + (ssize_t)sizeof(struct drm_event) <= n;) {
            struct drm_event *e = (struct drm_event *)(ev + at);
            if (e->type == DRM_EVENT_FLIP_COMPLETE) {
                drm.shown = drm.next;
                drm.next = -1;
            }
            if (e->length == 0) break;
            at += e->length;
        }
    }
}
static BareBuffer *bare_next_buffer(void) {
    bare_wait_flip(100);
    return &bare.buf[(drm.shown + 1) % BARE_BUFFERS];
}

static void bare_set_screen(int b) {
    struct drm_mode_crtc set = { .crtc_id = drm.crtc, .fb_id = bare.buf[b].fb, .mode_valid = 1,
                                 .count_connectors = 1, .set_connectors_ptr = (uintptr_t)&drm.connector,
                                 .mode = drm.mode };
    if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_SETCRTC, &set) < 0) bare_say("the screen does not take its mode: %s", strerror(errno));
    drm.shown = b;
}

/* Without a picture Linux sends the panel to sleep, takes its power away and stops the
 * clocks behind it. Nobody draws meanwhile: the program waits in bare_wait_dark. */
static void bare_screen(int on) {
    if (on) { bare_set_screen(drm.next >= 0 ? drm.next : drm.shown); return; }
    struct drm_mode_crtc none = { .crtc_id = drm.crtc };
    if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_SETCRTC, &none) < 0) bare_say("the screen stays on: %s", strerror(errno));
}

static void bare_show_buffer(BareBuffer *buf) {
    int b = (int)(buf - bare.buf);
    if (b == drm.shown) { bare_changed(buf); return; }
    struct drm_mode_crtc_page_flip flip = { .crtc_id = drm.crtc, .fb_id = buf->fb, .flags = DRM_MODE_PAGE_FLIP_EVENT };
    if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_PAGE_FLIP, &flip) == 0) drm.next = b;
    else bare_set_screen(b);
}

static void bare_close_screen(void) {
    close(bare.fd);
    bare.fd = -1;
}

static int bare_open_screen(void) {
    for (int i = 0; i < 8; i++) {
        char path[32];
        snprintf(path, sizeof path, "/dev/dri/card%d", i);
        int fd = open(path, O_RDWR | O_CLOEXEC);
        if (fd < 0) continue;
        if (bare_find_screen(fd)) { bare.fd = fd; bare_say("screen %s", path); break; }
        close(fd);
    }
    if (bare.fd < 0) return 0;
    bare.w = drm.mode.hdisplay;
    bare.h = drm.mode.vdisplay;
    if (bare.w > 2048) return 0;
    for (int i = 0; i < BARE_BUFFERS; i++)
        if (!bare_make_buffer(&bare.buf[i])) { bare_say("no memory for the screen: %s", strerror(errno)); return 0; }
    struct drm_mode_crtc set = { .crtc_id = drm.crtc, .fb_id = bare.buf[0].fb, .mode_valid = 1,
                                 .count_connectors = 1, .set_connectors_ptr = (uintptr_t)&drm.connector,
                                 .mode = drm.mode };
    if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_SETCRTC, &set) < 0) {
        bare_say("the screen does not take its mode: %s", strerror(errno));
        return 0;
    }
    drm.shown = 0;
    bare.stop = 0;
    bare_brightness(75);
    return 1;
}
/* === Sound ================================================================ */

/* The handheld has more than one sound card (its speaker, HDMI). The one
 * with a "Line Out" is the speaker and the headphones; elsewhere the first
 * one that plays. */
static int bare_card = -1;

static void bare_find_card(void) {
    if (bare_card >= 0) return;
    for (int i = 0; i < 8; i++) {
        char path[40];
        snprintf(path, sizeof path, "/dev/snd/pcmC%dD0p", i);
        if (access(path, F_OK) != 0) continue;
        if (bare_card < 0) bare_card = i;
        snprintf(path, sizeof path, "/dev/snd/controlC%d", i);
        int fd = open(path, O_RDWR | O_CLOEXEC);
        if (fd < 0) continue;
        struct snd_ctl_elem_info info = {0};
        info.id.iface = SNDRV_CTL_ELEM_IFACE_MIXER;
        snprintf((char *)info.id.name, sizeof info.id.name, "Line Out Playback Volume");
        int is = ioctl(fd, SNDRV_CTL_IOCTL_ELEM_INFO, &info) == 0;
        close(fd);
        if (is) { bare_card = i; return; }
    }
}

static int bare_set_control(const char *name, int percent) {
    struct snd_ctl_elem_info info = {0};
    info.id.iface = SNDRV_CTL_ELEM_IFACE_MIXER;
    snprintf((char *)info.id.name, sizeof info.id.name, "%s", name);
    if (ioctl(bare_snd.ctl, SNDRV_CTL_IOCTL_ELEM_INFO, &info) < 0) return 0;
    struct snd_ctl_elem_value v = {0};
    v.id = info.id;
    long to = info.type == SNDRV_CTL_ELEM_TYPE_INTEGER
            ? info.value.integer.min + (info.value.integer.max - info.value.integer.min) * percent / 100
            : percent > 0;
    for (uint32_t i = 0; i < info.count; i++) {
        if (info.type == SNDRV_CTL_ELEM_TYPE_ENUMERATED) v.value.enumerated.item[i] = 0;
        else v.value.integer.value[i] = to;
    }
    return ioctl(bare_snd.ctl, SNDRV_CTL_IOCTL_ELEM_WRITE, &v) >= 0;
}

static void bare_set_volume(int step) {
    if (bare_snd.ctl < 0) return;
    /* The steps of this control are even in dB, so its lower half is
     * nearly silent: 1 begins at 45 percent. */
    int p = step == 0 ? 0 : 40 + step * 6;
    bare_set_control("Line Out Playback Volume", p);
    bare_set_control("Line Out Playback Switch", step > 0);
}

static void bare_open_mixer(void) {
    if (bare_snd.ctl >= 0) return;
    bare_find_card();
    char path[40];
    snprintf(path, sizeof path, "/dev/snd/controlC%d", bare_card);
    bare_snd.ctl = open(path, O_RDWR | O_CLOEXEC);
    if (bare_snd.ctl < 0) { bare_say("no sound card: %s", strerror(errno)); return; }
    struct snd_ctl_card_info card = {0};
    if (ioctl(bare_snd.ctl, SNDRV_CTL_IOCTL_CARD_INFO, &card) == 0) bare_say("sound card %s (%s)", card.name, card.driver);
    struct snd_ctl_elem_list list = {0};
    static struct snd_ctl_elem_id ids[128];
    list.space = 128;
    list.pids = ids;
    if (ioctl(bare_snd.ctl, SNDRV_CTL_IOCTL_ELEM_LIST, &list) == 0)
        for (uint32_t i = 0; i < list.used; i++) bare_say("  control %s", ids[i].name);
    int on = bare_set_control("DAC Playback Switch", 100);
    on += bare_set_control("DAC Playback Volume", 100);
    on += bare_set_control("Line Out Source Playback Route", 0);
    on += bare_set_control("Speaker Switch", 100);
    bare_say("sound controls set: %d of 4", on);
    bare_volume(bare_snd.volume);
}

static void bare_hw_any(struct snd_pcm_hw_params *p) {
    memset(p, 0, sizeof *p);
    for (int i = 0; i <= SNDRV_PCM_HW_PARAM_LAST_MASK - SNDRV_PCM_HW_PARAM_FIRST_MASK; i++)
        memset(p->masks[i].bits, 0xff, sizeof p->masks[i].bits);
    for (int i = 0; i <= SNDRV_PCM_HW_PARAM_LAST_INTERVAL - SNDRV_PCM_HW_PARAM_FIRST_INTERVAL; i++)
        p->intervals[i].max = ~0u;
    p->rmask = ~0u;
    p->info = ~0u;
}

static void bare_hw_mask(struct snd_pcm_hw_params *p, int which, unsigned bit) {
    struct snd_mask *m = &p->masks[which - SNDRV_PCM_HW_PARAM_FIRST_MASK];
    memset(m->bits, 0, sizeof m->bits);
    m->bits[bit >> 5] = 1u << (bit & 31);
}

static struct snd_interval *bare_hw_int(struct snd_pcm_hw_params *p, int which) {
    return &p->intervals[which - SNDRV_PCM_HW_PARAM_FIRST_INTERVAL];
}

static void bare_hw_is(struct snd_pcm_hw_params *p, int which, unsigned v) {
    struct snd_interval *i = bare_hw_int(p, which);
    i->min = i->max = v;
    i->integer = 1;
}

static int bare_open_pcm(int rate, int channels) {
    bare_open_mixer();
    char path[40];
    snprintf(path, sizeof path, "/dev/snd/pcmC%dD0p", bare_card);
    int fd = open(path, O_RDWR | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) return 0;
    /* Short periods first; what the card does not take, twice as long. */
    for (uint32_t period = 256; period <= 1024; period *= 2) {
        struct snd_pcm_hw_params p;
        bare_hw_any(&p);
        bare_hw_mask(&p, SNDRV_PCM_HW_PARAM_ACCESS, SNDRV_PCM_ACCESS_RW_INTERLEAVED);
        bare_hw_mask(&p, SNDRV_PCM_HW_PARAM_FORMAT, SNDRV_PCM_FORMAT_S16_LE);
        bare_hw_mask(&p, SNDRV_PCM_HW_PARAM_SUBFORMAT, SNDRV_PCM_SUBFORMAT_STD);
        bare_hw_is(&p, SNDRV_PCM_HW_PARAM_CHANNELS, (unsigned)channels);
        bare_hw_is(&p, SNDRV_PCM_HW_PARAM_RATE, (unsigned)rate);
        bare_hw_int(&p, SNDRV_PCM_HW_PARAM_PERIOD_SIZE)->min = period;
        bare_hw_int(&p, SNDRV_PCM_HW_PARAM_PERIOD_SIZE)->max = period;
        bare_hw_int(&p, SNDRV_PCM_HW_PARAM_BUFFER_SIZE)->min = 4096;
        bare_hw_int(&p, SNDRV_PCM_HW_PARAM_BUFFER_SIZE)->max = 8192;
        if (ioctl(fd, SNDRV_PCM_IOCTL_HW_PARAMS, &p) < 0) {
            bare_say("sound: %d a second, %d channels, periods of %u: %s", rate, channels, period, strerror(errno));
            continue;
        }
        bare_snd.period = period;
        bare_snd.room = bare_hw_int(&p, SNDRV_PCM_HW_PARAM_BUFFER_SIZE)->max;
        struct snd_pcm_sw_params s = {0};
        s.tstamp_mode = SNDRV_PCM_TSTAMP_ENABLE;
        s.period_step = 1;
        s.avail_min = period;
        s.start_threshold = period * 2;
        s.stop_threshold = bare_snd.room;
        s.boundary = bare_snd.room;
        while (s.boundary * 2 <= 0x7fffffffffffffffUL - bare_snd.room) s.boundary *= 2;
        if (ioctl(fd, SNDRV_PCM_IOCTL_SW_PARAMS, &s) < 0) bare_say("sound: sw params: %s", strerror(errno));
        if (ioctl(fd, SNDRV_PCM_IOCTL_PREPARE) < 0) bare_say("sound: prepare: %s", strerror(errno));
        bare_snd.fd = fd;
        bare_say("sound %d a second, %d channels, period %u, buffer %u", rate, channels, period, bare_snd.room);
        return 1;
    }
    close(fd);
    return 0;
}

static int64_t bare_queued(void) {
    snd_pcm_sframes_t d = 0;
    if (ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_DELAY, &d) < 0) return 0;
    return d < 0 ? 0 : d;
}

static int bare_write_pcm(const int16_t *pcm, int frames) {
    struct snd_xferi x = { .buf = (void *)pcm, .frames = (snd_pcm_uframes_t)frames };
    if (ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_WRITEI_FRAMES, &x) < 0) return errno == EPIPE ? -1 : 0;
    return (int)x.result;
}

static void bare_stop_pcm(void) { ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_DROP); }
static void bare_start_pcm(void) { ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_PREPARE); }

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
        { 0x01281000, 0x0100, "display engine mixer" },
        { 0x011C1000, 0x0100, "display engine plane" },
        { 0x03000000, 0x0030, "who has which memory (syscon)" },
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
        "/sys/kernel/debug/dri/0/state", "/sys/kernel/debug/gpio", "/sys/kernel/debug/regmap/0-0034/registers", NULL };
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

#include "omg_bare_grow.h"

static int bare_mount_vfat(const char *dev) { return mount(dev, BARE_CARD, "vfat", MS_NOATIME, "utf8,flush,errors=continue") == 0; }

/* `disk` is a card whose first partition has our files and is not mounted now. */
static void bare_grow_card(const char *disk) {
    uint64_t bytes = 0;
    struct bare_size size;
    int fd = open(disk, O_RDWR | O_CLOEXEC);
    if (fd < 0) return;
    int64_t from = bare_us();
    int how = ioctl(fd, BLKGETSIZE64, &bytes) == 0 ? bare_grow(fd, bytes, &size) : 0;
    if (how < 0) snprintf(bare_early, sizeof bare_early, "the card has room for %u MiB and could have %u, but does not take that: %s", size.was / 2048, size.is / 2048, strerror(errno));
    if (how > 0) {
        struct blkpg_partition part = { .start = (long long)size.start * 512, .length = (long long)size.is * 512, .pno = 1 };
        struct blkpg_ioctl_arg to = { .op = BLKPG_RESIZE_PARTITION, .datalen = sizeof part, .data = &part };
        int said = ioctl(fd, BLKPG, &to);
        snprintf(bare_early, sizeof bare_early, "the card has room for %u MiB now, it was %u, that took %d ms%s%s", size.is / 2048, size.was / 2048, (int)((bare_us() - from) / 1000),
                 said < 0 ? ", but the kernel keeps the old partition: " : "", said < 0 ? strerror(errno) : "");
    }
    close(fd);
}

static int bare_try_mount(void) {
    static const char *const names[][2] = { { "/dev/mmcblk0p1", "/dev/mmcblk0" }, { "/dev/mmcblk1p1", "/dev/mmcblk1" },
        { "/dev/mmcblk2p1", "/dev/mmcblk2" }, { "/dev/vda1", "/dev/vda" }, { "/dev/vdb1", "/dev/vdb" } };
    static int looked;
    for (size_t i = 0; i < sizeof names / sizeof *names; i++) {
        const char *dev = names[i][0];
        if (access(dev, F_OK) != 0 || !bare_mount_vfat(dev)) continue;
        int mine = access(BARE_CARD "/omgos/card.txt", F_OK) == 0;
        if (mine && !looked && umount(BARE_CARD) == 0) {
            looked = 1;
            bare_grow_card(names[i][1]);
            mine = bare_mount_vfat(dev);
            if (!mine) bare_say("card %s: %s", dev, strerror(errno));
        }
        if (mine) { bare_say("card %s", dev); return 1; }
        umount(BARE_CARD);
    }
    return 0;
}

/* The card was pulled out and put back: that is a new device, and what is mounted
 * belongs to the old one for ever. */
static void bare_card_again(void) {
    struct stat card, root;
    char dev[64];
    if (stat("/", &root) != 0) return;
    if (stat(BARE_CARD, &card) == 0 && card.st_dev != root.st_dev) {
        snprintf(dev, sizeof dev, "/sys/dev/block/%u:%u", major(card.st_dev), minor(card.st_dev));
        if (access(dev, F_OK) == 0) return;
        umount2(BARE_CARD, MNT_DETACH);
    }
    if (!bare_try_mount()) return;
    if (chdir(BARE_CARD "/omgos") < 0) { }
    int log = bare_log[0] ? open(bare_log, O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC, 0644) : -1;
    if (log >= 0) { fflush(stdout); dup2(log, 1); dup2(log, 2); close(log); }
    bare_say("the card is back");
}

static int bare_mount_card(void) {
    mkdir("/mnt", 0755);
    mkdir(BARE_CARD, 0755);
    mkdir("/mnt/sdcard", 0755);
    int mine = 0;
    for (int turn = 0; turn < 100 && !(mine = bare_try_mount()); turn++) usleep(100000);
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

/* Sticks and card readers are disks named sda, sdb and so on. What counts is each
 * partition, or the whole of one that has none; a reader without a card has no size. */
static void bare_find_sticks(void) {
    DIR *d = opendir("/sys/block");
    struct dirent *e;
    while (d && (e = readdir(d)) != NULL) {
        char path[300], part[80];
        if (strncmp(e->d_name, "sd", 2) != 0 || strlen(e->d_name) > 32) continue;
        snprintf(path, sizeof path, "/sys/block/%s/size", e->d_name);
        if (bare_number(path) <= 0) continue;
        int parts = 0;
        for (int i = 1; i < 16; i++) {
            snprintf(part, sizeof part, "%s%d", e->d_name, i);
            snprintf(path, sizeof path, "/sys/block/%s/%s", e->d_name, part);
            if (access(path, F_OK) == 0) { parts++; bare_stick_seen(part); }
        }
        if (!parts) bare_stick_seen(e->d_name);
    }
    if (d) closedir(d);
}

/* For reading only: then a stick can be pulled out at any time. */
static int bare_stick_open(const char *name, const char *dir) {
    static const char *const kinds[][2] = { { "vfat", "utf8" }, { "exfat", "" }, { "ntfs3", "" }, { "ext4", "noload" } };
    char dev[80];
    snprintf(dev, sizeof dev, "/dev/%s", name);
    mkdir(BARE_STICKS, 0755);
    mkdir(dir, 0755);
    for (size_t i = 0; i < sizeof kinds / sizeof *kinds; i++)
        if (mount(dev, dir, kinds[i][0], MS_RDONLY | MS_NOATIME | MS_NOSUID | MS_NODEV | MS_NOEXEC, kinds[i][1]) == 0) return 1;
    int why = errno;
    rmdir(dir);
    errno = why;
    return 0;
}

static void bare_stick_close(const char *dir) {
    umount2(dir, MNT_DETACH);
    rmdir(dir);
}

static void bare_begin(void) {
    mkdir("/dev", 0755); mkdir("/proc", 0755); mkdir("/sys", 0755); mkdir("/tmp", 0777);
    mount("dev", "/dev", "devtmpfs", 0, "");
    mount("proc", "/proc", "proc", 0, "");
    mount("sys", "/sys", "sysfs", 0, "");
    mount("debug", "/sys/kernel/debug", "debugfs", 0, "");
    mount("tmp", "/tmp", "tmpfs", 0, "");
    mount("pstore", "/sys/fs/pstore", "pstore", 0, "");
    /* Look every two seconds whether a card was put into a reader. */
    int fd = open("/sys/module/block/parameters/events_dfl_poll_msecs", O_WRONLY | O_CLOEXEC);
    if (fd >= 0) { if (write(fd, "2000", 4) < 0) { } close(fd); }
}

/* After a crash: does the memory keep what is written to it? All processor
 * cores write and read 256 MiB, each its own part, for about three seconds. */
#define BARE_TEST_CORES 4
#define BARE_TEST_WORDS ((size_t)8 << 20)       /* of 8 bytes, for each */
static uint64_t *bare_test_at;
static uint64_t bare_test_wrong[BARE_TEST_CORES], bare_test_bits[BARE_TEST_CORES];
static int bare_test_turns[BARE_TEST_CORES];

static void *bare_test_part(void *arg) {
    int me = (int)(intptr_t)arg;
    uint64_t *p = bare_test_at + (size_t)me * BARE_TEST_WORDS;
    int64_t begin = bare_us();
    for (uint64_t turn = 0; bare_us() - begin < 3000000; turn++) {
        uint64_t step = 0x9E3779B97F4A7C15ull, flip = turn & 1 ? ~0ull : 0;
        for (size_t i = 0; i < BARE_TEST_WORDS; i++) p[i] = ((i + turn) * step) ^ flip;
        for (size_t i = 0; i < BARE_TEST_WORDS; i++) {
            uint64_t differ = p[i] ^ (((i + turn) * step) ^ flip);
            if (differ) { bare_test_wrong[me]++; bare_test_bits[me] |= differ; }
        }
        bare_test_turns[me]++;
    }
    return NULL;
}

static void bare_test_memory(void) {
    size_t bytes = BARE_TEST_CORES * BARE_TEST_WORDS * 8;
    bare_test_at = (uint64_t *)mmap(NULL, bytes, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (bare_test_at == MAP_FAILED) return;
    pthread_t t[BARE_TEST_CORES];
    int n = 0;
    while (n < BARE_TEST_CORES && pthread_create(&t[n], NULL, bare_test_part, (void *)(intptr_t)n) == 0) n++;
    uint64_t wrong = 0, bits = 0;
    int turns = 0;
    for (int i = 0; i < n; i++) {
        pthread_join(t[i], NULL);
        wrong += bare_test_wrong[i];
        bits |= bare_test_bits[i];
        turns += bare_test_turns[i];
    }
    munmap(bare_test_at, bytes);
    bare_say("memory test: %d times 64 MiB, %llu words were wrong, in the bits %016llx", turns,
             (unsigned long long)wrong, (unsigned long long)bits);
}

/* What there is to know about how the last time ended: the kernel's last
 * words, which stay in memory over a restart (start.cmd keeps a place for
 * them), and why the power chip was switched on and off. The bits of its
 * registers 0x20 and 0x21: 20 bit 0 the key, bit 2 a cable; 21 bit 0 the key
 * held for long, bit 1 a program, bit 3 too little power, bit 7 too hot. */
static void bare_last_time(const char *base) {
    char line[128], path[160];
    unsigned at, value, on = 0, off = 0, volts = 0;
    FILE *f = fopen("/sys/kernel/debug/regmap/0-0034/registers", "re");
    if (f) {
        while (fgets(line, sizeof line, f))
            if (sscanf(line, "%x: %x", &at, &value) == 2) {
                if (at == 0x20) on = value;
                if (at == 0x21) off = value;
                if (at == 0x85) { volts = value & 0x7f; break; }
            }
        fclose(f);
        bare_say("power chip: switched on by %02x, the last time off by %02x", on, off);
        char kind[16] = "?";
        bare_read_cmdline();
        bare_option("omg.memory", kind, sizeof kind);
        bare_say("memory: %s at %u mV", kind, volts <= 70 ? 500 + volts * 10 : 1220 + (volts - 71) * 20);
    }
    /* The loader says how far OMG OS's own kernel got when that was started the last
     * time and did not end as it should: tools/os/kernel/arm/last.omg. */
    char own[8] = "0";
    bare_read_cmdline();
    bare_option("omg.own", own, sizeof own);
    if (strcmp(own, "0")) {
        const char *how = own[0] == '1' ? "the loader went to it, and that was all" :
                          own[0] == '2' ? "it began, and did not get to its place in memory" :
                          own[0] == '3' ? "it was at its place in memory, and did not say anything" :
                          own[0] == '4' ? "it said something, and there was no picture yet" :
                          own[0] == '5' ? "it ran, and then everything stood still" : "it stopped by itself and said why";
        bare_say("OMG OS'S OWN KERNEL DID NOT END AS IT SHOULD (%s): %s", own, how);
        snprintf(bare.notice, sizeof bare.notice, "THE OTHER SYSTEM STOPPED (%s). THIS IS THE NORMAL ONE", own);
        bare.notice_until = bare_us() + 20 * 1000000LL;
    }
    DIR *d = opendir("/sys/fs/pstore");
    if (!d) return;
    snprintf(path, sizeof path, "%s-crash.txt", base);
    FILE *out = NULL;
    for (struct dirent *e; (e = readdir(d));) {
        if (e->d_name[0] == '.') continue;
        if (!out && !(out = fopen(path, "we"))) break;
        char from[300];
        snprintf(from, sizeof from, "/sys/fs/pstore/%s", e->d_name);
        bare_copy_out(out, from);
        unlink(from);
    }
    closedir(d);
    if (!out) return;
    fflush(out);
    fsync(fileno(out));
    fclose(out);
    bare_say("THE KERNEL STOPPED THE LAST TIME, its last words are in %s", path);
    sync();
    bare_test_memory();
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

static void bare_give_up(void) { bare_end(0); }
