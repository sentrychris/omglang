/* tests/os-arm/cores.c
 *
 * What programs leave behind that end by a signal, on 64-bit ARM: the registers of
 * their threads and the other notes of the ELF file. It says what it finds, and
 * tests/os-arm.sh compares that with what Linux for ARM has said (cores.expected).
 */
#define _GNU_SOURCE
#include <elf.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#include <pthread.h>
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/prctl.h>
#include <sys/procfs.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/user.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

/* All registers have a value that can be told apart, and then it writes to 0x18. */
void falls(void);
extern char falls_at[], nap_at[], nap_end[];
asm(".globl falls\n.globl falls_at\n"
    "falls:\n"
    ".irp r,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30\n mov x\\r, #(0x100 + \\r)\n .endr\n"
    ".irp r,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31\n movi v\\r\\().16b, #(\\r + 1)\n .endr\n"
    "            mov x9, #0x18\n mov x10, #0x3000000\n msr fpcr, x10\n cmp x9, x9\n"
    "falls_at:   str x11, [x9]\n ret\n");

/* It sleeps with registers that can be told apart. */
long nap(struct timespec *t);
asm(".globl nap\n.globl nap_at\n.globl nap_end\n"
    "nap:        mov x1, #0\n mov x3, #33\n mov x7, #77\n mov x8, #101\n"
    "nap_at:     svc #0\nnap_end:    ret\n");

static char *marked;
static volatile int ready;

static void seccomp(unsigned what) {
    struct sock_filter f[] = {
        BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, nr)),
        BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, SYS_nanosleep, 0, 1),
        BPF_STMT(BPF_RET | BPF_K, what), BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
    };
    struct sock_fprog p = { 4, f };
    prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0);
    if (syscall(SYS_seccomp, SECCOMP_SET_MODE_FILTER, 0, &p) != 0) _exit(9);
}

static struct timespec day = { 86400, 0 };

static void *second(void *x) {
    (void)x;
    ready = 1;
    nap(&day);
    return 0;
}

static void segv(void) { falls(); }
static void quit(void) { nap(&day); }
static void trapped(void) { seccomp(SECCOMP_RET_TRAP | 5); nap(&day); }
static void killed(void) { seccomp(SECCOMP_RET_KILL_PROCESS); nap(&day); }
static void step(void) { asm("mov x0, #5\n brk #7"); }
static void two(void) {
    pthread_t t;
    pthread_create(&t, 0, second, 0);
    while (!ready) usleep(1000);
    usleep(200000);
    falls();
}

static const char *place(uint64_t at) {
    static char out[40];
    if (at == (uint64_t)falls_at) return "falls_at";
    if (at == (uint64_t)nap_at) return "nap_at";
    if (at == (uint64_t)nap_end) return "nap_end";
    sprintf(out, "elsewhere");
    return out;
}

static void status(const struct elf_prstatus *s, pid_t child) {
    const struct user_regs_struct *r = (const void *)&s->pr_reg;
    printf("  thread %s, signal %d, info %d %d %d, parent right %d, fp %d\n", s->pr_pid == child ? "first" : "another", s->pr_cursig,
        s->pr_info.si_signo, s->pr_info.si_code, s->pr_info.si_errno, s->pr_ppid == getpid(), s->pr_fpvalid);
    printf("    pc %s, pstate %#llx, sp right %d\n", place(r->pc), (long long)r->pstate & 0xF0000000, r->sp >> 32 != 0 && r->sp % 16 == 0);
    if (r->pc == (uint64_t)falls_at) {
        int right = 0;
        for (int i = 0; i < 31; i++) right += r->regs[i] == (i == 9 ? 0x18 : i == 10 ? 0x3000000 : 0x100 + i);
        printf("    %d of 31 registers\n", right);
    }
    if (r->pc == (uint64_t)nap_at || r->pc == (uint64_t)nap_end)
        printf("    x0 is the time %d, x1 %lld, x3 %lld, x7 %lld, x8 %lld\n", r->regs[0] == (uint64_t)&day, (long long)r->regs[1],
            (long long)r->regs[3], (long long)r->regs[7], (long long)r->regs[8]);
}

static void notes(const char *at, const char *end, pid_t child) {
    while (at < end) {
        const Elf64_Nhdr *n = (const void *)at;
        const char *name = at + sizeof *n, *data = name + (n->n_namesz + 3) / 4 * 4;
        at = data + (n->n_descsz + 3) / 4 * 4;
        const uint32_t *words = (const void *)data;
        printf(" note %s %#x", name, n->n_type);
        if (n->n_type != NT_FILE && n->n_type != NT_AUXV) printf(", %d bytes", n->n_descsz);
        printf("\n");
        if (n->n_type == NT_PRSTATUS) status((const void *)data, child);
        if (n->n_type == NT_PRPSINFO) {
            const struct elf_prpsinfo *p = (const void *)data;
            printf("  %s, state %d %c, zombie %d, user %d, right %d\n", p->pr_fname, p->pr_state, p->pr_sname, p->pr_zomb, p->pr_uid, p->pr_pid == child && p->pr_ppid == getpid());
        }
        if (n->n_type == NT_SIGINFO) {
            const siginfo_t *i = (const void *)data;
            printf("  signal %d, code %d, errno %d", i->si_signo, i->si_code, i->si_errno);
            if (i->si_signo == SIGSEGV) printf(", at %p", i->si_addr);
            if (i->si_signo == SIGTRAP) printf(", at the brk %d", i->si_addr != 0);
            if (i->si_signo == SIGSYS) printf(", call %d, arch %#x, at %s", i->si_syscall, i->si_arch, place((uint64_t)i->si_call_addr));
            printf("\n");
        }
        if (n->n_type == NT_AUXV) {
            const Elf64_auxv_t *a = (const void *)data;
            long long page = 0, can = 0;
            for (; a->a_type != AT_NULL; a++) {
                if (a->a_type == AT_PAGESZ) page = a->a_un.a_val;
                if (a->a_type == AT_HWCAP) can = a->a_un.a_val & 3;
            }
            printf("  pages of %lld, floating point and vectors %lld\n", page, can);
        }
        if (n->n_type == NT_FPREGSET) {
            const struct user_fpsimd_struct *f = (const void *)data;
            int right = 0;
            for (int i = 0; i < 32; i++) right += (uint8_t)f->vregs[i] == i + 1 && (uint8_t)(f->vregs[i] >> 120) == i + 1;
            printf("  %d of 32 as falls has set them, fpcr %#x\n", right, f->fpcr);
        }
        if (n->n_type == NT_ARM_TLS) printf("  there is one: %d\n", *(const uint64_t *)data != 0);
        if (n->n_type == NT_ARM_SYSTEM_CALL) printf("  %d\n", (int)words[0]);
        if (n->n_type == NT_ARM_HW_BREAK || n->n_type == NT_ARM_HW_WATCH) printf("  %d of them, none used %d\n", words[0] & 255, words[2] == 0 && words[4] == 0);
    }
}

static void look(pid_t child) {
    char name[60];
    sprintf(name, "core.%d", child);
    int fd = open(name, O_RDONLY);
    struct stat st;
    if (fd < 0 || fstat(fd, &st) != 0) { printf(" no core file\n"); return; }
    char *all = mmap(0, st.st_size, PROT_READ, MAP_PRIVATE, fd, 0);
    Elf64_Ehdr *e = (void *)all;
    printf(" file: %d bits, kind %d, machine %d, flags %d\n", e->e_ident[EI_CLASS] * 32, e->e_type, e->e_machine, e->e_flags);
    Elf64_Phdr *p = (void *)(all + e->e_phoff);
    int found = 0, code = 0;
    for (int i = 0; i < e->e_phnum; i++) {
        if (p[i].p_type == PT_NOTE) notes(all + p[i].p_offset, all + p[i].p_offset + p[i].p_filesz, child);
        if (p[i].p_type != PT_LOAD) continue;
        if (p[i].p_vaddr <= (uint64_t)marked && (uint64_t)marked + 8192 <= p[i].p_vaddr + p[i].p_filesz)
            found = strcmp(all + p[i].p_offset + ((uint64_t)marked - p[i].p_vaddr) + 4096, "this was here") == 0;
        if (p[i].p_vaddr <= (uint64_t)falls_at && (uint64_t)falls_at < p[i].p_vaddr + p[i].p_memsz) code = p[i].p_flags;
    }
    printf(" its memory: %d, its program has rights %d\n", found, code);
    close(fd);
    unlink(name);
}

static void ends(const char *name, void (*what)(void), int kill_with) {
    printf("%s\n", name);
    fflush(stdout);
    pid_t child = fork();
    if (child == 0) { what(); _exit(0); }
    if (kill_with) { usleep(300000); kill(child, kill_with); }
    int how;
    waitpid(child, &how, 0);
    printf(" ended by signal %d, core file %d\n", WTERMSIG(how), WCOREDUMP(how) != 0);
    look(child);
}

int main(void) {
    setvbuf(stdout, 0, _IOLBF, 0);
    int fd = open("/proc/sys/kernel/core_pattern", O_WRONLY);
    if (fd < 0 || write(fd, "core.%p", 7) != 7) printf("cannot say where core files go\n");
    close(fd);
    struct rlimit all = { RLIM_INFINITY, RLIM_INFINITY };
    setrlimit(RLIMIT_CORE, &all);
    marked = mmap(0, 8192, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    strcpy(marked + 4096, "this was here");
    ends("writes where nothing is", segv, 0);
    ends("a breakpoint", step, 0);
    ends("asleep in a call", quit, SIGQUIT);
    ends("two threads", two, 0);
    ends("a filter sends a signal", trapped, 0);
    ends("a filter ends it", killed, 0);
    printf("the end\n");
    return 0;
}
