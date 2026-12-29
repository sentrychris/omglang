#include "bench.h"

static double **make(int64_t n, int64_t seed) {
    double **rows = malloc(n * sizeof *rows);
    for (int64_t i = 0; i < n; i++) {
        rows[i] = malloc(n * sizeof **rows);
        for (int64_t j = 0; j < n; j++) rows[i][j] = (double)((i * seed + j) % 10);
    }
    return rows;
}

int main(int argc, char **argv) {
    int64_t n = size(argc, argv, 250);
    double **a = make(n, 3), **b = make(n, 7), **out = make(n, 1), t = 0;
    for (int64_t i = 0; i < n; i++) {
        for (int64_t j = 0; j < n; j++) {
            double sum = 0;
            for (int64_t k = 0; k < n; k++) sum += a[i][k] * b[k][j];
            out[i][j] = sum;
        }
    }
    for (int64_t i = 0; i < n; i++) t += out[i][i];
    char answer[64];
    sprintf(answer, "%.1f", t);
    finish(answer);
}
