#include "bench.h"

static int64_t fib(int64_t n) {
    return n < 2 ? n : fib(n - 1) + fib(n - 2);
}

int main(int argc, char **argv) {
    char answer[32];
    sprintf(answer, "%lld", (long long)fib(size(argc, argv, 32)));
    finish(answer);
}
