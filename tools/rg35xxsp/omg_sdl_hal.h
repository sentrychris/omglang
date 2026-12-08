/*
 * omg_sdl_hal.h — Hardware-Accelerated SDL2 Handheld HAL for OMG
 *
 * Included directly inside src/runtime/omg_rt.h when compiled with:
 *   gcc -O3 -DOMG_SDL2_HAL=\"omg_sdl_hal.h\" -Itools/rg35xxsp ... -lSDL2 -lm -lpthread
 *
 * Targets the Anbernic RG35XXSP (Allwinner H700 ARM64 Linux, 640x480 IPS,
 * ANBERNIC-keys gamepad, ALSA audio) as well as headless SDL dummy testing
 * (SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy) and windowed desktop runs
 * (OMG_WINDOWED=1).
 *
 * Implements all 13 OMG window / clipboard / audio builtins:
 *   window_open, window_draw, window_poll, window_close,
 *   window_title, window_cursor, clipboard_get, clipboard_set,
 *   audio_open, audio_write, audio_played, audio_pause, audio_close.
 */
#ifndef OMG_SDL_HAL_H
#define OMG_SDL_HAL_H

#ifndef SDL_MAIN_HANDLED
#define SDL_MAIN_HANDLED
#endif
#include <SDL2/SDL.h>

/* === Configuration Constants ============================================== */

#define OMG_SDL_Q_CAP           64
#define OMG_SDL_MAX_JOYS        16
#define OMG_SDL_AXIS_DEADZONE   16000
#define OMG_SDL_AUDIO_MAX_FRAMES 16384u
#define OMG_SDL_STR_POOL_CAP    160

#if defined(__GNUC__) || defined(__clang__)
#define OMG_SDL_LIKELY(x)   __builtin_expect(!!(x), 1)
#define OMG_SDL_UNLIKELY(x) __builtin_expect(!!(x), 0)
#else
#define OMG_SDL_LIKELY(x)   (x)
#define OMG_SDL_UNLIKELY(x) (x)
#endif

/* === Internal Event Queue & State ========================================= */

enum {
    OMG_SDL_EV_KEY    = 1,
    OMG_SDL_EV_KEYUP  = 2,
    OMG_SDL_EV_CLOSE  = 3,
    OMG_SDL_EV_RESIZE = 4
};

typedef struct {
    int kind;
    const char *name;
    int64_t a; /* key mods for KEY/KEYUP; width for RESIZE */
    int64_t b; /* height for RESIZE */
} OmgSdlEv;

typedef struct {
    SDL_Joystick *joy;
    SDL_JoystickID id;
    uint8_t prev_hat;
    int8_t prev_ax;
    int8_t prev_ay;
} OmgSdlJoy;

typedef struct {
    const char *cstr;
    OmgStr obj;
} OmgSdlInternEntry;

typedef struct {
    /* Video */
    int win_open;
    int win_w;
    int win_h;
    SDL_Window *win;
    SDL_Renderer *ren;
    SDL_Texture *tex;
    int tex_w;
    int tex_h;

    /* Event FIFO ring buffer */
    OmgSdlEv q[OMG_SDL_Q_CAP];
    int q_head;
    int q_tail;
    int q_count;

    /* Joysticks + RG35XXSP combo tracking */
    OmgSdlJoy joys[OMG_SDL_MAX_JOYS];
    int joy_count;
    OmgSdlJoy fallback_hat;
    OmgSdlJoy fallback_axis;
    int btn_menu_held;
    int btn_start_held;
    int combo_escape_sent;

    /* Audio */
    int audio_open;
    SDL_AudioDeviceID audio_dev;
    int audio_rate;
    int audio_channels;
    uint64_t audio_written_frames;
    int64_t audio_last_played;
    int16_t *audio_scratch;
    int audio_scratch_cap;

    /* Zero-leak intern pool for static event/key strings */
    OmgSdlInternEntry str_pool[OMG_SDL_STR_POOL_CAP];
    int str_pool_len;

    /* Optional native-resolution SDL2 HUD overlay ("OMG_HUD:<fps>|<toast>") */
    char hud_fps[64];
    char hud_toast[96];
} OmgSdlState;

static OmgSdlState omg_sdl = {0};

/* === Interned Static String Helper ======================================== */

static Value omg_sdl_intern(const char *s) {
    if (!s) s = "";
    for (int i = 0; i < omg_sdl.str_pool_len; i++) {
        if (omg_sdl.str_pool[i].cstr == s) {
            return omg_str_from_obj(&omg_sdl.str_pool[i].obj);
        }
    }
    for (int i = 0; i < omg_sdl.str_pool_len; i++) {
        if (strcmp(omg_sdl.str_pool[i].cstr, s) == 0) {
            return omg_str_from_obj(&omg_sdl.str_pool[i].obj);
        }
    }
    if (omg_sdl.str_pool_len < OMG_SDL_STR_POOL_CAP) {
        OmgSdlInternEntry *e = &omg_sdl.str_pool[omg_sdl.str_pool_len++];
        size_t len = strlen(s);
        e->cstr = s;
        e->obj.len = len;
        e->obj.chars = len; /* all event/key names are pure ASCII */
        e->obj.data = s;
        return omg_str_from_obj(&e->obj);
    }
    return omg_str(s);
}

/* === Handle Validation Helpers ============================================ */

static void omg_sdl_win_check(Value win, const char *what) {
    if (win.tag != OMG_INT) {
        omg_panicf("TypeError", "%s expects a window", what);
    }
    if (win.v.i != 1 || !omg_sdl.win_open) {
        omg_panicf("ValueError", "%s: no such window", what);
    }
}

static void omg_sdl_snd_check(Value a, const char *what) {
    if (a.tag != OMG_INT) {
        omg_panicf("TypeError", "%s expects a sound stream", what);
    }
    if (a.v.i != 1 || !omg_sdl.audio_open) {
        omg_panicf("ValueError", "%s: no such sound stream", what);
    }
}

/* === Event Queue Helpers ================================================== */

static void omg_sdl_q_clear(void) {
    omg_sdl.q_head = 0;
    omg_sdl.q_tail = 0;
    omg_sdl.q_count = 0;
}

static void omg_sdl_q_push(int kind, const char *name, int64_t a, int64_t b) {
    if (omg_sdl.q_count >= OMG_SDL_Q_CAP) return;
    OmgSdlEv *slot = &omg_sdl.q[omg_sdl.q_tail];
    slot->kind = kind;
    slot->name = name;
    slot->a = a;
    slot->b = b;
    omg_sdl.q_tail = (omg_sdl.q_tail + 1) % OMG_SDL_Q_CAP;
    omg_sdl.q_count++;
}

static int omg_sdl_q_pop(OmgSdlEv *out) {
    if (omg_sdl.q_count <= 0) return 0;
    *out = omg_sdl.q[omg_sdl.q_head];
    omg_sdl.q_head = (omg_sdl.q_head + 1) % OMG_SDL_Q_CAP;
    omg_sdl.q_count--;
    return 1;
}

/* === Joystick Management ================================================== */

static void omg_sdl_handle_hat(OmgSdlJoy *js, uint8_t cur);
static void omg_sdl_handle_axis_dir(int8_t *prev_ptr, int16_t val,
                                    const char *neg_name, const char *pos_name);

static OmgSdlJoy *omg_sdl_find_joy(SDL_JoystickID id) {
    for (int i = 0; i < omg_sdl.joy_count; i++) {
        if (omg_sdl.joys[i].id == id) return &omg_sdl.joys[i];
    }
    return NULL;
}

static void omg_sdl_open_joy_index(int device_index) {
    if (omg_sdl.joy_count >= OMG_SDL_MAX_JOYS) return;
    SDL_Joystick *j = SDL_JoystickOpen(device_index);
    if (!j) return;
    SDL_JoystickID id = SDL_JoystickInstanceID(j);
    if (omg_sdl_find_joy(id) != NULL) {
        SDL_JoystickClose(j);
        return;
    }
    OmgSdlJoy *slot = &omg_sdl.joys[omg_sdl.joy_count++];
    slot->joy = j;
    slot->id = id;
    slot->prev_hat = SDL_HAT_CENTERED;
    slot->prev_ax = 0;
    slot->prev_ay = 0;
}

static void omg_sdl_open_all_joys(void) {
    int n = SDL_NumJoysticks();
    for (int i = 0; i < n; i++) {
        omg_sdl_open_joy_index(i);
    }
}

static void omg_sdl_remove_joy_id(SDL_JoystickID id) {
    for (int i = 0; i < omg_sdl.joy_count; i++) {
        if (omg_sdl.joys[i].id == id) {
            omg_sdl_handle_hat(&omg_sdl.joys[i], SDL_HAT_CENTERED);
            omg_sdl_handle_axis_dir(&omg_sdl.joys[i].prev_ax, 0, "left", "right");
            omg_sdl_handle_axis_dir(&omg_sdl.joys[i].prev_ay, 0, "up", "down");
            if (omg_sdl.joys[i].joy) SDL_JoystickClose(omg_sdl.joys[i].joy);
            omg_sdl.joys[i] = omg_sdl.joys[omg_sdl.joy_count - 1];
            omg_sdl.joy_count--;
            if (omg_sdl.combo_escape_sent) {
                omg_sdl.combo_escape_sent = 0;
                omg_sdl_q_push(OMG_SDL_EV_KEYUP, "escape", 0, 0);
            }
            omg_sdl.btn_menu_held = 0;
            omg_sdl.btn_start_held = 0;
            return;
        }
    }
}

static void omg_sdl_close_all_joys(void) {
    for (int i = 0; i < omg_sdl.joy_count; i++) {
        if (omg_sdl.joys[i].joy) SDL_JoystickClose(omg_sdl.joys[i].joy);
        omg_sdl.joys[i].joy = NULL;
    }
    omg_sdl.joy_count = 0;
    memset(&omg_sdl.fallback_hat, 0, sizeof(omg_sdl.fallback_hat));
    memset(&omg_sdl.fallback_axis, 0, sizeof(omg_sdl.fallback_axis));
    omg_sdl.btn_menu_held = 0;
    omg_sdl.btn_start_held = 0;
    omg_sdl.combo_escape_sent = 0;
}

/* === Input Mapping: ANBERNIC-keys + Standard Keyboard ===================== */

/*
 * Verified RG35XXSP H700 ANBERNIC-keys raw button layout:
 *   1  (East  = physical A)   -> "z"
 *   0  (South = physical B)   -> "x"
 *   2  (North = physical X)   -> "f3"
 *   3  (West  = physical Y)   -> "f4"
 *   4  (L1)                   -> "q"
 *   5  (R1)                   -> "e"
 *   9  (L2)                   -> "p"
 *   10 (R2)                   -> "tab"
 *   8  (Select)               -> "backspace"
 *   7  (Start)                -> "enter"
 *   6  (Menu / F)             -> "f1"
 *   Combo: Menu (6) + Start (7) -> "escape"
 */
static const char *omg_sdl_joy_btn_name(uint8_t btn) {
    switch (btn) {
        case 1:  return "z";
        case 0:  return "x";
        case 2:  return "f3";
        case 3:  return "f4";
        case 4:  return "q";
        case 5:  return "e";
        case 9:  return "p";
        case 10: return "tab";
        case 8:  return "backspace";
        case 7:  return "enter";
        case 6:  return "f1";
        default: return NULL;
    }
}

/*
 * Translate SDL_Keycode to the exact key names returned by OMG's x64 runtime
 * (`rt_win_key_name` in src/runtime/x64/builtins.omg).
 */
static const char *omg_sdl_key_name(SDL_Keycode sym) {
    static const char ascii_chars[128][2] = {
        /* Filled lazily? No — use explicit single-char table for printable ASCII 33..126 */
        [33] = "!", [34] = "\"", [35] = "#", [36] = "$", [37] = "%", [38] = "&", [39] = "'",
        [40] = "(", [41] = ")", [42] = "*", [43] = "+", [44] = ",", [45] = "-", [46] = ".", [47] = "/",
        [48] = "0", [49] = "1", [50] = "2", [51] = "3", [52] = "4", [53] = "5", [54] = "6", [55] = "7",
        [56] = "8", [57] = "9", [58] = ":", [59] = ";", [60] = "<", [61] = "=", [62] = ">", [63] = "?",
        [64] = "@", [65] = "A", [66] = "B", [67] = "C", [68] = "D", [69] = "E", [70] = "F", [71] = "G",
        [72] = "H", [73] = "I", [74] = "J", [75] = "K", [76] = "L", [77] = "M", [78] = "N", [79] = "O",
        [80] = "P", [81] = "Q", [82] = "R", [83] = "S", [84] = "T", [85] = "U", [86] = "V", [87] = "W",
        [88] = "X", [89] = "Y", [90] = "Z", [91] = "[", [92] = "\\", [93] = "]", [94] = "^", [95] = "_",
        [96] = "`", [97] = "a", [98] = "b", [99] = "c", [100] = "d", [101] = "e", [102] = "f", [103] = "g",
        [104] = "h", [105] = "i", [106] = "j", [107] = "k", [108] = "l", [109] = "m", [110] = "n", [111] = "o",
        [112] = "p", [113] = "q", [114] = "r", [115] = "s", [116] = "t", [117] = "u", [118] = "v", [119] = "w",
        [120] = "x", [121] = "y", [122] = "z", [123] = "{", [124] = "|", [125] = "}", [126] = "~"
    };

    switch (sym) {
        case SDLK_ESCAPE:    return "escape";
        case SDLK_RETURN:
        case SDLK_KP_ENTER:  return "enter";
        case SDLK_LEFT:      return "left";
        case SDLK_RIGHT:     return "right";
        case SDLK_UP:        return "up";
        case SDLK_DOWN:      return "down";
        case SDLK_TAB:       return "tab";
        case SDLK_BACKSPACE: return "backspace";
        case SDLK_DELETE:    return "delete";
        case SDLK_HOME:      return "home";
        case SDLK_END:       return "end";
        case SDLK_PAGEUP:    return "pageup";
        case SDLK_PAGEDOWN:  return "pagedown";
        case SDLK_SPACE:     return "space";
        case SDLK_F1:        return "f1";
        case SDLK_F2:        return "f2";
        case SDLK_F3:        return "f3";
        case SDLK_F4:        return "f4";
        case SDLK_F5:        return "f5";
        case SDLK_F6:        return "f6";
        case SDLK_F7:        return "f7";
        case SDLK_F8:        return "f8";
        case SDLK_F9:        return "f9";
        case SDLK_F10:       return "f10";
        case SDLK_F11:       return "f11";
        case SDLK_F12:       return "f12";
        case SDLK_KP_0:      return "0";
        case SDLK_KP_1:      return "1";
        case SDLK_KP_2:      return "2";
        case SDLK_KP_3:      return "3";
        case SDLK_KP_4:      return "4";
        case SDLK_KP_5:      return "5";
        case SDLK_KP_6:      return "6";
        case SDLK_KP_7:      return "7";
        case SDLK_KP_8:      return "8";
        case SDLK_KP_9:      return "9";
        case SDLK_KP_PLUS:   return "+";
        case SDLK_KP_MINUS:  return "-";
        case SDLK_KP_MULTIPLY: return "*";
        case SDLK_KP_DIVIDE: return "/";
        case SDLK_KP_PERIOD: return ".";
        default: break;
    }
    if (sym >= 33 && sym < 127) {
        return ascii_chars[sym];
    }
    return NULL;
}

static void omg_sdl_handle_hat(OmgSdlJoy *js, uint8_t cur) {
    static const uint8_t bits[4] = {
        SDL_HAT_UP, SDL_HAT_DOWN, SDL_HAT_LEFT, SDL_HAT_RIGHT
    };
    static const char *names[4] = {
        "up", "down", "left", "right"
    };
    uint8_t prev = js->prev_hat;
    js->prev_hat = cur;
    /* Emit releases before presses so opposing directions transition cleanly. */
    for (int i = 0; i < 4; i++) {
        if ((prev & bits[i]) && !(cur & bits[i])) {
            omg_sdl_q_push(OMG_SDL_EV_KEYUP, names[i], 0, 0);
        }
    }
    for (int i = 0; i < 4; i++) {
        if (!(prev & bits[i]) && (cur & bits[i])) {
            omg_sdl_q_push(OMG_SDL_EV_KEY, names[i], 0, 0);
        }
    }
}

static void omg_sdl_handle_axis_dir(int8_t *prev_ptr, int16_t val,
                                    const char *neg_name, const char *pos_name) {
    int8_t prev = *prev_ptr;
    int8_t dir = (val < -OMG_SDL_AXIS_DEADZONE) ? -1
               : (val >  OMG_SDL_AXIS_DEADZONE) ?  1 : 0;
    if (dir == prev) return;
    *prev_ptr = dir;
    if (prev == -1) omg_sdl_q_push(OMG_SDL_EV_KEYUP, neg_name, 0, 0);
    if (prev ==  1) omg_sdl_q_push(OMG_SDL_EV_KEYUP, pos_name, 0, 0);
    if (dir  == -1) omg_sdl_q_push(OMG_SDL_EV_KEY,   neg_name, 0, 0);
    if (dir  ==  1) omg_sdl_q_push(OMG_SDL_EV_KEY,   pos_name, 0, 0);
}

static void omg_sdl_pump_events(void) {
    SDL_Event ev;
    /* Keep 8 slots of headroom because one hat transition can queue up to 4 events. */
    while (omg_sdl.q_count <= OMG_SDL_Q_CAP - 8 && SDL_PollEvent(&ev)) {
        switch (ev.type) {
            case SDL_QUIT:
                omg_sdl_q_push(OMG_SDL_EV_CLOSE, NULL, 0, 0);
                break;

            case SDL_WINDOWEVENT:
                if (ev.window.event == SDL_WINDOWEVENT_CLOSE) {
                    omg_sdl_q_push(OMG_SDL_EV_CLOSE, NULL, 0, 0);
                } else if (ev.window.event == SDL_WINDOWEVENT_SIZE_CHANGED) {
                    int nw = ev.window.data1;
                    int nh = ev.window.data2;
                    if (nw > 0 && nh > 0 && (nw != omg_sdl.win_w || nh != omg_sdl.win_h)) {
                        omg_sdl.win_w = nw;
                        omg_sdl.win_h = nh;
                        omg_sdl_q_push(OMG_SDL_EV_RESIZE, NULL, nw, nh);
                    }
                }
                break;

            case SDL_JOYDEVICEADDED:
                omg_sdl_open_joy_index(ev.jdevice.which);
                break;

            case SDL_JOYDEVICEREMOVED:
                omg_sdl_remove_joy_id(ev.jdevice.which);
                break;

            case SDL_JOYHATMOTION: {
                if (ev.jhat.hat != 0) break;
                OmgSdlJoy *js = omg_sdl_find_joy(ev.jhat.which);
                if (!js) {
                    js = &omg_sdl.fallback_hat;
                }
                omg_sdl_handle_hat(js, ev.jhat.value);
                break;
            }

            case SDL_JOYAXISMOTION: {
                if (ev.jaxis.axis != 0 && ev.jaxis.axis != 1) break;
                OmgSdlJoy *js = omg_sdl_find_joy(ev.jaxis.which);
                if (!js) {
                    js = &omg_sdl.fallback_axis;
                }
                if (ev.jaxis.axis == 0) {
                    omg_sdl_handle_axis_dir(&js->prev_ax, ev.jaxis.value, "left", "right");
                } else {
                    omg_sdl_handle_axis_dir(&js->prev_ay, ev.jaxis.value, "up", "down");
                }
                break;
            }

            case SDL_JOYBUTTONDOWN:
            case SDL_JOYBUTTONUP: {
                int down = (ev.type == SDL_JOYBUTTONDOWN);
                uint8_t btn = ev.jbutton.button;
                if (btn == 6 || btn == 7) {
                    if (btn == 6) omg_sdl.btn_menu_held = down;
                    if (btn == 7) omg_sdl.btn_start_held = down;

                    if (down && omg_sdl.btn_menu_held && omg_sdl.btn_start_held) {
                        if (!omg_sdl.combo_escape_sent) {
                            omg_sdl.combo_escape_sent = 1;
                            omg_sdl_q_push(OMG_SDL_EV_KEY, "escape", 0, 0);
                        }
                        break;
                    }
                    if (!down && omg_sdl.combo_escape_sent &&
                        (!omg_sdl.btn_menu_held || !omg_sdl.btn_start_held)) {
                        omg_sdl.combo_escape_sent = 0;
                        omg_sdl_q_push(OMG_SDL_EV_KEYUP, "escape", 0, 0);
                    }
                }

                const char *name = omg_sdl_joy_btn_name(btn);
                if (name) {
                    omg_sdl_q_push(down ? OMG_SDL_EV_KEY : OMG_SDL_EV_KEYUP, name, 0, 0);
                }
                break;
            }

            case SDL_KEYDOWN:
            case SDL_KEYUP: {
                const char *name = omg_sdl_key_name(ev.key.keysym.sym);
                if (!name) break;
                Uint16 m = ev.key.keysym.mod;
                int64_t mods = 0;
                if (m & KMOD_SHIFT) mods |= 1;
                if (m & KMOD_CTRL)  mods |= 2;
                if (m & KMOD_ALT)   mods |= 4;
                if (ev.type == SDL_KEYDOWN) {
                    omg_sdl_q_push(OMG_SDL_EV_KEY, name, mods, 0);
                } else {
                    omg_sdl_q_push(OMG_SDL_EV_KEYUP, name, mods, 0);
                }
                break;
            }

            default:
                break;
        }
    }
}

/* === Window Builtins (8) ================================================== */

static Value omg_builtin_window_open(Value t, Value w, Value h) {
    if (t.tag != OMG_STR || w.tag != OMG_INT || h.tag != OMG_INT) {
        omg_panic("TypeError", "window_open() expects (title: str, width: int, height: int)");
    }
    if (w.v.i < 1 || h.v.i < 1 || w.v.i > 16384 || h.v.i > 16384) {
        omg_panic("ValueError", "window_open: the size must be between 1 and 16384 pixels each way");
    }
    if (omg_sdl.win_open) {
        omg_panic("ValueError", "window_open: a window is already open (one at a time)");
    }

    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, "0");
    SDL_SetHint(SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS, "1");

    if (SDL_InitSubSystem(SDL_INIT_VIDEO | SDL_INIT_JOYSTICK | SDL_INIT_AUDIO) != 0) {
        if (SDL_InitSubSystem(SDL_INIT_VIDEO | SDL_INIT_JOYSTICK) != 0) {
            if (SDL_InitSubSystem(SDL_INIT_VIDEO) != 0) {
                omg_panicf("ValueError", "window_open: SDL_Init failed: %s", SDL_GetError());
            }
        }
    }

    const char *drv = SDL_GetCurrentVideoDriver();
    int is_dummy = (drv != NULL && strcmp(drv, "dummy") == 0);
    const char *win_env = getenv("OMG_WINDOWED");
    int windowed = is_dummy || (win_env != NULL && win_env[0] != '\0' && strcmp(win_env, "0") != 0);

    Uint32 flags = SDL_WINDOW_SHOWN;
    if (!windowed) {
        flags |= SDL_WINDOW_FULLSCREEN_DESKTOP;
    } else if (!is_dummy) {
        flags |= SDL_WINDOW_RESIZABLE;
    }

    const char *title = omg_str_data(t);
    SDL_Window *win = SDL_CreateWindow(
        title,
        SDL_WINDOWPOS_CENTERED,
        SDL_WINDOWPOS_CENTERED,
        (int)w.v.i,
        (int)h.v.i,
        flags
    );
    if (!win && (flags & SDL_WINDOW_FULLSCREEN_DESKTOP)) {
        flags &= ~SDL_WINDOW_FULLSCREEN_DESKTOP;
        win = SDL_CreateWindow(
            title,
            SDL_WINDOWPOS_CENTERED,
            SDL_WINDOWPOS_CENTERED,
            (int)w.v.i,
            (int)h.v.i,
            flags
        );
    }
    if (!win) {
        omg_panicf("ValueError", "window_open: SDL_CreateWindow failed: %s", SDL_GetError());
    }

    SDL_ShowCursor(SDL_DISABLE);

    const char *vsync_env = getenv("OMG_VSYNC");
    int use_vsync = !(vsync_env != NULL && strcmp(vsync_env, "0") == 0);

    SDL_Renderer *ren = NULL;
    if (use_vsync) {
        ren = SDL_CreateRenderer(
            win, -1, SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC
        );
    }
    if (!ren) {
        ren = SDL_CreateRenderer(win, -1, SDL_RENDERER_ACCELERATED);
    }
    if (!ren) {
        ren = SDL_CreateRenderer(win, -1, SDL_RENDERER_SOFTWARE);
    }
    if (!ren) {
        SDL_DestroyWindow(win);
        omg_panicf("ValueError", "window_open: SDL_CreateRenderer failed: %s", SDL_GetError());
    }

    SDL_SetRenderDrawColor(ren, 0, 0, 0, 255);
    SDL_RenderClear(ren);
    SDL_RenderPresent(ren);

    omg_sdl.win = win;
    omg_sdl.ren = ren;
    omg_sdl.tex = NULL;
    omg_sdl.tex_w = 0;
    omg_sdl.tex_h = 0;
    omg_sdl.win_w = (int)w.v.i;
    omg_sdl.win_h = (int)h.v.i;
    SDL_GetWindowSize(win, &omg_sdl.win_w, &omg_sdl.win_h);
    omg_sdl.hud_fps[0] = '\0';
    omg_sdl.hud_toast[0] = '\0';
    omg_sdl.win_open = 1;

    omg_sdl_q_clear();
    omg_sdl_close_all_joys();
    if (SDL_WasInit(SDL_INIT_JOYSTICK) & SDL_INIT_JOYSTICK) {
        SDL_JoystickEventState(SDL_ENABLE);
        omg_sdl_open_all_joys();
    }

    return omg_int(1);
}

/* === Optional Native-Resolution SDL2 HUD Overlay (5x7 ASCII Font) ========= */

static const uint8_t omg_sdl_font5x7[95][7] = {
    /* 32 ' ' */ {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00},
    /* 33 '!' */ {0x04, 0x04, 0x04, 0x04, 0x04, 0x00, 0x04},
    /* 34 '"' */ {0x0A, 0x0A, 0x0A, 0x00, 0x00, 0x00, 0x00},
    /* 35 '#' */ {0x0A, 0x1F, 0x0A, 0x0A, 0x1F, 0x0A, 0x00},
    /* 36 '$' */ {0x04, 0x0F, 0x14, 0x0E, 0x05, 0x1E, 0x04},
    /* 37 '%' */ {0x18, 0x19, 0x02, 0x04, 0x08, 0x13, 0x03},
    /* 38 '&' */ {0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D},
    /* 39 ''' */ {0x04, 0x04, 0x08, 0x00, 0x00, 0x00, 0x00},
    /* 40 '(' */ {0x02, 0x04, 0x08, 0x08, 0x08, 0x04, 0x02},
    /* 41 ')' */ {0x08, 0x04, 0x02, 0x02, 0x02, 0x04, 0x08},
    /* 42 '*' */ {0x00, 0x04, 0x15, 0x0E, 0x15, 0x04, 0x00},
    /* 43 '+' */ {0x00, 0x04, 0x04, 0x1F, 0x04, 0x04, 0x00},
    /* 44 ',' */ {0x00, 0x00, 0x00, 0x00, 0x04, 0x04, 0x08},
    /* 45 '-' */ {0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00},
    /* 46 '.' */ {0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C},
    /* 47 '/' */ {0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10},
    /* 48 '0' */ {0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E},
    /* 49 '1' */ {0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E},
    /* 50 '2' */ {0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F},
    /* 51 '3' */ {0x1F, 0x02, 0x04, 0x06, 0x01, 0x11, 0x0E},
    /* 52 '4' */ {0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02},
    /* 53 '5' */ {0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E},
    /* 54 '6' */ {0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E},
    /* 55 '7' */ {0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08},
    /* 56 '8' */ {0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E},
    /* 57 '9' */ {0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C},
    /* 58 ':' */ {0x00, 0x0C, 0x0C, 0x00, 0x0C, 0x0C, 0x00},
    /* 59 ';' */ {0x00, 0x0C, 0x0C, 0x00, 0x0C, 0x04, 0x08},
    /* 60 '<' */ {0x02, 0x04, 0x08, 0x10, 0x08, 0x04, 0x02},
    /* 61 '=' */ {0x00, 0x00, 0x1F, 0x00, 0x1F, 0x00, 0x00},
    /* 62 '>' */ {0x08, 0x04, 0x02, 0x01, 0x02, 0x04, 0x08},
    /* 63 '?' */ {0x0E, 0x11, 0x01, 0x02, 0x04, 0x00, 0x04},
    /* 64 '@' */ {0x0E, 0x11, 0x17, 0x15, 0x17, 0x10, 0x0E},
    /* 65 'A' */ {0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11},
    /* 66 'B' */ {0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E},
    /* 67 'C' */ {0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E},
    /* 68 'D' */ {0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C},
    /* 69 'E' */ {0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F},
    /* 70 'F' */ {0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10},
    /* 71 'G' */ {0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F},
    /* 72 'H' */ {0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11},
    /* 73 'I' */ {0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E},
    /* 74 'J' */ {0x07, 0x02, 0x02, 0x02, 0x02, 0x12, 0x0C},
    /* 75 'K' */ {0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11},
    /* 76 'L' */ {0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F},
    /* 77 'M' */ {0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11},
    /* 78 'N' */ {0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11},
    /* 79 'O' */ {0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E},
    /* 80 'P' */ {0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10},
    /* 81 'Q' */ {0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D},
    /* 82 'R' */ {0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11},
    /* 83 'S' */ {0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E},
    /* 84 'T' */ {0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04},
    /* 85 'U' */ {0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E},
    /* 86 'V' */ {0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04},
    /* 87 'W' */ {0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11},
    /* 88 'X' */ {0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11},
    /* 89 'Y' */ {0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04},
    /* 90 'Z' */ {0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F},
    /* 91 '[' */ {0x0E, 0x08, 0x08, 0x08, 0x08, 0x08, 0x0E},
    /* 92 '\' */ {0x10, 0x08, 0x08, 0x04, 0x02, 0x02, 0x01},
    /* 93 ']' */ {0x0E, 0x02, 0x02, 0x02, 0x02, 0x02, 0x0E},
    /* 94 '^' */ {0x04, 0x0A, 0x11, 0x00, 0x00, 0x00, 0x00},
    /* 95 '_' */ {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x1F},
    /* 96 '`' */ {0x08, 0x04, 0x02, 0x00, 0x00, 0x00, 0x00},
    /* 97 'a' */ {0x00, 0x00, 0x0E, 0x01, 0x0F, 0x11, 0x0F},
    /* 98 'b' */ {0x10, 0x10, 0x1E, 0x11, 0x11, 0x11, 0x1E},
    /* 99 'c' */ {0x00, 0x00, 0x0E, 0x11, 0x10, 0x11, 0x0E},
    /* 100 'd' */ {0x01, 0x01, 0x0F, 0x11, 0x11, 0x11, 0x0F},
    /* 101 'e' */ {0x00, 0x00, 0x0E, 0x11, 0x1F, 0x10, 0x0E},
    /* 102 'f' */ {0x06, 0x08, 0x1C, 0x08, 0x08, 0x08, 0x08},
    /* 103 'g' */ {0x00, 0x0F, 0x11, 0x11, 0x0F, 0x01, 0x0E},
    /* 104 'h' */ {0x10, 0x10, 0x1E, 0x11, 0x11, 0x11, 0x11},
    /* 105 'i' */ {0x04, 0x00, 0x0C, 0x04, 0x04, 0x04, 0x0E},
    /* 106 'j' */ {0x02, 0x00, 0x06, 0x02, 0x02, 0x12, 0x0C},
    /* 107 'k' */ {0x10, 0x10, 0x12, 0x14, 0x18, 0x14, 0x12},
    /* 108 'l' */ {0x0C, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E},
    /* 109 'm' */ {0x00, 0x00, 0x1A, 0x15, 0x15, 0x15, 0x15},
    /* 110 'n' */ {0x00, 0x00, 0x1E, 0x11, 0x11, 0x11, 0x11},
    /* 111 'o' */ {0x00, 0x00, 0x0E, 0x11, 0x11, 0x11, 0x0E},
    /* 112 'p' */ {0x00, 0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10},
    /* 113 'q' */ {0x00, 0x0F, 0x11, 0x11, 0x0F, 0x01, 0x01},
    /* 114 'r' */ {0x00, 0x00, 0x16, 0x19, 0x10, 0x10, 0x10},
    /* 115 's' */ {0x00, 0x00, 0x0F, 0x10, 0x0E, 0x01, 0x1E},
    /* 116 't' */ {0x08, 0x08, 0x1C, 0x08, 0x08, 0x09, 0x06},
    /* 117 'u' */ {0x00, 0x00, 0x11, 0x11, 0x11, 0x13, 0x0D},
    /* 118 'v' */ {0x00, 0x00, 0x11, 0x11, 0x11, 0x0A, 0x04},
    /* 119 'w' */ {0x00, 0x00, 0x11, 0x11, 0x15, 0x15, 0x0A},
    /* 120 'x' */ {0x00, 0x00, 0x11, 0x0A, 0x04, 0x0A, 0x11},
    /* 121 'y' */ {0x00, 0x11, 0x11, 0x0F, 0x01, 0x11, 0x0E},
    /* 122 'z' */ {0x00, 0x00, 0x1F, 0x02, 0x04, 0x08, 0x1F},
    /* 123 '{' */ {0x02, 0x04, 0x04, 0x08, 0x04, 0x04, 0x02},
    /* 124 '|' */ {0x04, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04},
    /* 125 '}' */ {0x08, 0x04, 0x04, 0x02, 0x04, 0x04, 0x08},
    /* 126 '~' */ {0x00, 0x00, 0x08, 0x15, 0x02, 0x00, 0x00}
};

static void omg_sdl_hud_draw_text(SDL_Renderer *ren, int x, int y, const char *s, int sc) {
    int cx = x;
    int adv = 6 * sc;
    for (const unsigned char *p = (const unsigned char *)s; *p != '\0'; p++) {
        unsigned char c = *p;
        if (c > 32 && c < 127) {
            const uint8_t *g = omg_sdl_font5x7[c - 32];
            for (int r = 0; r < 7; r++) {
                uint8_t bits = g[r];
                if (!bits) continue;
                int col = 0;
                while (col < 5) {
                    if (bits & (uint8_t)(0x10u >> col)) {
                        int run = 1;
                        while (col + run < 5 && (bits & (uint8_t)(0x10u >> (col + run)))) {
                            run++;
                        }
                        SDL_Rect px = { cx + col * sc, y + r * sc, run * sc, sc };
                        SDL_RenderFillRect(ren, &px);
                        col += run;
                    } else {
                        col++;
                    }
                }
            }
        }
        cx += adv;
    }
}

static void omg_sdl_draw_hud(SDL_Renderer *ren, int out_w, int out_h) {
    int sc = (out_w >= 480 && out_h >= 360) ? 2 : 1;
    SDL_BlendMode prev_blend = SDL_BLENDMODE_NONE;
    SDL_GetRenderDrawBlendMode(ren, &prev_blend);
    SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);

    if (omg_sdl.hud_fps[0] != '\0') {
        int len = (int)strlen(omg_sdl.hud_fps);
        int tw = len * 6 * sc - sc;
        int th = 7 * sc;
        int pad_x = 5 * sc;
        int pad_y = 3 * sc;
        int pw = tw + pad_x * 2;
        int ph = th + pad_y * 2;
        int px = out_w - pw - 8;
        int py = 8;
        if (px < 2) px = 2;

        SDL_Rect pill = { px, py, pw, ph };
        SDL_SetRenderDrawColor(ren, 10, 15, 34, 212);
        SDL_RenderFillRect(ren, &pill);
        SDL_SetRenderDrawColor(ren, 45, 212, 191, 230);
        SDL_RenderDrawRect(ren, &pill);
        SDL_SetRenderDrawColor(ren, 232, 252, 248, 255);
        omg_sdl_hud_draw_text(ren, px + pad_x, py + pad_y, omg_sdl.hud_fps, sc);
    }

    if (omg_sdl.hud_toast[0] != '\0') {
        int len = (int)strlen(omg_sdl.hud_toast);
        int tw = len * 6 * sc - sc;
        int th = 7 * sc;
        int pad_x = 7 * sc;
        int pad_y = 4 * sc;
        int pw = tw + pad_x * 2;
        int ph = th + pad_y * 2;
        int px = (out_w - pw) / 2;
        int py = out_h - ph - 12;
        if (px < 2) px = 2;
        if (py < 2) py = 2;

        SDL_Rect pill = { px, py, pw, ph };
        SDL_SetRenderDrawColor(ren, 10, 15, 34, 224);
        SDL_RenderFillRect(ren, &pill);
        SDL_SetRenderDrawColor(ren, 45, 212, 191, 235);
        SDL_RenderDrawRect(ren, &pill);
        SDL_Rect top_bar = { px + 1, py + 1, pw - 2, sc };
        SDL_SetRenderDrawColor(ren, 45, 212, 191, 180);
        SDL_RenderFillRect(ren, &top_bar);
        SDL_SetRenderDrawColor(ren, 248, 250, 252, 255);
        omg_sdl_hud_draw_text(ren, px + pad_x, py + pad_y, omg_sdl.hud_toast, sc);
    }

    SDL_SetRenderDrawBlendMode(ren, prev_blend);
}

static Value omg_builtin_window_draw(Value win, Value pixels, Value w) {
    omg_sdl_win_check(win, "window_draw()");
    if (pixels.tag != OMG_LIST || w.tag != OMG_INT) {
        omg_panic("TypeError", "window_draw() expects (window, pixels: [int], width: int)");
    }
    int n = pixels.v.l->len;
    if (w.v.i < 1 || w.v.i > 16384 || w.v.i > (int64_t)n) {
        omg_panic("ValueError", "window_draw: the pixels do not make whole rows of the given width");
    }
    int sw = (int)w.v.i;
    if ((n % sw) != 0) {
        omg_panic("ValueError", "window_draw: the pixels do not make whole rows of the given width");
    }
    int sh = n / sw;
    if (sh < 1 || sh > 16384) {
        omg_panic("ValueError", "window_draw: the image height must be between 1 and 16384 pixels");
    }

    if (!omg_sdl.tex || omg_sdl.tex_w != sw || omg_sdl.tex_h != sh) {
        if (omg_sdl.tex) {
            SDL_DestroyTexture(omg_sdl.tex);
            omg_sdl.tex = NULL;
        }
        SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, "0");
        omg_sdl.tex = SDL_CreateTexture(
            omg_sdl.ren,
            SDL_PIXELFORMAT_ARGB8888,
            SDL_TEXTUREACCESS_STREAMING,
            sw,
            sh
        );
        if (!omg_sdl.tex) {
            omg_panicf("ValueError", "window_draw: SDL_CreateTexture failed: %s", SDL_GetError());
        }
        omg_sdl.tex_w = sw;
        omg_sdl.tex_h = sh;
    }

    void *dst_pixels = NULL;
    int pitch = 0;
    if (SDL_LockTexture(omg_sdl.tex, NULL, &dst_pixels, &pitch) != 0) {
        omg_panicf("ValueError", "window_draw: SDL_LockTexture failed: %s", SDL_GetError());
    }
    if (pitch < 0 || (size_t)pitch < (size_t)sw * 4u) {
        SDL_UnlockTexture(omg_sdl.tex);
        omg_panic("ValueError", "window_draw: invalid texture pitch");
    }

    const Value *items = pixels.v.l->items;
    int bad = 0;
    if (OMG_SDL_LIKELY((size_t)pitch == (size_t)sw * 4u)) {
        uint32_t *dst = (uint32_t *)dst_pixels;
        int i = 0;
        int n4 = n & ~3;
        for (; i < n4; i += 4) {
            if (OMG_SDL_UNLIKELY(items[i].tag != OMG_INT || items[i + 1].tag != OMG_INT ||
                                 items[i + 2].tag != OMG_INT || items[i + 3].tag != OMG_INT)) {
                bad = 1;
                break;
            }
            dst[i]     = 0xFF000000u | ((uint32_t)items[i].v.i     & 0x00FFFFFFu);
            dst[i + 1] = 0xFF000000u | ((uint32_t)items[i + 1].v.i & 0x00FFFFFFu);
            dst[i + 2] = 0xFF000000u | ((uint32_t)items[i + 2].v.i & 0x00FFFFFFu);
            dst[i + 3] = 0xFF000000u | ((uint32_t)items[i + 3].v.i & 0x00FFFFFFu);
        }
        if (OMG_SDL_LIKELY(!bad)) {
            for (; i < n; i++) {
                if (OMG_SDL_UNLIKELY(items[i].tag != OMG_INT)) {
                    bad = 1;
                    break;
                }
                dst[i] = 0xFF000000u | ((uint32_t)items[i].v.i & 0x00FFFFFFu);
            }
        }
    } else {
        for (int y = 0; y < sh && !bad; y++) {
            uint32_t *row = (uint32_t *)((uint8_t *)dst_pixels + (size_t)y * (size_t)pitch);
            const Value *src = items + (size_t)y * (size_t)sw;
            for (int x = 0; x < sw; x++) {
                if (OMG_SDL_UNLIKELY(src[x].tag != OMG_INT)) {
                    bad = 1;
                    break;
                }
                row[x] = 0xFF000000u | ((uint32_t)src[x].v.i & 0x00FFFFFFu);
            }
        }
    }

    SDL_UnlockTexture(omg_sdl.tex);
    if (OMG_SDL_UNLIKELY(bad)) {
        omg_panic("TypeError", "window_draw() expects every pixel to be an integer");
    }

    int out_w = 0, out_h = 0;
    if (SDL_GetRendererOutputSize(omg_sdl.ren, &out_w, &out_h) != 0 || out_w <= 0 || out_h <= 0) {
        SDL_GetWindowSize(omg_sdl.win, &out_w, &out_h);
    }
    if (out_w <= 0) out_w = omg_sdl.win_w > 0 ? omg_sdl.win_w : sw;
    if (out_h <= 0) out_h = omg_sdl.win_h > 0 ? omg_sdl.win_h : sh;

    int64_t dw = out_w;
    int64_t dh = ((int64_t)sh * out_w) / sw;
    if (dh > out_h) {
        dh = out_h;
        dw = ((int64_t)sw * out_h) / sh;
    }
    if (dw < 1) dw = 1;
    if (dh < 1) dh = 1;

    SDL_Rect dst_rect;
    dst_rect.x = (int)((out_w - dw) / 2);
    dst_rect.y = (int)((out_h - dh) / 2);
    dst_rect.w = (int)dw;
    dst_rect.h = (int)dh;

    SDL_SetRenderDrawColor(omg_sdl.ren, 0, 0, 0, 255);
    SDL_RenderClear(omg_sdl.ren);
    SDL_RenderCopy(omg_sdl.ren, omg_sdl.tex, NULL, &dst_rect);
    if (OMG_SDL_UNLIKELY(omg_sdl.hud_fps[0] != '\0' || omg_sdl.hud_toast[0] != '\0')) {
        omg_sdl_draw_hud(omg_sdl.ren, out_w, out_h);
    }
    SDL_RenderPresent(omg_sdl.ren);

    return omg_none();
}

static Value omg_builtin_window_poll(Value win) {
    omg_sdl_win_check(win, "window_poll()");
    omg_sdl_pump_events();

    OmgSdlEv ev;
    if (!omg_sdl_q_pop(&ev)) {
        return omg_bool(0);
    }

    Value out;
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc(4);

    if (ev.kind == OMG_SDL_EV_KEY || ev.kind == OMG_SDL_EV_KEYUP) {
        omg_list_push(out.v.l, omg_sdl_intern(ev.kind == OMG_SDL_EV_KEY ? "key" : "keyup"));
        omg_list_push(out.v.l, omg_sdl_intern(ev.name));
        omg_list_push(out.v.l, omg_int(ev.a));
    } else if (ev.kind == OMG_SDL_EV_CLOSE) {
        omg_list_push(out.v.l, omg_sdl_intern("close"));
    } else if (ev.kind == OMG_SDL_EV_RESIZE) {
        omg_list_push(out.v.l, omg_sdl_intern("resize"));
        omg_list_push(out.v.l, omg_int(ev.a));
        omg_list_push(out.v.l, omg_int(ev.b));
    } else {
        omg_list_push(out.v.l, omg_sdl_intern("close"));
    }
    return out;
}

static Value omg_builtin_window_close(Value win) {
    omg_sdl_win_check(win, "window_close()");
    omg_sdl_close_all_joys();
    omg_sdl_q_clear();
    if (omg_sdl.tex) {
        SDL_DestroyTexture(omg_sdl.tex);
        omg_sdl.tex = NULL;
    }
    if (omg_sdl.ren) {
        SDL_DestroyRenderer(omg_sdl.ren);
        omg_sdl.ren = NULL;
    }
    if (omg_sdl.win) {
        SDL_DestroyWindow(omg_sdl.win);
        omg_sdl.win = NULL;
    }
    omg_sdl.tex_w = 0;
    omg_sdl.tex_h = 0;
    omg_sdl.hud_fps[0] = '\0';
    omg_sdl.hud_toast[0] = '\0';
    omg_sdl.win_open = 0;
    if (!omg_sdl.audio_open) {
        SDL_Quit();
    }
    return omg_none();
}

static Value omg_builtin_window_title(Value win, Value title) {
    omg_sdl_win_check(win, "window_title()");
    if (title.tag != OMG_STR) {
        omg_panic("TypeError", "window_title() expects (window, title: str)");
    }
    const char *s = omg_str_data(title);
    size_t len = omg_str_len(title);
    if (len >= 8 && memcmp(s, "OMG_HUD:", 8) == 0) {
        const char *p = s + 8;
        size_t rem = len - 8;
        const char *sep = (const char *)memchr(p, '|', rem);
        size_t fps_len = sep ? (size_t)(sep - p) : rem;
        if (fps_len >= sizeof(omg_sdl.hud_fps)) {
            fps_len = sizeof(omg_sdl.hud_fps) - 1;
        }
        memcpy(omg_sdl.hud_fps, p, fps_len);
        omg_sdl.hud_fps[fps_len] = '\0';

        if (sep) {
            const char *tp = sep + 1;
            size_t toast_len = rem - (size_t)(sep - p) - 1;
            if (toast_len >= sizeof(omg_sdl.hud_toast)) {
                toast_len = sizeof(omg_sdl.hud_toast) - 1;
            }
            memcpy(omg_sdl.hud_toast, tp, toast_len);
            omg_sdl.hud_toast[toast_len] = '\0';
        } else {
            omg_sdl.hud_toast[0] = '\0';
        }
        return omg_none();
    }
    if (omg_sdl.win) {
        SDL_SetWindowTitle(omg_sdl.win, s);
    }
    return omg_none();
}

static Value omg_builtin_window_cursor(Value win, Value shape) {
    omg_sdl_win_check(win, "window_cursor()");
    if (shape.tag != OMG_STR) {
        omg_panic("TypeError", "window_cursor() expects (window, shape: str)");
    }
    const char *s = omg_str_data(shape);
    size_t len = omg_str_len(shape);
    int valid = (len == 5 && memcmp(s, "arrow", 5) == 0)
             || (len == 4 && memcmp(s, "hand", 4) == 0)
             || (len == 4 && memcmp(s, "text", 4) == 0);
    if (!valid) {
        omg_panic("ValueError", "window_cursor: the shape must be \"arrow\", \"hand\" or \"text\"");
    }
    /* Cursor remains hidden on the RG35XXSP handheld display. */
    return omg_none();
}

static Value omg_builtin_clipboard_get(Value win) {
    omg_sdl_win_check(win, "clipboard_get()");
    if (SDL_HasClipboardText()) {
        char *txt = SDL_GetClipboardText();
        if (txt) {
            Value v = omg_str(txt);
            SDL_free(txt);
            return v;
        }
    }
    return omg_str_n("", 0);
}

static Value omg_builtin_clipboard_set(Value win, Value text) {
    omg_sdl_win_check(win, "clipboard_set()");
    if (text.tag != OMG_STR) {
        omg_panic("TypeError", "clipboard_set() expects (window, text: str)");
    }
    (void)SDL_SetClipboardText(omg_str_data(text));
    return omg_none();
}

/* === Audio Builtins (5) =================================================== */

static Value omg_builtin_audio_open(Value rate, Value channels) {
    if (rate.tag != OMG_INT || channels.tag != OMG_INT) {
        omg_panic("TypeError", "audio_open() expects (rate: int, channels: int)");
    }
    if (rate.v.i < 4000 || rate.v.i > 192000) {
        omg_panic("ValueError", "audio_open: the rate must be between 4000 and 192000 a second");
    }
    if (channels.v.i != 1 && channels.v.i != 2) {
        omg_panic("ValueError", "audio_open: the channels must be 1 or 2");
    }
    if (omg_sdl.audio_open) {
        omg_panic("ValueError", "audio_open: a sound stream is already open (one at a time)");
    }

    if (!(SDL_WasInit(SDL_INIT_AUDIO) & SDL_INIT_AUDIO)) {
        if (SDL_InitSubSystem(SDL_INIT_AUDIO) != 0) {
            omg_panicf("ValueError", "audio_open: SDL_InitSubSystem(AUDIO) failed: %s", SDL_GetError());
        }
    }

    SDL_AudioSpec want, have;
    memset(&want, 0, sizeof(want));
    want.freq = (int)rate.v.i;
    want.format = AUDIO_S16LSB;
    want.channels = (Uint8)channels.v.i;
    want.samples = 512;
    want.callback = NULL;

    SDL_AudioDeviceID dev = SDL_OpenAudioDevice(NULL, 0, &want, &have, 0);
    if (dev == 0) {
        omg_panicf("ValueError", "audio_open: SDL_OpenAudioDevice failed: %s", SDL_GetError());
    }

    omg_sdl.audio_dev = dev;
    omg_sdl.audio_open = 1;
    omg_sdl.audio_rate = (int)rate.v.i;
    omg_sdl.audio_channels = (int)channels.v.i;
    omg_sdl.audio_written_frames = 0;
    omg_sdl.audio_last_played = 0;

    SDL_PauseAudioDevice(dev, 0);
    return omg_int(1);
}

static Value omg_builtin_audio_write(Value a, Value samples, Value from) {
    omg_sdl_snd_check(a, "audio_write()");
    if (samples.tag != OMG_LIST || from.tag != OMG_INT) {
        omg_panic("TypeError", "audio_write() expects (audio, samples: [int], from: int)");
    }
    int n = samples.v.l->len;
    int64_t off = from.v.i;
    if (off < 0 || off > n) {
        omg_panic("ValueError", "audio_write: `from` is outside the samples");
    }

    int ch = omg_sdl.audio_channels;
    uint32_t frame_bytes = (uint32_t)(ch * 2);
    uint32_t queued_bytes = SDL_GetQueuedAudioSize(omg_sdl.audio_dev);
    uint32_t queued_frames = queued_bytes / frame_bytes;
    if (queued_frames >= OMG_SDL_AUDIO_MAX_FRAMES) {
        return omg_int(0);
    }

    uint32_t room_samples = (OMG_SDL_AUDIO_MAX_FRAMES - queued_frames) * (uint32_t)ch;
    int avail = n - (int)off;
    int take = (avail > (int)room_samples) ? (int)room_samples : avail;
    take -= take % ch;
    if (take <= 0) {
        return omg_int(0);
    }

    int16_t stack_buf[4096];
    int16_t *pcm = stack_buf;
    if (take > 4096) {
        if (omg_sdl.audio_scratch_cap < take) {
            int new_cap = take + 1024;
            int16_t *grown = (int16_t *)realloc(omg_sdl.audio_scratch, (size_t)new_cap * sizeof(int16_t));
            if (!grown) {
                omg_panic("RuntimeError", "audio_write: out of memory");
            }
            omg_sdl.audio_scratch = grown;
            omg_sdl.audio_scratch_cap = new_cap;
        }
        pcm = omg_sdl.audio_scratch;
    }

    const Value *src = samples.v.l->items + off;
    for (int i = 0; i < take; i++) {
        if (OMG_SDL_UNLIKELY(src[i].tag != OMG_INT)) {
            omg_panic("TypeError", "audio_write() expects every sample to be an integer");
        }
        int64_t v = src[i].v.i;
        if (v > 32767) v = 32767;
        else if (v < -32768) v = -32768;
        pcm[i] = (int16_t)v;
    }

    if (SDL_QueueAudio(omg_sdl.audio_dev, pcm, (Uint32)take * 2u) != 0) {
        omg_panicf("ValueError", "audio_write: SDL_QueueAudio failed: %s", SDL_GetError());
    }

    omg_sdl.audio_written_frames += (uint64_t)(take / ch);
    return omg_int(take);
}

static Value omg_builtin_audio_played(Value a) {
    omg_sdl_snd_check(a, "audio_played()");
    uint32_t frame_bytes = (uint32_t)(omg_sdl.audio_channels * 2);
    uint64_t qframes = (uint64_t)(SDL_GetQueuedAudioSize(omg_sdl.audio_dev) / frame_bytes);
    int64_t played = (omg_sdl.audio_written_frames > qframes)
                   ? (int64_t)(omg_sdl.audio_written_frames - qframes)
                   : 0;
    if (played < omg_sdl.audio_last_played) {
        played = omg_sdl.audio_last_played;
    }
    omg_sdl.audio_last_played = played;
    return omg_int(played);
}

static Value omg_builtin_audio_pause(Value a, Value on) {
    omg_sdl_snd_check(a, "audio_pause()");
    if (on.tag != OMG_BOOL) {
        omg_panic("TypeError", "audio_pause() expects (audio, on: bool)");
    }
    SDL_PauseAudioDevice(omg_sdl.audio_dev, on.v.b ? 1 : 0);
    return omg_none();
}

static Value omg_builtin_audio_close(Value a) {
    omg_sdl_snd_check(a, "audio_close()");
    SDL_ClearQueuedAudio(omg_sdl.audio_dev);
    SDL_CloseAudioDevice(omg_sdl.audio_dev);
    omg_sdl.audio_dev = 0;
    omg_sdl.audio_open = 0;
    omg_sdl.audio_written_frames = 0;
    omg_sdl.audio_last_played = 0;
    if (omg_sdl.audio_scratch) {
        free(omg_sdl.audio_scratch);
        omg_sdl.audio_scratch = NULL;
        omg_sdl.audio_scratch_cap = 0;
    }
    if (!omg_sdl.win_open) {
        SDL_Quit();
    }
    return omg_none();
}

#endif /* OMG_SDL_HAL_H */
