/* A disk that takes long to write everything out, as those of CI's machines do now and then.
 *
 *     cc -shared -fPIC -o slow-flush.so tests/os/slow-flush.c
 *     LD_PRELOAD=$PWD/slow-flush.so SLOW_ON=/tmp/slow SLOW_MS=3000 tests/run.sh os-boot
 *
 * As long as the file SLOW_ON is there, each flush that QEMU asks for takes SLOW_MS longer. */
#define _GNU_SOURCE
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>

static void wait_first(void) {
    const char *on = getenv("SLOW_ON"), *ms = getenv("SLOW_MS");
    struct stat s;
    if (on && ms && stat(on, &s) == 0) usleep(atoi(ms) * 1000);
}

int fdatasync(int fd) {
    wait_first();
    return syscall(SYS_fdatasync, fd);
}

int fsync(int fd) {
    wait_first();
    return syscall(SYS_fsync, fd);
}
