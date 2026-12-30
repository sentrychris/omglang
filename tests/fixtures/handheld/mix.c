/* tests/fixtures/handheld/mix.c: pictures that flicker, move and stand still, mixed as the
 * handheld does it. mix.omg does the same with tools/gb/blend.omg and has to print the same. */
#include <inttypes.h>
#include <stdio.h>
#include "omg_bare_mix.h"

static uint32_t dots[BARE_MIX_DOTS];

int main(void) {
    int mixed = 0;
    for (int how = BARE_MIX_FLICKER; how <= BARE_MIX_ALWAYS; how++) {
        uint32_t seed = 1;
        bare_mix_start(how);
        for (int k = 0; k < 60; k++) {
            if (k == 40) bare_mix_start(how);
            uint32_t sum = 0;
            for (uint32_t i = 0; i < 240 * 20; i++) {
                seed = seed * 1103515245u + 12345u;
                /* some stand still, some go to and fro, some change now and then, some always */
                uint32_t r = seed >> 16, kind = i % 4;
                uint32_t c = kind == 0 ? i * 7 : kind == 1 ? (uint32_t)(k & 1) * 0xFF8041 : kind == 2 ? (r % 8 == 0) * 0x123456 : r * 0x101;
                dots[i] = c & 0xFFFFFF;
            }
            for (int y = 0; y < 20; y++) bare_mix_dots(dots + y * 240, y * 240, 240);
            bare_mixer.fresh = 0;
            for (uint32_t i = 0; i < 240 * 20; i++) {
                sum = sum * 31 + dots[i];
                mixed += dots[i] == 0x7F4020;
            }
            printf("%d %d %" PRIu32 "\n", how, k, sum);
        }
    }
    printf("%d mixed ones\n", mixed);
    return 0;
}
