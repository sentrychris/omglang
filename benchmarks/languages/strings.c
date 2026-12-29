#include "bench.h"

typedef struct { char *at; size_t length, room; } Text;

static void add(Text *t, const char *s, size_t n) {
    if (t->length + n > t->room) {
        while (t->length + n > t->room) t->room = t->room * 2 + 64;
        t->at = realloc(t->at, t->room);
    }
    memcpy(t->at + t->length, s, n);
    t->length += n;
}

// The pieces of s between these letters, each a text of its own.
static char **split(const char *s, size_t n, char by, size_t *count) {
    size_t room = 16;
    char **parts = malloc(room * sizeof *parts);
    const char *end = s + n;
    *count = 0;
    for (;;) {
        const char *to = memchr(s, by, end - s);
        size_t len = (to ? to : end) - s;
        if (*count == room) parts = realloc(parts, (room *= 2) * sizeof *parts);
        char *part = parts[(*count)++] = malloc(len + 1);
        memcpy(part, s, len);
        part[len] = 0;
        if (!to) return parts;
        s = to + 1;
    }
}

int main(int argc, char **argv) {
    int64_t n = size(argc, argv, 40000), words = 0, upper = 0, digits = 0;
    char **lines = malloc(n * sizeof *lines), line[128];
    for (int64_t i = 0; i < n; i++) {
        sprintf(line, "line %lld: the quick brown fox, number %lld", (long long)i, (long long)(i * 7 % 1000));
        lines[i] = strdup(line);
    }
    Text text = {0};
    for (int64_t i = 0; i < n; i++) {
        if (i) add(&text, "\n", 1);
        add(&text, lines[i], strlen(lines[i]));
    }
    size_t many;
    char **parts = split(text.at, text.length, '\n', &many);
    for (size_t i = 0; i < many; i++) {
        size_t count, len = strlen(parts[i]);
        char **found = split(parts[i], len, ' ', &count);
        words += count;
        for (size_t k = 0; k < count; k++) free(found[k]);
        free(found);
        char *up = malloc(len + 1);
        for (size_t k = 0; k <= len; k++) up[k] = parts[i][k] >= 'a' && parts[i][k] <= 'z' ? parts[i][k] - 32 : parts[i][k];
        if (len && up[len - 1] == '7') upper++;
        free(up);
    }
    for (size_t i = 0; i < text.length; i++) if (text.at[i] >= '0' && text.at[i] <= '9') digits++;
    char answer[128];
    sprintf(answer, "%zu %lld %lld %lld", text.length, (long long)words, (long long)upper, (long long)digits);
    finish(answer);
}
