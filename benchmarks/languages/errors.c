#include "bench.h"

// What went wrong is given back, as is usual in C.
static const char *inner(int64_t i, int64_t *out) {
    if (i % 3 == 0) return "RuntimeError: no";
    *out = i;
    return NULL;
}

static const char *middle(int64_t i, int64_t *out) {
    char label[32];
    sprintf(label, "turn %lld", (long long)i);
    int64_t v;
    const char *err = inner(i, &v);
    if (err) return err;
    *out = v + (int64_t)strlen(label);
    return NULL;
}

int main(int argc, char **argv) {
    int64_t n = size(argc, argv, 400000), good = 0, bad = 0;
    for (int64_t i = 0; i < n; i++) {
        int64_t v;
        const char *err = middle(i, &v);
        if (err) bad += (int64_t)strlen(err);
        else good += v;
    }
    char answer[64];
    sprintf(answer, "%lld %lld", (long long)good, (long long)bad);
    finish(answer);
}
