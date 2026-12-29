#include "bench.h"

typedef struct Tree { struct Tree *left, *right; } Tree;

static Tree *make(int64_t depth) {
    Tree *t = malloc(sizeof *t);
    *t = depth ? (Tree){make(depth - 1), make(depth - 1)} : (Tree){NULL, NULL};
    return t;
}

static int64_t count(Tree *t) { return t->left ? 1 + count(t->left) + count(t->right) : 1; }

static void drop(Tree *t) {
    if (t->left) {
        drop(t->left);
        drop(t->right);
    }
    free(t);
}

int main(int argc, char **argv) {
    int64_t depth = size(argc, argv, 17), total = 0;
    Tree *keep = make(depth);
    for (int i = 0; i < 40; i++) {
        Tree *t = make(depth - 2);
        total += count(t);
        drop(t);
    }
    char answer[32];
    sprintf(answer, "%lld", (long long)(total + count(keep)));
    finish(answer);
    drop(keep);
}
