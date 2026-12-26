/* omg_bare_grow.h: the card gets as large as it is.
 *
 * One image is for all cards. Its partition is 6 GiB, so that it fits on a card
 * of 8 GB, but its two file allocation tables have room for 512 GiB. So the first
 * start on a larger card has to change only four sectors, and moves nothing.
 *
 * Whatever is written last when the power goes away, the card is good: a file
 * system may be smaller than its partition, and the next start goes on. */

#define GROW_STEP 8192u                 /* sectors, 4 MiB: less than that is not worth it */

static uint32_t grow_u32(const uint8_t *p) { return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24; }
static uint32_t grow_u16(const uint8_t *p) { return p[0] | (uint32_t)p[1] << 8; }
static void grow_put(uint8_t *p, uint32_t v) { for (int i = 0; i < 4; i++) p[i] = (uint8_t)(v >> 8 * i); }

static int grow_get(int fd, uint32_t sector, uint8_t *to) { return pread(fd, to, 512, (off_t)sector * 512) == 512; }
static int grow_set(int fd, uint32_t sector, const uint8_t *from) {
    uint8_t back[512];
    return pwrite(fd, from, 512, (off_t)sector * 512) == 512 && fsync(fd) == 0 && grow_get(fd, sector, back) && memcmp(from, back, 512) == 0;
}

static int grow_is_fat32(const uint8_t *b) {
    return b[510] == 0x55 && b[511] == 0xAA && grow_u16(b + 11) == 512 && b[13] != 0 && b[16] == 2 && grow_u16(b + 17) == 0 &&
           grow_u16(b + 19) == 0 && grow_u16(b + 22) == 0 && grow_u32(b + 36) != 0 && memcmp(b + 82, "FAT32   ", 8) == 0;
}

/* The tables' entries for clusters `from` to before `to` say "free". An image writer
 * that leaves out what is empty would leave there what an older card had. */
static int grow_clean(int fd, uint32_t table, uint32_t from, uint32_t to) {
    enum { MANY = 1 << 20 };
    uint8_t *b = malloc(MANY);
    off_t at = (off_t)table * 512 + (off_t)from * 4, end = (off_t)table * 512 + (off_t)to * 4;
    int ok = b != NULL;
    while (ok && at < end) {
        size_t n = end - at < MANY ? (size_t)(end - at) : MANY, i = 0;
        ok = pread(fd, b, n, at) == (ssize_t)n;
        while (ok && i < n && b[i] == 0) i++;
        if (ok && i < n) { memset(b, 0, n); ok = pwrite(fd, b, n, at) == (ssize_t)n; }
        at += (off_t)n;
    }
    free(b);
    return ok && fsync(fd) == 0;
}

/* In sectors: where the partition starts, and what the file system had and has. */
struct bare_size { uint32_t start, was, is; };

/* `fd` is a whole card of `bytes`, and nothing of it is mounted. Its first partition
 * is ours. 1: that has grown, 0: it has nothing to grow, -1: the card did not take it. */
static int bare_grow(int fd, uint64_t bytes, struct bare_size *size) {
    uint8_t table[512], boot[512], second[512], info[512];
    if (!grow_get(fd, 0, table) || table[510] != 0x55 || table[511] != 0xAA) return 0;
    uint8_t *part = table + 446;
    uint32_t start = grow_u32(part + 8), length = grow_u32(part + 12);
    if ((part[4] != 0x0C && part[4] != 0x0B) || start == 0 || length == 0) return 0;
    for (int i = 16; i < 64; i++) if (part[i] != 0) return 0;           /* somebody has more partitions there */
    if (!grow_get(fd, start, boot) || !grow_is_fat32(boot)) return 0;
    uint32_t total = grow_u32(boot + 32), each = boot[13], sectors = grow_u32(boot + 36), info_at = grow_u16(boot + 48), second_at = grow_u16(boot + 50);
    uint32_t front = grow_u16(boot + 14) + 2 * sectors;
    if (total <= front || total > length || info_at == 0 || info_at > 31 || second_at == 0 || second_at > 31) return 0;
    if (!grow_get(fd, start + second_at, second) || !grow_is_fat32(second)) return 0;
    if (!grow_get(fd, start + info_at, info) || grow_u32(info) != 0x41615252 || grow_u32(info + 484) != 0x61417272) return 0;

    /* As far as the card, the tables and 32 bits go, in steps of 4 MiB. */
    uint64_t most = bytes / 512, room = front + ((uint64_t)sectors * 128 - 2) * each;
    if (most > 0xFFFFFFFFu) most = 0xFFFFFFFFu;
    if (most <= start) return 0;
    most = (most - start) / GROW_STEP * GROW_STEP;
    if (most > room) most = room;
    if (most < (uint64_t)total + GROW_STEP) return 0;
    uint32_t is = (uint32_t)most;
    *size = (struct bare_size){ start, total, is };

    uint32_t old_end = (total - front) / each + 2, new_end = (is - front) / each + 2;
    for (uint32_t i = 0; i < 2; i++)
        if (!grow_clean(fd, start + grow_u16(boot + 14) + i * sectors, old_end, new_end)) return -1;
    grow_put(info + 488, 0xFFFFFFFFu);                                  /* how much is free: to be counted */
    if (!grow_set(fd, start + info_at, info)) return -1;
    grow_put(second + 32, is);                                          /* the first copy comes last: the next start looks at it */
    if (!grow_set(fd, start + second_at, second)) return -1;
    if (length < is) {
        grow_put(part + 12, is);
        if (!grow_set(fd, 0, table)) return -1;
    }
    grow_put(boot + 32, is);
    return grow_set(fd, start, boot) ? 1 : -1;
}
