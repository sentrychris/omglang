/* Windows and sound for OMG programs in a web page.
 *
 * omg_rt.h includes this file instead of its own refusals when a program is
 * compiled with -DOMG_SDL2_HAL='"omg_web_hal.h"'. The program runs in a Web
 * Worker. Pictures and sound go to the page as messages, and keys and the
 * mouse come back the same way (omg-app-worker.js holds the queue).
 *
 * A window is one canvas and sound is one stream, as on the RG35XXSP. */
#ifndef OMG_WEB_HAL_H
#define OMG_WEB_HAL_H

EM_JS(void, omg_web_open, (const char *title, int w, int h), { Module.omg.open(UTF8ToString(title), w, h); });
EM_JS(void, omg_web_draw, (const uint32_t *px, int w, int h), { Module.omg.draw(HEAPU8.slice(px, px + w * h * 4), w, h); });
/* Writes kind, a, b, c, held (int32 each) and a name of up to 23 characters. */
EM_JS(int, omg_web_event, (int32_t *out, char *name), {
    const ev = Module.omg.next();
    if (!ev) return 0;
    HEAP32[(out >> 2)] = ev[0];
    for (let i = 1; i < 5; i++) HEAP32[(out >> 2) + i] = ev[i] | 0;
    stringToUTF8(ev[5] || "", name, 24);
    return 1;
});
EM_JS(void, omg_web_title, (const char *title), { Module.omg.title(UTF8ToString(title)); });
EM_JS(void, omg_web_cursor, (const char *shape), { Module.omg.cursor(UTF8ToString(shape)); });
EM_JS(void, omg_web_sound_open, (int rate, int channels), { Module.omg.soundOpen(rate, channels); });
EM_JS(void, omg_web_sound, (const int16_t *pcm, int count), { Module.omg.sound(HEAP16.slice(pcm >> 1, (pcm >> 1) + count)); });
EM_JS(double, omg_web_now, (void), { return performance.now(); });

enum { OMG_WEB_KEY = 1, OMG_WEB_KEYUP, OMG_WEB_MOVE, OMG_WEB_DOWN, OMG_WEB_UP, OMG_WEB_WHEEL, OMG_WEB_CLOSE };

static struct {
    int open;
    uint32_t *px;
    int px_cap;
    int sound, rate, channels, paused;
    int64_t written;         /* frames handed over */
    double played, since;    /* frames heard, and when that was worked out */
} omg_web;

static void omg_web_window(Value win, const char *what) {
    if (win.tag != OMG_INT) omg_panicf("TypeError", "%s expects a window", what);
    if (win.v.i != 1 || !omg_web.open) omg_panicf("ValueError", "%s: no such window", what);
}
static void omg_web_stream(Value a, const char *what) {
    if (a.tag != OMG_INT) omg_panicf("TypeError", "%s expects a sound stream", what);
    if (a.v.i != 1 || !omg_web.sound) omg_panicf("ValueError", "%s: no such sound stream", what);
}

static Value omg_builtin_window_open(Value t, Value w, Value h) {
    if (t.tag != OMG_STR || w.tag != OMG_INT || h.tag != OMG_INT) {
        omg_panic("TypeError", "window_open() expects (title: str, width: int, height: int)");
    }
    if (w.v.i < 1 || h.v.i < 1 || w.v.i > 4096 || h.v.i > 4096) {
        omg_panic("ValueError", "window_open: the size must be between 1 and 4096 pixels each way");
    }
    if (omg_web.open) omg_panic("ValueError", "window_open: a page shows one window");
    omg_web.open = 1;
    omg_web_open(omg_str_data(t), (int)w.v.i, (int)h.v.i);
    return omg_int(1);
}

static Value omg_builtin_window_draw(Value win, Value pixels, Value w) {
    omg_web_window(win, "window_draw()");
    if (pixels.tag != OMG_LIST || w.tag != OMG_INT) {
        omg_panic("TypeError", "window_draw() expects (window, pixels: [int], width: int)");
    }
    int n = (int)pixels.v.l->len;
    if (w.v.i < 1 || w.v.i > n || n % w.v.i != 0) {
        omg_panic("ValueError", "window_draw: the pixels do not make whole rows of the given width");
    }
    if (n > omg_web.px_cap) {
        uint32_t *more = (uint32_t *)realloc(omg_web.px, (size_t)n * 4);
        if (!more) omg_panic("RuntimeError", "window_draw: out of memory");
        omg_web.px = more;
        omg_web.px_cap = n;
    }
    const Value *from = pixels.v.l->items;
    for (int i = 0; i < n; i++) {
        if (__builtin_expect(from[i].tag != OMG_INT, 0)) {
            omg_panic("TypeError", "window_draw() expects every pixel to be an integer");
        }
        uint32_t c = (uint32_t)from[i].v.i;     /* 0xRRGGBB to the bytes R G B A */
        omg_web.px[i] = 0xFF000000u | ((c & 0xFFu) << 16) | (c & 0xFF00u) | ((c >> 16) & 0xFFu);
    }
    omg_web_draw(omg_web.px, (int)w.v.i, n / (int)w.v.i);
    /* A program that is late does not sleep, and then no key would arrive, and
     * the page could not make it pause. So each picture lets the page in. */
    if (!omg_web_rested) emscripten_sleep(0);
    omg_web_rested = 0;
    return omg_none();
}

static Value omg_builtin_window_poll(Value win) {
    omg_web_window(win, "window_poll()");
    static const char *names[] = {"", "key", "keyup", "move", "down", "up", "wheel", "close"};
    int32_t e[5];
    char name[24];
    if (!omg_web_event(e, name)) return omg_bool(0);
    Value out;
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc(6);
    omg_list_push(out.v.l, omg_str(names[e[0]]));
    if (e[0] == OMG_WEB_KEY || e[0] == OMG_WEB_KEYUP) {
        omg_list_push(out.v.l, omg_str_n(name, strlen(name)));
    } else if (e[0] != OMG_WEB_CLOSE) {
        omg_list_push(out.v.l, omg_int(e[1]));
        omg_list_push(out.v.l, omg_int(e[2]));
        if (e[0] != OMG_WEB_MOVE) omg_list_push(out.v.l, omg_int(e[3]));
    }
    if (e[0] != OMG_WEB_CLOSE) omg_list_push(out.v.l, omg_int(e[4]));
    return out;
}

static Value omg_builtin_window_close(Value win) {
    omg_web_window(win, "window_close()");
    omg_web.open = 0;
    return omg_none();
}
static Value omg_builtin_window_title(Value win, Value title) {
    omg_web_window(win, "window_title()");
    if (title.tag != OMG_STR) omg_panic("TypeError", "window_title() expects (window, title: str)");
    omg_web_title(omg_str_data(title));
    return omg_none();
}
static Value omg_builtin_window_cursor(Value win, Value shape) {
    omg_web_window(win, "window_cursor()");
    if (shape.tag != OMG_STR) omg_panic("TypeError", "window_cursor() expects (window, shape: str)");
    omg_web_cursor(omg_str_data(shape));
    return omg_none();
}
static Value omg_builtin_clipboard_get(Value win) {
    omg_web_window(win, "clipboard_get()");
    return omg_str_n("", 0);
}
static Value omg_builtin_clipboard_set(Value win, Value text) {
    omg_web_window(win, "clipboard_set()");
    if (text.tag != OMG_STR) omg_panic("TypeError", "clipboard_set() expects (window, text: str)");
    return omg_none();
}

/* The page may not make a sound before somebody has clicked on it, and a
 * program that waits for its sound would stand still until then. So how much
 * was played is worked out from the clock, and the page follows. */
static double omg_web_heard(void) {
    double now = omg_web_now();
    if (!omg_web.paused) {
        omg_web.played += (now - omg_web.since) * omg_web.rate / 1000.0;
        if (omg_web.played > (double)omg_web.written) omg_web.played = (double)omg_web.written;
    }
    omg_web.since = now;
    return omg_web.played;
}

static Value omg_builtin_audio_open(Value rate, Value channels) {
    if (rate.tag != OMG_INT || channels.tag != OMG_INT) {
        omg_panic("TypeError", "audio_open() expects (rate: int, channels: int)");
    }
    if (rate.v.i < 4000 || rate.v.i > 192000) {
        omg_panic("ValueError", "audio_open: the rate must be between 4000 and 192000 a second");
    }
    if (channels.v.i != 1 && channels.v.i != 2) omg_panic("ValueError", "audio_open: the channels must be 1 or 2");
    if (omg_web.sound) omg_panic("ValueError", "audio_open: a page has one sound stream");
    omg_web.sound = 1;
    omg_web.rate = (int)rate.v.i;
    omg_web.channels = (int)channels.v.i;
    omg_web.paused = 0;
    omg_web.written = 0;
    omg_web.played = 0;
    omg_web.since = omg_web_now();
    omg_web_sound_open(omg_web.rate, omg_web.channels);
    return omg_int(1);
}

static Value omg_builtin_audio_write(Value a, Value samples, Value from) {
    omg_web_stream(a, "audio_write()");
    if (samples.tag != OMG_LIST || from.tag != OMG_INT) {
        omg_panic("TypeError", "audio_write() expects (audio, samples: [int], from: int)");
    }
    int64_t n = samples.v.l->len;
    if (from.v.i < 0 || from.v.i > n) omg_panic("ValueError", "audio_write: `from` is outside the samples");
    static int16_t pcm[16384];
    int64_t room = (16384 - (omg_web.written - (int64_t)omg_web_heard())) * omg_web.channels;
    int64_t take = n - from.v.i;
    if (take > room) take = room;
    if (take > 16384) take = 16384;
    take -= take % omg_web.channels;
    if (take <= 0) return omg_int(0);
    const Value *src = samples.v.l->items + from.v.i;
    for (int64_t i = 0; i < take; i++) {
        if (src[i].tag != OMG_INT) omg_panic("TypeError", "audio_write() expects every sample to be an integer");
        int64_t v = src[i].v.i;
        pcm[i] = (int16_t)(v > 32767 ? 32767 : v < -32768 ? -32768 : v);
    }
    omg_web_sound(pcm, (int)take);
    omg_web.written += take / omg_web.channels;
    return omg_int(take);
}

static Value omg_builtin_audio_played(Value a) {
    omg_web_stream(a, "audio_played()");
    return omg_int((int64_t)omg_web_heard());
}
static Value omg_builtin_audio_pause(Value a, Value on) {
    omg_web_stream(a, "audio_pause()");
    if (on.tag != OMG_BOOL) omg_panic("TypeError", "audio_pause() expects (audio, on: bool)");
    omg_web_heard();
    omg_web.paused = on.v.b ? 1 : 0;
    return omg_none();
}
static Value omg_builtin_audio_close(Value a) {
    omg_web_stream(a, "audio_close()");
    omg_web.sound = 0;
    return omg_none();
}
#endif
