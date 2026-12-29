/* The handheld while nobody looks at it (tools/rg35xxsp/omg_bare_rest.h), tried on an
 * ordinary computer with a clock, buttons, a lid and a battery that this file makes up:
 * tests/handheld-saves.sh builds it with a folder in the place of /sys. */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <linux/input.h>

#define BARE_MAX_INPUTS 16
static int64_t clock_us;
static struct { int fd[BARE_MAX_INPUTS], count, lid, used, held, menu; int64_t touched; } bare_in;
static struct { int open, paused; } bare_snd = { 1, 0 };
static char said[4096], did[4096];      /* what went to the log, and what was switched, in order */

static int64_t bare_us(void) { return clock_us; }
static void bare_say(const char *how, ...) {
    va_list ap;
    va_start(ap, how);
    size_t n = strlen(said);
    vsnprintf(said + n, sizeof said - n, how, ap);
    strcat(said, "\n");
    va_end(ap);
}
static void note(const char *what) {
    snprintf(did + strlen(did), sizeof did - strlen(did), "%s@%d ", what, (int)(clock_us / 1000000));
}
static void bare_light(int on) { note(on ? "light" : "dark"); }
static void bare_screen(int on) { note(on ? "screen" : "blank"); clock_us += on ? 400000 : 200000; }
static void bare_stop_pcm(void) { note("quiet"); }
static void bare_start_pcm(void) { note("sound"); }
static long bare_megahertz(void) { return 1416; }
static void bare_push(int down, const char *name) { (void)name; note(down < 0 ? "end" : "key"); }
static void bare_key(int code, int down) { (void)code; (void)down; }
static int64_t skipped;
static void bare_cost_skip(int64_t us) { skipped = us; }

/* What happens from outside: at second `at` an event, or another number for the battery. */
static struct { double at; int type, code, value; } plan[16];
static int planned, next, to_program;
enum { BATTERY = 99 };

static void sys(const char *path, const char *text) {
    char full[600];
    snprintf(full, sizeof full, BARE_SYS "/%s", path);
    FILE *f = fopen(full, "w");
    if (!f) { perror(full); exit(2); }
    fputs(text, f);
    fclose(f);
}

static void battery(int percent) {
    char text[16];
    snprintf(text, sizeof text, "%d\n", percent);
    sys("class/power_supply/battery/capacity", text);
}

static int blinks;
static int fake_usleep(unsigned us) {
    char green[8] = "";
    int fd = open(BARE_SYS "/class/leds/green:power/brightness", O_RDONLY);
    if (read(fd, green, 1) == 1 && green[0] == '1') blinks++;
    close(fd);
    clock_us += us;
    return 0;
}

static int fake_poll(struct pollfd *p, nfds_t n, int ms) {
    (void)p; (void)n;
    int64_t until = clock_us + ms * 1000LL;
    while (next < planned && plan[next].at * 1000000 <= until) {
        if (plan[next].at * 1000000 > clock_us) clock_us = (int64_t)(plan[next].at * 1000000);
        int i = next++;
        if (plan[i].type == BATTERY) { battery(plan[i].value); continue; }
        struct input_event ev = { .type = (unsigned short)plan[i].type, .code = (unsigned short)plan[i].code, .value = plan[i].value };
        if (write(to_program, &ev, sizeof ev) != sizeof ev) exit(2);
        return 1;
    }
    clock_us = until;
    return 0;
}

#define poll fake_poll
#define usleep fake_usleep
#include "omg_bare_rest.h"
#undef poll
#undef usleep

static int bad;
#define CHECK(what, ok) do { if (!(ok)) { printf("FAIL %s (line %d): %s| %s\n", what, __LINE__, did, said); bad++; } else printf("ok %s\n", what); } while (0)

static void run(int lid) {
    clock_us = 0;
    next = blinks = 0;
    said[0] = did[0] = 0;
    bare_in.lid = lid;
    sys("devices/system/cpu/cpu0/cpufreq/scaling_governor", "performance");
    sys("class/leds/green:power/brightness", "1");
    bare_wait_dark();
}

static int is(const char *path, const char *want) {
    char full[600], text[32] = "";
    snprintf(full, sizeof full, BARE_SYS "/%s", path);
    int fd = open(full, O_RDONLY);
    ssize_t n = read(fd, text, sizeof text - 1);
    close(fd);
    return n > 0 && strncmp(text, want, strlen(want)) == 0;
}

#define EV(when, t, c, v) plan[planned++] = (typeof(plan[0])){ when, t, c, v }

int main(void) {
    int pair[2];
    if (pipe(pair) != 0 || fcntl(pair[0], F_SETFL, O_NONBLOCK) != 0) return 2;
    bare_in.fd[0] = pair[0];
    bare_in.count = 1;
    to_program = pair[1];
    battery(70);
    sys("class/power_supply/battery/voltage_now", "3850000\n");
    sys("class/power_supply/battery/current_now", "300000\n");

    planned = 0; EV(1.5, EV_SW, SW_LID, 0);
    run(1);
    CHECK("a lid that is closed for a moment only takes the light", strcmp(did, "dark@0 quiet@0 sound@1 light@1 ") == 0 && said[0] == 0);

    planned = 0; EV(4.5, EV_SW, SW_LID, 0);
    run(1);
    CHECK("after three seconds the screen is off", strcmp(did, "dark@0 quiet@0 blank@3 screen@4 sound@4 light@4 ") == 0);

    planned = 0; EV(3600.5, EV_SW, SW_LID, 0);
    run(1);
    CHECK("it sleeps for an hour", strstr(did, "blank@3 screen@3600 sound@3600 light@3600 ") != NULL && strstr(said, "awake after 3600 s because of the lid"));
    CHECK("the log has the current after each step", strstr(said, "asleep, battery 70 %, 3850 mV; the power chip says 300 with the light off, 300 without the screen, 300 at") != NULL);
    CHECK("the green light blinks every five seconds", blinks > 700 && blinks < 722);
    CHECK("everything is as before", is("devices/system/cpu/cpu0/cpufreq/scaling_governor", "performance") && is("class/leds/green:power/brightness", "1"));
    CHECK("the time asleep does not count for the pictures", skipped >= 3600000000LL && bare_in.touched == clock_us);

    planned = 0; EV(20, EV_KEY, BTN_EAST, 1); EV(20.1, EV_KEY, BTN_EAST, 0); EV(30, EV_SW, SW_LID, 0);
    run(1);
    CHECK("with the lid closed a button does nothing", strstr(said, "awake after 30 s because of the lid") != NULL);

    planned = 0; EV(20, EV_KEY, BTN_EAST, 1);
    run(0);
    CHECK("with the lid open any button wakes it", strstr(said, "awake after 20 s because of a button") != NULL && !strstr(did, "end"));

    planned = 0; EV(10, EV_SW, SW_LID, 1); EV(20, EV_KEY, BTN_EAST, 1); EV(40, EV_SW, SW_LID, 0);
    run(0);
    CHECK("closing the lid of one that sleeps does not wake it", strstr(said, "awake after 40 s because of the lid") != NULL);

    planned = 0; EV(100, EV_KEY, KEY_POWER, 1);
    run(1);
    CHECK("the power key ends it, and the screen stays dark", strstr(said, "off after 100 s because of the power key") != NULL
          && strstr(did, "end@100") != NULL && !strstr(did, "screen@") && !strstr(did, "light@"));
    CHECK("what is saved then is saved at full speed", is("devices/system/cpu/cpu0/cpufreq/scaling_governor", "performance"));

    planned = 0;
    run(1);
    CHECK("after four hours it switches off", strstr(said, "off after 14400 s because of the time") != NULL && strstr(did, "end@14400") != NULL);

    planned = 0; EV(5000, BATTERY, 0, 61); EV(6000, BATTERY, 0, 60);
    run(1);
    CHECK("a tenth of the battery is the most it takes", strstr(said, "off after 60") != NULL && strstr(said, "because of the battery, battery 70 % before and 60 now") != NULL);

    battery(3); planned = 0;
    run(1);
    CHECK("an empty battery does not sleep", strstr(said, "off after 1 s because of the battery") != NULL);

    unlink(BARE_SYS "/class/power_supply/battery/capacity");
    unlink(BARE_SYS "/class/power_supply/battery/voltage_now");
    unlink(BARE_SYS "/class/power_supply/battery/current_now");
    planned = 0; EV(600, EV_SW, SW_LID, 0);
    run(1);
    CHECK("it sleeps, too, when nobody knows the battery", strstr(said, "awake after 600 s") != NULL);
    return bad != 0;
}
