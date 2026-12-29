#include "bench.h"

int main(int argc, char **argv) {
    int64_t n = size(argc, argv, 300000), best = 0, best_at = 0;
    for (int64_t start = 1; start < n; start++) {
        int64_t v = start, steps = 0;
        while (v != 1) {
            if ((v & 1) == 0) v = v >> 1;
            else v = v * 3 + 1;
            steps++;
        }
        if (steps > best) {
            best = steps;
            best_at = start;
        }
    }
    char answer[64];
    sprintf(answer, "%lld %lld", (long long)best_at, (long long)best);
    finish(answer);
}
