/*
 * usb.c: a stick and a keyboard on USB (tests/os-arm.sh)
 *
 * Says "ready: ..." when the suite has to do something at QEMU's monitor: plug the stick
 * in, press keys, pull it out in the middle of being read, plug it in once more. The
 * stick is called STICK and has a file big.bin with BIG bytes of byte_at().
 */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define BIG 3000000
#define NEW 2000000
#define AT "/media/STICK"

static unsigned char byte_at(long k) { return (unsigned char)(k * 7 + k / 251); }

/* Whether the stick is `there` within twenty seconds. */
static int waits(int there) {
    struct stat st;
    for (int i = 0; i < 400; i++) {
        if ((stat(AT "/big.bin", &st) == 0) == there) return 1;
        usleep(50000);
    }
    return 0;
}

/* How many bytes are right from the start on. */
static long right(const char *path) {
    static unsigned char b[70000];
    long n = 0, got;
    int fd = open(path, O_RDONLY);
    while (fd >= 0 && (got = read(fd, b, sizeof b)) > 0) {
        for (long i = 0; i < got; i++, n++)
            if (b[i] != byte_at(n)) { close(fd); return n; }
    }
    if (fd >= 0) close(fd);
    return n;
}

static int writes(const char *path) {
    static unsigned char b[NEW];
    for (long i = 0; i < NEW; i++) b[i] = byte_at(i);
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    int ok = fd >= 0 && write(fd, b, NEW) == NEW && fsync(fd) == 0;
    return fd >= 0 && close(fd) == 0 && ok;
}

static void keys(void) {
    struct input_event e;
    int fd = open("/dev/input/event0", O_RDONLY | O_NONBLOCK), n = 0;
    struct pollfd p = { .fd = fd, .events = POLLIN };
    printf("ready: keys\n");
    while (n < 6 && poll(&p, 1, 20000) > 0)
        while (n < 6 && read(fd, &e, sizeof e) == sizeof e)
            if (e.type == EV_KEY && e.value != 2) { printf("key %d %s\n", e.code, e.value ? "down" : "up"); n++; }
    close(fd);
}

int main(void) {
    setvbuf(stdout, NULL, _IOLBF, 0);
    struct stat st;
    printf("no stick at first: %d\n", stat(AT, &st) != 0);
    keys();
    printf("ready: plug\n");
    printf("the stick is there: %d\n", waits(1));
    printf("read: %ld\n", right(AT "/big.bin"));
    printf("written: %d\n", writes(AT "/new.bin"));
    printf("read again: %ld\n", right(AT "/new.bin"));

    /* Pulled out while a file is open. */
    char b[512];
    int fd = open(AT "/big.bin", O_RDONLY);
    printf("open: %d\n", read(fd, b, sizeof b) == sizeof b);
    printf("ready: pull\n");
    printf("the stick is gone: %d\n", waits(0));
    printf("reading on fails: %d\n", lseek(fd, BIG / 2, SEEK_SET) >= 0 && read(fd, b, sizeof b) <= 0);
    close(fd);
    printf("ready: plug\n");
    printf("the stick is back: %d\n", waits(1));
    printf("what was written is there: %ld\n", right(AT "/new.bin"));
    printf("=== all done\n");
    sleep(1);
    return 0;
}
