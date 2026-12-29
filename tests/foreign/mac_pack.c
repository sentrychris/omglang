// Packs a file as macOS packs its own files (decmpfs), by hand and on a Mac:
//
//   cc -O1 mac_pack.c -o mac_pack -lcompression
//   mac_pack KIND FILE          KIND: 3 or 4 zlib, 7 or 8 LZVN, 9 or 10 as it is, 11 or 12 LZFSE
//
// The even kinds have the packed pieces in the file's second part, the odd ones in a note beside the file.
// `ditto --hfsCompression` makes only 3 and 4. mac.sh asks macOS afterwards if it reads the same.
#include <compression.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/xattr.h>
#include <unistd.h>
#define SHOW 0x20 // XATTR_SHOWCOMPRESSION
#define PIECE 65536
int main(int n, char **a) {
    int kind = atoi(a[1]);
    int f = open(a[2], O_RDWR);
    struct stat s;
    fstat(f, &s);
    size_t size = s.st_size;
    unsigned char *b = malloc(size + 1);
    if (read(f, b, size) != (ssize_t)size) return 1;
    compression_algorithm how = kind == 7 || kind == 8 ? (compression_algorithm)0x900 : kind == 11 || kind == 12 ? COMPRESSION_LZFSE : COMPRESSION_ZLIB;
    unsigned char *out = malloc(size * 2 + 1000000);
    unsigned char head[16];
    memcpy(head, "fpmc", 4);
    unsigned k = kind;
    unsigned long long z = size;
    memcpy(head + 4, &k, 4);
    memcpy(head + 8, &z, 8);
    if (kind == 7 || kind == 9 || kind == 11 || kind == 3) {
        memcpy(out, head, 16);
        size_t m;
        if (kind == 9) { out[16] = 0xcc; memcpy(out + 17, b, size); m = size + 1; }
        else if (kind == 3) { out[16] = 0x78; out[17] = 0x5e; m = 2 + compression_encode_buffer(out + 18, size * 2 + 1000, b, size, 0, how); }
        else m = compression_encode_buffer(out + 16, size * 2 + 1000, b, size, 0, how);
        printf("kind %d: %zu of %zu bytes\n", kind, m, size);
        if (setxattr(a[2], "com.apple.decmpfs", out, m + 16, 0, SHOW)) { perror("setxattr"); return 1; }
    } else {
        size_t many = (size + PIECE - 1) / PIECE;
        size_t at = (many + 1) * 4;
        unsigned *table = (unsigned *)out;
        for (size_t i = 0; i < many; i++) {
            size_t some = size - i * PIECE < PIECE ? size - i * PIECE : PIECE;
            table[i] = at;
            size_t m = kind == 10 ? 0 : compression_encode_buffer(out + at, PIECE * 2, b + i * PIECE, some, 0, how);
            if (m == 0 || m >= some) { out[at] = kind == 8 ? 0x06 : 0xff; if (kind == 10) out[at] = 0xcc; memcpy(out + at + 1, b + i * PIECE, some); m = some + 1; }
            at += m;
        }
        table[many] = at;
        printf("kind %d: %zu of %zu bytes\n", kind, at, size);
        if (setxattr(a[2], "com.apple.ResourceFork", out, at, 0, SHOW)) { perror("setxattr rsrc"); return 1; }
        if (setxattr(a[2], "com.apple.decmpfs", head, 16, 0, SHOW)) { perror("setxattr"); return 1; }
    }
    if (ftruncate(f, 0)) perror("ftruncate");
    if (fchflags(f, s.st_flags | UF_COMPRESSED)) { perror("fchflags"); return 1; }
    return close(f);
}
