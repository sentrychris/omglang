/* How many instructions each proc of the kernel runs for one request. The time that something
 * takes varies by a tenth from run to run, and by more on a busy computer; this does not.
 *
 *     gcc -shared -fPIC -O2 -o instructions.so tests/os/instructions.c
 *     qemu-system-x86_64 ... -plugin $PWD/instructions.so,out=$PWD/count
 *
 * is a plugin for QEMU. It counts how often each block of code has run. When a file count.go
 * appears, it writes what it has to count.1, the next time to count.2, and removes count.go. So:
 * touch count.go when the work begins and again when it is done, and then
 *
 *     python3 tests/os/instructions.py omg IMAGE count.1 count.2 REQUESTS 30
 *     python3 tests/os/instructions.py linux KALLSYMS count.1 count.2 REQUESTS 30
 *
 * shows the 30 procs with the most, for each of so many requests. IMAGE is the disk that was
 * started, KALLSYMS a copy of Linux's /proc/kallsyms (started with nokaslr). Use one core. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <pthread.h>
#include <unistd.h>
#include <stdbool.h>
typedef uint64_t qemu_plugin_id_t;
typedef struct { const char *target_name; struct { int min, cur; } version; bool system_emulation; union { struct { int smp_vcpus, max_vcpus; } system; }; } qemu_info_t;
struct qemu_plugin_tb;
extern void qemu_plugin_register_vcpu_tb_trans_cb(qemu_plugin_id_t, void (*)(qemu_plugin_id_t, struct qemu_plugin_tb *));
extern void qemu_plugin_register_vcpu_tb_exec_inline(struct qemu_plugin_tb *, int, void *, uint64_t);
extern size_t qemu_plugin_tb_n_insns(const struct qemu_plugin_tb *);
extern uint64_t qemu_plugin_tb_vaddr(const struct qemu_plugin_tb *);
__attribute__((visibility("default"))) int qemu_plugin_version = 1;
#define N (1u << 20)
static struct row { uint64_t at, n, runs; } *rows;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static char out[900];
static void translated(qemu_plugin_id_t id, struct qemu_plugin_tb *tb) {
    uint64_t at = qemu_plugin_tb_vaddr(tb), n = qemu_plugin_tb_n_insns(tb);
    uint64_t h = (at * 0x9E3779B97F4A7C15ull ^ n * 0xD6E8FEB86659FD93ull) >> 44;
    pthread_mutex_lock(&lock);
    while (rows[h].n && (rows[h].at != at || rows[h].n != n)) h = (h + 1) & (N - 1);
    rows[h].at = at; rows[h].n = n;
    pthread_mutex_unlock(&lock);
    qemu_plugin_register_vcpu_tb_exec_inline(tb, 0, &rows[h].runs, 1);
}
static void *watch(void *x) {
    char go[1000], to[1000]; int k = 0;
    snprintf(go, sizeof go, "%s.go", out);
    for (;;) {
        usleep(20000);
        if (access(go, F_OK)) continue;
        snprintf(to, sizeof to, "%s.%d", out, ++k);
        FILE *f = fopen(to, "w");
        for (unsigned i = 0; i < N; i++) if (rows[i].runs) fprintf(f, "%lx %lu %lu\n", rows[i].at, rows[i].n, rows[i].runs);
        fclose(f); unlink(go);
    }
    return 0;
}
__attribute__((visibility("default"))) int qemu_plugin_install(qemu_plugin_id_t id, const qemu_info_t *info, int argc, char **argv) {
    rows = calloc(N, sizeof *rows);
    for (int i = 0; i < argc; i++) if (!strncmp(argv[i], "out=", 4)) snprintf(out, sizeof out, "%s", argv[i] + 4);
    pthread_t t; pthread_create(&t, 0, watch, 0);
    qemu_plugin_register_vcpu_tb_trans_cb(id, translated);
    return 0;
}
