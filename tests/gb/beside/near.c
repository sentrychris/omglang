/* Looks for each picture of OURS in THEIRS, among those at most WINDOW earlier
 * or later, and says how many are there and where the others are:
 *
 *     near OURS THEIRS DOTS WINDOW STEPS
 *
 * DOTS is the size of one picture (23040 or 38400). A dot is the same when no
 * colour is more than STEPS of 31 away. "12-14(80 at 13)" means that pictures
 * 12 to 14 have no equal, and that in 13, the worst, 80 dots differ. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int dots, steps;

static uint16_t *read_all(const char *path, int *pictures)
{
    FILE *f = fopen(path, "rb");
    if (!f) { perror(path); exit(1); }
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    rewind(f);
    uint16_t *all = malloc(size + 2);
    if (!all || fread(all, 1, size, f) != (size_t)size) { perror(path); exit(1); }
    fclose(f);
    *pictures = size / 2 / dots;
    return all;
}

static int differs(unsigned a, unsigned b)
{
    for (int s = 0; s < 15; s += 5) {
        int d = (int)(a >> s & 31) - (int)(b >> s & 31);
        if (d > steps || d < -steps) return 1;
    }
    return 0;
}

static int count(const uint16_t *a, const uint16_t *b, int enough)
{
    int n = 0;
    if (!memcmp(a, b, dots * 2)) return 0;
    for (int i = 0; i < dots && n < enough; i++) n += a[i] != b[i] && differs(a[i], b[i]);
    return n;
}

int main(int argc, char **argv)
{
    if (argc != 6) { fprintf(stderr, "usage: near OURS THEIRS DOTS WINDOW STEPS\n"); return 2; }
    dots = atoi(argv[3]);
    int window = atoi(argv[4]), ours, theirs, same = 0, shift = 0;
    steps = atoi(argv[5]);
    uint16_t *a = read_all(argv[1], &ours), *b = read_all(argv[2], &theirs);
    int from = -1, worst = 0, where = 0, runs = 0;
    static char text[2000];
    for (int i = 0; i < ours; i++) {
        int best = dots + 1, at = shift;
        for (int j = 0; j <= 4 * window && best; j++) { /* the last shift first */
            int k = shift + (j & 1 ? -(j + 1) / 2 : j / 2);
            if (abs(k) > window || i + k < 0 || i + k >= theirs) continue;
            int n = count(a + (long)i * dots, b + (long)(i + k) * dots, best);
            if (n < best) { best = n; at = k; }
        }
        if (!best) { same++; shift = at; }
        else if (from < 0) { from = i; worst = 0; }
        if (best > worst) { worst = best; where = i; }
        if (from >= 0 && (!best || i == ours - 1)) {
            if (runs++ < 20) sprintf(text + strlen(text), " %d-%d(%d at %d)", from, best ? i : i - 1, worst, where);
            from = -1;
        }
    }
    printf("%s %d of %d%s\n", same == ours ? "SAME" : "DIFF", same, ours, text);
    return same != ours;
}
