#include "bench.h"

// C has no dicts, so this has a small one: keys in a table of a power of two that is
// never more than half full, and marks where one was deleted.
typedef struct { char *key; int64_t value; } Entry;
typedef struct { Entry *at; size_t room, used, count; } Dict;
static char gone[1];

static uint64_t hash(const char *s) {
    uint64_t h = 14695981039346656037u;
    while (*s) h = (h ^ (uint8_t)*s++) * 1099511628211u;
    return h ^ h >> 32;
}

static Entry *find(Dict *d, const char *key) {
    size_t i = hash(key) & (d->room - 1);
    while (d->at[i].key && (d->at[i].key == gone || strcmp(d->at[i].key, key))) i = (i + 1) & (d->room - 1);
    return &d->at[i];
}

static void grow(Dict *d) {
    Dict bigger = {calloc(d->room * 2, sizeof(Entry)), d->room * 2, d->count, d->count};
    for (size_t i = 0; i < d->room; i++)
        if (d->at[i].key && d->at[i].key != gone) *find(&bigger, d->at[i].key) = d->at[i];
    free(d->at);
    *d = bigger;
}

int main(int argc, char **argv) {
    int64_t n = size(argc, argv, 1500000), x = 12345, most = 0;
    Dict counts = {calloc(16, sizeof(Entry)), 16, 0, 0};
    char key[32];
    for (int64_t i = 0; i < n; i++) {
        x = (x * 1103515245 + 12345) & 0x7fffffff;
        sprintf(key, "w%lld", (long long)(x % 50021));
        Entry *e = find(&counts, key);
        if (e->key) {
            e->value++;
        } else {
            *e = (Entry){strdup(key), 1};
            counts.count++;
            if (++counts.used * 2 > counts.room) grow(&counts);
        }
    }
    for (size_t i = 0; i < counts.room; i++)
        if (counts.at[i].key && counts.at[i].key != gone && counts.at[i].value > most) most = counts.at[i].value;
    size_t before = counts.count;
    for (int i = 0; i < 2000; i++) {
        sprintf(key, "w%d", i);
        Entry *e = find(&counts, key);
        if (!e->key) continue;
        free(e->key);
        e->key = gone;
        counts.count--;
    }
    char answer[96];
    sprintf(answer, "%zu %zu %lld", before, counts.count, (long long)most);
    finish(answer);
}
