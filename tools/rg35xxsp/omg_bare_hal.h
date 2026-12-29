/*
 * omg_bare_hal.h: screen, buttons and sound straight from a kernel
 *
 * The cards for the RG35XXSP have a kernel and one program on them, and
 * nothing else: no X, no SDL, no shell. This file gives that program the
 * window and sound builtins of OMG, and lets it be process 1.
 *
 *   clang -O3 -static -DOMG_SDL2_HAL='"omg_bare_hal.h"' -Itools/rg35xxsp ...
 *
 * With -DOMG_BARE_OS it is for OMG OS's own kernel (omg_bare_os.h), else for
 * Linux (omg_bare_linux.h). Those two files have what differs: the screen,
 * the sound, the light and how the card is found.
 *
 * A second thread scales each picture and shows it, so that the emulator has
 * a processor for itself. Buttons: every /dev/input/event*. Process 1: see
 * omg_first_program() in omg_bare_first.h.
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
#include <sys/mman.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#include <linux/input.h>
#include "font5x7.h"

#define BARE_CARD "/mnt/mmc"
#define BARE_LOGS BARE_CARD "/omgos/logs"
static char bare_log[128];              /* where the program's own words go */

static char bare_early[192];            /* what there was to say about the card before its log could be opened */

static void bare_say(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    fputs("bare: ", stdout);
    vfprintf(stdout, fmt, ap);
    fputc('\n', stdout);
    fflush(stdout);
    va_end(ap);
}

static long bare_megahertz(void);

static int64_t bare_us(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (int64_t)t.tv_sec * 1000000 + t.tv_nsec / 1000;
}

#include "omg_bare_mix.h"

/* === Screen =============================================================== */

#define BARE_BUFFERS 3

/* A picture that can be drawn into. */
typedef struct {
    uint32_t handle, fb, pitch;
    uint64_t size;
    uint8_t *mem;
} BareBuffer;

static struct {
    int open, fd, w, h;
    BareBuffer buf[BARE_BUFFERS];

    /* From the program to the thread that shows pictures. */
    pthread_t thread;
    pthread_mutex_t lock;
    pthread_cond_t wake;
    uint32_t *pic[2];       /* the program fills one while the other is shown */
    int pic_room;
    int pic_w, pic_h, pic_new, stop;
    char hud[2][96];
    int hud_new;                        /* other words than before */
    char alarm[96];                     /* a save failed; until one succeeds */
    char notice[96];                    /* shown for the first moments */
    int64_t notice_until;

    /* What it cost, for the log. */
    int64_t shown_count, dropped, scale_us, scale_max;
} bare = { .fd = -1, .lock = PTHREAD_MUTEX_INITIALIZER, .wake = PTHREAD_COND_INITIALIZER };

/* What the two kernels do in their own way. */
static int bare_open_screen(void);              /* sets bare.w and bare.h */
static BareBuffer *bare_next_buffer(void);      /* waits until one is free */
static void bare_show_buffer(BareBuffer *b);
static void bare_close_screen(void);
static void bare_brightness(int percent);
static void bare_light(int on);
static void bare_screen(int on);                /* the panel and all that makes its picture; back when it shows one */
static void bare_open_mixer(void);
static void bare_set_volume(int step);          /* 0 to 10 */
static int bare_open_pcm(int rate, int channels);
static int bare_write_pcm(const int16_t *pcm, int frames);  /* how many; -1: it ran dry */
static int64_t bare_queued(void);               /* frames not heard yet */
static void bare_stop_pcm(void);                /* forget what waits */
static void bare_start_pcm(void);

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
static void bare_note_frame(int w);
static void bare_cost_skip(int64_t us);
static void bare_read_cmdline(void);
static int bare_option(const char *name, char *to, size_t room);
static void bare_ask_screen(void);

/* What is around the game: words that reached over its edge would stay there. */
static void bare_clear_around(BareBuffer *b, int x0, int y0, int dw, int dh) {
    for (int y = 0; y < bare.h; y++) {
        uint32_t *line = (uint32_t *)(b->mem + (size_t)b->pitch * (size_t)y);
        if (y < y0 || y >= y0 + dh) {
            memset(line, 0, (size_t)bare.w * 4);
        } else {
            memset(line, 0, (size_t)x0 * 4);
            memset(line + x0 + dw, 0, (size_t)(bare.w - x0 - dw) * 4);
        }
    }
}

static void bare_scale(BareBuffer *b, const uint32_t *pic, int pw, int ph, int words) {
    static BareSteps sx, sy;
    static uint32_t line[2][2048];
    static int last_w, last_h, clear_left, around_left;
    int dw = bare.w, dh = ph * bare.w / pw;
    if (dh > bare.h) { dh = bare.h; dw = pw * bare.h / ph; }
    int x0 = (bare.w - dw) / 2, y0 = (bare.h - dh) / 2;
    if (last_w != pw || last_h != ph) { last_w = pw; last_h = ph; clear_left = BARE_BUFFERS; }
    if (words) around_left = BARE_BUFFERS;
    if (clear_left > 0) { clear_left--; memset(b->mem, 0, (size_t)b->pitch * (size_t)bare.h); }
    if (around_left > 0) { around_left--; bare_clear_around(b, x0, y0, dw, dh); }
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
        if (bare.notice[0] && bare_us() > bare.notice_until) { bare.notice[0] = 0; bare.hud_new = 1; }
        int words = bare.hud_new;
        bare.pic_new = bare.hud_new = 0;
        pthread_mutex_unlock(&bare.lock);
        if (!own) continue;

        BareBuffer *b = bare_next_buffer();
        int64_t t0 = bare_us();
        bare_scale(b, own, pw, ph, words);
        bare_hud((uint32_t *)b->mem, (int)(b->pitch / 4));
        int64_t dt = bare_us() - t0;
        bare.scale_us += dt;
        if (dt > bare.scale_max) bare.scale_max = dt;
        bare.shown_count++;
        bare_show_buffer(b);
    }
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
    int number[BARE_MAX_INPUTS];                            /* of /dev/input/event */
    unsigned char down[BARE_MAX_INPUTS][(KEY_MAX + 8) / 8]; /* what is held there, a bit each */
    int64_t looked;         /* for new ones, when */
    struct { int down; const char *name; } q[BARE_QUEUE];
    int head, len;
    int menu, start, escape, lid;
    int dark_due;           /* the program has heard that it gets dark */
    int used;               /* another button was pressed while MENU was held */
    int held;               /* so many are down */
    int64_t opened;         /* when, in us */
    int64_t touched;        /* when one was pressed or let go the last time */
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

/* A keyboard can be plugged in at any time. */
static void bare_find_inputs(void) {
    for (int i = 0; i < 32 && bare_in.count < BARE_MAX_INPUTS; i++) {
        char path[32], name[80] = "?";
        int have = 0;
        for (int k = 0; k < bare_in.count; k++) have |= bare_in.number[k] == i;
        if (have) continue;
        snprintf(path, sizeof path, "/dev/input/event%d", i);
        int fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0) continue;
        ioctl(fd, EVIOCGNAME(sizeof name), name);
        bare_say("input %s: %s", path, name);
        memset(bare_in.down[bare_in.count], 0, sizeof bare_in.down[0]);
        bare_in.number[bare_in.count] = i;
        bare_in.fd[bare_in.count++] = fd;
    }
}

static void bare_open_inputs(void) {
    bare_in.opened = bare_in.touched = bare_us();
    bare_find_inputs();
}

static void bare_push(int down, const char *name) {
    if (bare_in.len == BARE_QUEUE) return;
    int at = (bare_in.head + bare_in.len++) % BARE_QUEUE;
    bare_in.q[at].down = down;
    bare_in.q[at].name = name;
}

/* How loud and how bright it is goes to the program as a key, "volume7" or "light8": it
 * shows that, and keeps it for the next start. */
static void bare_tell(const char *what, int step) {
    static char names[2][11][12];
    char *name = names[what[0] == 'l'][step];
    snprintf(name, sizeof names[0][0], "%s%d", what, step);
    bare_push(1, name);
    bare_push(0, name);
}

static int bare_between(int v, int least, int most) { return v < least ? least : v > most ? most : v; }

static void bare_volume(int to) {
    bare_snd.volume = bare_between(to, 0, 10);
    bare_set_volume(bare_snd.volume);
}

/* Both systems make the light grow as the eye sees it, so these are nearly even. */
static int bare_light_step = 8;

static void bare_set_light(int to) {
    static const unsigned char percent[11] = { 10, 10, 19, 28, 37, 46, 55, 65, 75, 87, 100 };
    bare_light_step = bare_between(to, 1, 10);
    bare_brightness(percent[bare_light_step]);
}

static void bare_key(int code, int down) {
    bare_in.touched = bare_us();
    bare_in.held = down ? bare_in.held + 1 : bare_in.held > 0 ? bare_in.held - 1 : 0;
    if (code == KEY_VOLUMEUP || code == KEY_VOLUMEDOWN) {
        int step = code == KEY_VOLUMEUP ? 1 : -1;
        if (!down) return;
        if (bare_in.menu) {
            bare_in.used = 1;
            bare_set_light(bare_light_step + step);
            bare_tell("light", bare_light_step);
        } else {
            bare_volume(bare_snd.volume + step);
            bare_tell("volume", bare_snd.volume);
        }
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
    if (code == BTN_START) bare_in.start = down;
    if (code == BTN_MODE) {
        bare_in.menu = down;
        if (down) bare_in.used = 0;
    }
    if (down && bare_in.menu && bare_in.start && (code == BTN_MODE || code == BTN_START)) {
        bare_in.used = 1;
        if (!bare_in.escape) { bare_in.escape = 1; bare_push(1, "escape"); }
        return;
    }
    if (!down && bare_in.escape && (code == BTN_MODE || code == BTN_START)) {
        bare_in.escape = 0;
        bare_push(0, "escape");
    }
    /* MENU counts when it is let go, and nothing else was pressed with it. */
    if (code == BTN_MODE && (down || bare_in.used)) return;
    if (code == BTN_MODE) bare_push(1, name);
    bare_push(down, name);
}

#include "omg_bare_rest.h"

/* What was held on a keyboard that has been pulled out is let go. */
static void bare_input_gone(int i) {
    bare_say("input /dev/input/event%d is gone", bare_in.number[i]);
    for (int code = 0; code <= KEY_MAX; code++)
        if (bare_in.down[i][code / 8] >> code % 8 & 1) bare_key(code, 0);
    close(bare_in.fd[i]);
    int last = --bare_in.count;
    bare_in.fd[i] = bare_in.fd[last];
    bare_in.number[i] = bare_in.number[last];
    memcpy(bare_in.down[i], bare_in.down[last], sizeof bare_in.down[0]);
}

static void bare_read_inputs(void) {
    int was = bare_in.lid;
#ifndef OMG_BARE_OS                     /* there all keyboards are one */
    if (bare_us() - bare_in.looked > 1000000) {
        bare_in.looked = bare_us();
        bare_find_inputs();
    }
#endif
    for (int i = 0; i < bare_in.count; i++) {
        struct input_event ev[32];
        ssize_t n = 0;
        while (bare_in.len < BARE_QUEUE - 40 && (n = read(bare_in.fd[i], ev, sizeof ev)) > 0) {
            for (size_t k = 0; k < (size_t)n / sizeof ev[0]; k++) {
                int code = ev[k].code;
                if (ev[k].type == EV_KEY && ev[k].value != 2 && code <= KEY_MAX) {
                    unsigned char *at = &bare_in.down[i][code / 8], bit = (unsigned char)(1 << code % 8);
                    *at = ev[k].value ? *at | bit : *at & ~bit;
                    bare_key(code, ev[k].value);
                }
                if (ev[k].type == EV_SW && code == SW_LID) bare_in.lid = ev[k].value;
            }
        }
        if (n < 0 && errno == ENODEV) bare_input_gone(i--);
    }
    int alone = bare_in.held == 0 && bare_us() - bare_in.touched > BARE_LEFT_ALONE * 1000000LL;
    /* The program hears of it first: what the game has just saved goes to the card. */
    if ((bare_in.lid && !was) || (alone && !bare_in.dark_due)) {
        bare_push(1, "lid");
        bare_push(0, "lid");
        bare_in.dark_due = 1;
    } else if (bare_in.dark_due && bare_in.len == 0) {
        bare_in.dark_due = 0;
        if (alone && !bare_in.lid) bare_say("nobody has pressed a button for ten minutes: dark");
        if (alone || bare_in.lid) bare_wait_dark();
    }
}

/* === Sound ================================================================ */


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
    bare_put(BARE_SPEED, "performance");            /* if it stopped while it slept */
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
    int bad = 0, wide = (int)w.v.i;
    /* Only games are mixed, not menus. What was before a menu does not count behind it. */
    int mixes = bare_mixer.how != BARE_MIX_OFF && (wide == 160 || wide == 240) && n <= BARE_MIX_DOTS;
    for (int y = 0; y < n; y += wide) {
        for (int i = y; i < y + wide; i++) {
            bad |= in[i].tag != OMG_INT;
            out[i] = (uint32_t)in[i].v.i & 0xFFFFFFu;
        }
        if (mixes) bare_mix_dots(out + y, y, wide);
    }
    bare_mixer.fresh = !mixes;
    if (bare.pic_new) bare.dropped++;
    bare.pic_w = (int)w.v.i;
    bare.pic_h = n / (int)w.v.i;
    bare.pic_new = !bad;
    pthread_cond_signal(&bare.wake);
    pthread_mutex_unlock(&bare.lock);
    if (bad) omg_panic("TypeError", "window_draw() expects every pixel to be an integer");
    bare_note_frame((int)w.v.i);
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
    bare_close_screen();
    bare.open = 0;
    return omg_none();
}

/* "OMG_HUD:fps|message" is written over the game, "OMG_SET:volume 7" and "OMG_SET:light 8"
 * are what the player chose the last time, "OMG_SET:mix 1" is how the pictures of a game are
 * mixed from now on (omg_bare_mix.h); other titles go nowhere. */
static Value omg_builtin_window_title(Value win, Value title) {
    bare_check_win(win, "window_title()");
    if (title.tag != OMG_STR) omg_panic("TypeError", "window_title() expects (window, title: str)");
    const char *s = omg_str_data(title);
    if (omg_str_len(title) > 8 && memcmp(s, "OMG_SET:", 8) == 0) {
        int to;
        if (sscanf(s + 8, "volume %d", &to) == 1) bare_volume(to);
        if (sscanf(s + 8, "light %d", &to) == 1) bare_set_light(to);
        if (sscanf(s + 8, "mix %d", &to) == 1) bare_mix_start(to);
        return omg_none();
    }
    if (omg_str_len(title) < 8 || memcmp(s, "OMG_HUD:", 8) != 0) return omg_none();
    s += 8;
    const char *bar = strchr(s, '|');
    pthread_mutex_lock(&bare.lock);
    snprintf(bare.hud[0], sizeof bare.hud[0], "%.*s", bar ? (int)(bar - s) : (int)strlen(s), s);
    snprintf(bare.hud[1], sizeof bare.hud[1], "%s", bar ? bar + 1 : "");
    bare.hud_new = 1;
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
    int frames = take / bare_snd.channels, went = bare_write_pcm(pcm, frames);
    if (went < 0) {                     /* it ran dry: begin again */
        bare_snd.breaks++;
        bare_start_pcm();
        /* With a little silence in front, or it runs dry again at the next
         * picture that takes a moment longer. */
        static const int16_t quiet[2048];
        bare_write_pcm(quiet, 1024 / bare_snd.channels);
        went = bare_write_pcm(pcm, frames);
        if (went < 0) went = 0;
    }
    bare_snd.written += went;
    return omg_int(went * bare_snd.channels);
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
        bare_stop_pcm();
        bare_snd.paused = 1;
    } else if (!on.v.b && bare_snd.paused) {
        bare_start_pcm();
        bare_snd.paused = 0;
    }
    return omg_none();
}

static Value omg_builtin_audio_close(Value a) {
    bare_check_snd(a, "audio_close()");
    /* The short sounds of the lists end each time by running dry; what counts
     * is how often it happens in a game (bare_say_cost). */
    bare_say("sound frames written %lld, times it ran dry %lld, lists and menus included", (long long)bare_snd.written, (long long)bare_snd.breaks);
    close(bare_snd.fd);
    bare_snd.fd = -1;
    bare_snd.open = 0;
    return omg_none();
}

/* USB sticks: the launcher finds each as a folder in here, and looks there for games. This
 * runs in the first program, not in the one that plays: finding out what a slow stick
 * holds must not cost a picture. */
#define BARE_STICKS "/mnt/usb"
#define BARE_MAX_STICKS 8

static struct { char name[64]; int there, on; } bare_stick[BARE_MAX_STICKS];

static void bare_stick_seen(const char *name);
static long bare_number(const char *path);

#ifdef OMG_BARE_OS
#include "omg_bare_os.h"
#else
#include "omg_bare_linux.h"
#endif
#include "omg_bare_first.h"
#endif
