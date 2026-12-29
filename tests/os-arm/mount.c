/* mount.c: the first program of a Linux in tests/os-arm/record.sh. It makes the
 * directories that OMG OS has by itself, and goes on as run.c. */
#include <fcntl.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <unistd.h>

int main(void) {
    mkdir("/proc", 0755);
    mkdir("/tmp", 01777);
    mount("proc", "/proc", "proc", 0, 0);
    mount("tmp", "/tmp", "tmpfs", 0, 0);
    int c = open("/dev/console", O_RDWR);
    for (int i = 0; i < 3; i++) dup2(c, i);
    execl("/run", "/run", (char *)0);
    return 1;
}
