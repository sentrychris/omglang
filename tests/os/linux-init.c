/* The first program of a machine that runs one other and is switched off (beside-linux.sh), on
 * Linux and on OMG OS. /cmd has the name of the program, and "user" behind it when it is to
 * run as CI's machines start the tests: as user 1001, with the settings of Ubuntu 26.04. */
#define _GNU_SOURCE
#include <fcntl.h>
#include <grp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static void write_to(const char *path, const char *text) {
    int f = open(path, O_WRONLY);
    if (f < 0 || write(f, text, strlen(text)) < 0) perror(path);
    if (f >= 0) close(f);
}

int main(void) {
    if (getpid() != 1) return 1;
    if (access("/proc/self", F_OK) != 0) {
        mount("proc", "/proc", "proc", 0, 0);
        mount("sysfs", "/sys", "sysfs", 0, 0);
        mount("dev", "/dev", "devtmpfs", 0, 0);
        mkdir("/dev/shm", 01777);
        mount("shm", "/dev/shm", "tmpfs", 0, 0);
        mkdir("/dev/mqueue", 01777);
        mount("mqueue", "/dev/mqueue", "mqueue", 0, 0);
        mkdir("/dev/pts", 0755);
        mount("devpts", "/dev/pts", "devpts", 0, "ptmxmode=0666,mode=0620,gid=5");
        mount("tmp", "/tmp", "tmpfs", 0, 0);
        if (symlink("/proc/self/fd", "/dev/fd") != 0) perror("/dev/fd");
    } else {
        mkdir("/dev/shm", 01777);
    }
    setenv("PATH", "/usr/bin:/bin", 1);
    setenv("HOME", "/tmp", 1);
    setenv("TERM", "dumb", 1);

    char cmd[256] = "";
    int f = open("/cmd", O_RDONLY);
    if (f < 0 || read(f, cmd, sizeof cmd - 1) <= 0) return 1;
    close(f);
    char *name = strtok(cmd, " \n"), *how = strtok(0, " \n");
    mkdir("/tmp", 0777);
    mkdir("/tmp/here", 0777);
    if (how) {
        write_to("/proc/sys/kernel/yama/ptrace_scope", "1\n");
        if (chown("/tmp/here", 1001, 1001) != 0) perror("chown");
    }
    if (chdir("/tmp/here") != 0) perror("/tmp/here");
    pid_t p = fork();
    if (p == 0) {
        setsid();
        if (how) {
            write_to("/proc/self/oom_score_adj", "500");
            if (setgroups(0, 0) != 0 || setgid(1001) != 0 || setuid(1001) != 0) perror("user");
        }
        execl(name, name, (char *)0);
        perror(name);
        _exit(127);
    }
    int st = 0;
    pid_t r;
    while ((r = wait(&st)) != p && r > 0) {}
    printf("\nended with %d\n", WIFEXITED(st) ? WEXITSTATUS(st) : 256 + WTERMSIG(st));
    fflush(stdout);
    sync();
    sleep(1);
    reboot(RB_POWER_OFF);
    for (;;) pause();
}
