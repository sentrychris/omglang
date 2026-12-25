/*
 * omg_bare_hal.h: screen, buttons and sound straight from a Linux kernel
 *
 * The first card for the RG35XXSP has a kernel and one program on it, and
 * nothing else: no X, no SDL, no shell. This file gives that program the
 * window and sound builtins of OMG, and lets it be process 1.
 *
 *   gcc -O3 -static -DOMG_SDL2_HAL='"omg_bare_hal.h"' -Itools/rg35xxsp ...
 *
 * Screen: DRM with buffers in plain memory. A second thread scales each
 * picture and shows it, so that the emulator has a processor for itself.
 * Buttons: every /dev/input/event*. Sound: the ALSA kernel interface.
 * Process 1: see omg_first_program() at the end.
 */
#ifndef OMG_BARE_HAL_H
#define OMG_BARE_HAL_H

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pthread.h>
#include <sched.h>
#include <signal.h>
#include <stdarg.h>
#include <sys/ioctl.h>
#include <sys/klog.h>
#include <sys/mman.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#include <linux/input.h>
#include <drm/drm.h>
#include <drm/drm_mode.h>
#include <sound/asound.h>
#include "font5x7.h"

#define BARE_CARD "/mnt/mmc"
#define BARE_LOGS BARE_CARD "/omgos/logs"

static void bare_say(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    fputs("bare: ", stdout);
    vfprintf(stdout, fmt, ap);
    fputc('\n', stdout);
    fflush(stdout);
    va_end(ap);
}

static int64_t bare_us(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (int64_t)t.tv_sec * 1000000 + t.tv_nsec / 1000;
}

/* === Screen =============================================================== */

#define BARE_BUFFERS 3

typedef struct {
    uint32_t handle, fb, pitch;
    uint64_t size;
    uint8_t *mem;
} BareBuffer;

static struct {
    int open;
    int fd;                 /* -1: no screen, pictures go nowhere (tests) */
    uint32_t connector, crtc;
    struct drm_mode_modeinfo mode;
    int w, h;
    BareBuffer buf[BARE_BUFFERS];
    int shown, next;        /* buffer on the screen, buffer asked for (-1: none) */

    /* From the program to the thread that shows pictures. */
    pthread_t thread;
    pthread_mutex_t lock;
    pthread_cond_t wake;
    uint32_t *pic[2];       /* the program fills one while the other is shown */
    int pic_room;
    int pic_w, pic_h, pic_new, stop;
    char hud[2][96];

    /* What it cost, for the log. */
    int64_t shown_count, dropped, scale_us, scale_max;
} bare = { .fd = -1, .shown = -1, .next = -1,
           .lock = PTHREAD_MUTEX_INITIALIZER, .wake = PTHREAD_COND_INITIALIZER };

static int bare_ioctl(int fd, unsigned long what, void *arg) {
    int r;
    do r = ioctl(fd, what, arg); while (r < 0 && (errno == EINTR || errno == EAGAIN));
    return r;
}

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
                bare.connector = con.connector_id;
                bare.crtc = crtcs[c];
                bare.mode = modes[best];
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
    while (bare.next >= 0) {
        struct pollfd p = { .fd = bare.fd, .events = POLLIN };
        if (poll(&p, 1, ms) <= 0) {
            /* No sign of life from the screen: go on without it. */
            bare.shown = bare.next;
            bare.next = -1;
            return;
        }
        char ev[256];
        ssize_t n = read(bare.fd, ev, sizeof ev);
        for (ssize_t at = 0; at + (ssize_t)sizeof(struct drm_event) <= n;) {
            struct drm_event *e = (struct drm_event *)(ev + at);
            if (e->type == DRM_EVENT_FLIP_COMPLETE) {
                bare.shown = bare.next;
                bare.next = -1;
            }
            if (e->length == 0) break;
            at += e->length;
        }
    }
}

/* Each pixel of the screen covers a piece of the picture. Where that piece
 * lies on two pixels, it is mixed from both by how much it has of each.
 * That keeps edges sharp and every pixel of the game the same size, which
 * leaving out or doubling lines at 2.67 or 3.33 times does not. */
typedef struct { int src, dst, first; uint16_t at[2048]; uint16_t part[2048]; } BareSteps;

static void bare_steps(BareSteps *s, int src, int dst) {
    if (s->src == src && s->dst == dst) return;
    s->src = src;
    s->dst = dst;
    for (int i = 0; i < dst; i++) {
        int64_t from = (int64_t)i * src, to = from + src;   /* in 1/dst of a pixel */
        int a = (int)(from / dst);
        int64_t edge = (int64_t)(a + 1) * dst;
        int part = to <= edge ? 0 : (int)((to - edge) * 256 / src);
        if (a + 1 >= src) part = 0;
        s->at[i] = (uint16_t)a;
        s->part[i] = (uint16_t)part;                        /* of the next pixel, 0 to 256 */
    }
}

static inline uint32_t bare_mix(uint32_t a, uint32_t b, uint32_t p) {
    uint32_t rb = (((a & 0xFF00FFu) * (256 - p) + (b & 0xFF00FFu) * p) >> 8) & 0xFF00FFu;
    uint32_t g = (((a & 0x00FF00u) * (256 - p) + (b & 0x00FF00u) * p) >> 8) & 0x00FF00u;
    return rb | g;
}

static void bare_line(uint32_t *out, const uint32_t *in, const BareSteps *x) {
    for (int i = 0; i < x->dst; i++) {
        uint32_t c = in[x->at[i]];
        uint32_t p = x->part[i];
        out[i] = p ? bare_mix(c, in[x->at[i] + 1], p) : c;
    }
}

static void bare_hud(uint32_t *mem, int stride);
static void bare_note_frame(void);
static void bare_ask_screen(void);
static void bare_brightness(int percent);

static void bare_scale(BareBuffer *b, const uint32_t *pic, int pw, int ph) {
    static BareSteps sx, sy;
    static uint32_t line[2][2048];
    static int last_w, last_h, clear_left;
    int dw = bare.w, dh = ph * bare.w / pw;
    if (dh > bare.h) { dh = bare.h; dw = pw * bare.h / ph; }
    int x0 = (bare.w - dw) / 2, y0 = (bare.h - dh) / 2;
    if (last_w != pw || last_h != ph) { last_w = pw; last_h = ph; clear_left = BARE_BUFFERS; }
    if (clear_left > 0) { clear_left--; memset(b->mem, 0, (size_t)b->pitch * (size_t)bare.h); }
    int stride = (int)(b->pitch / 4);
    uint32_t *mem = (uint32_t *)b->mem;
    if (dw == pw && dh == ph) {
        for (int y = 0; y < dh; y++) memcpy(mem + (y0 + y) * stride + x0, pic + y * pw, (size_t)pw * 4);
        return;
    }
    bare_steps(&sx, pw, dw);
    bare_steps(&sy, ph, dh);
    int have[2] = { -1, -1 };
    uint32_t mixed[2048];
    for (int y = 0; y < dh; y++) {
        int a = sy.at[y];
        uint32_t p = sy.part[y];
        int ia = a & 1;
        if (have[ia] != a) { bare_line(line[ia], pic + a * pw, &sx); have[ia] = a; }
        uint32_t *out = mem + (y0 + y) * stride + x0;
        if (p == 0) {
            memcpy(out, line[ia], (size_t)dw * 4);
        } else {
            int ib = (a + 1) & 1;
            if (have[ib] != a + 1) { bare_line(line[ib], pic + (a + 1) * pw, &sx); have[ib] = a + 1; }
            for (int x = 0; x < dw; x++) mixed[x] = bare_mix(line[ia][x], line[ib][x], p);
            memcpy(out, mixed, (size_t)dw * 4);
        }
    }
}

static void *bare_show(void *arg) {
    (void)arg;
    static uint32_t *own;
    static int own_room;
    for (;;) {
        pthread_mutex_lock(&bare.lock);
        while (!bare.pic_new && !bare.stop) pthread_cond_wait(&bare.wake, &bare.lock);
        if (bare.stop) { pthread_mutex_unlock(&bare.lock); return NULL; }
        int pw = bare.pic_w, ph = bare.pic_h;
        if (own_room < bare.pic_room) {
            free(own);
            own = (uint32_t *)malloc((size_t)bare.pic_room * 4);
            own_room = own ? bare.pic_room : 0;
        }
        if (own) memcpy(own, bare.pic[0], (size_t)pw * (size_t)ph * 4);
        bare.pic_new = 0;
        pthread_mutex_unlock(&bare.lock);
        if (!own) continue;

        bare_wait_flip(100);
        int b = (bare.shown + 1) % BARE_BUFFERS;
        int64_t t0 = bare_us();
        bare_scale(&bare.buf[b], own, pw, ph);
        bare_hud((uint32_t *)bare.buf[b].mem, (int)(bare.buf[b].pitch / 4));
        int64_t dt = bare_us() - t0;
        bare.scale_us += dt;
        if (dt > bare.scale_max) bare.scale_max = dt;
        bare.shown_count++;
        struct drm_mode_crtc_page_flip flip = { .crtc_id = bare.crtc, .fb_id = bare.buf[b].fb,
                                                .flags = DRM_MODE_PAGE_FLIP_EVENT };
        if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_PAGE_FLIP, &flip) == 0) {
            bare.next = b;
        } else {
            struct drm_mode_crtc set = { .crtc_id = bare.crtc, .fb_id = bare.buf[b].fb, .mode_valid = 1,
                                         .count_connectors = 1, .set_connectors_ptr = (uintptr_t)&bare.connector,
                                         .mode = bare.mode };
            bare_ioctl(bare.fd, DRM_IOCTL_MODE_SETCRTC, &set);
            bare.shown = b;
        }
    }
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
    bare.w = bare.mode.hdisplay;
    bare.h = bare.mode.vdisplay;
    if (bare.w > 2048) return 0;
    for (int i = 0; i < BARE_BUFFERS; i++)
        if (!bare_make_buffer(&bare.buf[i])) { bare_say("no memory for the screen: %s", strerror(errno)); return 0; }
    struct drm_mode_crtc set = { .crtc_id = bare.crtc, .fb_id = bare.buf[0].fb, .mode_valid = 1,
                                 .count_connectors = 1, .set_connectors_ptr = (uintptr_t)&bare.connector,
                                 .mode = bare.mode };
    if (bare_ioctl(bare.fd, DRM_IOCTL_MODE_SETCRTC, &set) < 0) {
        bare_say("the screen does not take its mode: %s", strerror(errno));
        return 0;
    }
    bare.shown = 0;
    bare.stop = 0;
    bare_brightness(75);
    return 1;
}

static struct {
    int open, fd, ctl, channels, paused;
    uint32_t period, room;
    int64_t written, played, breaks;
    int volume;                         /* 0 to 10 */
} bare_snd = { .fd = -1, .ctl = -1, .volume = 6 };

/* === Buttons ============================================================== */

#define BARE_MAX_INPUTS 16
#define BARE_QUEUE 64

static struct {
    int fd[BARE_MAX_INPUTS], count;
    struct { int down; const char *name; } q[BARE_QUEUE];
    int head, len;
    int menu, start, escape, lid;
    int64_t opened;         /* when, in us */
} bare_in;

/* The names are those the launcher knows from omg_sdl_hal.h. The letters on
 * the case count: A is on the right, X at the top. */
static const char *bare_button(int code) {
    switch (code) {
        case BTN_EAST:       return "z";            /* A */
        case BTN_SOUTH:      return "x";            /* B */
        case BTN_NORTH:      return "f3";           /* X */
        case BTN_WEST:       return "f4";           /* Y */
        case BTN_TL:         return "q";
        case BTN_TR:         return "e";
        case BTN_TL2:        return "p";
        case BTN_TR2:        return "tab";
        case BTN_SELECT:     return "backspace";
        case BTN_START:      return "enter";
        case BTN_MODE:       return "f1";
        case BTN_DPAD_UP:    return "up";
        case BTN_DPAD_DOWN:  return "down";
        case BTN_DPAD_LEFT:  return "left";
        case BTN_DPAD_RIGHT: return "right";
        /* A keyboard, for trying the card in an emulator. */
        case KEY_Z: return "z";       case KEY_X: return "x";
        case KEY_F3: return "f3";     case KEY_F4: return "f4";
        case KEY_Q: return "q";       case KEY_E: return "e";
        case KEY_P: return "p";       case KEY_TAB: return "tab";
        case KEY_BACKSPACE: return "backspace";
        case KEY_ENTER: return "enter";
        case KEY_F1: return "f1";
        case KEY_UP: return "up";     case KEY_DOWN: return "down";
        case KEY_LEFT: return "left"; case KEY_RIGHT: return "right";
        case KEY_ESC: return "escape";
    }
    return NULL;
}

static void bare_open_inputs(void) {
    bare_in.opened = bare_us();
    for (int i = 0; i < 32 && bare_in.count < BARE_MAX_INPUTS; i++) {
        char path[32], name[80] = "?";
        snprintf(path, sizeof path, "/dev/input/event%d", i);
        int fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0) continue;
        ioctl(fd, EVIOCGNAME(sizeof name), name);
        bare_say("input %s: %s", path, name);
        bare_in.fd[bare_in.count++] = fd;
    }
}

static void bare_push(int down, const char *name) {
    if (bare_in.len == BARE_QUEUE) return;
    int at = (bare_in.head + bare_in.len++) % BARE_QUEUE;
    bare_in.q[at].down = down;
    bare_in.q[at].name = name;
}

static void bare_volume(int step);
static void bare_light(int on);

static void bare_key(int code, int down) {
    if (code == KEY_VOLUMEUP || code == KEY_VOLUMEDOWN) {
        if (down) bare_volume(code == KEY_VOLUMEUP ? 1 : -1);
        return;
    }
    if (code == KEY_POWER) {            /* save the game, back to the list, switch off */
        /* Not the end of the press that switched the handheld on, or an
         * impatient second one. */
        if (down && bare_us() - bare_in.opened > 3 * 1000000LL) bare_push(-1, NULL);
        return;
    }
    const char *name = bare_button(code);
    if (!name) return;
    if (code == BTN_MODE) bare_in.menu = down;
    if (code == BTN_START) bare_in.start = down;
    if (down && bare_in.menu && bare_in.start && (code == BTN_MODE || code == BTN_START)) {
        if (!bare_in.escape) { bare_in.escape = 1; bare_push(1, "escape"); }
        return;
    }
    if (!down && bare_in.escape && (code == BTN_MODE || code == BTN_START)) {
        bare_in.escape = 0;
        bare_push(0, "escape");
    }
    bare_push(down, name);
}

/* The lid is closed: dark, quiet and waiting, so the battery lasts. After
 * ten minutes the program is asked to end, which saves the game. */
static void bare_wait_for_lid(void) {
    bare_light(0);
    int sound = bare_snd.open && !bare_snd.paused;
    if (sound) ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_DROP);
    int64_t begin = bare_us();
    while (bare_in.lid) {
        struct pollfd p[BARE_MAX_INPUTS];
        for (int i = 0; i < bare_in.count; i++) p[i] = (struct pollfd){ .fd = bare_in.fd[i], .events = POLLIN };
        poll(p, (nfds_t)bare_in.count, 1000);
        for (int i = 0; i < bare_in.count; i++) {
            struct input_event ev;
            while (read(bare_in.fd[i], &ev, sizeof ev) == (ssize_t)sizeof ev) {
                if (ev.type == EV_SW && ev.code == SW_LID) bare_in.lid = ev.value;
                if (ev.type == EV_KEY && ev.value == 0) bare_key(ev.code, 0);
            }
        }
        if (bare_us() - begin > 600 * 1000000LL) { bare_push(-1, NULL); break; }
    }
    if (sound) ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_PREPARE);
    bare_light(1);
}

static void bare_read_inputs(void) {
    int was = bare_in.lid;
    for (int i = 0; i < bare_in.count; i++) {
        struct input_event ev[32];
        ssize_t n;
        while (bare_in.len < BARE_QUEUE - 40 && (n = read(bare_in.fd[i], ev, sizeof ev)) > 0) {
            for (size_t k = 0; k < (size_t)n / sizeof ev[0]; k++) {
                if (ev[k].type == EV_KEY && ev[k].value != 2) bare_key(ev[k].code, ev[k].value);
                if (ev[k].type == EV_SW && ev[k].code == SW_LID) bare_in.lid = ev[k].value;
            }
        }
    }
    if (bare_in.lid && !was) bare_wait_for_lid();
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

static void bare_volume(int step) {
    bare_snd.volume += step;
    if (bare_snd.volume < 0) bare_snd.volume = 0;
    if (bare_snd.volume > 10) bare_snd.volume = 10;
    if (bare_snd.ctl < 0) return;
    /* The steps of this control are even in dB, so its lower half is
     * nearly silent: 1 begins at 45 percent. */
    int p = bare_snd.volume == 0 ? 0 : 40 + bare_snd.volume * 6;
    bare_set_control("Line Out Playback Volume", p);
    bare_set_control("Line Out Playback Switch", bare_snd.volume > 0);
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
    bare_volume(0);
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

/* === The builtins ========================================================= */

static void bare_check_win(Value win, const char *what) {
    if (win.tag != OMG_INT) omg_panicf("TypeError", "%s expects a window", what);
    if (win.v.i != 1 || !bare.open) omg_panicf("ValueError", "%s: no such window", what);
}

static void bare_check_snd(Value a, const char *what) {
    if (a.tag != OMG_INT) omg_panicf("TypeError", "%s expects a sound stream", what);
    if (a.v.i != 1 || !bare_snd.open) omg_panicf("ValueError", "%s: no such sound stream", what);
}

static Value omg_builtin_window_open(Value t, Value w, Value h) {
    if (t.tag != OMG_STR || w.tag != OMG_INT || h.tag != OMG_INT)
        omg_panic("TypeError", "window_open() expects (title: str, width: int, height: int)");
    if (bare.open) omg_panic("ValueError", "window_open: a window is already open (one at a time)");
    if (!bare_open_screen()) omg_panic("ValueError", "window_open: there is no screen");
    bare_open_inputs();
    bare_ask_screen();
    if (pthread_create(&bare.thread, NULL, bare_show, NULL) != 0) omg_panic("ValueError", "window_open: no second thread");
    bare_open_mixer();
    bare.open = 1;
    return omg_int(1);
}

static Value omg_builtin_window_draw(Value win, Value pixels, Value w) {
    bare_check_win(win, "window_draw()");
    if (pixels.tag != OMG_LIST || w.tag != OMG_INT)
        omg_panic("TypeError", "window_draw() expects (window, pixels: [int], width: int)");
    int n = pixels.v.l->len;
    if (w.v.i < 1 || w.v.i > 2048 || w.v.i > n || n % w.v.i != 0)
        omg_panic("ValueError", "window_draw: the pixels do not make whole rows of the given width");
    pthread_mutex_lock(&bare.lock);
    if (bare.pic_room < n) {
        free(bare.pic[0]);
        bare.pic[0] = (uint32_t *)malloc((size_t)n * 4);
        bare.pic_room = bare.pic[0] ? n : 0;
        if (!bare.pic[0]) { pthread_mutex_unlock(&bare.lock); omg_panic("RuntimeError", "window_draw: out of memory"); }
    }
    const Value *in = pixels.v.l->items;
    uint32_t *out = bare.pic[0];
    int bad = 0;
    for (int i = 0; i < n; i++) {
        bad |= in[i].tag != OMG_INT;
        out[i] = (uint32_t)in[i].v.i & 0xFFFFFFu;
    }
    if (bare.pic_new) bare.dropped++;
    bare.pic_w = (int)w.v.i;
    bare.pic_h = n / (int)w.v.i;
    bare.pic_new = !bad;
    pthread_cond_signal(&bare.wake);
    pthread_mutex_unlock(&bare.lock);
    if (bad) omg_panic("TypeError", "window_draw() expects every pixel to be an integer");
    bare_note_frame();
    return omg_none();
}

static Value omg_builtin_window_poll(Value win) {
    bare_check_win(win, "window_poll()");
    bare_read_inputs();
    if (bare_in.len == 0) return omg_bool(0);
    int down = bare_in.q[bare_in.head].down;
    const char *name = bare_in.q[bare_in.head].name;
    bare_in.head = (bare_in.head + 1) % BARE_QUEUE;
    bare_in.len--;
    Value out;
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc(4);
    omg_list_push(out.v.l, omg_str(down < 0 ? "close" : down ? "key" : "keyup"));
    if (down >= 0) {
        omg_list_push(out.v.l, omg_str(name));
        omg_list_push(out.v.l, omg_int(0));
    }
    return out;
}

static Value omg_builtin_window_close(Value win) {
    bare_check_win(win, "window_close()");
    pthread_mutex_lock(&bare.lock);
    bare.stop = 1;
    pthread_cond_signal(&bare.wake);
    pthread_mutex_unlock(&bare.lock);
    pthread_join(bare.thread, NULL);
    bare_say("pictures shown %lld, replaced before they were shown %lld, scaling %lld us on average, %lld at most",
             (long long)bare.shown_count, (long long)bare.dropped,
             (long long)(bare.shown_count ? bare.scale_us / bare.shown_count : 0), (long long)bare.scale_max);
    for (int i = 0; i < bare_in.count; i++) close(bare_in.fd[i]);
    bare_in.count = bare_in.len = 0;
    close(bare.fd);
    bare.fd = -1;
    bare.open = 0;
    return omg_none();
}

/* "OMG_HUD:fps|message" is written over the game; other titles go nowhere. */
static Value omg_builtin_window_title(Value win, Value title) {
    bare_check_win(win, "window_title()");
    if (title.tag != OMG_STR) omg_panic("TypeError", "window_title() expects (window, title: str)");
    const char *s = omg_str_data(title);
    if (omg_str_len(title) < 8 || memcmp(s, "OMG_HUD:", 8) != 0) return omg_none();
    s += 8;
    const char *bar = strchr(s, '|');
    pthread_mutex_lock(&bare.lock);
    snprintf(bare.hud[0], sizeof bare.hud[0], "%.*s", bar ? (int)(bar - s) : (int)strlen(s), s);
    snprintf(bare.hud[1], sizeof bare.hud[1], "%s", bar ? bar + 1 : "");
    pthread_mutex_unlock(&bare.lock);
    return omg_none();
}

static Value omg_builtin_window_cursor(Value win, Value shape) {
    bare_check_win(win, "window_cursor()");
    (void)shape;
    return omg_none();
}

static Value omg_builtin_clipboard_get(Value win) {
    bare_check_win(win, "clipboard_get()");
    return omg_str("");
}

static Value omg_builtin_clipboard_set(Value win, Value text) {
    bare_check_win(win, "clipboard_set()");
    (void)text;
    return omg_none();
}

static Value omg_builtin_audio_open(Value rate, Value channels) {
    if (rate.tag != OMG_INT || channels.tag != OMG_INT)
        omg_panic("TypeError", "audio_open() expects (rate: int, channels: int)");
    if (bare_snd.open) omg_panic("ValueError", "audio_open: a sound stream is already open (one at a time)");
    if (channels.v.i < 1 || channels.v.i > 2 || !bare_open_pcm((int)rate.v.i, (int)channels.v.i))
        omg_panic("ValueError", "audio_open: no sound card takes this");
    bare_snd.channels = (int)channels.v.i;
    bare_snd.written = bare_snd.played = 0;
    bare_snd.paused = 0;
    bare_snd.open = 1;
    return omg_int(1);
}

static Value omg_builtin_audio_write(Value a, Value samples, Value from) {
    bare_check_snd(a, "audio_write()");
    if (samples.tag != OMG_LIST || from.tag != OMG_INT)
        omg_panic("TypeError", "audio_write() expects (audio, samples: [int], from: int)");
    int n = samples.v.l->len;
    int64_t off = from.v.i;
    if (off < 0 || off > n) omg_panic("ValueError", "audio_write: `from` is outside the samples");
    static int16_t pcm[8192];
    int take = n - (int)off;
    if (take > 8192) take = 8192;
    take -= take % bare_snd.channels;
    const Value *in = samples.v.l->items + off;
    for (int i = 0; i < take; i++) {
        int64_t v = in[i].tag == OMG_INT ? in[i].v.i : 0;
        pcm[i] = (int16_t)(v > 32767 ? 32767 : v < -32768 ? -32768 : v);
    }
    if (take == 0) return omg_int(0);
    struct snd_xferi x = { .buf = pcm, .frames = (snd_pcm_uframes_t)(take / bare_snd.channels) };
    if (ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_WRITEI_FRAMES, &x) < 0) {
        if (errno == EPIPE) {           /* it ran dry: begin again */
            bare_snd.breaks++;
            ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_PREPARE);
            /* With a little silence in front, or it runs dry again at the
             * next picture that takes a moment longer. */
            static const int16_t quiet[2048];
            struct snd_xferi q = { .buf = (void *)quiet, .frames = (snd_pcm_uframes_t)(1024 / bare_snd.channels) };
            ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_WRITEI_FRAMES, &q);
            x.result = 0;
            if (ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_WRITEI_FRAMES, &x) < 0) return omg_int(0);
        } else {
            return omg_int(0);
        }
    }
    bare_snd.written += x.result;
    return omg_int(x.result * bare_snd.channels);
}

static Value omg_builtin_audio_played(Value a) {
    bare_check_snd(a, "audio_played()");
    int64_t now = bare_snd.written - bare_queued();
    if (now > bare_snd.played) bare_snd.played = now;
    return omg_int(bare_snd.played);
}

static Value omg_builtin_audio_pause(Value a, Value on) {
    bare_check_snd(a, "audio_pause()");
    if (on.tag != OMG_BOOL) omg_panic("TypeError", "audio_pause() expects (audio, on: bool)");
    if (on.v.b && !bare_snd.paused) {
        ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_DROP);
        bare_snd.paused = 1;
    } else if (!on.v.b && bare_snd.paused) {
        ioctl(bare_snd.fd, SNDRV_PCM_IOCTL_PREPARE);
        bare_snd.paused = 0;
    }
    return omg_none();
}

static Value omg_builtin_audio_close(Value a) {
    bare_check_snd(a, "audio_close()");
    bare_say("sound frames written %lld, times it ran dry %lld", (long long)bare_snd.written, (long long)bare_snd.breaks);
    close(bare_snd.fd);
    bare_snd.fd = -1;
    bare_snd.open = 0;
    return omg_none();
}

#include "omg_bare_first.h"
#endif
