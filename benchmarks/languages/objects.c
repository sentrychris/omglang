#include "bench.h"

typedef struct Shape Shape;
struct Shape {
    int64_t (*area)(Shape *);
    int64_t scale, w;
};

static int64_t square_area(Shape *s) { return s->w * s->w; }
static int64_t strip_area(Shape *s) { return s->w * 3; }
static int64_t scaled(Shape *s) { return s->area(s) * s->scale; }

static Shape *make(int64_t (*area)(Shape *), int64_t scale, int64_t w) {
    Shape *s = malloc(sizeof *s);
    *s = (Shape){area, scale, w};
    return s;
}

int main(int argc, char **argv) {
    int64_t n = size(argc, argv, 1500000), total = 0;
    Shape *shapes[100];
    for (int i = 0; i < 100; i++) shapes[i] = i % 2 == 0 ? make(square_area, 1, i) : make(strip_area, 2, i);
    for (int64_t i = 0; i < n; i++) total += scaled(shapes[i % 100]);
    char answer[32];
    sprintf(answer, "%lld", (long long)total);
    finish(answer);
}
