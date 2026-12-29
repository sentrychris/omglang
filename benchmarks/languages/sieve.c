#include "bench.h"

int main(int argc, char **argv) {
    int64_t n = size(argc, argv, 20000000), count = 0;
    uint8_t *composite = calloc(n + 1, 1);
    for (int64_t i = 2; i <= n; i++) {
        if (composite[i]) continue;
        count++;
        for (int64_t j = i * i; j <= n; j += i) composite[j] = 1;
    }
    char answer[32];
    sprintf(answer, "%lld", (long long)count);
    finish(answer);
    free(composite);
}
