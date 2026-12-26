#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define EX __attribute__((visibility("default")))
typedef uint64_t qemu_plugin_id_t;
struct qemu_plugin_tb; struct qemu_info;
EX int qemu_plugin_version = 1;
typedef void (*tb_cb)(qemu_plugin_id_t, struct qemu_plugin_tb *);
typedef void (*ud_cb)(qemu_plugin_id_t, void *);
enum op { ADD_U64 };
void qemu_plugin_register_vcpu_tb_trans_cb(qemu_plugin_id_t, tb_cb);
void qemu_plugin_register_vcpu_tb_exec_inline(struct qemu_plugin_tb *, enum op, void *, uint64_t);
size_t qemu_plugin_tb_n_insns(const struct qemu_plugin_tb *);
uint64_t qemu_plugin_tb_vaddr(const struct qemu_plugin_tb *);
void qemu_plugin_register_atexit_cb(qemu_plugin_id_t, ud_cb, void *);
typedef struct T { struct T *next; uint64_t pc, n, cnt; } T;
static T *all;
static void tr(qemu_plugin_id_t id, struct qemu_plugin_tb *tb) {
    uint64_t pc = qemu_plugin_tb_vaddr(tb), n = qemu_plugin_tb_n_insns(tb);
    T *t = calloc(1, sizeof *t); t->pc = pc; t->n = n; t->next = all; all = t;
    qemu_plugin_register_vcpu_tb_exec_inline(tb, ADD_U64, &t->cnt, 1);
}
static const char *out;
static void fin(qemu_plugin_id_t id, void *p) {
    FILE *f = fopen(out, "w"); 
    for (T *t = all; t; t = t->next) if (t->cnt) fprintf(f, "%lx %lu %lu\n", t->pc, t->n, t->cnt);
    fclose(f);
}
EX int qemu_plugin_install(qemu_plugin_id_t id, const struct qemu_info *info, int argc, char **argv) {
    out = strdup(argc ? strchr(argv[0], '=') + 1 : "/tmp/w/qp/out");
    qemu_plugin_register_vcpu_tb_trans_cb(id, tr);
    qemu_plugin_register_atexit_cb(id, fin, NULL);
    return 0;
}
