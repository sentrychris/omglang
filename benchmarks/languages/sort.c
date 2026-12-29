#include "bench.h"

static int compare(const void *a, const void *b) {
    int64_t d = *(const int64_t *)a - *(const int64_t *)b;
    return d < 0 ? -1 : d > 0;
}

int main(int argc, char **argv) {
    int64_t n = size(argc, argv, 300000), x = 42, sum = 0;
    int64_t *xs = malloc(n * sizeof *xs);
    for (int64_t i = 0; i < n; i++) {
        x = (x * 1103515245 + 12345) & 0x7fffffff;
        xs[i] = x;
    }
    qsort(xs, n, sizeof *xs, compare);
    for (int64_t i = 0; i < n; i++) {
        if (i > 0 && xs[i - 1] > xs[i]) {
            finish("not sorted");
            return 1;
        }
        sum = (sum * 31 + xs[i]) & 0xffffffff;
    }
    char answer[32];
    sprintf(answer, "%lld", (long long)sum);
    finish(answer);
}
