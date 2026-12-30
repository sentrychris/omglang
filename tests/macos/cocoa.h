/* What macos.omg wants of AppKit and AudioToolbox, for machrun.c: windows that nobody
 * sees. What happens to them comes from the file MACHRUN_EVENTS, a line for each
 * thing, and what the program does is written to the file MACHRUN_LOG:
 *
 *   key CODE FLAGS CHARACTERS PLAIN     (PLAIN: without modifiers; - is none)
 *   up CODE FLAGS CHARACTERS PLAIN
 *   mouse TYPE X Y FLAGS BUTTON         (from the bottom left, as AppKit has it)
 *   wheel Y PRECISE X Y                 (how far, and where)
 *   size W H    scale S    red    quit    blur    focus    window N    wait
 *
 * "window N" is the window that what comes next is for, from 1. "wait" is an end
 * of the queue, once. "scale S" is how many pixels make a point, side by side, on the
 * screen that the window is on now; at first it is MACHRUN_SCALE. It is strict: a message that it does not know, or one to an
 * object that is gone, ends the program with 99. Whether AppKit behaves like this
 * is what a real Mac has to say (tests/macos-window.sh there). */

enum { K_CLASS = 1, K_OBJECT, K_STRING, K_NUMBER, K_DICT, K_ARRAY, K_WINDOW, K_VIEW, K_LAYER, K_BUTTON, K_MENU,
       K_ITEM, K_APP, K_EVENT, K_SIGNATURE, K_CALL, K_COLOR, K_CURSOR, K_BOARD, K_SURFACE, K_TEXT, K_SCREEN, K_GONE };
typedef struct Obj {
    long magic; int kind, refs; const char *name; char *text; long n; double box[4], scale; int type, code, button, precise;
    long flags; struct Obj *window, *target, *view, *layer, *red, *contents, *to; long action; long args[16]; char out[32];
    long w, h; unsigned char *pixels; int locked, counted;
} Obj;
#define MAGIC 0x4F424A4543544F4DL
static FILE *mw_log;
static Obj *mw_windows[64], *mw_keywin, *mw_cur, *mw_menu, *mw_string, *mw_plain, *mw_quit_item;
static int mw_n, mw_pools, mw_at = 1, mw_in_change, mw_named_n, mw_dead;
static struct { const char *name; Obj o; } mw_named[64];
static char *mw_names[256];

static void say(const char *f, ...) {
    va_list l;
    if (!mw_log) mw_log = getenv("MACHRUN_LOG") ? fopen(getenv("MACHRUN_LOG"), "a") : stderr;
    va_start(l, f); vfprintf(mw_log, f, l); va_end(l); fputc('\n', mw_log); fflush(mw_log);
}
static Obj *mw_make(int kind, const char *name) {
    Obj *o = calloc(1, sizeof *o);
    o->magic = MAGIC; o->kind = kind; o->refs = 1; o->name = name;
    return o;
}
static Obj *mw_str(const char *s) { Obj *o = mw_make(K_STRING, "NSString"); o->text = strdup(s); return o; }
/* One for each name: classes, cursors. */
static Obj *mw_one(int kind, const char *name) {
    for (int i = 0; i < mw_named_n; i++) if (mw_named[i].o.kind == kind && !strcmp(mw_named[i].name, name)) return &mw_named[i].o;
    if (mw_named_n == 64) stop("too many names");
    mw_named[mw_named_n].name = strdup(name);
    Obj *o = &mw_named[mw_named_n].o;
    o->magic = MAGIC; o->kind = kind; o->refs = 1000000; o->name = mw_named[mw_named_n++].name;
    return o;
}
static long mw_sel(const char *name) {
    for (int i = 0; i < 256; i++) {
        if (!mw_names[i]) mw_names[i] = strdup(name);
        if (!strcmp(mw_names[i], name)) return (long)mw_names[i];
    }
    stop("too many selectors");
    return 0;
}
static void mw_press(Obj *target, long action, Obj *sender) {
    if (!target || strcmp((char *)action, "addObject:") || target->kind != K_ARRAY) stop("a button whose action is %s", (char *)action);
    target->n++;
}
/* The next event, or NULL. */
static Obj *mw_next(void) {
    static FILE *f;
    char line[400], word[20], chars[40], plain[40];
    if (!f && !(f = fopen(getenv("MACHRUN_EVENTS") ? getenv("MACHRUN_EVENTS") : "/dev/null", "r"))) return NULL;
    while (fgets(line, sizeof line, f)) {
        Obj *w = mw_at <= mw_n ? mw_windows[mw_at - 1] : NULL, *e = mw_make(K_EVENT, "NSEvent");
        if (sscanf(line, "%19s", word) != 1 || word[0] == '#') continue;
        e->window = w;
        if (!strcmp(word, "wait")) return NULL;
        if (!strcmp(word, "window")) { mw_at = atoi(line + 7); continue; }
        if (!w || w->kind == K_GONE) stop("there is no window %d for: %s", mw_at, line);
        if (!strcmp(word, "key") || !strcmp(word, "up")) {
            if (sscanf(line, "%*s %d %li %39s %39s", &e->code, &e->flags, chars, plain) != 4) stop("%s", line);
            e->type = word[0] == 'k' ? 10 : 11;
            e->text = strdup(strcmp(chars, "-") ? chars : "");
            e->to = mw_str(strcmp(plain, "-") ? plain : "");
            return e;
        }
        if (!strcmp(word, "mouse")) {
            if (sscanf(line, "%*s %d %lf %lf %li %d", &e->type, &e->box[0], &e->box[1], &e->flags, &e->button) != 5) stop("%s", line);
            return e;
        }
        if (!strcmp(word, "wheel")) {
            if (sscanf(line, "%*s %lf %d %lf %lf", &e->box[2], &e->precise, &e->box[0], &e->box[1]) != 4) stop("%s", line);
            e->type = 22;
            return e;
        }
        /* A thing of the system's, that the program hears of by an event of no kind it knows. */
        if (!strcmp(word, "size")) sscanf(line, "%*s %lf %lf", &w->box[2], &w->box[3]);
        else if (!strcmp(word, "scale")) sscanf(line, "%*s %lf", &w->scale);
        else if (!strcmp(word, "red")) mw_press(w->red->target, w->red->action, w->red);
        else if (!strcmp(word, "quit")) mw_press(mw_quit_item->target, mw_quit_item->action, mw_quit_item);
        else if (!strcmp(word, "blur")) mw_keywin = NULL;
        else if (!strcmp(word, "focus")) mw_keywin = w;
        else stop("%s", line);
        e->type = 13; e->window = NULL;
        return e;
    }
    return NULL;
}
static double mw_scale_now(void) { return getenv("MACHRUN_SCALE") ? atof(getenv("MACHRUN_SCALE")) : 1; }
static unsigned mw_sum(Obj *s) {
    unsigned v = 2166136261u;
    for (long i = 0; i < s->w * s->h * 4; i++) v = (v ^ s->pixels[i]) * 16777619u;
    return v;
}

/* objc_msgSend. */
static long mw_msg(Obj *o, char *sel, long a, long b, long c, long d) {
    static double none[4];
#define IS(s) (!strcmp(sel, s))
    if (!o) return 0;
    if (o->magic != MAGIC || o->kind == K_GONE) stop("%s to what is no object", sel);
    if (!mw_pools) stop("%s without an autorelease pool", sel);
    if (IS("retain")) { o->refs++; return (long)o; }
    if (IS("release") || IS("autorelease")) {
        if (--o->refs < 0) stop("released too often: %s", o->name);
        if (!o->refs && IS("release")) { say("%s gone", o->name); o->kind = K_GONE; }
        return (long)o;
    }
    if (IS("methodSignatureForSelector:")) { Obj *s = mw_make(K_SIGNATURE, "NSMethodSignature"); s->action = a; return (long)s; }
    switch (o->kind) {
    case K_CLASS:
        if (IS("alloc")) return (long)mw_make(!strcmp(o->name, "NSWindow") ? K_WINDOW : !strcmp(o->name, "NSMutableArray") ? K_ARRAY :
            !strcmp(o->name, "NSMenu") ? K_MENU : !strcmp(o->name, "NSMenuItem") ? K_ITEM :
            !strcmp(o->name, "NSTextView") ? K_TEXT : (stop("alloc of %s", o->name), 0), o->name);
        if (!strcmp(o->name, "NSString") && IS("stringWithUTF8String:")) return (long)mw_str((char *)a);
        if (!strcmp(o->name, "NSNumber") && IS("numberWithLongLong:")) { Obj *n = mw_make(K_NUMBER, "NSNumber"); n->n = a; return (long)n; }
        if (!strcmp(o->name, "NSArray") && IS("arrayWithObject:")) { Obj *n = mw_make(K_ARRAY, "NSArray"); n->to = (Obj *)a; n->n = 1; return (long)n; }
        if (IS("dictionary")) return (long)mw_make(K_DICT, "NSMutableDictionary");
        if (IS("mainScreen")) return (long)mw_one(K_SCREEN, "NSScreen");
        if (IS("sharedApplication")) return (long)mw_one(K_APP, "NSApplication");
        if (IS("invocationWithMethodSignature:")) { Obj *i = mw_make(K_CALL, "NSInvocation"); i->to = (Obj *)a; return (long)i; }
        if (IS("layer")) return (long)mw_make(K_LAYER, "CALayer");
        if (IS("blackColor")) return (long)mw_one(K_COLOR, "blackColor");
        if (IS("generalPasteboard")) return (long)mw_one(K_BOARD, "NSPasteboard");
        if (!strcmp(o->name, "CATransaction")) {
            if (IS("begin")) return mw_in_change = 1;
            if (IS("setDisableActions:") && a == 1 && mw_in_change == 1) return mw_in_change = 2;
            if (IS("commit") && mw_in_change) return mw_in_change = 0;
            if (IS("flush") && !mw_in_change) return 0;
        }
        if (!strcmp(o->name, "NSCursor")) {
            if (IS("respondsToSelector:")) return strncmp((char *)a, "_windowResizeNorthEast", 22) ? 0x7F01 : 0x7F00;
            if (IS("currentCursor")) return (long)mw_cur;
            if (strstr(sel, "Cursor") && !strchr(sel, ':')) return (long)mw_one(K_CURSOR, sel);
        }
        break;
    case K_CURSOR: if (IS("set")) { mw_cur = o; say("cursor %s", o->name); return 0; } break;
    case K_COLOR: if (IS("CGColor")) return (long)o; break;
    case K_STRING: if (IS("UTF8String")) return (long)o->text; if (IS("length")) return strlen(o->text); break;
    case K_DICT:
        if (IS("setObject:forKey:")) {
            Obj *v = (Obj *)a, *k = (Obj *)b;
            if (!strcmp(k->text, "IOSurfaceWidth")) o->w = v->n;
            else if (!strcmp(k->text, "IOSurfaceHeight")) o->h = v->n;
            else if (!strcmp(k->text, "IOSurfaceBytesPerElement")) o->n = v->n;
            else if (!strcmp(k->text, "IOSurfacePixelFormat")) o->flags = v->n;
            else stop("a surface with %s", k->text);
            return 0;
        }
        break;
    case K_ARRAY:
        if (IS("init")) return (long)o;
        if (IS("count")) return o->n;
        if (IS("addObject:")) return ++o->n;
        if (IS("removeAllObjects")) return o->n = 0;
        break;
    case K_CALL: {
        if (IS("setSelector:")) return o->action = a;
        if (IS("setArgument:atIndex:")) { if (b < 2 || b > 9) stop("argument %ld", b); return o->args[b - 2] = a; }
        if (IS("getReturnValue:")) { memcpy((void *)a, o->out, o->n); return 0; }
        if (IS("invokeWithTarget:")) {
            Obj *t = (Obj *)a;
            char *s = (char *)o->action;
            if (o->to->action != o->action) stop("the signature of another message");
            if (t->kind == K_WINDOW && !strcmp(s, "initWithContentRect:styleMask:backing:defer:")) {
                memcpy(t->box, (void *)o->args[0], 32);
                t->scale = mw_scale_now();
                if (*(long *)o->args[1] != 15 || *(long *)o->args[2] != 2 || *(char *)o->args[3] != 0) stop("another style of window");
                t->view = mw_make(K_VIEW, "NSView"); t->view->window = t;
                t->red = mw_make(K_BUTTON, "NSButton");
                mw_windows[mw_n++] = t;
                memcpy(o->out, &t, o->n = 8);
            } else if ((t->kind == K_VIEW || t->kind == K_WINDOW) && !strcmp(s, "frame")) {
                memcpy(o->out, t->kind == K_VIEW ? t->window->box : t->box, o->n = 32);
            } else if ((t->kind == K_WINDOW || t->kind == K_SCREEN) && !strcmp(s, "backingScaleFactor")) {
                double scale = t->kind == K_WINDOW ? t->scale : mw_scale_now();
                memcpy(o->out, &scale, o->n = 8);
            } else if (t->kind == K_LAYER && !strcmp(s, "setContentsScale:")) {
                say("a layer with %g pixels to a point", *(double *)o->args[0]);
                o->n = 0;
            } else if (t->kind == K_EVENT && !strcmp(s, "locationInWindow")) {
                memcpy(o->out, t->box, o->n = 16);
            } else if (t->kind == K_EVENT && !strcmp(s, "scrollingDeltaY")) {
                memcpy(o->out, &t->box[2], o->n = 8);
            } else stop("a call of %s", s);
            return 0;
        }
        break;
    }
    case K_WINDOW:
        if (IS("contentView")) return (long)o->view;
        if (IS("setReleasedWhenClosed:") && a == 0) return 0;
        if (IS("setAcceptsMouseMovedEvents:") && a == 1) return 0;
        if (IS("setTitle:")) { say("title %s", ((Obj *)a)->text); return 0; }
        if (IS("standardWindowButton:") && a == 0) return (long)o->red;
        if (IS("center")) return 0;
        if (IS("makeKeyAndOrderFront:")) { mw_keywin = o; say("window %gx%g", o->box[2], o->box[3]); return 0; }
        if (IS("orderOut:")) { if (mw_keywin == o) mw_keywin = NULL; return 0; }
        if (IS("close")) return 0;
        break;
    case K_BUTTON:
        if (IS("setTarget:")) { o->target = (Obj *)a; return 0; }
        if (IS("setAction:")) return o->action = a;
        break;
    case K_VIEW:
        if (IS("setLayer:")) { o->layer = (Obj *)a; o->layer->refs++; return 0; }
        if (IS("setWantsLayer:") && a == 1 && o->layer) return 0;
        break;
    case K_LAYER:
        if (IS("setContentsGravity:") && !strcmp(((Obj *)a)->text, "topLeft")) return 0;
        if (IS("setMagnificationFilter:") && !strcmp(((Obj *)a)->text, "nearest")) return 0;
        if (IS("setOpaque:") || (IS("setBackgroundColor:") && a)) return 0;
        if (IS("contents")) return (long)o->contents;
        if (IS("setContents:")) {
            Obj *s = (Obj *)a;
            if (mw_in_change != 2) stop("a picture outside of a change without actions");
            if (s->kind != K_SURFACE || s->locked || s == o->contents) stop("a picture that nobody would see");
            o->contents = s;
            say("picture %ldx%ld %08x", s->w, s->h, mw_sum(s));
            return 0;
        }
        break;
    case K_MENU:
        if (IS("init")) return (long)o;
        if (IS("addItem:")) return 0;
        if (IS("addItemWithTitle:action:keyEquivalent:")) {
            Obj *i = mw_make(K_ITEM, "NSMenuItem");
            i->action = b; i->text = strdup(((Obj *)c)->text);
            if (!strcmp(((Obj *)a)->text, "Quit")) mw_quit_item = i;
            return (long)i;
        }
        if (IS("performKeyEquivalent:")) {
            if (strcmp(((Obj *)a)->to->text, mw_quit_item->text)) return 0x7F00;
            mw_press(mw_quit_item->target, mw_quit_item->action, mw_quit_item);
            return 0x7F01;
        }
        break;
    case K_ITEM:
        if (IS("init")) return (long)o;
        if (IS("setSubmenu:")) return 0;
        if (IS("setTarget:")) { o->target = (Obj *)a; return 0; }
        break;
    case K_APP:
        if (IS("setActivationPolicy:") && a == 0) return 1;
        if (IS("setMainMenu:")) { mw_menu = (Obj *)a; return 0; }
        if (IS("mainMenu")) return (long)mw_menu;
        if (IS("finishLaunching") || IS("activateIgnoringOtherApps:")) return 0;
        if (IS("keyWindow")) return (long)mw_keywin;
        if (IS("nextEventMatchingMask:untilDate:inMode:dequeue:")) {
            if (a != -1 || b != 0 || strcmp(((Obj *)c)->text, "kCFRunLoopDefaultMode") || d != 1) stop("other events than wanted");
            return (long)mw_next();
        }
        if (IS("sendEvent:")) {
            Obj *e = (Obj *)a;
            /* The lowest line of a window is its edge: who pulls it down makes it higher. */
            if (e->type == 1 && e->window && e->box[1] < 1) e->window->box[3] += 10;
            return 0;
        }
        break;
    case K_EVENT:
        if (IS("type")) return o->type;
        if (IS("window")) return (long)o->window;
        if (IS("modifierFlags")) return o->flags;
        if (IS("keyCode")) return 0x7F0000 | o->code;
        /* Two keys become one letter only when both went to a text view before. */
        if (IS("characters")) return (long)(o->precise || o->flags & 0x80000 ? mw_str(o->text) : o->to);
        if (IS("charactersIgnoringModifiers")) return (long)o->to;
        if (IS("buttonNumber")) return o->button;
        if (IS("hasPreciseScrollingDeltas")) return 0x7F00 | o->precise;
        break;
    case K_TEXT:
        if (IS("init") || IS("inputContext")) return (long)o;
        if (IS("discardMarkedText")) return mw_dead = 0;
        if (IS("interpretKeyEvents:")) {
            Obj *e = ((Obj *)a)->to;
            if (e->kind != K_EVENT || e->type != 10) stop("another event than a key for the text view");
            e->precise = mw_dead;
            mw_dead = !*e->text && !*e->to->text ? 0 : !*e->text;
            return 0;
        }
        break;
    case K_BOARD:
        if (IS("clearContents")) { mw_string = NULL; return 1; }
        if (IS("setString:forType:") && !strcmp(((Obj *)b)->text, "public.utf8-plain-text")) { mw_string = mw_str(((Obj *)a)->text); return 0x7F01; }
        if (IS("stringForType:") && !strcmp(((Obj *)a)->text, "public.utf8-plain-text")) return (long)mw_string;
        break;
    }
    stop("%s does not know %s", o->name, sel);
    return (long)none;
#undef IS
}
FN(objc_msgSend) { return mw_msg((Obj *)a, (char *)b, c, d, e, f); }
FN(sel_registerName) { return mw_sel((char *)a); }
FN(objc_getClass) { return (L)mw_one(K_CLASS, (char *)a); }
FN(objc_autoreleasePoolPush) { return ++mw_pools; }
static int trust_out;      /* what security.h has given out and not got back */
FN(objc_autoreleasePoolPop) {
    if (a != mw_pools--) stop("pools in another order");
    if (trust_out) stop("%d things of Security.framework were not given back", trust_out);
    return 0;
}
FN(IOSurfaceCreate) {
    Obj *w = (Obj *)a, *s = mw_make(K_SURFACE, "IOSurface");
    if (w->n != 4 || w->flags != 0x42475241 || w->w < 1 || w->h < 1) stop("another kind of surface");
    s->w = w->w; s->h = w->h; s->pixels = calloc(w->h, w->w * 4 + 64);
    return (L)s;
}
FN(IOSurfaceLock) { ((Obj *)a)->locked = 1; return 0x7F00000000; }
FN(IOSurfaceUnlock) {
    Obj *s = (Obj *)a;
    s->locked = 0;
    /* Rows are 64 bytes longer than what is in them; for mw_sum they stand close. */
    for (long y = 0; y < s->h; y++) memmove(s->pixels + y * s->w * 4, s->pixels + y * (s->w * 4 + 64), s->w * 4);
    return 0x7F00000000;
}
FN(IOSurfaceGetBaseAddress) { return (L)((Obj *)a)->pixels; }
FN(IOSurfaceGetBytesPerRow) { return ((Obj *)a)->w * 4 + 64; }
FN(IOSurfaceIsInUse) { return 0x7F00000000; }
FN(CFRelease) { Obj *o = (Obj *)a; if (--o->refs < 0) stop("released too often: %s", o->name); trust_out -= o->counted; return 0; }
FN(CGSessionCopyCurrentDictionary) { return getenv("MACHRUN_NO_SCREEN") ? 0 : (L)mw_make(K_DICT, "session"); }
FN(pthread_main_np) { return 0x7F00000001; }

/* --- sound: a queue that is as fast as the clock --- */
typedef struct { unsigned most, pad; unsigned char *data; unsigned size; double over; } Buffer;
static struct { int made, runs; double rate, frame, end, at, start; unsigned sum; long bytes; } mq;
static double mq_now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static double mq_clock(void) { return mq.runs ? mq.at + (mq_now() - mq.start) * mq.rate : mq.at; }
FN(AudioQueueNewOutputWithDispatchQueue) {
    unsigned *form = (unsigned *)b;
    long *block = (long *)e;
    if (getenv("MACHRUN_NO_SOUND")) return -66680;
    memset(&mq, 0, sizeof mq);
    mq.rate = *(double *)form; mq.frame = form[6]; mq.sum = 2166136261u; mq.made = 1;
    if (form[2] != 0x6C70636D || form[3] != 12 || form[4] != form[6] || form[5] != 1 || form[6] != 2 * form[7] || form[8] != 16 || c || d != 77) stop("another format of sound");
    if ((int)block[1] != 1 << 28 || !block[2] || ((long *)block[3])[1] != 32) stop("that is no block");
    say("sound %g %g", mq.rate, mq.frame);
    *(void **)a = &mq;
    return 0x7F00000000;
}
FN(dispatch_get_global_queue) { return 77; }
FN(AudioQueueAllocateBuffer) { Buffer *x = calloc(1, sizeof *x); x->most = b; x->data = malloc(b); *(Buffer **)c = x; return 0; }
FN(AudioQueueEnqueueBuffer) {
    Buffer *x = (Buffer *)b;
    double now = mq_clock();
    if (x->size > x->most || x->size < 1 || x->over > now) stop("a buffer that is still played, or empty");
    for (unsigned i = 0; i < x->size; i++) mq.sum = (mq.sum ^ x->data[i]) * 16777619u;
    if (mq.end < now) mq.end = now;
    x->over = mq.end += x->size / mq.frame;
    mq.bytes += x->size;
    return 0;
}
FN(AudioQueueStart) { mq.start = mq_now(); mq.runs = 1; return 0; }
FN(AudioQueuePause) { mq.at = mq_clock(); mq.runs = 0; return 0; }
FN(AudioQueueDispose) { say("sound over: %ld bytes %08x", mq.bytes, mq.sum); mq.made = 0; return 0; }
FN(AudioQueueGetCurrentTime) { if (!mq.made) return -66681; *(double *)c = mq_clock(); *(unsigned *)(c + 56) = 1; return 0; }
static long _NSConcreteGlobalBlock[4];

static const struct { const char *name; L (*fn)(A); } cocoa[] = {
#define T(x) { #x, m_##x },
    T(objc_msgSend) T(sel_registerName) T(objc_getClass) T(objc_autoreleasePoolPush) T(objc_autoreleasePoolPop)
        T(IOSurfaceCreate) T(IOSurfaceLock) T(IOSurfaceUnlock) T(IOSurfaceGetBaseAddress) T(IOSurfaceGetBytesPerRow)
            T(IOSurfaceIsInUse) T(CFRelease) T(CGSessionCopyCurrentDictionary) T(pthread_main_np)
                T(AudioQueueNewOutputWithDispatchQueue) T(dispatch_get_global_queue) T(AudioQueueAllocateBuffer)
                    T(AudioQueueEnqueueBuffer) T(AudioQueueStart) T(AudioQueuePause) T(AudioQueueDispose)
                        T(AudioQueueGetCurrentTime)
#undef T
};
/* dlsym for these, or 0. */
static L cocoa_find(const char *name) {
    static void *keys[4];
    if (!strcmp(name, "_NSConcreteGlobalBlock")) return (L)_NSConcreteGlobalBlock;
    for (size_t i = 0; i < sizeof cocoa / sizeof *cocoa; i++) if (!strcmp(cocoa[i].name, name)) return (L)cocoa[i].fn;
    if (!strncmp(name, "kIOSurface", 10)) {
        int i = !strcmp(name, "kIOSurfaceWidth") ? 0 : !strcmp(name, "kIOSurfaceHeight") ? 1 : !strcmp(name, "kIOSurfaceBytesPerElement") ? 2 : 3;
        if (!keys[i]) keys[i] = mw_str(name + 1);
        return (L)&keys[i];
    }
    return 0;
}
