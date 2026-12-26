/* omg_bare_measure.h: what the same work costs on this machine with this kernel.
 *
 * Two systems can start on the handheld, and nobody who works on them has one.
 * When the card has a file omgos/measure-linux or omgos/measure-own, the system
 * of that name measures itself before its menu comes, about four seconds, writes
 * the result into its log and removes the file. */
#ifndef OMG_BARE_MEASURE_H
#define OMG_BARE_MEASURE_H

#include <sys/syscall.h>

/* Follows a chain through `bytes` of memory where each step waits for the one
 * before: a tenth of a nanosecond for each. It goes to every page once before it
 * comes to one again. */
static int64_t bare_chase(uint8_t *at, size_t bytes, int steps) {
    enum { PAGE = 4096, LINE = 64 };
    size_t pages = bytes / PAGE, lines = PAGE / LINE;
    static uint32_t order[16384];
    uint32_t dice = 12345;
    for (size_t i = 0; i < pages; i++) order[i] = (uint32_t)i;
    for (size_t i = pages - 1; i > 0; i--) {
        dice = dice * 1103515245u + 12345u;
        size_t j = (dice >> 8) % (i + 1);
        uint32_t t = order[i]; order[i] = order[j]; order[j] = t;
    }
    uint32_t first = order[0] * PAGE, last = first;
    for (size_t k = 0; k < lines; k++)
        for (size_t i = 0; i < pages; i++) {
            uint32_t here = order[i] * PAGE + (uint32_t)((k * 7 + order[i]) % lines) * LINE;
            if (!k && !i) first = here; else memcpy(at + last, &here, 4);
            last = here;
        }
    memcpy(at + last, &first, 4);
    uint32_t p = first;
    for (int i = 0; i < steps / 4; i++) p = *(volatile uint32_t *)(at + p);
    int64_t begin = bare_us();
    for (int i = 0; i < steps; i++) p = *(volatile uint32_t *)(at + p);
    int64_t took = bare_us() - begin;
    return took * 10000 / steps + (p == 1);
}

static void *bare_pong(void *ends) {
    int *fd = (int *)ends;
    char c;
    while (read(fd[0], &c, 1) == 1 && c) if (write(fd[1], &c, 1) != 1) break;
    return NULL;
}

static void bare_measure_machine(void) {
    size_t most = 16 << 20;
    int64_t begin = bare_us();
    uint8_t *m = (uint8_t *)mmap(NULL, most, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (m == MAP_FAILED) return;
    for (size_t i = 0; i < most; i += 4096) m[i] = 1;
    int64_t touched = bare_us();
    bare_say("measured: %lld ns for each new page", (long long)((touched - begin) * 1000 / (int64_t)(most / 4096)));

    volatile uint32_t sum = 1;
    begin = bare_us();
    for (int i = 0; i < 10000000; i++) sum = sum * 3 + 1;
    bare_say("measured: %lld us for ten million steps in the processor", (long long)(bare_us() - begin));

    static const int sizes[] = { 16, 128, 384, 1024, 4096, 16384 };
    for (size_t i = 0; i < sizeof sizes / sizeof sizes[0]; i++) {
        int64_t t = bare_chase(m, (size_t)sizes[i] << 10, 400000);
        bare_say("measured: %lld.%lld ns for a look into %d KiB of memory", (long long)t / 10, (long long)t % 10, sizes[i]);
    }

    int64_t copied = bare_us();
    for (int i = 0; i < 40; i++) memcpy(m + (i % 4) * 1228800, m + 8000000, 1228800);
    copied = bare_us() - copied;
    bare_say("measured: %lld us to copy a picture of 1228800 bytes", (long long)copied / 40);
    munmap(m, most);

    begin = bare_us();
    for (int i = 0; i < 20000; i++) syscall(SYS_getppid);
    bare_say("measured: %lld ns for a call of the system", (long long)(bare_us() - begin) / 20);

    begin = bare_us();
    for (int i = 0; i < 100; i++) usleep(1000);
    bare_say("measured: %lld us for a sleep of 1000 us", (long long)(bare_us() - begin) / 100);

    int there[2], back[2], ends[2];
    pthread_t other;
    if (pipe(there) == 0 && pipe(back) == 0) {
        ends[0] = there[0];
        ends[1] = back[1];
        if (pthread_create(&other, NULL, bare_pong, ends) == 0) {
            char c = 1;
            begin = bare_us();
            for (int i = 0; i < 2000; i++) if (write(there[1], &c, 1) != 1 || read(back[0], &c, 1) != 1) break;
            bare_say("measured: %lld ns to another thread and back", (long long)(bare_us() - begin) / 2);
            c = 0;
            if (write(there[1], &c, 1) == 1) pthread_join(other, NULL);
        }
        for (int i = 0; i < 2; i++) { close(there[i]); close(back[i]); }
    }
}

static void bare_measure(const char *program) {
    const char *mark = BARE_CARD "/omgos/measure-" BARE_NAME;
    if (access(mark, F_OK) != 0) return;
    unlink(mark);                       /* whatever happens, only once */
    sync();
    bare_say("measuring this system, a few seconds");
    bare_measure_machine();
    pid_t child = fork();
    if (child == 0) {
        char *with[] = { (char *)program, (char *)"--measure", NULL };
        execv(program, with);
        _exit(1);
    }
    int status = 0;
    if (child > 0) waitpid(child, &status, 0);
    sync();
}

#endif
