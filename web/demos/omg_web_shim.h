/* Put in front of a program that `omg --emit-c` wrote, for Emscripten: the
 * two things omg_rt.h asks of a Unix that a web page does not have. */
#ifndef OMG_WEB_SHIM_H
#define OMG_WEB_SHIM_H
#include <errno.h>
#include <time.h>
#include <sys/types.h>
#include <emscripten.h>

static inline int getpeereid(int fd, uid_t *u, gid_t *g) {
    (void)fd; (void)u; (void)g;
    errno = ENOSYS;
    return -1;
}

/* A page cannot stop and wait: sleeping hands the thread back to the browser,
 * which delivers keys and draws, and then the program goes on (Asyncify). */
static int omg_web_rested;      /* the program has slept since its last picture */
static inline int omg_web_nanosleep(const struct timespec *want, struct timespec *left) {
    if (left) { left->tv_sec = 0; left->tv_nsec = 0; }
    omg_web_rested = 1;
    emscripten_sleep((unsigned)(want->tv_sec * 1000 + want->tv_nsec / 1000000));
    return 0;
}
#define nanosleep omg_web_nanosleep
#endif
