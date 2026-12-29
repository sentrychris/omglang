// hln OLD NEW: link(2), also for a directory, as Time Machine does it on HFS+
#include <stdio.h>
#include <unistd.h>
int main(int n, char **a) { if (link(a[1], a[2])) { perror(a[2]); return 1; } return 0; }
