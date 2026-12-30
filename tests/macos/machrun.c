/* A stand-in for macOS, to run its programs on Linux: machrun FILE ARGV0 [ARGUMENTS]
 *
 * It loads a program that `omg --build --target macos-arm64` (on x86-64 macos-x64) has
 * written, as dyld would, at another place than the file names, and has the functions of libSystem
 * that such a program calls, with the numbers and layouts of macOS (mac_const.h).
 * They do their work with those of the C library here. For 64-bit ARM, elsewhere
 * in qemu-aarch64, and for x86-64. tests/macos.sh uses it.
 *
 * It is stricter than macOS where that finds mistakes: a flag or an option that no
 * program of ours uses ends it with 99 and a message, as does a function that it
 * does not have, and what C leaves undefined in a register is rubbish. What it
 * cannot show is whether macOS likes the file: its signature is only looked at by
 * macOS itself.
 *
 * MACHRUN_SLIDE=0x40000000 loads the program that far from where the file wants
 * it, for a debugger. */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stdarg.h>
#include <errno.h>
#include <unistd.h>
#include <fcntl.h>
#include <dirent.h>
#include <signal.h>
#include <termios.h>
#include <poll.h>
#include <sys/epoll.h>
#include <time.h>
#include <netdb.h>
#include <dlfcn.h>
#include <pty.h>
#include <net/if.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/statfs.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <sys/ioctl.h>
#include <sys/file.h>
#include <sys/wait.h>
#include <sys/time.h>
#include <sys/resource.h>
#include <sys/random.h>
#include <sys/shm.h>
#include <ucontext.h>
#include <grp.h>
#include <pthread.h>
#include <sys/eventfd.h>
#include "mac_const.h"

typedef long L;
#define A L a, L b, L c, L d, L e, L f, L g, L h, L on_stack
#define FN(name) static L m_##name(A)
/* An argument behind the named ones: on the stack on Apple's processors, in the next
 * register on Intel's. */
#ifdef __x86_64__
#define MORE(reg) (reg)
#else
#define MORE(reg) on_stack
#endif
#define USED (void)a,(void)b,(void)c,(void)d,(void)e,(void)f,(void)g,(void)h,(void)on_stack

static __thread int mac_errno;
static char *program;
static size_t stack_size;

__attribute__((noreturn)) static void stop(const char *fmt, ...) {
    va_list ap; va_start(ap, fmt);
    char text[400];
    int n = snprintf(text, sizeof text, "machrun: ");
    n += vsnprintf(text + n, sizeof text - n - 1, fmt, ap);
    text[n++] = '\n'; if (write(2, text, n)) {}
    _exit(99);
}

static const struct { int l, m;
} errs[] = {
#define E(x) { x, M_##x },
    E(EPERM) E(ENOENT) E(ESRCH) E(EINTR) E(EIO) E(ENXIO) E(E2BIG) E(ENOEXEC) E(EBADF) E(ECHILD) E(EAGAIN) E(ENOMEM)
        E(EACCES) E(EFAULT) E(ENOTBLK) E(EBUSY) E(EEXIST) E(EXDEV) E(ENODEV) E(ENOTDIR) E(EISDIR) E(EINVAL) E(ENFILE)
            E(EMFILE) E(ENOTTY) E(ETXTBSY) E(EFBIG) E(ENOSPC) E(ESPIPE) E(EROFS) E(EMLINK) E(EPIPE) E(EDOM) E(ERANGE)
                E(EDEADLK) E(ENAMETOOLONG) E(ENOLCK) E(ENOSYS) E(ENOTEMPTY) E(ELOOP) E(EOVERFLOW) E(EILSEQ)
                    E(ENOTSOCK) E(EDESTADDRREQ) E(EMSGSIZE) E(EPROTOTYPE) E(ENOPROTOOPT) E(EPROTONOSUPPORT)
                        E(ESOCKTNOSUPPORT) E(ENOTSUP) E(EPFNOSUPPORT) E(EAFNOSUPPORT) E(EADDRINUSE) E(EADDRNOTAVAIL)
                            E(ENETDOWN) E(ENETUNREACH) E(ENETRESET) E(ECONNABORTED) E(ECONNRESET) E(ENOBUFS)
                                E(EISCONN) E(ENOTCONN) E(ESHUTDOWN) E(ETIMEDOUT) E(ECONNREFUSED) E(EHOSTDOWN)
                                    E(EHOSTUNREACH) E(EALREADY) E(EINPROGRESS) E(ESTALE) E(EDQUOT) E(ECANCELED)
#undef E
};
static int err_to_mac(int e) {
    for (size_t i = 0; i < sizeof errs / sizeof *errs; i++) if (errs[i].l == e) return errs[i].m;
    return 200 + e;
}
static int err_to_linux(int e) {
    for (size_t i = 0; i < sizeof errs / sizeof *errs; i++) if (errs[i].m == e) return errs[i].l;
    return e;
}
/* An int function leaves rubbish in the upper half of the register, as it may. */
static L ret(L r) {
    if (r == -1) mac_errno = err_to_mac(errno);
    return (L)((uint64_t)(uint32_t)r | 0x5A5A5A5A00000000ull);
}
static L retl(L r) { if (r == -1) mac_errno = err_to_mac(errno); return r; }

static const struct { int l, m;
} sigs[] = {
#define S(x) { SIG##x, M_SIG##x },
    S(HUP) S(INT) S(QUIT) S(ILL) S(TRAP) S(ABRT) S(BUS) S(FPE) S(KILL) S(USR1) S(SEGV) S(USR2) S(PIPE) S(ALRM) S(TERM)
        S(CHLD) S(CONT) S(STOP) S(TSTP) S(TTIN) S(TTOU) S(URG) S(XCPU) S(XFSZ) S(VTALRM) S(PROF) S(WINCH) S(IO) S(SYS)
#undef S
};
static int sig_to_mac(int s) {
    for (size_t i = 0; i < sizeof sigs / sizeof *sigs; i++)
        if (sigs[i].l == s) return sigs[i].m;
    return s == 0 ? 0 : 99;
}
static int sig_to_linux(int s) {
    for (size_t i = 0; i < sizeof sigs / sizeof *sigs; i++)
        if (sigs[i].m == s) return sigs[i].l;
    return s == 0 ? 0 : -1;
}

FN(__error) { USED; return (L)&mac_errno; }
FN(pthread_self) { USED; return 0x7000; }
FN(pthread_get_stacksize_np) { USED; if (a != 0x7000) stop("pthread_get_stacksize_np(%lx)", a); return (L)stack_size; }
FN(strerror) { USED; return (L)strerror(err_to_linux((int)a)); }

/* --- memory --- */
FN(mmap) {
    USED;
    L how = d & (M_MAP_PRIVATE | M_MAP_SHARED);
    if ((d & ~(how | M_MAP_ANONYMOUS | M_MAP_FIXED)) || !(d & M_MAP_ANONYMOUS) || (how != M_MAP_PRIVATE && how != M_MAP_SHARED) || (int)e != -1) stop("mmap flags %lx fd %ld", d, e);
    void *p = mmap((void *)a, b, c, (how == M_MAP_SHARED ? MAP_SHARED : MAP_PRIVATE) | MAP_ANONYMOUS | (d & M_MAP_FIXED ? MAP_FIXED : 0), -1, 0);
    return p == MAP_FAILED ? retl(-1) : (L)p;
}
FN(munmap) { USED; return ret(munmap((void *)a, b)); }
FN(mprotect) { USED; if ((c & 6) == 6) return ret((errno = EACCES, -1)); return ret(mprotect((void *)a, b, c)); }
FN(sys_icache_invalidate) { USED; __builtin___clear_cache((char *)a, (char *)a + b); return 0x1234; }

/* --- files --- */
static int oflags(L m) {
    int l = m & 3;
    m &= ~3L;
#define O(x) if (m & M_##x) { l |= x; m &= ~M_##x; }
    O(O_CREAT) O(O_EXCL) O(O_NOCTTY) O(O_TRUNC) O(O_APPEND) O(O_NONBLOCK) O(O_DIRECTORY) O(O_NOFOLLOW) O(O_CLOEXEC)
#undef O
    if (m & M_O_EXEC) { l |= O_PATH; m &= ~M_O_EXEC; }
    if (m) stop("open flags %lx", m);
    return l;
}
static int at_fd(L fd) {
    return (int)fd == M_AT_FDCWD ? AT_FDCWD : (int)fd == AT_FDCWD ? stop("AT_FDCWD of Linux"), 0 : (int)fd;
}
static int at_flags(L m) {
    int l = 0;
    if (m & M_AT_SYMLINK_NOFOLLOW) { l |= AT_SYMLINK_NOFOLLOW; m &= ~M_AT_SYMLINK_NOFOLLOW; }
    if (m) stop("AT flags %lx", m);
    return l;
}
/* There is no /proc on a Mac. */
static int hidden(L path) {
    return !strncmp((char *)path, "/proc", 5) && (((char *)path)[5] == 0 || ((char *)path)[5] == '/');
}
/* The last new terminal, as long as this program has not opened it: see ioctl. */
static int unopened = -1;
static char unopened_name[64];
FN(openat) {
    USED;
    if (hidden(b)) return ret((errno = ENOENT, -1));
    if (!strcmp((char *)b, unopened_name)) unopened = -1;
    if (((c & M_O_CREAT) != 0) && (MORE(d) & ~07777L)) stop("openat: permissions %lo", MORE(d));
    return ret(openat(at_fd(a), (char *)b, oflags((uint32_t)c), (mode_t)MORE(d)));
}
FN(read) { USED; if (c > 0x7FFFFFFF) return retl((errno = EINVAL, -1)); return retl(read((int)a, (void *)b, c)); }
FN(write) { USED; if (c > 0x7FFFFFFF) return retl((errno = EINVAL, -1)); return retl(write((int)a, (void *)b, c)); }
FN(close) { USED; if ((int)a == unopened) unopened = -1; return ret(close((int)a)); }
FN(lseek) { USED; return retl(lseek((int)a, b, (int)c)); }
FN(fcntl) {
    USED;
    int fd = (int)a; L v = MORE(c);
    switch ((int)b) {
    case M_F_DUPFD: return ret(fcntl(fd, F_DUPFD, (int)v));
    case M_F_DUPFD_CLOEXEC: return ret(fcntl(fd, F_DUPFD_CLOEXEC, (int)v));
    case M_F_GETFD: return ret(fcntl(fd, F_GETFD));
    case M_F_SETFD: if (v & ~1L) stop("F_SETFD %lx", v); return ret(fcntl(fd, F_SETFD, (int)v));
    case M_F_GETFL: {
        int l = fcntl(fd, F_GETFL);
        if (l < 0) return ret(-1);
        return ret((l & 3) | (l & O_APPEND ? M_O_APPEND : 0) | (l & O_NONBLOCK ? M_O_NONBLOCK : 0));
    }
    case M_F_SETFL:
        if (v & ~(3L | M_O_APPEND | M_O_NONBLOCK)) stop("F_SETFL %lx", v);
        return ret(fcntl(fd, F_SETFL, (v & M_O_APPEND ? O_APPEND : 0) | (v & M_O_NONBLOCK ? O_NONBLOCK : 0)));
    case M_F_FULLFSYNC: return ret(fsync(fd));
    }
    stop("fcntl %d", (int)b);
}
FN(dup2) { USED; return ret(dup2((int)a, (int)b)); }
FN(pipe) { USED; return ret(pipe((int *)a)); }
FN(flock) { USED; return ret(flock((int)a, (int)b)); }
FN(fsync) { USED; return ret(fsync((int)a)); }
FN(sync) { USED; sync(); return 0x99; }
FN(ftruncate) { USED; return ret(ftruncate((int)a, b)); }
FN(umask) { USED; return ret(umask((mode_t)a)); }

typedef struct {
    int32_t dev;
    uint16_t mode, nlink;
    uint64_t ino;
    uint32_t uid, gid;
    int32_t rdev, pad;
    int64_t t[8];
    int64_t size, blocks;
    int32_t blksize;
    uint32_t flags, gen;
    int32_t spare;
    int64_t q[2];
} mstat;
_Static_assert(sizeof(mstat) == 144, "stat");
static L put_stat(int r, const struct stat *s, mstat *m) {
    if (r != 0) return ret(-1);
    memset(m, 0xA5, sizeof *m);
    m->dev = (int32_t)s->st_dev;
    m->mode = S_ISLNK(s->st_mode) ? S_IFLNK | 0755 : (uint16_t)s->st_mode;    /* as umask says there */
    m->nlink = (uint16_t)s->st_nlink;
    m->ino = s->st_ino;
    m->uid = s->st_uid;
    m->gid = s->st_gid;
    m->rdev = (int32_t)s->st_rdev;
    m->t[0] = s->st_atim.tv_sec;
    m->t[1] = s->st_atim.tv_nsec;
    m->t[2] = s->st_mtim.tv_sec;
    m->t[3] = s->st_mtim.tv_nsec;
    m->t[4] = s->st_ctim.tv_sec; m->t[5] = s->st_ctim.tv_nsec;
    m->size = s->st_size; m->blocks = s->st_blocks; m->blksize = (int32_t)s->st_blksize;
    return ret(0);
}
FN(fstat) { USED; struct stat s; return put_stat(fstat((int)a, &s), &s, (mstat *)b); }
FN(fstatat) {
    USED;
    struct stat s;
    if (hidden(b)) return ret((errno = ENOENT, -1));
    return put_stat(fstatat(at_fd(a), (char *)b, &s, at_flags(d)), &s, (mstat *)c);
}

typedef struct {
    uint32_t bsize;
    int32_t iosize;
    uint64_t blocks, bfree, bavail, files, ffree;
    char rest[2168 - 48];
} mstatfs;
static L put_statfs(int r, const struct statfs *s, mstatfs *m) {
    if (r != 0) return ret(-1);
    memset(m, 0xA5, sizeof *m);
    m->bsize = (uint32_t)(s->f_frsize ? s->f_frsize : s->f_bsize); m->iosize = 1 << 20;
    m->blocks = s->f_blocks;
    m->bfree = s->f_bfree;
    m->bavail = s->f_bavail;
    m->files = s->f_files;
    m->ffree = s->f_ffree;
    return ret(0);
}
FN(statfs) {
    USED;
    struct statfs s;
    if (hidden(a)) return ret((errno = ENOENT, -1));
    return put_statfs(statfs((char *)a, &s), &s, (mstatfs *)b);
}
FN(fstatfs) { USED; struct statfs s; return put_statfs(fstatfs((int)a, &s), &s, (mstatfs *)b); }

FN(fdopendir) { USED; return (L)(fdopendir((int)a) ?: (DIR *)(retl(-1), 0L)); }
FN(readdir) {
    USED;
    static struct { uint64_t ino, seek; uint16_t reclen, namlen; uint8_t type; char name[1024]; } m;
    errno = 0;
    struct dirent *x = readdir((DIR *)a);
    if (!x) { if (errno) mac_errno = err_to_mac(errno); return 0; }
    m.ino = x->d_ino; m.reclen = 1048; m.namlen = strlen(x->d_name); m.type = x->d_type;
    strcpy(m.name, x->d_name);
    return (L)&m;
}
FN(closedir) { USED; return ret(closedir((DIR *)a)); }
FN(mkdirat) { USED; return ret(mkdirat(at_fd(a), (char *)b, (mode_t)c)); }
FN(mkfifo) { USED; return ret(mkfifo((char *)a, (mode_t)b)); }
FN(unlinkat) {
    USED;
    if (c & ~M_AT_REMOVEDIR) stop("unlinkat %lx", c);
    return ret(unlinkat(at_fd(a), (char *)b, c ? AT_REMOVEDIR : 0));
}
FN(renameat) { USED; return ret(renameat(at_fd(a), (char *)b, at_fd(c), (char *)d)); }
FN(linkat) { USED; if (e) stop("linkat %lx", e); return ret(linkat(at_fd(a), (char *)b, at_fd(c), (char *)d, 0)); }
FN(symlinkat) { USED; return ret(symlinkat((char *)a, at_fd(b), (char *)c)); }
FN(readlinkat) {
    USED;
    if (hidden(b)) return retl((errno = ENOENT, -1));
    return retl(readlinkat(at_fd(a), (char *)b, (char *)c, d));
}
FN(fchmod) { USED; return ret(fchmod((int)a, (mode_t)b)); }
FN(fchmodat) { USED; int fl = at_flags(d); return ret(fchmodat(at_fd(a), (char *)b, (mode_t)c, fl)); }
FN(fchown) { USED; return ret(fchown((int)a, (uid_t)b, (gid_t)c)); }
FN(fchownat) { USED; return ret(fchownat(at_fd(a), (char *)b, (uid_t)c, (gid_t)d, at_flags(e))); }
FN(utimensat) {
    USED;
    struct timespec t[2]; memcpy(t, (void *)c, sizeof t);
    for (int i = 0; i < 2; i++) {
        if (t[i].tv_nsec == M_UTIME_OMIT) t[i].tv_nsec = UTIME_OMIT;
        else if (t[i].tv_nsec < 0 || t[i].tv_nsec > 999999999) stop("utimensat %ld", t[i].tv_nsec);
    }
    return ret(utimensat(at_fd(a), (char *)b, t, at_flags(d)));
}
FN(getcwd) { USED; char *p = getcwd((char *)a, b); if (!p) retl(-1); return (L)p; }
FN(chdir) { USED; return ret(chdir((char *)a)); }
FN(fchdir) { USED; return ret(fchdir((int)a)); }
FN(realpath) { USED; char *p = realpath((char *)a, (char *)b); if (!p) retl(-1); return (L)p; }
FN(_NSGetExecutablePath) {
    USED;
    uint32_t *size = (uint32_t *)b;
    if (strlen(program) + 1 > *size) { *size = strlen(program) + 1; return ret(-1); }
    strcpy((char *)a, program);
    return ret(0);
}

/* --- terminals --- */
typedef struct { uint64_t fl[4]; uint8_t cc[20]; uint64_t ispeed, ospeed; } mtermios;
_Static_assert(sizeof(mtermios) == 72, "termios");
static const struct { int which; uint32_t l; uint64_t m;
} bits[] = {
#define B(w, x) { w, x, M_##x },
    B(0, IGNBRK) B(0, BRKINT) B(0, IGNPAR) B(0, PARMRK) B(0, INPCK) B(0, ISTRIP) B(0, INLCR) B(0, IGNCR) B(0, ICRNL)
        B(0, IXON) B(0, IXOFF) B(0, IXANY) B(0, IMAXBEL) B(0, IUTF8) B(1, OPOST) B(1, ONLCR) B(1, OCRNL) B(1, ONOCR)
            B(1, ONLRET) B(1, OFILL) B(1, OFDEL) B(2, CSTOPB) B(2, CREAD) B(2, PARENB) B(2, PARODD) B(2, HUPCL)
                B(2, CLOCAL) B(3, ECHO) B(3, ECHOE) B(3, ECHOK) B(3, ECHONL) B(3, ISIG) B(3, ICANON) B(3, IEXTEN)
                    B(3, NOFLSH) B(3, TOSTOP) B(3, ECHOCTL) B(3, ECHOPRT) B(3, ECHOKE) B(3, FLUSHO) B(3, PENDIN)
                        B(3, EXTPROC)
#undef B
};
static const struct { int l, m;
} keys[] = {
#define K(x) { x, M_##x },
    K(VINTR) K(VQUIT) K(VERASE) K(VKILL) K(VEOF) K(VSTART) K(VSTOP) K(VSUSP) K(VEOL) K(VREPRINT) K(VDISCARD)
        K(VWERASE) K(VLNEXT) K(VEOL2) K(VMIN) K(VTIME)
#undef K
};
#define NBITS (sizeof bits / sizeof *bits)
FN(tcgetattr) {
    USED;
    struct termios t; mtermios *m = (mtermios *)b;
    if (tcgetattr((int)a, &t) != 0) return ret(-1);
    memset(m, 0, sizeof *m);
    tcflag_t fl[4] = { t.c_iflag, t.c_oflag, t.c_cflag, t.c_lflag };
    for (size_t i = 0; i < NBITS; i++) if (fl[bits[i].which] & bits[i].l) m->fl[bits[i].which] |= bits[i].m;
    m->fl[2] |= (uint64_t)((t.c_cflag & CSIZE) >> 4) << 8;
    memset(m->cc, 0xFF, 20);
    for (size_t i = 0; i < sizeof keys / sizeof *keys; i++) m->cc[keys[i].m] = t.c_cc[keys[i].l];
    m->ispeed = m->ospeed = 38400;
    return ret(0);
}
FN(tcsetattr) {
    USED;
    struct termios t; const mtermios *m = (mtermios *)c;
    if (b != M_TCSANOW && b != M_TCSADRAIN) stop("tcsetattr %ld", b);
    if (tcgetattr((int)a, &t) != 0) return ret(-1);
    if (m->ispeed != 38400 || m->ospeed != 38400) stop("tcsetattr: speeds %ld %ld", (L)m->ispeed, (L)m->ospeed);
    tcflag_t *fl[4] = { &t.c_iflag, &t.c_oflag, &t.c_cflag, &t.c_lflag };
    uint64_t left[4]; memcpy(left, m->fl, sizeof left);
    for (size_t i = 0; i < NBITS; i++) {
        int w = bits[i].which;
        if (left[w] & bits[i].m) *fl[w] |= bits[i].l; else *fl[w] &= ~bits[i].l;
        left[w] &= ~bits[i].m;
    }
    t.c_cflag = (t.c_cflag & ~CSIZE) | ((left[2] >> 8 & 3) << 4); left[2] &= ~0x300L;
    if (left[0] | left[1] | left[2] | left[3])
        stop("tcsetattr: %lx %lx %lx %lx", (L)left[0], (L)left[1], (L)left[2], (L)left[3]);
    for (size_t i = 0; i < sizeof keys / sizeof *keys; i++) t.c_cc[keys[i].l] = m->cc[keys[i].m];
    return ret(tcsetattr((int)a, (int)b, &t));
}
FN(ioctl) {
    USED;
    static const struct { L m; unsigned long l;
    } known[] = {{M_TIOCGWINSZ, TIOCGWINSZ},
                 {M_TIOCSWINSZ, TIOCSWINSZ},
                 {M_TIOCSCTTY, TIOCSCTTY},
                 {M_TIOCGPGRP, TIOCGPGRP},
                 {M_TIOCSPGRP, TIOCSPGRP}};
    /* The size of a terminal that nobody has opened yet is forgotten. */
    if ((uint32_t)b == (uint32_t)M_TIOCSWINSZ && (int)a == unopened) return ret(0);
    for (int i = 0; i < 5; i++)
        if ((uint32_t)known[i].m == (uint32_t)b) return ret(ioctl((int)a, known[i].l, MORE(c)));
    stop("ioctl %lx", b);
}
FN(grantpt) { USED; return ret(grantpt((int)a)); }
FN(unlockpt) { USED; return ret(unlockpt((int)a)); }
FN(ptsname) {
    USED;
    char *p = ptsname((int)a);
    if (!p) return retl(-1), 0;
    unopened = (int)a;
    snprintf(unopened_name, sizeof unopened_name, "%s", p);
    return (L)p;
}
FN(if_nametoindex) { USED; unsigned n = if_nametoindex((char *)a); if (!n) retl(-1); return ret(n); }

/* --- time --- */
static int clock_of(L m) {
    switch ((int)m) {
    case M_CLOCK_REALTIME: return CLOCK_REALTIME; case M_CLOCK_MONOTONIC: return CLOCK_MONOTONIC;
    case M_CLOCK_PROCESS_CPUTIME_ID: return CLOCK_PROCESS_CPUTIME_ID;
    case M_CLOCK_THREAD_CPUTIME_ID: return CLOCK_THREAD_CPUTIME_ID;
    case 4: return CLOCK_MONOTONIC_RAW;
    }
    stop("clock %d", (int)m);
}
FN(clock_gettime) { USED; return ret(clock_gettime(clock_of(a), (struct timespec *)b)); }
FN(clock_settime) { USED; return ret((clock_of(a), errno = EPERM, -1)); }
FN(nanosleep) { USED; return ret(nanosleep((struct timespec *)a, (struct timespec *)b)); }
FN(poll) { USED; return ret(poll((struct pollfd *)a, (nfds_t)(uint32_t)b, (int)c)); }

/* kqueue by epoll. A descriptor there has one registration for reading and one for writing, here
 * one for both. The copy that fork() makes does not have the kqueue. */
struct mac_kevent {
    uintptr_t ident;
    int16_t filter;
    uint16_t flags;
    uint32_t fflags;
    intptr_t data;
    void *udata;
};
#define KQ_FILES 65536
static int kq_only = -1;
static unsigned char kq_has[KQ_FILES];
/* EVFILT_USER: an entry that a thread makes speak up. By an eventfd, and once only. */
#define KQ_USERS 256
#define KQ_USER 0x100000000ull
static struct { uintptr_t ident; int fd; } kq_users[KQ_USERS];
static pthread_mutex_t kq_lock = PTHREAD_MUTEX_INITIALIZER;
static int kq_user(uintptr_t ident) {
    for (int i = 0; i < KQ_USERS; i++) if (kq_users[i].ident == ident) return i;
    return -1;
}
static void kq_user_over(int at) {
    /* Copies of the program can have it too, so closing it is not enough. */
    epoll_ctl(kq_only, EPOLL_CTL_DEL, kq_users[at].fd, NULL);
    close(kq_users[at].fd);
}
static L kevent_user(struct mac_kevent *k) {
    pthread_mutex_lock(&kq_lock);
    int at = kq_user(k->ident), r = 0;
    if (k->flags == 0x11 && !k->fflags) { /* EV_ADD | EV_ONESHOT */
        if (at >= 0) stop("an EVFILT_USER twice");
        if ((at = kq_user(0)) < 0) stop("too many EVFILT_USER");
        struct epoll_event x = {EPOLLIN, {.u64 = KQ_USER + at}};
        kq_users[at].ident = k->ident;
        kq_users[at].fd = eventfd(0, EFD_CLOEXEC);
        r = epoll_ctl(kq_only, EPOLL_CTL_ADD, kq_users[at].fd, &x);
    } else if (at < 0) {
        errno = ENOENT;
        r = -1;
    } else if (k->flags == 2 && !k->fflags) { /* EV_DELETE */
        kq_user_over(at);
        kq_users[at].ident = 0;
    } else if (!k->flags && k->fflags == 0x01000000) { /* NOTE_TRIGGER */
        if (eventfd_write(kq_users[at].fd, 1) != 0) stop("eventfd_write");
    } else stop("EVFILT_USER with flags %x and %x", k->flags, k->fflags);
    pthread_mutex_unlock(&kq_lock);
    return ret(r);
}
FN(pthread_create) {
    USED;
    if (b) stop("pthread_create with attributes");
    return pthread_create((pthread_t *)a, NULL, (void *(*)(void *))c, (void *)d);
}
FN(pthread_detach) { USED; return pthread_detach((pthread_t)a); }
FN(kqueue) {
    USED;
    if (kq_only >= 0) stop("a second kqueue");
    memset(kq_has, 0, sizeof kq_has);
    memset(kq_users, 0, sizeof kq_users);
    return ret(kq_only = epoll_create1(0));
}
FN(kevent) {
    USED;
    if ((int)a != kq_only) return ret((errno = EBADF, -1));
    if ((int)c == 1 && (int)e == 0) {
        struct mac_kevent *k = (void *)b;
        if (k->filter == -10) return kevent_user(k);
        if (k->flags != 0x21) stop("kevent with flags %x", k->flags); /* EV_ADD | EV_CLEAR */
        if (k->filter != -1 && k->filter != -2) stop("kevent with filter %d", k->filter);
        if (k->fflags || k->data) stop("kevent with fflags or data");
        if (k->ident >= KQ_FILES) return ret((errno = EBADF, -1));
        unsigned what = k->filter == -1 ? EPOLLIN | EPOLLRDHUP : EPOLLOUT;
        struct epoll_event x = {what | EPOLLET, {.u64 = k->ident}};
        if (epoll_ctl(kq_only, EPOLL_CTL_ADD, (int)k->ident, &x) == 0) {
            kq_has[k->ident] = -k->filter;
            return ret(0);
        }
        if (errno != EEXIST) return ret(-1);
        kq_has[k->ident] |= -k->filter;
        x.events = (kq_has[k->ident] & 1 ? EPOLLIN | EPOLLRDHUP : 0) | (kq_has[k->ident] & 2 ? EPOLLOUT : 0) | EPOLLET;
        return ret(epoll_ctl(kq_only, EPOLL_CTL_MOD, (int)k->ident, &x));
    }
    if ((int)c != 0 || (int)e < 2) stop("kevent with %d changes and room for %d", (int)c, (int)e);
    struct timespec *t = (void *)f;
    struct mac_kevent *out = (void *)d;
    struct epoll_event got[64];
    int most = (int)e / 2 < 64 ? (int)e / 2 : 64, m = 0;
    int n = epoll_wait(kq_only, got, most, t ? (int)(t->tv_sec * 1000 + (t->tv_nsec + 999999) / 1000000) : -1);
    if (n < 0) return ret(-1);
    for (int i = 0; i < n; i++) {
        if (got[i].data.u64 >= KQ_USER) {
            int at = (int)(got[i].data.u64 - KQ_USER);
            pthread_mutex_lock(&kq_lock);
            out[m++] = (struct mac_kevent){kq_users[at].ident, -10, 0x11, 0, 0, NULL};
            kq_user_over(at);
            kq_users[at].ident = 0;
            pthread_mutex_unlock(&kq_lock);
            continue;
        }
        int fd = (int)got[i].data.u64, over = (got[i].events & (EPOLLHUP | EPOLLERR)) != 0;
        if ((kq_has[fd] & 1) && (over || (got[i].events & (EPOLLIN | EPOLLRDHUP))))
            out[m++] = (struct mac_kevent){fd, -1, 0x21 | (over || (got[i].events & EPOLLRDHUP) ? 0x8000 : 0), 0, 0, NULL};
        if ((kq_has[fd] & 2) && (over || (got[i].events & EPOLLOUT)))
            out[m++] = (struct mac_kevent){fd, -2, 0x21 | (over ? 0x8000 : 0), 0, 0, NULL};
    }
    return ret(m);
}
FN(getentropy) { USED; if (b > 256) return ret((errno = EIO, -1)); return ret(getentropy((void *)a, b)); }

/* --- processes --- */
FN(getpid) { USED; return ret(getpid()); }
FN(_exit) { USED; _exit((int)a); }
FN(exit) { USED; exit((int)a); }
FN(fork) {
    USED;
    pid_t pid = fork();
    if (pid == 0 && kq_only >= 0) {
        close(kq_only);
        kq_only = -1;
    }
    return ret(pid);
}
FN(execve) { USED; return ret(execve((char *)a, (char **)b, (char **)c)); }
static int status_to_mac(int s) {
    if (s == 0xFFFF) return M_SIGCONT << 8 | 0x7F;
    if ((s & 0xFF) == 0x7F) return sig_to_mac(s >> 8 & 255) << 8 | 0x7F;
    if (s & 0x7F) return sig_to_mac(s & 0x7F) | (s & 0x80);
    return s;
}
FN(wait4) {
    USED;
    if (d) stop("wait4: rusage");
    if (c & ~(M_WNOHANG | M_WUNTRACED | M_WCONTINUED)) stop("wait4 %lx", c);
    int s = 0;
    int r = wait4((int)a, &s, (c & 3) | (c & M_WCONTINUED ? WCONTINUED : 0), NULL);
    if (b && r > 0) *(int *)b = status_to_mac(s);
    return ret(r);
}
FN(waitid) {
    USED;
    if (a != 1) stop("waitid %ld", a);
    if (d & ~(M_WNOHANG | M_WEXITED | M_WSTOPPED | M_WCONTINUED | M_WNOWAIT)) stop("waitid: %lx", d);
    siginfo_t i; memset(&i, 0, sizeof i);
    int r = waitid(P_PID, (id_t)b, &i,
                   (d & 1 ? WNOHANG : 0) | (d & M_WEXITED ? WEXITED : 0) | (d & M_WSTOPPED ? WSTOPPED : 0) |
                       (d & M_WCONTINUED ? WCONTINUED : 0) | (d & M_WNOWAIT ? WNOWAIT : 0));
    if (r == 0) {
        int32_t *m = (int32_t *)c;
        memset(m, 0, 104);
        m[0] = sig_to_mac(i.si_signo);
        m[2] = i.si_code;
        m[3] = i.si_pid;
        m[4] = i.si_uid;
        m[5] = i.si_pid ? sig_to_mac(i.si_status) : 0;
    }
    return ret(r);
}
FN(kill) { USED; int s = sig_to_linux((int)b); return ret(s < 0 ? (errno = EINVAL, -1) : kill((int)a, s)); }
FN(setpgid) { USED; return ret(setpgid((int)a, (int)b)); }
FN(getpgid) { USED; return ret(getpgid((int)a)); }
FN(setsid) { USED; return ret(setsid()); }
FN(getuid) { USED; return ret(getuid()); }
FN(geteuid) { USED; return ret(geteuid()); }
FN(getegid) { USED; return ret(getegid()); }
FN(setuid) { USED; return ret(setuid((uid_t)a)); }
FN(setgid) { USED; return ret(setgid((gid_t)a)); }
FN(getgroups) { USED; return ret(getgroups((int)a, (gid_t *)b)); }
FN(setgroups) { USED; return ret(setgroups((int)a, (gid_t *)b)); }
FN(getpriority) {
    USED;
    errno = 0;
    int r = getpriority((int)a, (id_t)b);
    if (errno) mac_errno = err_to_mac(errno);
    return (L)(uint32_t)r;
}
FN(setpriority) { USED; return ret(setpriority((int)a, (id_t)b, (int)c)); }
static int limit_of(L m) {
    static const int map[9] = {RLIMIT_CPU, RLIMIT_FSIZE,   RLIMIT_DATA,  RLIMIT_STACK, RLIMIT_CORE,
                               RLIMIT_AS,  RLIMIT_MEMLOCK, RLIMIT_NPROC, RLIMIT_NOFILE};
    if (m < 0 || m > 8) stop("rlimit %ld", m);
    return map[m];
}
/* Memory that programs find by a number. IPC_PRIVATE, IPC_CREAT, IPC_STAT and
 * IPC_RMID have the same numbers there. */
FN(shmget) { USED; if (c & ~01777L) stop("shmget %lx", c); return ret(shmget((key_t)a, (size_t)b, (int)c)); }
FN(shmat) { USED; return retl((L)shmat((int)a, (void *)b, (int)c)); }
FN(shmdt) { USED; return ret(shmdt((void *)a)); }
FN(shmctl) {
    USED;
    if (b == IPC_RMID) return ret(shmctl((int)a, IPC_RMID, NULL));
    if (b != IPC_STAT) stop("shmctl %ld", b);
    struct shmid_ds i;
    if (shmctl((int)a, IPC_STAT, &i) != 0) return ret(-1);
    /* One that was removed has no number any more there. */
    if (i.shm_perm.mode & 01000) return ret((errno = EINVAL, -1));
    memset((void *)c, 0, 80);
    *(uint16_t *)(c + 16) = i.shm_perm.mode & 0777;
    *(uint64_t *)(c + 24) = i.shm_segsz;
    return ret(0);
}
/* There are no such rules here. */
FN(sandbox_init) { USED; if (c) *(char **)c = strdup("not in the stand-in"); return ret((errno = EPERM, -1)); }
FN(sandbox_free_error) { USED; free((void *)a); return 0; }

FN(getrlimit) {
    USED; struct rlimit r; uint64_t *m = (uint64_t *)b;
    if (getrlimit(limit_of(a), &r) != 0) return ret(-1);
    m[0] = r.rlim_cur == RLIM_INFINITY ? 0x7FFFFFFFFFFFFFFFull : r.rlim_cur;
    m[1] = r.rlim_max == RLIM_INFINITY ? 0x7FFFFFFFFFFFFFFFull : r.rlim_max;
    return ret(0);
}
FN(setrlimit) {
    USED; struct rlimit r; uint64_t *m = (uint64_t *)b;
    r.rlim_cur = m[0] == 0x7FFFFFFFFFFFFFFFull ? RLIM_INFINITY : m[0];
    r.rlim_max = m[1] == 0x7FFFFFFFFFFFFFFFull ? RLIM_INFINITY : m[1];
    return ret(setrlimit(limit_of(a), &r));
}

/* --- signals --- */
typedef struct { uint64_t handler; uint32_t mask; int32_t flags; } msigaction;
static msigaction handlers[32];
static void set_to_linux(uint32_t m, sigset_t *l) {
    sigemptyset(l);
    for (int s = 1; s < 32; s++)
        if (m >> (s - 1) & 1) {
            int x = sig_to_linux(s);
            if (x > 0) sigaddset(l, x);
        }
}
static uint32_t set_to_mac(const sigset_t *l) {
    uint32_t m = 0;
    for (int s = 1; s < 32; s++)
        if (sigismember(l, s) == 1) {
            int x = sig_to_mac(s);
            if (x < 32) m |= 1u << (x - 1);
        }
    return m;
}
static void on_signal(int sig, siginfo_t *info, void *ctx) {
    int keep = errno, m = sig_to_mac(sig);
    ucontext_t *u = ctx;
    uint8_t minfo[104] = { 0 };
    uint64_t mctx[816 / 8] = { 0 }, muc[7] = { 0 };
    ((int32_t *)minfo)[0] = m; ((int32_t *)minfo)[3] = info->si_pid;
#ifdef __x86_64__
    static const int order[17] = {REG_RAX, REG_RBX, REG_RCX, REG_RDX, REG_RDI, REG_RSI, REG_RBP, REG_RSP, REG_R8,
                                  REG_R9,  REG_R10, REG_R11, REG_R12, REG_R13, REG_R14, REG_R15, REG_RIP};
    for (int i = 0; i < 17; i++) mctx[2 + i] = u->uc_mcontext.gregs[order[i]];
#else
    for (int i = 0; i < 31; i++) mctx[2 + i] = u->uc_mcontext.regs[i];
    mctx[2 + 31] = u->uc_mcontext.sp; mctx[2 + 32] = u->uc_mcontext.pc;
#endif
    muc[6] = (uint64_t)mctx;
    ((void (*)(L, void *, void *))handlers[m].handler)(m, minfo, muc);
    errno = keep;
}
FN(sigaction) {
    USED;
    int s = sig_to_linux((int)a);
    if (a < 1 || a > 31) return ret((errno = EINVAL, -1));
    msigaction *n = (msigaction *)b, *o = (msigaction *)c, before = handlers[a];
    if (s < 0) { if (o) memset(o, 0, sizeof *o); return ret(0); }          /* EMT, INFO */
    struct sigaction x, y; memset(&x, 0, sizeof x);
    if (n) {
        if (n->flags & ~(M_SA_RESTART | M_SA_SIGINFO)) stop("sigaction flags %x", n->flags);
        if (n->handler < 2) x.sa_handler = n->handler ? SIG_IGN : SIG_DFL;
        else { x.sa_sigaction = on_signal; x.sa_flags = SA_SIGINFO; }
        if (n->flags & M_SA_RESTART) x.sa_flags |= SA_RESTART;
        set_to_linux(n->mask, &x.sa_mask);
        if (n->handler >= 2) handlers[a] = *n;
    }
    int r = sigaction(s, n ? &x : NULL, &y);
    if (r != 0) return ret(-1);
    if (o) { *o = before; if (y.sa_handler == SIG_DFL) o->handler = 0; if (y.sa_handler == SIG_IGN) o->handler = 1; }
    return ret(0);
}
static L m_sigprocmask(A);
FN(pthread_sigmask) { USED; return m_sigprocmask(a, b, c, d, e, f, g, h, on_stack) == 0 ? 0 : EINVAL; }
FN(sigprocmask) {
    USED;
    sigset_t n, o;
    if (b) { if (a < 1 || a > 3) stop("sigprocmask %ld", a); set_to_linux(*(uint32_t *)b, &n); }
    int r = sigprocmask((int)a - 1, b ? &n : NULL, &o);
    if (r == 0 && c) *(uint32_t *)c = set_to_mac(&o);
    return ret(r);
}
FN(sigpending) { USED; sigset_t s; int r = sigpending(&s); *(uint32_t *)a = set_to_mac(&s); return ret(r); }
FN(sigwait) {
    USED;
    sigset_t s;
    int got = 0;
    set_to_linux(*(uint32_t *)a, &s);
    int r = sigwait(&s, &got);
    *(int *)b = sig_to_mac(got);
    return r;
}
FN(setitimer) {
    USED;
    if (a != 2) stop("setitimer %ld", a);
    return ret(setitimer(ITIMER_PROF, (struct itimerval *)b, (struct itimerval *)c));
}

/* --- sockets --- */
static int family_to_linux(int m) {
    if (m == 1 || m == 2) return m;
    if (m == M_AF_INET6) return AF_INET6;
    stop("family %d", m);
}
static socklen_t addr_to_linux(L from, L size, struct sockaddr_storage *to) {
    const uint8_t *m = (uint8_t *)from;
    if (size < 2 || size > 128) stop("address of %ld bytes", size);
    if (m[0] != size) stop("sa_len %d of %ld", m[0], size);
    memset(to, 0, sizeof *to);
    memcpy(to, m, size);
    to->ss_family = family_to_linux(m[1]);
    if (m[1] == 1 && size > 106) stop("sockaddr_un of %ld", size);
    return size;
}
static void addr_to_mac(const struct sockaddr_storage *l, socklen_t len, L to, L size) {
    if (!to) return;
    uint32_t *room = (uint32_t *)size;
    uint8_t m[130]; memset(m, 0, sizeof m);
    if (len > 128) len = 128;
    memcpy(m, l, len);
    if (len == 0) { *room = 0; return; }
    if (l->ss_family == AF_UNIX && len == 2) len = 16;
    m[0] = (uint8_t)len; m[1] = l->ss_family == AF_INET6 ? M_AF_INET6 : (uint8_t)l->ss_family;
    memcpy((void *)to, m, len < *room ? len : *room);
    *room = len;
}
FN(socket) {
    USED;
    if (b < 1 || b > 3) stop("socket kind %lx", b);
    return ret(socket(family_to_linux((int)a), (int)b, (int)c));
}
FN(socketpair) {
    USED;
    if (b < 1 || b > 3) stop("socketpair kind %lx", b);
    return ret(socketpair(family_to_linux((int)a), (int)b, (int)c, (int *)d));
}
FN(accept) {
    USED;
    int s = accept((int)a, NULL, NULL);
    struct rlimit was, more;
    if (s < 0 && errno == EMFILE && getrlimit(RLIMIT_NOFILE, &was) == 0 && was.rlim_cur < was.rlim_max) {
        /* macOS hangs up on whoever waits, and says so then. */
        more = was;
        more.rlim_cur++;
        setrlimit(RLIMIT_NOFILE, &more);
        s = accept((int)a, NULL, NULL);
        if (s >= 0) close(s);
        setrlimit(RLIMIT_NOFILE, &was);
        errno = s >= 0 ? EMFILE : errno;
        return ret(-1);
    }
    if (b) stop("accept with an address");
    if (s >= 0) {
        int fl = fcntl((int)a, F_GETFL);
        if (fl & O_NONBLOCK) fcntl(s, F_SETFL, O_NONBLOCK);
    } /* as on BSD */
    return ret(s);
}
FN(connect) {
    USED;
    struct sockaddr_storage x;
    socklen_t n = addr_to_linux(b, (uint32_t)c, &x);
    return ret(connect((int)a, (struct sockaddr *)&x, n));
}
FN(bind) {
    USED;
    struct sockaddr_storage x;
    socklen_t n = addr_to_linux(b, (uint32_t)c, &x);
    return ret(bind((int)a, (struct sockaddr *)&x, n));
}
FN(listen) { USED; return ret(listen((int)a, (int)b)); }
FN(shutdown) { USED; return ret(shutdown((int)a, (int)b)); }
FN(getsockname) {
    USED;
    struct sockaddr_storage x;
    socklen_t n = sizeof x;
    int r = getsockname((int)a, (struct sockaddr *)&x, &n);
    if (r == 0) addr_to_mac(&x, n, b, c);
    return ret(r);
}
FN(getpeername) {
    USED;
    struct sockaddr_storage x;
    socklen_t n = sizeof x;
    int r = getpeername((int)a, (struct sockaddr *)&x, &n);
    if (r == 0) addr_to_mac(&x, n, b, c);
    return ret(r);
}
static int msg_flags(L m) {
    if (m & ~(M_MSG_DONTWAIT | M_MSG_PEEK)) stop("message flags %lx", m);
    return (m & M_MSG_DONTWAIT ? MSG_DONTWAIT : 0) | (m & M_MSG_PEEK ? MSG_PEEK : 0);
}
static uint8_t quiet[65536];
FN(sendto) {
    USED;
    struct sockaddr_storage x; socklen_t n = e ? addr_to_linux(e, (uint32_t)f, &x) : 0;
    if (c > 0x7FFFFFFF) return retl((errno = EINVAL, -1));
    return retl(sendto((int)a, (void *)b, c, msg_flags(d) | (quiet[a & 65535] ? MSG_NOSIGNAL : 0),
                       e ? (struct sockaddr *)&x : NULL, n));
}
FN(recvfrom) {
    USED;
    struct sockaddr_storage x; socklen_t n = sizeof x; memset(&x, 0, sizeof x);
    L r = recvfrom((int)a, (void *)b, c, msg_flags(d), (struct sockaddr *)&x, &n);
    if (r >= 0) addr_to_mac(&x, n, e, f);
    return retl(r);
}
static int option(int *level, int *name) {
    static const struct { int ml, mn, l, n;
    } known[] = {{M_SOL_SOCKET, M_SO_REUSEADDR, SOL_SOCKET, SO_REUSEADDR},
                 {M_SOL_SOCKET, M_SO_REUSEPORT, SOL_SOCKET, SO_REUSEPORT},
                 {M_SOL_SOCKET, M_SO_ERROR, SOL_SOCKET, SO_ERROR},
                 {M_SOL_SOCKET, M_SO_BROADCAST, SOL_SOCKET, SO_BROADCAST},
                 {M_SOL_SOCKET, M_SO_SNDBUF, SOL_SOCKET, SO_SNDBUF},
                 {IPPROTO_TCP, M_TCP_NODELAY, IPPROTO_TCP, TCP_NODELAY},
                 {IPPROTO_IP, M_IP_TTL, IPPROTO_IP, IP_TTL},
                 {IPPROTO_IP, M_IP_MULTICAST_TTL, IPPROTO_IP, IP_MULTICAST_TTL},
                 {IPPROTO_IP, M_IP_ADD_MEMBERSHIP, IPPROTO_IP, IP_ADD_MEMBERSHIP},
                 {IPPROTO_IP, 28, IPPROTO_IP, IP_MTU_DISCOVER},
                 {IPPROTO_IPV6, M_IPV6_V6ONLY, IPPROTO_IPV6, IPV6_V6ONLY},
                 {IPPROTO_IPV6, M_IPV6_UNICAST_HOPS, IPPROTO_IPV6, IPV6_UNICAST_HOPS},
                 {IPPROTO_IPV6, M_IPV6_MULTICAST_HOPS, IPPROTO_IPV6, IPV6_MULTICAST_HOPS},
                 {IPPROTO_IPV6, M_IPV6_MULTICAST_IF, IPPROTO_IPV6, IPV6_MULTICAST_IF},
                 {IPPROTO_IPV6, M_IPV6_JOIN_GROUP, IPPROTO_IPV6, IPV6_JOIN_GROUP},
                 {IPPROTO_IPV6, 62, IPPROTO_IPV6, IPV6_MTU_DISCOVER}};
    for (size_t i = 0; i < sizeof known / sizeof *known; i++)
        if (known[i].ml == *level && known[i].mn == *name) {
            *level = known[i].l;
            *name = known[i].n;
            return 1;
        }
    return 0;
}
FN(setsockopt) {
    USED;
    int level = (int)b, name = (int)c;
    if (level == M_SOL_SOCKET && name == M_SO_NOSIGPIPE) { quiet[a & 65535] = *(int *)d != 0; return ret(0); }
    if (!option(&level, &name)) stop("setsockopt %d %d", level, name);
    return ret(setsockopt((int)a, level, name, (void *)d, (socklen_t)e));
}
FN(getsockopt) {
    USED;
    int level = (int)b, name = (int)c;
    if (level == 0 && name == 2) {                                 /* LOCAL_PEERPID */
        struct ucred who; socklen_t n = sizeof who;
        int r = getsockopt((int)a, SOL_SOCKET, SO_PEERCRED, &who, &n);
        if (*(uint32_t *)e != 4) stop("LOCAL_PEERPID with %u bytes", *(uint32_t *)e);
        if (r == 0) *(int32_t *)d = who.pid;
        return ret(r);
    }
    if (!option(&level, &name)) stop("getsockopt %d %d", level, name);
    int r = getsockopt((int)a, level, name, (void *)d, (socklen_t *)e);
    if (r == 0 && name == SO_ERROR && level == SOL_SOCKET) *(int *)d = *(int *)d ? err_to_mac(*(int *)d) : 0;
    return ret(r);
}
FN(getpeereid) {
    USED;
    struct ucred who; socklen_t n = sizeof who;
    int r = getsockopt((int)a, SOL_SOCKET, SO_PEERCRED, &who, &n);
    if (r == 0) { *(uint32_t *)b = who.uid; *(uint32_t *)c = who.gid; }
    return ret(r);
}
typedef struct maddrinfo {
    int32_t flags, family, socktype, protocol;
    uint32_t addrlen;
    char *name;
    void *addr;
    struct maddrinfo *next;
} maddrinfo;
_Static_assert(sizeof(maddrinfo) == 48, "addrinfo");
FN(getaddrinfo) {
    USED;
    const maddrinfo *h_ = (maddrinfo *)c;
    struct addrinfo hints = { 0 }, *got = NULL;
    hints.ai_family = family_to_linux(h_->family); hints.ai_socktype = h_->socktype;
    if (h_->flags || h_->protocol || h_->addrlen || h_->name || h_->addr || h_->next) stop("getaddrinfo: hints");
    int r = getaddrinfo((char *)a, (char *)b, &hints, &got);
    if (r != 0) return ret(r == EAI_NONAME ? M_EAI_NONAME : r == EAI_NODATA ? M_EAI_NODATA : M_EAI_AGAIN);
    maddrinfo *first = NULL, **last = &first;
    for (struct addrinfo *i = got; i; i = i->ai_next) {
        maddrinfo *m = calloc(1, sizeof *m + 128);
        uint32_t room = 128;
        m->family = i->ai_family == AF_INET6 ? M_AF_INET6 : i->ai_family;
        m->socktype = i->ai_socktype;
        m->protocol = i->ai_protocol;
        struct sockaddr_storage x; memset(&x, 0, sizeof x); memcpy(&x, i->ai_addr, i->ai_addrlen);
        m->addr = m + 1; addr_to_mac(&x, i->ai_addrlen, (L)m->addr, (L)&room); m->addrlen = room;
        *last = m; last = &m->next;
    }
    freeaddrinfo(got);
    *(maddrinfo **)d = first;
    return ret(0);
}
FN(freeaddrinfo) { USED; for (maddrinfo *m = (maddrinfo *)a; m;) { maddrinfo *n = m->next; free(m); m = n; } return 0; }

/* --- libraries --- */
#include "cocoa.h"
#include "security.h"
static void *stdout_p;
FN(dlopen) {
    USED;
    if (b != 2) stop("dlopen %lx", b);
    if (a && !strncmp((char *)a, "/System/Library/Frameworks/", 27)) return 1;
    return (L)dlopen(a && !strcmp((char *)a, "/usr/lib/libSystem.B.dylib") ? "libc.so.6" : (char *)a, RTLD_NOW);
}
FN(dlsym) {
    USED;
    if (a == -2 && !strcmp((char *)b, "__stdoutp")) {
        stdout_p = stdout;
        return (L)&stdout_p;
    }
    if (a == 0) stop("dlsym(0)");
    if (a == -2 && cocoa_find((char *)b)) return cocoa_find((char *)b);
    if (a == -2 && security_find((char *)b)) return security_find((char *)b);
    return (L)dlsym(a == -2 ? RTLD_DEFAULT : (void *)a, (char *)b);
}
FN(dlclose) { USED; return ret(dlclose((void *)a)); }
FN(dlerror) { USED; return (L)dlerror(); }

static const struct { const char *name; L (*fn)(A);
} table[] = {
#define T(x) { #x, m_##x },
    T(__error) T(pthread_self) T(pthread_get_stacksize_np) T(strerror) T(mmap) T(munmap) T(mprotect)
        T(sys_icache_invalidate) T(openat) T(read) T(write) T(close) T(lseek) T(fcntl) T(dup2) T(pipe) T(flock)
            T(fsync) T(sync) T(ftruncate) T(umask) T(fstat) T(fstatat) T(statfs) T(fstatfs) T(fdopendir) T(readdir)
                T(closedir) T(mkdirat) T(mkfifo) T(unlinkat) T(renameat) T(linkat) T(symlinkat) T(readlinkat)
                    T(fchmod) T(fchmodat) T(fchown) T(fchownat) T(utimensat) T(getcwd) T(chdir) T(fchdir) T(realpath)
                        T(_NSGetExecutablePath) T(tcgetattr) T(tcsetattr) T(ioctl) T(grantpt) T(unlockpt) T(ptsname)
                            T(if_nametoindex) T(clock_gettime) T(clock_settime) T(nanosleep) T(poll) T(kqueue) T(kevent) T(getentropy) T(pthread_create) T(pthread_detach) T(pthread_sigmask)
                                T(getpid) T(_exit) T(exit) T(fork) T(execve) T(wait4) T(waitid) T(kill) T(setpgid)
                                    T(getpgid) T(setsid) T(getuid) T(geteuid) T(getegid) T(setuid) T(setgid)
                                        T(getgroups) T(setgroups) T(getpriority) T(setpriority) T(getrlimit)
                                            T(shmget) T(shmat) T(shmdt) T(shmctl) T(sandbox_init) T(sandbox_free_error)
                                            T(setrlimit) T(sigaction) T(sigprocmask) T(sigpending) T(sigwait)
                                                T(setitimer) T(socket) T(socketpair) T(accept) T(connect) T(bind)
                                                    T(listen) T(shutdown) T(getsockname) T(getpeername) T(sendto)
                                                        T(recvfrom) T(setsockopt) T(getsockopt) T(getpeereid)
                                                            T(getaddrinfo) T(freeaddrinfo) T(dlopen) T(dlsym)
                                                                T(dlclose) T(dlerror)
#undef T
};

/* --- the file --- */
static uint32_t r32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }
static uint64_t r64(const uint8_t *p) { uint64_t v; memcpy(&v, p, 8); return v; }
static uint64_t uleb(const uint8_t **p) {
    uint64_t v = 0;
    int s = 0;
    for (;;) {
        uint8_t x = *(*p)++;
        v |= (uint64_t)(x & 127) << s;
        s += 7;
        if (!(x & 128)) return v;
    }
}

/* Call main on a stack of its own. */
extern L enter(L argc, char **argv, char **envp, char **apple, void *entry, void *sp);
#ifdef __x86_64__
#define PROCESSOR 0x1000007
__asm__(".text\nenter:\n push %rbx\n mov %rsp, %rbx\n mov %r9, %rsp\n call *%r8\n mov %rbx, %rsp\n pop %rbx\n ret\n");
#else
#define PROCESSOR 0x100000C
__asm__(".text\nenter:\n stp x29, x30, [sp, #-32]!\n mov x9, sp\n str x19, [sp, #16]\n mov x19, x9\n mov sp, x5\n "
        "blr x4\n mov sp, x19\n ldr x19, [sp, #16]\n ldp x29, x30, [sp], #32\n ret\n");
#endif

int main(int argc, char **argv, char **envp) {
    if (argc < 3) stop("usage: machrun FILE ARGV0 [ARGUMENTS]");
    program = realpath(argv[1], NULL);
    int fd = open(argv[1], O_RDONLY);
    if (fd < 0 || !program) stop("no %s", argv[1]);
    struct stat st; fstat(fd, &st);
    uint8_t *file = malloc(st.st_size);
    for (L at = 0; at < st.st_size;) {
        L n = read(fd, file + at, st.st_size - at);
        if (n <= 0) stop("cannot read");
        at += n;
    }
    close(fd);
    if (r32(file) != 0xFEEDFACF || r32(file + 4) != PROCESSOR || r32(file + 12) != 2) stop("not such a program");
    if ((r32(file + 24) & 0x200084) != 0x200084) stop("header flags");
    /* Somewhere else, by a number of pages of 16 KB that changes. */
    uint64_t slide = getenv("MACHRUN_SLIDE") ? strtoull(getenv("MACHRUN_SLIDE"), NULL, 0)
                                             : 0x23450000ull + ((uint64_t)getpid() % 512) * 16384,
             seg[8][2];
    int nseg = 0;
    uint64_t entry = 0;
    const uint8_t *p = file + 32, *bind = NULL; uint32_t bind_size = 0;
    for (uint32_t i = 0; i < r32(file + 16); i++, p += r32(p + 4)) {
        uint32_t cmd = r32(p);
        if (cmd == 0x19) {
            uint64_t at = r64(p + 24), size = r64(p + 32), off = r64(p + 40), have = r64(p + 48);
            uint32_t prot = r32(p + 60);
            seg[nseg][0] = at; seg[nseg++][1] = size;
            if ((at | size | off) & 16383 && memcmp(p + 8, "__LINKEDIT", 10))
                stop("segment %s is not on pages", (char *)p + 8);
            if (prot == 0 && at == 0) continue;
            size = (size + 16383) & ~16383ull;
            uint8_t *to = mmap((void *)(at + slide), size, 3, MAP_PRIVATE | MAP_ANONYMOUS | MAP_FIXED_NOREPLACE, -1, 0);
            if (to == MAP_FAILED || (uint64_t)to != at + slide) stop("no room for %s", (char *)p + 8);
            if (have > size || off + have > (uint64_t)st.st_size) stop("segment %s is too long", (char *)p + 8);
            memcpy(to, file + off, have);
            if (prot != 3 && memcmp(p + 8, "__LINKEDIT", 10)) {
                __builtin___clear_cache((char *)to, (char *)to + size);
                mprotect(to, size, prot);
            }
        } else if (cmd == 0x80000022) {
            bind = file + r32(p + 16);
            bind_size = r32(p + 20);
            if (r32(p + 12)) stop("rebase");
        } else if (cmd == 0x80000028) {
            entry = r64(p + 8);
            stack_size = r64(p + 16);
        }
    }
    if (bind) {
        const uint8_t *q = bind; const char *name = ""; uint64_t at = 0;
        while (q < bind + bind_size) {
            uint8_t op = *q & 0xF0, imm = *q & 15; q++;
            if (op == 0) break;
            if (op == 0x10) { if (imm != 1) stop("library %d", imm); }
            else if (op == 0x40) { name = (char *)q; q += strlen(name) + 1; }
            else if (op == 0x50) { if (imm != 1) stop("bind type"); }
            else if (op == 0x70) { at = seg[imm][0] + uleb(&q); }
            else if (op == 0x90) {
                L (*fn)(A) = NULL;
                char plain[64];
#ifdef __x86_64__
                /* Six have two forms there, and only this one is as everywhere. */
                static const char *const two[] = {"_fstat", "_fstatat", "_statfs", "_fstatfs", "_fdopendir", "_readdir"};
                snprintf(plain, sizeof plain, "%s", name);
                char *end = strchr(plain, '$');
                if (end) { if (strcmp(end, "$INODE64")) stop("no such form: %s", name); *end = 0; }
                int needs = 0;
                for (int i = 0; i < 6; i++) needs |= !strcmp(plain, two[i]);
                if (needs != (end != NULL)) stop("the wrong form: %s", name);
#else
                snprintf(plain, sizeof plain, "%s", name);
#endif
                for (size_t i = 0; i < sizeof table / sizeof *table; i++)
                    if (plain[0] == '_' && !strcmp(plain + 1, table[i].name)) fn = table[i].fn;
                if (!fn) stop("libSystem has no %s here", name);
                *(uint64_t *)(at + slide) = (uint64_t)fn; at += 8;
            } else stop("bind opcode %x", op);
        }
    }
    free(file);
    uint8_t *stack = mmap(NULL, stack_size, 3, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    char *apple[] = { program, NULL };
    int code =
        (int)enter(argc - 2, argv + 2, envp, apple, (void *)(seg[1][0] + slide + entry), stack + stack_size - 1024);
    stop("the program came back with %d", code);
}
