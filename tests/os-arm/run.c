/* run.c: the first program of tests/os-arm.sh. It runs all others that are in
 * /t, by their names, and says how each ended. */
#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static int by_name(const void *a, const void *b) { return strcmp(*(char **)a, *(char **)b); }

int main(void) {
    char *names[100], path[300];
    int n = 0, how;
    DIR *d = opendir("/t");
    for (struct dirent *e; d && (e = readdir(d)) && n < 100;)
        if (e->d_name[0] != '.') names[n++] = strdup(e->d_name);
    qsort(names, n, sizeof *names, by_name);
    for (int i = 0; i < n; i++) {
        /* 03-uepoll: that is /t/03-uepoll, and runs in /tmp/03-uepoll. */
        printf("=== %s\n", names[i]);
        fflush(stdout);
        pid_t p = fork();
        if (p == 0) {
            snprintf(path, sizeof path, "/tmp/%s", names[i]);
            if (mkdir(path, 0755) != 0 || chdir(path) != 0) _exit(126);
            snprintf(path, sizeof path, "/t/%s", names[i]);
            execl(path, path, (char *)0);
            _exit(127);
        }
        if (p < 0 || waitpid(p, &how, 0) != p) how = -1;
        printf("=== %s ended with %d\n", names[i], how);
        fflush(stdout);
    }
    puts("=== all done");
    fflush(stdout);
    for (;;) pause();
}
