/* omg_bare_mix.h
 *
 * Mixes pictures that follow each other, so that what a game shows in every other one
 * only does not flicker. ../gb/blend.omg says why, and gives the same dots. This is for
 * the handheld: here it goes through 460 KB for a picture and not through 2.4 MB, on a
 * processor whose cache has 512.
 */
#ifndef OMG_BARE_MIX_H
#define OMG_BARE_MIX_H

#include <stdint.h>

#define BARE_MIX_DOTS 38400     /* of a Game Boy Advance */
#define BARE_MIX_SAME 0x1000000 /* in `last`: it was the same as the one two before it */

enum { BARE_MIX_OFF, BARE_MIX_FLICKER, BARE_MIX_ALWAYS };

static struct {
    int how, fresh;
    uint32_t last[BARE_MIX_DOTS], before[BARE_MIX_DOTS];
} bare_mixer = { .fresh = 1 };

/* A game begins, or goes on elsewhere. */
static void bare_mix_start(int how) {
    bare_mixer.how = how;
    bare_mixer.fresh = 1;
}

/* The dots from `first` on, n of them, of the picture that comes now. */
static void bare_mix_dots(uint32_t *restrict dots, int first, int n) {
    uint32_t *restrict last = bare_mixer.last + first, *restrict before = bare_mixer.before + first;
    if (bare_mixer.fresh) {
        /* as if it had stood still so far */
        for (int i = 0; i < n; i++) {
            last[i] = dots[i] | BARE_MIX_SAME;
            before[i] = dots[i];
        }
        return;
    }
    if (bare_mixer.how == BARE_MIX_ALWAYS) {
        for (int i = 0; i < n; i++) {
            uint32_t c = dots[i], l = last[i] & 0xFFFFFF;
            dots[i] = (c & l) + (((c ^ l) & 0xFEFEFE) >> 1);
            last[i] = c;
            before[i] = l;
        }
        return;
    }
    for (int i = 0; i < n; i++) {
        uint32_t c = dots[i], l = last[i] & 0xFFFFFF;
        uint32_t same = c == before[i] ? 0xFFFFFFFF : 0;
        uint32_t mixes = last[i] & BARE_MIX_SAME ? same : 0;
        uint32_t half = (c & l) + (((c ^ l) & 0xFEFEFE) >> 1);
        dots[i] = (half & mixes) | (c & ~mixes);
        last[i] = c | (same & BARE_MIX_SAME);
        before[i] = l;
    }
}

#endif
