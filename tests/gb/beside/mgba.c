/* The same as play.omg in mGBA, for games of the Advance:
 *
 *     mgba ROM PICTURES EVERY SEED OUT */
#include <mgba/flags.h>
#include <mgba/core/config.h>
#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/timing.h>
#include <mgba/internal/gba/gba.h>
#include <stdio.h>
#include <stdlib.h>

#define PICTURE 280896 /* clocks */

static struct mCore *core;
static struct mTimingEvent event;
static unsigned seed, keys, turns;

static void on_log(struct mLogger *l, int c, enum mLogLevel level, const char *f, va_list a) {}
static struct mLogger silent = {.log = on_log};

static unsigned pick(unsigned n)
{
    seed = (seed * 1103515245u + 12345) & 0x7FFFFFFF;
    return (seed >> 8) % n;
}

static void press(struct mTiming *timing, void *context, uint32_t late)
{
    mTimingSchedule(timing, &event, PICTURE - late);
    if (turns++ % 8 != 0) return;
    unsigned b = pick(20);
    keys = b < 10 ? keys | 1u << b : 0;
    core->setKeys(core, keys);
}

int main(int argc, char **argv)
{
    static uint32_t dots[240 * 160];
    if (argc != 6) { fprintf(stderr, "usage: mgba ROM PICTURES EVERY SEED OUT\n"); return 1; }
    int pictures = atoi(argv[2]), every = atoi(argv[3]);
    seed = atoi(argv[4]);
    mLogSetDefaultLogger(&silent);
    core = mCoreFind(argv[1]);
    if (!core) { fprintf(stderr, "cannot read %s\n", argv[1]); return 1; }
    core->init(core);
    mCoreInitConfig(core, NULL);
    mCoreConfigSetDefaultIntValue(&core->config, "skipBios", 1);
    mCoreConfigSetDefaultValue(&core->config, "idleOptimization", "ignore");
    core->setVideoBuffer(core, dots, 240);
    mCoreLoadFile(core, argv[1]);
    mCoreLoadForeignConfig(core, &core->config);
    core->reset(core);

    struct GBA *gba = core->board;
    FILE *out = fopen(argv[5], "wb");
    if (!out) { perror(argv[5]); return 1; }
    event.callback = press;
    event.name = "buttons";
    for (int picture = 1; picture <= pictures; picture++) {
        core->runFrame(core);
        if (picture == 1) {
            int left = gba->video.event.when - mTimingCurrentTime(&gba->timing);
            mTimingSchedule(&gba->timing, &event, left - VIDEO_HDRAW_LENGTH + 100000);
        }
        if (picture % every) continue;
        for (int i = 0; i < 240 * 160; i++) {
            uint32_t c = dots[i];
            unsigned v = (c >> 3 & 31) | (c >> 11 & 31) << 5 | (c >> 19 & 31) << 10;
            fputc(v & 255, out);
            fputc(v >> 8, out);
        }
    }
    fclose(out);
    return 0;
}
