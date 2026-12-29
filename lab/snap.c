#include <stdio.h>
#include <fcntl.h>
#include <sys/attr.h>
#include <sys/snapshot.h>
int main(int n, char **a) { int d = open(a[1], O_RDONLY); if (d < 0 || fs_snapshot_create(d, a[2], 0)) { perror(a[2]); return 1; } printf("made %s\n", a[2]); return 0; }
