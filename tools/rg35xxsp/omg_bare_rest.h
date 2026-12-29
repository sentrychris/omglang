/*
 * omg_bare_rest.h: the handheld while nobody looks at it
 *
 * Included by omg_bare_hal.h. The lid is closed, or nobody has pressed a button for ten
 * minutes. The game waits in memory, and everything that uses the battery for nothing is
 * switched off, one thing after the other: at once the light and the sound, after three
 * seconds the screen with all that makes its picture, after six the processor runs at 480
 * MHz with 0.9 V, the lowest step in Linux's table for this chip
 * (sun50i-h616-cpu-opp.dtsi), where ROCKNIX lets this handheld sleep, too.
 *
 * Not switched off: the memory and the clocks. ROCKNIX has a sleep in which the memory
 * looks after itself. Its makers measured 2.5 to 3.3 % of the battery in an hour with it
 * and 3 to 3.5 % without, and it has not been tried with the memory that some of these
 * handhelds have (LPDDR3): github.com/ROCKNIX/distribution/pull/3316.
 *
 * After four hours, or a tenth of the battery, the program is asked to end. That keeps
 * the place in the game, and the next start goes on there.
 */

#ifndef BARE_LEFT_ALONE                         /* a test does not wait that long */
#define BARE_LEFT_ALONE 600                     /* seconds without a button until it is dark */
#define BARE_DARK (4 * 3600)                    /* and from then until it is off */
#endif
#define BARE_DARK_USED 10                       /* percent of the battery that this may cost */
#define BARE_DARK_LEAST 3                       /* with less it switches itself off at once */
#define BARE_STEP 3                             /* seconds from one step to the next */
#define BARE_BLINK 5                            /* seconds from one sign of life to the next */

#ifndef BARE_SYS
#define BARE_SYS "/sys"
#endif
#define BARE_SPEED BARE_SYS "/devices/system/cpu/cpu0/cpufreq/scaling_governor"
#define BARE_GREEN BARE_SYS "/class/leds/green:power/brightness"

/* 1: done. These go around the calls that omg_bare_first.h measures. */
static int bare_put(const char *path, const char *text) {
    size_t n = strlen(text);
    int fd = open(path, O_WRONLY | O_CLOEXEC);
    int ok = fd >= 0 && write(fd, text, n) == (ssize_t)n;
    if (!ok) bare_say("cannot set %s: %s", path, strerror(errno));
    if (fd >= 0) close(fd);
    return ok;
}

/* A number that the kernel knows about the battery; -1: it doesn't. */
static long bare_battery(const char *what) {
    char path[256], text[32];
    snprintf(path, sizeof path, BARE_SYS "/class/power_supply/battery/%s", what);
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    ssize_t n = fd >= 0 ? read(fd, text, sizeof text - 1) : -1;
    if (fd >= 0) close(fd);
    if (n <= 0) return -1;
    text[n] = 0;
    return strtol(text, NULL, 10);
}

/* The next step. What the power chip measures before it goes to the log: how much each
 * thing uses can only be seen on a real handheld. */
static void bare_rest_step(int step) {
    if (step == 1) {
        bare_screen(0);
        bare_put(BARE_GREEN, "0");
    }
    if (step == 2) bare_put(BARE_SPEED, "powersave");
}

/* With the lid open any button goes on, and does nothing else. With the lid closed only
 * the power key counts: it switches off. */
static void bare_wait_dark(void) {
    bare_light(0);
    int sound = bare_snd.open && !bare_snd.paused;
    if (sound) bare_stop_pcm();
    int64_t begin = bare_us();
    int64_t blink = BARE_STEP, look = 0;
    long full = bare_battery("capacity"), now = full, uses[3] = { -1, -1, -1 };
    int off = 0, on = 0, step = 0;
    const char *why = "";
    while (!on && !off) {
        struct pollfd p[BARE_MAX_INPUTS];
        for (int i = 0; i < bare_in.count; i++) p[i] = (struct pollfd){ .fd = bare_in.fd[i], .events = POLLIN };
        poll(p, (nfds_t)bare_in.count, 1000);
        for (int i = 0; i < bare_in.count; i++) {
            struct input_event ev;
            while (read(bare_in.fd[i], &ev, sizeof ev) == (ssize_t)sizeof ev) {
                if (ev.type == EV_SW && ev.code == SW_LID) {
                    if (bare_in.lid && !ev.value) { on = 1; why = "the lid"; }
                    bare_in.lid = ev.value;
                }
                if (ev.type == EV_KEY && ev.value == 0) bare_key(ev.code, 0);
                if (ev.type != EV_KEY || ev.value != 1) continue;
                if (!bare_in.lid) { on = 1; why = "a button"; }
                else if (ev.code == KEY_POWER) { off = 1; why = "the power key"; }
                if (ev.code == BTN_MODE) bare_in.used = 1;      /* no menu when it is let go */
            }
        }
        int64_t s = (bare_us() - begin) / 1000000;
        if (on || off) break;
        if (step < 3 && s >= (step + 1) * BARE_STEP) {
            uses[step++] = bare_battery("current_now");
            bare_rest_step(step);
            if (step == 3)
                bare_say("asleep, battery %ld %%, %ld mV; the power chip says %ld with the light off, %ld without the screen, %ld at %ld MHz",
                         full, bare_battery("voltage_now") / 1000, uses[0] / 1000, uses[1] / 1000, uses[2] / 1000,
                         bare_megahertz());
        }
        if (step > 0 && s >= blink) {           /* the green light says that it sleeps and is not off */
            blink = s + BARE_BLINK;
            bare_put(BARE_GREEN, "1");
            usleep(30000);
            bare_put(BARE_GREEN, "0");
        }
        if (s >= look) {
            look = s + 30;
            now = bare_battery("capacity");
        }
        if (s >= BARE_DARK) { off = 1; why = "the time"; }
        if (now >= 0 && (now <= BARE_DARK_LEAST || now <= full - BARE_DARK_USED)) { off = 1; why = "the battery"; }
    }
    int64_t end = bare_us();
    if (step >= 2) bare_put(BARE_SPEED, "performance");
    /* What is saved now needs no picture. */
    if (step >= 1 && on) bare_screen(1);
    if (step >= 1) bare_put(BARE_GREEN, "1");
    if (sound) bare_start_pcm();
    if (on) bare_light(1);
    if (off) bare_push(-1, NULL);
    if (step > 0 || off)
        bare_say("%s after %lld s because of %s, battery %ld %% before and %ld now, %ld mV; that took %lld ms, %ld MHz",
                 on ? "awake" : "off", (long long)((end - begin) / 1000000), why, full, bare_battery("capacity"),
                 bare_battery("voltage_now") / 1000, (long long)((bare_us() - end) / 1000), bare_megahertz());
    bare_in.touched = bare_us();
    bare_cost_skip(bare_in.touched - begin);
}
