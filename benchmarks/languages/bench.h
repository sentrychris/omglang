// What the C programs share: see ../lib/bench.omg.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int64_t size(int argc, char **argv, int64_t fallback) {
    return argc > 1 ? atoll(argv[1]) : fallback;
}

static void finish(const char *answer) {
    puts(answer);
    const char *path = getenv("OMG_BENCH_RSS");
    FILE *in = path && *path ? fopen("/proc/self/status", "r") : NULL;
    if (!in) return;
    char line[256];
    long kib = 0;
    while (fgets(line, sizeof line, in)) if (sscanf(line, "VmHWM: %ld", &kib) == 1) break;
    fclose(in);
    FILE *out = fopen(path, "w");
    fprintf(out, "%ld", kib);
    fclose(out);
}
