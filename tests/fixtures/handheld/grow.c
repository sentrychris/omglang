/* The card of the handheld gets as large as it is (tools/rg35xxsp/omg_bare_grow.h),
 * tried with files as cards: tests/handheld-card.sh.
 *
 *   grow CARD            says what bare_grow says, and how many writes that took
 *   grow CARD cut N      the power goes away after N writes
 *   grow CARD fail N     after N writes the card takes no more
 *   part CARD OUT        the partition alone, for programs that want one
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static int writes, most = -1, cut;

static ssize_t try_pwrite(int fd, const void *from, size_t n, off_t at) {
    if (writes == most && cut) _exit(9);
    if (writes == most) { errno = EIO; return -1; }
    writes++;
    return pwrite(fd, from, n, at);
}
#define pwrite try_pwrite
#include "omg_bare_grow.h"
#undef pwrite

static int part(int fd, const char *path) {
    static uint8_t b[1 << 20];
    struct stat s;
    int out = open(path, O_RDWR | O_CREAT | O_TRUNC, 0644);
    if (out < 0 || fstat(fd, &s) != 0 || !grow_get(fd, 0, b)) return 2;
    off_t start = (off_t)grow_u32(b + 446 + 8) * 512, length = (off_t)grow_u32(b + 446 + 12) * 512, at = start;
    if (start + length > s.st_size || ftruncate(out, length) != 0) return 2;
    while (at < start + length && (at = lseek(fd, at, SEEK_DATA)) >= 0 && at < start + length) {
        off_t end = lseek(fd, at, SEEK_HOLE);
        if (end > start + length) end = start + length;
        while (at < end) {
            ssize_t n = pread(fd, b, end - at < (off_t)sizeof b ? (size_t)(end - at) : sizeof b, at);
            if (n <= 0 || pwrite(out, b, (size_t)n, at - start) != n) return 2;
            at += n;
        }
    }
    return close(out) == 0 ? 0 : 2;
}

int main(int n, char **a) {
    struct bare_size size = { 0, 0, 0 };
    struct stat s;
    int fd = n > 2 ? open(a[2], O_RDWR) : -1;
    if (fd < 0 || fstat(fd, &s) != 0) return 2;
    if (strcmp(a[1], "part") == 0 && n == 4) return part(fd, a[3]);
    if (n == 5) { cut = strcmp(a[3], "cut") == 0; most = atoi(a[4]); }
    int how = bare_grow(fd, (uint64_t)s.st_size, &size);
    printf("%d from %u to %u, writes %d\n", how, size.was, size.is, writes);
    return 0;
}
