/*
 * omg_rt.h  →  inlined at the top of every .c emitted by
 *              src/backends/native-c.omg (`omg --build`, `omg --emit-c`).
 *
 * The OMG C runtime: value types, refcounting, list/dict/string
 * helpers, error handling, file + TCP builtins. Every transpiled
 * program has this header pasted in, so the resulting executable
 * depends only on libc (plus, on Windows, the system DLLs).
 *
 * Portability: everything that differs between POSIX (Linux, macOS,
 * the BSDs) and Windows sits behind `#ifdef _WIN32`, in the "Platform
 * layer" section below and in the handful of builtins that talk to the
 * operating system directly. The behaviour on Windows follows the Rust
 * runtime's Windows backend (rust/src/vm/sys.rs): what cannot exist
 * there (fork) raises a catchable ValueError.
 * On Windows the supported C compilers are GCC and Clang (MinGW-w64).
 */

/* A Float is rounded after every operation, as everywhere else. Left to
 * themselves, compilers turn a multiplication and an addition into one
 * step that rounds once where the processor has one (ARM does), and
 * 1.1 % 0.1 is no longer 0.0. This has to come before any function. */
#ifdef __clang__
#pragma STDC FP_CONTRACT OFF
#elif defined(__GNUC__)
#pragma GCC optimize ("fp-contract=off")
#endif

#ifdef _WIN32
/* C99 printf/scanf (%lld, %zu, two-digit exponents) from MinGW itself
 * rather than from the old msvcrt. Must precede every system header. */
#ifndef __USE_MINGW_ANSI_STDIO
#define __USE_MINGW_ANSI_STDIO 1
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
/* try/except is setjmp/longjmp. MinGW's default longjmp on 64-bit
 * Windows walks the stack with the system unwinder, which is meant for
 * C++ and SEH frames and is not reliable through generated code like
 * this (it can end the process silently). There is nothing to unwind
 * here, so ask for the plain register-restoring kind. (On x86-64 it is
 * not asked for but written below.) */
#ifndef __USE_MINGW_SETJMP_NON_SEH
#define __USE_MINGW_SETJMP_NON_SEH 1
#endif
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <shellapi.h>     /* CommandLineToArgvW */
#include <io.h>           /* _setmode, _read */
#include <fcntl.h>        /* _O_BINARY */
#include <wchar.h>
#endif
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <setjmp.h>
#if defined(_WIN32) && defined(__x86_64__)
/* The same two by hand. Windows on ARM runs programs for x86-64 too, and its
 * longjmp walks the stack there whatever it is asked for: a program ended at the
 * first error that it caught. A jmp_buf has the 256 bytes. */
__attribute__((returns_twice)) int omg_jump_here(void *buf);
__attribute__((noreturn)) void omg_jump_back(void *buf, int n);
#define OMG_JUMP_FLOATS(DO) \
    DO("6", "96") DO("7", "112") DO("8", "128") DO("9", "144") DO("10", "160") \
    DO("11", "176") DO("12", "192") DO("13", "208") DO("14", "224") DO("15", "240")
#define OMG_JUMP_KEEP(REG, AT) "movups %xmm" REG ", " AT "(%rcx)\n"
#define OMG_JUMP_TAKE(REG, AT) "movups " AT "(%rcx), %xmm" REG "\n"
__asm__(
    ".text\n"
    ".globl omg_jump_here\n"
    "omg_jump_here:\n"
    "movq (%rsp), %rax\n"            /* where it returns to, */
    "movq %rax, (%rcx)\n"
    "leaq 8(%rsp), %rax\n"           /* and the stack there */
    "movq %rax, 8(%rcx)\n"
    "movq %rbx, 16(%rcx)\n"
    "movq %rbp, 24(%rcx)\n"
    "movq %rsi, 32(%rcx)\n"
    "movq %rdi, 40(%rcx)\n"
    "movq %r12, 48(%rcx)\n"
    "movq %r13, 56(%rcx)\n"
    "movq %r14, 64(%rcx)\n"
    "movq %r15, 72(%rcx)\n"
    "stmxcsr 80(%rcx)\n"
    "fnstcw 84(%rcx)\n"
    OMG_JUMP_FLOATS(OMG_JUMP_KEEP)
    "xorl %eax, %eax\n"
    "ret\n"
    ".globl omg_jump_back\n"
    "omg_jump_back:\n"
    "movq 16(%rcx), %rbx\n"
    "movq 24(%rcx), %rbp\n"
    "movq 32(%rcx), %rsi\n"
    "movq 40(%rcx), %rdi\n"
    "movq 48(%rcx), %r12\n"
    "movq 56(%rcx), %r13\n"
    "movq 64(%rcx), %r14\n"
    "movq 72(%rcx), %r15\n"
    "ldmxcsr 80(%rcx)\n"
    "fldcw 84(%rcx)\n"
    OMG_JUMP_FLOATS(OMG_JUMP_TAKE)
    "movl %edx, %eax\n"
    "movq 8(%rcx), %rsp\n"
    "jmpq *(%rcx)\n");
#undef setjmp
#undef longjmp
#define setjmp(BUF) omg_jump_here(BUF)
#define longjmp(BUF, N) omg_jump_back((BUF), (N))
#endif
#include <stdarg.h>
#include <errno.h>
#include <time.h>
#include <sys/stat.h>
#include <sys/types.h>
#ifndef _WIN32
#include <sys/wait.h>
#include <dirent.h>
#include <unistd.h>
#include <sys/socket.h>
#include <grp.h>          /* setgroups */
#include <sys/un.h>
#include <poll.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <termios.h>
/* forkpty lives in a different header on each Unix family. */
#if defined(__APPLE__) || defined(__OpenBSD__) || defined(__NetBSD__)
#include <util.h>
#elif defined(__FreeBSD__) || defined(__DragonFly__)
#include <libutil.h>
#else
#include <pty.h>
#endif
#if defined(__APPLE__)
#include <mach-o/dyld.h>  /* _NSGetExecutablePath */
#endif
#include <sys/ioctl.h>    /* TIOCSWINSZ */
#include <fcntl.h>        /* fcntl */
#include <sys/file.h>     /* flock */
#include <sys/mman.h>     /* mmap for bytes_shared */
#include <sys/ipc.h>
#include <sys/shm.h>      /* shmget for shared_make */
#ifdef __linux__
#include <sys/timex.h>    /* adjtimex */
#include <stddef.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <linux/filter.h>
#include <linux/seccomp.h>    /* process_confine */
#endif
#include <arpa/inet.h>
#include <netdb.h>
#include <signal.h>
#include <sys/resource.h> /* getrlimit / setrlimit for the stack guard */
#ifdef __APPLE__
#include <pthread.h>      /* pthread_get_stacksize_np, for the same */
#include <sys/random.h>   /* getentropy */
#include <sys/param.h>
#include <sys/mount.h>    /* statfs */
#else
#include <sys/statvfs.h>
#endif
#include <dlfcn.h>        /* dlopen / dlsym / dlclose for FFI */
#endif
#ifdef OMG_COROUTINES
#ifndef _WIN32
#include <sys/mman.h>
/* For processors that omg_switch() is not written for. Only there: Apple's
 * header is an error for a program that does not ask for old rules. */
#if defined(OMG_UCONTEXT) || !(defined(__aarch64__) || defined(__x86_64__) && !defined(__ILP32__))
#undef OMG_UCONTEXT
#define OMG_UCONTEXT 1
#include <ucontext.h>
#endif
#endif
#ifndef __has_feature
#define __has_feature(WHAT) 0
#endif
#if defined(__SANITIZE_ADDRESS__) || __has_feature(address_sanitizer)
#define OMG_ASAN 1
#include <sanitizer/common_interface_defs.h>
#include <sanitizer/lsan_interface.h>
#include <sanitizer/asan_interface.h>
#endif
#endif

typedef enum {
    OMG_INT,
    OMG_BOOL,
    OMG_FLOAT,
    /* Not an OMG value: the state of a variable slot that nothing has
     * been stored into yet. LOAD and STORE check for it and raise
     * UndefinedIdentError, the way the VMs do when a name is missing
     * from the environment. It never reaches the operand stack. */
    OMG_UNSET,
    OMG_NONE,
    /* From here on a value points to an object on the heap that begins
     * with its reference count. */
    OMG_STR,
    OMG_CLOSURE,
    OMG_LIST,
    OMG_DICT,
    /* A byte list: a list that holds only whole numbers from 0 to 255,
     * one byte each. Reads like a list everywhere. */
    OMG_BYTES
} omg_tag;

/* Forward-declared so Value can hold pointers. */
struct OmgStr;
struct OmgClosure;
struct OmgList;
struct OmgDict;
struct OmgBytes;

typedef struct {
    omg_tag tag;
    union {
        int64_t i;
        struct OmgStr *s;
        int b;
        struct OmgClosure *c;
        struct OmgList *l;
        struct OmgDict *d;
        struct OmgBytes *y;
        int *rc;        /* the count, first in every object */
        double f;
    } v;
} Value;

/* Length-tracked, NUL-safe string. `data` is always NUL-terminated at
 * `data[len] == '\0'` so OS APIs can read `data` as a C string, while
 * OMG semantics always use `len`. `chars` caches the UTF-8 codepoint
 * count (OMG_STR_CHARS_UNSET until first needed). The text follows the
 * struct, or is a buffer of its own that goes with it (omg_str_take). */
#define OMG_STR_CHARS_UNSET ((size_t)-1)
#define OMG_RC_STATIC (-1)      /* a literal: not counted, never freed */

typedef struct OmgStr {
    int rc;
    int room;           /* see omg_str_extend; 0 for most */
    size_t len;
    size_t chars;
    const char *data;
} OmgStr;

/* Every OMG proc compiles to a C function with this signature. Args are
 * passed inline rather than through a pointer-array so cc can sibling-
 * call-optimise tail-position calls without worrying about local-array
 * pointers escaping. `argc` is the actual number of meaningful args
 * (0..MAX_ARITY); higher slots are passed as omg_none() and ignored.
 *
 * Each costs a slot on the stack at every call of a value, so there are six (what
 * C may call an OMG proc with). A program with a proc, a method or a call that
 * has more brings the rest in OMG_MORE_...: see c_width in native-c.omg. */
#define OMG_MAX_ARITY 6
#ifndef OMG_MORE_PARAMS
#define OMG_MORE_PARAMS
#define OMG_MORE_NONE
#define OMG_MORE_SHIFTED
#endif

typedef Value (*OmgFn)(Value *captured, int cap_count, int argc,
                       Value a0, Value a1, Value a2, Value a3, Value a4, Value a5 OMG_MORE_PARAMS);

#define OMG_NOINLINE __attribute__((noinline))
#define OMG_COLD     __attribute__((cold, noinline))
#define OMG_NORETURN __attribute__((cold, noinline, noreturn))

typedef struct OmgClosure {
    int rc;
    uint32_t at;         /* its place in omg_nodes */
    OmgFn fn;
    /* Bare source name (no `__mod_N__` mangling). Used as the frame
     * label when this closure is invoked indirectly via CALL_VALUE,
     * so a traceback shows `in tick` rather than `in __mod_2__tick`.
     * Points at a static string in the emitted C — never freed. */
    const char *name;
    int nparams;
    int optional;        /* how many of the last ones have a default value */
    Value *captured;     /* heap-allocated; freed when rc drops to 0 */
    int cap_count;
} OmgClosure;

static inline Value omg_int(int64_t i) {
    Value v;
    v.tag = OMG_INT;
    v.v.i = i;
    return v;
}

static inline Value omg_str_from_obj(OmgStr *s) {
    Value v;
    v.tag = OMG_STR;
    v.v.s = s;
    return v;
}

static inline const char *omg_str_data(Value v) { return v.v.s->data; }
static inline size_t omg_str_len(Value v) { return v.v.s->len; }

/* How much memory there is in blocks of a page or more. Much more of it than
 * at the last search for values that hold each other is a reason for the next
 * (omg_collect). */
#define OMG_BIG_BLOCK 4096
#define OMG_BIG_FIRST ((int64_t)8 << 20)
static int omg_cycles_due = 0;      /* look at the next place where it may be done: */
enum {
    OMG_DUE_YOUNG = 1,              /* a search of the young */
    OMG_DUE_ALL = 2,                /* one of all, in steps */
    OMG_DUE_GROWN = 4,              /* that too, if one of the young did not bring enough */
    OMG_DUE_STEP = 8                /* the next step */
};
static int omg_step_kind = 0;       /* what the search in steps is doing now, or 0 */
static int64_t omg_step_left = 0;   /* how much there is still to do in this step */
static int64_t omg_step_due = 0;    /* larger blocks that were asked for since its last step */
static int64_t omg_big_bytes = 0;
static int64_t omg_big_limit = OMG_BIG_FIRST;

/* There is no memory left: the program ends, and says where it was. */
OMG_NORETURN static void omg_no_memory(void);

/* A block that had `was` bytes, or 0, has `now` bytes, or 0. */
static inline void omg_block(size_t was, size_t now) {
    if (was >= OMG_BIG_BLOCK) omg_big_bytes -= (int64_t)was;
    if (now >= OMG_BIG_BLOCK) {
        if ((omg_big_bytes += (int64_t)now) >= omg_big_limit) omg_cycles_due |= OMG_DUE_GROWN;
        if (omg_step_kind) omg_step_due += (int64_t)now;
    }
}

/* The size of the block with the text of s (see omg_str_extend). */
static inline size_t omg_str_block(const OmgStr *s) {
    return s->room ? (size_t)1 << s->room : s->len;
}

/* Allocate an OmgStr + inline NUL-terminated byte buffer in one malloc. */
static OmgStr *omg_str_alloc_raw(size_t len, size_t chars, char **out_buf) {
    omg_block(0, len);
    OmgStr *s = (OmgStr *)malloc(sizeof(OmgStr) + len + 1);
    if (!s) omg_no_memory();
    char *buf = (char *)(s + 1);
    buf[len] = '\0';
    s->rc = 1;
    s->room = 0;
    s->len = len;
    s->chars = chars;
    s->data = buf;
    if (out_buf) *out_buf = buf;
    return s;
}

/* Copy `len` bytes (may contain embedded NULs) into a fresh OmgStr. */
static Value omg_str_n(const char *data, size_t len) {
    char *buf;
    OmgStr *s = omg_str_alloc_raw(len, OMG_STR_CHARS_UNSET, &buf);
    if (len > 0) memcpy(buf, data, len);
    return omg_str_from_obj(s);
}

/* Copy `len` bytes into a fresh OmgStr with a known codepoint count. */
static Value omg_str_n_chars(const char *data, size_t len, size_t chars) {
    char *buf;
    OmgStr *s = omg_str_alloc_raw(len, chars, &buf);
    if (len > 0) memcpy(buf, data, len);
    return omg_str_from_obj(s);
}

/* Wrap a NUL-terminated buffer from malloc (`data[len] == '\0'`) without
 * copying its contents. The string frees it. */
static Value omg_str_take(const char *data, size_t len) {
    omg_block(0, len);
    OmgStr *s = (OmgStr *)malloc(sizeof(OmgStr));
    if (!s) omg_no_memory();
    s->rc = 1;
    s->room = 0;
    s->len = len;
    s->chars = OMG_STR_CHARS_UNSET;
    s->data = data;
    return omg_str_from_obj(s);
}

static Value omg_str(const char *s) {
    if (!s) s = "";
    return omg_str_n(s, strlen(s));
}

/* Zero-allocation wrapper for generated C string literals (NUL-safe). */
#define omg_str_lit(lit, n) __extension__({ \
    static OmgStr _omg_lit = { OMG_RC_STATIC, 0, (size_t)(n), OMG_STR_CHARS_UNSET, (lit) }; \
    omg_str_from_obj(&_omg_lit); \
})

static inline int omg_str_cmp_raw(const char *a, size_t la, const char *b, size_t lb) {
    size_t min_len = la < lb ? la : lb;
    if (min_len > 0) {
        int c = memcmp(a, b, min_len);
        if (c != 0) return c < 0 ? -1 : 1;
    }
    if (la < lb) return -1;
    if (la > lb) return 1;
    return 0;
}

static inline int omg_str_eq_raw(const OmgStr *a, const OmgStr *b) {
    if (a == b) return 1;
    if (a->len != b->len) return 0;
    return a->len == 0 || memcmp(a->data, b->data, a->len) == 0;
}

static inline Value omg_bool(int b) {
    Value v;
    v.tag = OMG_BOOL;
    v.v.b = b ? 1 : 0;
    return v;
}

static inline Value omg_float(double f) {
    Value v;
    v.tag = OMG_FLOAT;
    v.v.f = f;
    return v;
}

/* Reinterpret a 64-bit integer as a double — used by PUSH_FLOAT, which
 * carries the IEEE-754 bit pattern in the bytecode rather than a
 * literal numeric form. memcpy is the portable, strict-aliasing-safe
 * way to do this; cc -O2 inlines it to a register move. */
static inline double omg_f64_from_bits(int64_t bits) {
    double f;
    memcpy(&f, &bits, sizeof(double));
    return f;
}

static inline Value omg_float_from_bits(int64_t bits) {
    return omg_float(omg_f64_from_bits(bits));
}

static inline Value omg_none(void) {
    Value v;
    v.tag = OMG_NONE;
    return v;
}

/* The initial contents of every variable slot (see OMG_UNSET). File-
 * level globals get the same state from OMG_UNSET_INIT. */
static inline Value omg_unset(void) {
    Value v;
    v.tag = OMG_UNSET;
    v.v.i = 0;
    return v;
}
#define OMG_UNSET_INIT { OMG_UNSET, { 0 } }

/* Milliseconds on a clock that nobody sets. */
static int64_t omg_ticks(void) {
#ifdef _WIN32
    /* GetTickCount64 moves in steps of about 15 ms. */
    LARGE_INTEGER rate, now;
    QueryPerformanceFrequency(&rate);
    QueryPerformanceCounter(&now);
    return (int64_t)(now.QuadPart / rate.QuadPart * 1000 + now.QuadPart % rate.QuadPart * 1000 / rate.QuadPart);
#else
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (int64_t)t.tv_sec * 1000 + t.tv_nsec / 1000000;
#endif
}

/* Every list, dict and closure, for omg_collect: its address, with what it
 * is in the low bits. A node knows its place here, so that it can be taken
 * out when it is freed. The old ones come first, up to omg_old, and never
 * move: a place there that is free again has OMG_NODE_NONE and says which is
 * the next free one. After them come the young, and when one of these is
 * freed, the last one takes its place. */
enum { OMG_NODE_LIST, OMG_NODE_DICT, OMG_NODE_CLOSURE, OMG_NODE_NONE, OMG_NODE_BITS = 3 };
/* A node's place: in each kind it follows the count, which is first. */
#define OMG_AT(node) (((uint32_t *)((node) & ~(uintptr_t)OMG_NODE_BITS))[1])
#ifdef OMG_SEARCH_EVERY     /* for tests: at every so many chances, due or not */
static unsigned omg_chances = 0;
#define OMG_YOUNG_MOST 500
#else
#define OMG_YOUNG_MOST 16384        /* search the young after so many more */
#endif
#define OMG_OLD_FIRST 65536         /* and all when so many of the old may be garbage */
static uintptr_t *omg_nodes = NULL;
static uint32_t omg_nodes_len = 0, omg_nodes_cap = 0;
static uint32_t omg_nodes_limit = OMG_YOUNG_MOST;
static uint32_t omg_old = 0;                /* where the young begin, */
static uint32_t omg_old_free = 0;           /* 1 more than a free place before that, */
static uint32_t omg_old_used = 0;           /* how many are not free, */
static uint32_t omg_old_limit = OMG_OLD_FIRST;
static uint32_t omg_old_most = OMG_OLD_FIRST * 4;   /* and never more without a search */
static uint32_t omg_seen = 0;               /* the young before this were in a search */
static int64_t omg_whole_ms = 0;            /* when the last search of all was over, */
static int omg_whole_poor = 0;              /* and whether it found little */
static int omg_search_poor = 0;             /* how many of the young found little, up to 3, */
static int omg_search_skip = 0;             /* and how many to leave out for that */

OMG_NOINLINE static void omg_nodes_grow(void) {
    /* They are counted with 31 bits, which is enough for 100 GB of the smallest. */
    int many = omg_nodes_cap >= 1u << 30;
    omg_nodes_cap = omg_nodes_cap ? omg_nodes_cap * 2 : 1024;
    if (!many) omg_nodes = (uintptr_t *)realloc(omg_nodes, omg_nodes_cap * sizeof(uintptr_t));
    if (many || !omg_nodes) omg_no_memory();
}

/* There is more that is old than there should be without a search of all. When
 * the last of these found little, there must also have been ten times as much
 * time as it takes, so that a program that only grows does not spend much on
 * them. But 4 times as much as the last one left is never without a search. */
static void omg_old_due(void) {
    int64_t passed = omg_whole_poor ? omg_ticks() - omg_whole_ms : 0;
    if (omg_whole_poor && passed >= 0 && passed < omg_old_used >> 10 && omg_old_used < omg_old_most)
        omg_old_limit = omg_old_used + omg_old_used / 4;
    else
        omg_cycles_due |= OMG_DUE_ALL;
}

static inline void omg_node_to(uint32_t at, uintptr_t node) {
    omg_nodes[at] = node;
    OMG_AT(node) = at;
}

/* The young before `end` are old from now on. They fill the free places, and
 * others of the young the ones that they leave. */
static void omg_nodes_age(uint32_t end) {
    omg_old_used += end - omg_old;
    while (omg_old_free && end > omg_old) {
        uint32_t at = omg_old_free - 1;
        omg_old_free = (uint32_t)(omg_nodes[at] >> 2);
        omg_node_to(at, omg_nodes[--end]);
        if (--omg_nodes_len != end) omg_node_to(end, omg_nodes[omg_nodes_len]);
    }
    omg_old = end;
    omg_seen = omg_nodes_len;
    omg_nodes_limit = omg_nodes_len + OMG_YOUNG_MOST;
    if (omg_old_used > omg_old_limit) omg_old_due();
}

OMG_NOINLINE static void omg_nodes_many(void) {
    if (omg_search_skip > 0) {
        omg_search_skip--;
        omg_nodes_age(omg_nodes_len);
    } else {
        omg_cycles_due |= OMG_DUE_YOUNG;
        omg_nodes_limit = UINT32_MAX;       /* until it was done */
    }
}

static inline uint32_t omg_node_add(const void *node, int kind) {
    if (omg_nodes_len >= omg_nodes_limit) omg_nodes_many();
    if (omg_nodes_len == omg_nodes_cap) omg_nodes_grow();
    omg_nodes[omg_nodes_len] = (uintptr_t)node | (uintptr_t)kind;
    return omg_nodes_len++;
}

/* Build a closure value. `captured` may be NULL when cap_count == 0
 * (top-level procs that don't capture anything). `name` is the bare
 * source name used by traceback rendering. Refcounted: the caller
 * receives a closure with rc=1; transferring that reference into a
 * slot doesn't bump it, but copying it (LOAD, etc.) does. */
static inline Value omg_closure(OmgFn fn, const char *name, int nparams, Value *captured, int cap_count) {
    OmgClosure *c = (OmgClosure *)malloc(sizeof(OmgClosure));
    if (!c) omg_no_memory();
    c->rc = 1;
    c->at = omg_node_add(c, OMG_NODE_CLOSURE);
    c->fn = fn;
    c->name = name;
    c->nparams = nparams;
    c->optional = 0;
    c->captured = captured;
    c->cap_count = cap_count;
    Value v;
    v.tag = OMG_CLOSURE;
    v.v.c = c;
    return v;
}

/* The same proc, whose last `optional` arguments may be missing: its C
 * function then goes on in the version of it that takes fewer. */
static inline Value omg_with_optional(Value proc, int optional) {
    proc.v.c->optional = optional;
    return proc;
}

/* Forward-declared so omg_truthy / omg_emit can poke at sizes. */
static int omg_list_len(struct OmgList *l);
static int omg_dict_len(struct OmgDict *d);
static int omg_bytes_len(struct OmgBytes *b);

/* Forward declarations so omg_raise can stringify any Value. Defined
 * later, alongside the rest of the string utilities. */
static const char *omg_value_to_bytes(Value v, char *buf, size_t bufsize, size_t *out_len);
static const char *omg_value_to_cstr(Value v, char *buf, size_t bufsize);
static void omg_bytes_done(Value v, const char *text);
static inline void omg_dec(Value v);
static inline void omg_inc(Value v);

/* === Source map + call-frame stack ========================================
 * For Python-style tracebacks. The transpiler emits a `omg_src_files`
 * table per program and threads `omg_current_file_idx` /
 * `omg_current_line` through the code so any panic site knows where
 * it fired. The frame stack is maintained by CALL / CALL_VALUE / RET
 * around each user-proc dispatch — TCALL replaces the top frame in
 * place so tail-call optimisation doesn't lose the caller's name.
 */

/* Populated by the transpiler at the top of the emitted C. NULL when
 * a program has no source map (e.g. a hand-rolled C harness running
 * omg_rt.h directly). */
static const char *const *omg_src_files = NULL;
static int omg_src_files_n = 0;

static uint32_t omg_current_file_idx = 0;
/* The line in the low 21 bits and the column above them, which is 0 when it is not known:
 * a place, as in the bytecode (docs/adr/0090). So are the `ln` of what follows. */
static uint32_t omg_current_line = 0;
#define OMG_LINE_IN(place) ((unsigned)((place) & 2097151u))
#define OMG_COLUMN_IN(place) ((unsigned)((place) >> 21))

typedef struct OmgFrame {
    const char *name;        /* bare function name (no module prefix) */
    uint32_t call_file_idx;  /* file containing the call instruction */
    uint32_t call_line;      /* line of the call instruction */
} OmgFrame;

#define OMG_MAX_FRAMES 1024
#ifdef OMG_COROUTINES
/* Each coroutine has frames of its own, few at first. */
static OmgFrame omg_first_frames[OMG_MAX_FRAMES];
static OmgFrame *omg_frame_stack = omg_first_frames;
static int omg_frame_max = OMG_MAX_FRAMES;
#else
static OmgFrame omg_frame_stack[OMG_MAX_FRAMES];
#define omg_frame_max OMG_MAX_FRAMES
#endif
static int omg_frame_top = 0;
/* Calls deeper than OMG_MAX_FRAMES are counted here instead of being
 * recorded, so each pop still pairs with its own push and the recorded
 * frames are intact once the recursion unwinds. Only tracebacks care,
 * and they only say how many there are. */
static int omg_frame_dropped = 0;

#ifdef OMG_COROUTINES
__attribute__((cold, noinline)) static void omg_frames_more(void) {
    if (omg_frame_max == OMG_MAX_FRAMES) return;
    int more = omg_frame_max * 4;
    OmgFrame *frames = (OmgFrame *)realloc(omg_frame_stack, (size_t)more * sizeof *frames);
    if (!frames) omg_no_memory();
    omg_frame_stack = frames;
    omg_frame_max = more;
}
#endif

static inline void omg_frame_push(const char *name, uint32_t fi, uint32_t ln) {
#ifdef OMG_COROUTINES
    if (__builtin_expect(omg_frame_top == omg_frame_max, 0)) omg_frames_more();
#endif
    if (__builtin_expect(omg_frame_top < omg_frame_max, 1)) {
        OmgFrame *f = &omg_frame_stack[omg_frame_top++];
        f->name = name;
        f->call_file_idx = fi;
        f->call_line = ln;
        return;
    }
    omg_frame_dropped++;
}

static inline void omg_frame_pop(void) {
    if (__builtin_expect(omg_frame_dropped == 0, 1)) {
        if (__builtin_expect(omg_frame_top > 0, 1)) omg_frame_top--;
        return;
    }
    omg_frame_dropped--;
}

/* TCALL replaces the top frame's display name without touching the
 * call-site — the original caller is still the one we'll eventually
 * return to. Mirrors the Rust VM's TCO behaviour. */
static inline void omg_frame_set_top_name(const char *name) {
    if (omg_frame_top > 0) {
        omg_frame_stack[omg_frame_top - 1].name = name;
    }
}

static inline const char *omg_lookup_file(uint32_t fi) {
    if (!omg_src_files || fi >= (uint32_t)omg_src_files_n) return "<unknown>";
    return omg_src_files[fi];
}

/* What is said about an error is collected and then is one write: programs
 * that share a log would take the lines of each other apart. */
static struct { char *p; size_t len, cap; } omg_err;
/* Unless there is no memory left. Then it goes through this, piece by piece. */
static char omg_last_room[8192];

static void omg_err_put(const char *p, size_t n) {
    if (omg_err.p == omg_last_room && omg_err.cap - omg_err.len < n) {
        fwrite(omg_err.p, 1, omg_err.len, stderr);
        omg_err.len = 0;
        if (n > omg_err.cap) {
            fwrite(p, 1, n, stderr);
            return;
        }
    } else if (omg_err.cap - omg_err.len < n) {
        size_t cap = omg_err.cap * 2 + n + 256;
        char *more = (char *)realloc(omg_err.p, cap);
        if (!more) omg_no_memory();
        omg_err.p = more;
        omg_err.cap = cap;
    }
    memcpy(omg_err.p + omg_err.len, p, n);
    omg_err.len += n;
}

static void omg_err_text(const char *s) { omg_err_put(s, strlen(s)); }

/* The last of it, and out with everything. */
static void omg_err_line(const char *p, size_t n) {
    omg_err_put(p, n);
    omg_err_put("\n", 1);
    fwrite(omg_err.p, 1, omg_err.len, stderr);
    fflush(stderr);
    omg_err.len = 0;
}

/* A Python-style traceback for stderr. Identical layout to the
 * Rust runtime's `format_traceback` (rust/src/vm.rs) so AOT, native
 * interp, and Rust all share the same error UX. */
static void omg_trace_line(uint32_t file, uint32_t place, const char *name) {
    /* Line 0 is in a proc that the compiler wrote, as for `x is C`. */
    if (OMG_LINE_IN(place) == 0) return;
    char number[48];
    int n = snprintf(number, sizeof(number), "\", line %u", OMG_LINE_IN(place));
    if (OMG_COLUMN_IN(place) > 0) n += snprintf(number + n, sizeof(number) - (size_t)n, ", column %u", OMG_COLUMN_IN(place));
    snprintf(number + n, sizeof(number) - (size_t)n, ", in ");
    omg_err_text("  File \"");
    omg_err_text(omg_lookup_file(file));
    omg_err_text(number);
    omg_err_text(name);
    omg_err_text("\n");
}
/* Where the error that was caught last came from: the lines from the proc with
 * the `try` to the one that raised it, from the outside in. One that is raised
 * again is shown with them, and not as if it began there. It is known by the
 * address of its text; nothing holds that for this. Others can be caught before
 * that, so the handler keeps the places (error_trail) and gives them back. */
#define OMG_TRAIL_MAX 32
static struct {
    const OmgStr *of;
    int n;
    OmgFrame at[OMG_TRAIL_MAX];     /* the place, and the proc that it is in */
} omg_trail;
static int omg_again = 0;           /* is this error one that is raised again? */
#define OMG_AGAIN_HERE 2            /* and is where that happens a place to show as well? */

static const char *omg_frame_name(int frames) {
    return frames > 0 ? omg_frame_stack[frames - 1].name : "<top-level>";
}

/* The error `full` goes from here to a `try` with `depth` frames. */
static void omg_trail_note(const OmgStr *full, int depth) {
    OmgFrame old[OMG_TRAIL_MAX];
    int kept = omg_again ? omg_trail.n : 0, n = 0, i;
    memcpy(old, omg_trail.at, (size_t)kept * sizeof(OmgFrame));
    int first = omg_frame_top - (OMG_TRAIL_MAX - 1 - kept);
    for (i = first > depth ? first : depth; i < omg_frame_top; i++) {
        omg_trail.at[n] = omg_frame_stack[i];
        omg_trail.at[n++].name = omg_frame_name(i);
    }
    if (omg_again != 1) {
        omg_trail.at[n].call_file_idx = omg_current_file_idx;
        omg_trail.at[n].call_line = omg_current_line;
        omg_trail.at[n++].name = omg_frame_name(omg_frame_top);
    }
    for (i = 0; i < kept && n < OMG_TRAIL_MAX; i++) omg_trail.at[n++] = old[i];
    omg_trail.n = n;
    omg_trail.of = full;
}

/* Of many calls a traceback shows this many of the outermost and as many of the
 * innermost, and says how many there are between them. As in the other runtimes. */
#define OMG_TRACE_ENDS 20

#define OMG_TRACEBACK_HEAD "Traceback (most recent call last):\n"

/* The calls in `frames`, but for the first. `here`: how many places come after them. */
static void omg_trace_calls(const OmgFrame *frames, int top, int dropped, int here) {
    /* Each intermediate frame's call site sits inside the previous
     * frame's function; name it accordingly. */
    /* The calls that were too deep to be recorded are the innermost. */
    int tail = top;
    if (dropped == 0) tail -= OMG_TRACE_ENDS - here;
    for (int i = 1; i < top; i++) {
        const OmgFrame *f = &frames[i];
        if (i < OMG_TRACE_ENDS || i >= tail) {
            omg_trace_line(f->call_file_idx, f->call_line, frames[i - 1].name);
        } else if (i == OMG_TRACE_ENDS) {
            int more = tail - OMG_TRACE_ENDS + dropped;
            char text[48];
            snprintf(text, sizeof(text), "  ... %d more call%s ...\n", more, more == 1 ? "" : "s");
            omg_err_text(text);
        }
    }
}

#ifdef OMG_COROUTINES
static int omg_trace_outer(void);
#endif

static void omg_emit_traceback(const char *fullmsg) {
    omg_err_text(OMG_TRACEBACK_HEAD);
#ifdef OMG_COROUTINES
    int outer = omg_trace_outer();
#else
    int outer = 0;
#endif
    /* Top-level entry: where main called the outermost frame from. */
    if (omg_frame_top > 0 && !outer) {
        const OmgFrame *first = &omg_frame_stack[0];
        omg_trace_line(first->call_file_idx, first->call_line, "<top-level>");
    }
    omg_trace_calls(omg_frame_stack, omg_frame_top, omg_frame_dropped, omg_again == 1 ? 0 : 1);
    /* Error site: pc -> omg_current_*, function is whichever frame
     * we're currently inside (or top-level for zero-frame errors). */
    if (omg_again != 1) {
        omg_trace_line(omg_current_file_idx, omg_current_line, omg_frame_name(omg_frame_top));
    }
    for (int i = 0; omg_again && i < omg_trail.n; i++) {
        const OmgFrame *f = &omg_trail.at[i];
        omg_trace_line(f->call_file_idx, f->call_line, f->name);
    }
    omg_err_line(fullmsg, strlen(fullmsg));
}

/* Says it for a program inside of this one (at_no_memory). */
static void (*omg_where_else)(void) = NULL;

/* No `except` takes this: there would be no memory for what it does either. */
OMG_NORETURN static void omg_no_memory(void) {
    static const char text[] = "out of memory";
    fflush(stdout);
    omg_err.p = omg_last_room;
    omg_err.cap = sizeof(omg_last_room);
    omg_err.len = 0;
    omg_again = 0;
    if (omg_where_else) {
        void (*ask)(void) = omg_where_else;
        omg_where_else = NULL;
        ask();
    }
    if (omg_src_files != NULL) omg_emit_traceback(text);
    else omg_err_line(text, sizeof(text) - 1);
    exit(1);
}

/* === Exception handling ===================================================
 * try/except is implemented with setjmp/longjmp. A proc with a `try` calls
 * setjmp once, at its start. Each SETUP_EXCEPT puts an OmgBlock on the block
 * stack, with the number of the `try` in its proc and the current depth of
 * the operand stack; POP_BLOCK takes it away on clean exit. RAISE and runtime
 * panics take the most recent block and longjmp to its proc, where a switch
 * over the number goes on to the handler.
 *
 * longjmp leaves the C frames in between as they are, and with them what
 * their variables and temporaries own. So in a program with a `try` a proc
 * keeps those not in C variables but in a row of its own (OMG_ROW), and
 * omg_throw gives back what is in the rows of the procs that end.
 */

/* The head of a row. After it come the parameters and variables of the
 * proc, which are values all the time, and then what its expressions work
 * with. Of that, `held` says what is there now: a bit for each, or with
 * OMG_ROW_COUNTS in `temps` how many from the first on. It has to be right
 * wherever an error can come from, and says what the proc owns there: what
 * a call takes over is no longer part of it. The rows lie one after the
 * other; none has its address in the C stack, so `return f(x)` can still
 * be a jump. */
typedef struct OmgRow {
    uint32_t vars;
    uint32_t temps;
    uint64_t held;
} OmgRow;

#define OMG_ROW_HEAD ((sizeof(OmgRow) + sizeof(Value) - 1) / sizeof(Value))
#define OMG_ROW_COUNTS (1u << 31)
static Value *omg_rows = NULL;          /* where the next row goes */
static Value *omg_rows_end = NULL;      /* procs that start a row behind it are too deep */
static Value *omg_args = NULL;          /* the arguments of the last call by value */

/* In a proc: omg_row is what follows the head of its row. */
#define OMG_ROW_NEW() (omg_rows + OMG_ROW_HEAD)
#define OMG_ROW(VARS, TEMPS, HOW) \
    do { \
        OmgRow *row_ = (OmgRow *)omg_row - 1; \
        row_->vars = (VARS); \
        row_->temps = (TEMPS) | (HOW); \
        row_->held = 0; \
        omg_rows = omg_row + (VARS) + (TEMPS); \
    } while (0)
#define OMG_HOLD(WHAT) (((OmgRow *)omg_row - 1)->held = (uint64_t)(WHAT))
#define OMG_ROW_END() (omg_rows = omg_row - OMG_ROW_HEAD)

typedef struct OmgBlock {
    jmp_buf *jb;           /* of the proc with the `try` */
    int number;            /* of the `try` in its proc, from 1 on */
    int saved_sp;
    Value *saved_rows;     /* omg_rows at try-entry */
    Value *row;            /* omg_row of the proc with the `try`, or NULL */
    int saved_frame_top;   /* depth of omg_frame_stack at try-entry */
    int saved_frame_dropped; /* omg_frame_dropped at try-entry */
#ifdef OMG_COROUTINES
    int saved_held;        /* omg_co_held at try-entry */
#endif
} OmgBlock;

#ifdef OMG_COROUTINES
/* Is there a call of C or of the runtime below what runs now, on the same stack?
 * Then nobody can stand still here: it would go on when others have ended. */
static int omg_co_held = 0;
#endif

static OmgBlock *omg_block_stack = NULL;    /* as long as it has to be */
static int omg_block_max = 0;
static int omg_block_top = 0;

/* Heap-allocated string carrying the panic's "Display" form. The except
 * handler reads this off the stack — it's pushed there at the start of the
 * proc, immediately after longjmp returns. */
static Value omg_pending_error;
static int omg_caught;                 /* the `number` of its block */
static int omg_caught_sp;              /* and its `saved_sp` */

static void omg_block_open(jmp_buf *jb, int number, int sp, Value *row) {
    if (omg_block_top == omg_block_max) {
        int more = omg_block_max ? omg_block_max * 2 : 64;
        OmgBlock *blocks = (OmgBlock *)realloc(omg_block_stack, (size_t)more * sizeof *blocks);
        if (!blocks) omg_no_memory();
        omg_block_stack = blocks;
        omg_block_max = more;
    }
    OmgBlock *b = &omg_block_stack[omg_block_top++];
    b->jb = jb;
    b->number = number;
    b->saved_sp = sp;
    b->saved_rows = omg_rows;
    b->row = row;
    b->saved_frame_top = omg_frame_top;
    b->saved_frame_dropped = omg_frame_dropped;
#ifdef OMG_COROUTINES
    b->saved_held = omg_co_held;
#endif
}

/* POP_BLOCK: the `try` ended without an error. */
static void omg_block_close(void) {
    omg_block_top--;
}

/* Build "<prefix>: <msg>" as an OmgStr on the heap. */
static OmgStr *omg_format_error_n(const char *prefix, const char *msg, size_t lm) {
    size_t lp = strlen(prefix);
    char *buf;
    OmgStr *s = omg_str_alloc_raw(lp + 2 + lm, OMG_STR_CHARS_UNSET, &buf);
    memcpy(buf, prefix, lp);
    buf[lp] = ':';
    buf[lp + 1] = ' ';
    if (lm > 0) memcpy(buf + lp + 2, msg, lm);
    return s;
}

static void omg_give_back(OmgBlock *b);

/* Centralised "raise this error" routine (length-aware, NUL-safe). If a
 * try block is active, longjmp to its handler; otherwise print the
 * formatted message to stderr and exit with status 1 (mirroring the OMG
 * VM's main-loop failure path). All recoverable errors in this runtime
 * go through here, so they're catchable from OMG. */
OMG_NORETURN static void omg_throw(OmgStr *full) {
    if (omg_block_top > 0) {
        omg_pending_error = omg_str_from_obj(full);
        OmgBlock *b = &omg_block_stack[--omg_block_top];
        omg_trail_note(full, b->saved_frame_top);
        omg_give_back(b);
        omg_again = 0;
        /* Restore the frame stack to its depth at SETUP_EXCEPT so a
         * later uncaught panic doesn't include frames pushed inside
         * the now-unwound try body. */
        if (omg_frame_top > b->saved_frame_top) {
            omg_frame_top = b->saved_frame_top;
        }
        omg_frame_dropped = b->saved_frame_dropped;
#ifdef OMG_COROUTINES
        omg_co_held = b->saved_held;
#endif
        omg_caught = b->number;
        omg_caught_sp = b->saved_sp;
        longjmp(*b->jb, 1);
    }
    /* Uncaught — emit a traceback if we have any source map info to
     * work with, otherwise fall back to the bare "Kind: msg" line so
     * harness/test programs without source data stay readable. */
    if (omg_src_files != NULL) {
        omg_emit_traceback(full->data);
    } else {
        omg_err_line(full->data, full->len);
    }
    exit(1);
}

OMG_NORETURN static void omg_panic_n(const char *prefix, const char *msg, size_t lm) {
    omg_throw(omg_format_error_n(prefix, msg, lm));
}

OMG_NORETURN static void omg_panic(const char *prefix, const char *msg) {
    omg_panic_n(prefix, msg, strlen(msg));
}

/* Convenience wrapper: format with printf-style args, then panic. */
OMG_NORETURN static void omg_panicf(const char *prefix, const char *fmt, ...) {
    char buf[512];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf, sizeof(buf), fmt, ap);
    va_end(ap);
    omg_panic(prefix, buf);
}

/* === What the system refuses ==============================================
 * An error of a group (FileError, NetError, ProcessError or SystemError), and
 * of the part of it that the system's number means: the same words on every
 * system, as os_err_part has them in x64/linux.omg and x64/windows.omg (ADR
 * 93), or none. The text is "<what>: <the system's words> (os error N)". */
static const char *omg_err_part(int e) {
    switch (e) {
        case ENOENT: case ESRCH: case ENXIO: case ENODEV:
#ifdef EIDRM
        case EIDRM:
#endif
#ifdef ENOMEDIUM
        case ENOMEDIUM:
#endif
            return ".NotFound";
        case EEXIST: return ".Exists";
        case EACCES: case EPERM: case EROFS: return ".Denied";
        case EISDIR: case ENOTDIR: case ELOOP: case ENOTTY: case ENOEXEC:
#ifdef EBADARCH
        case EBADARCH:
#endif
            return ".WrongKind";
        case ENOTEMPTY: return ".NotEmpty";
        case ENOSPC: case EFBIG:
#ifdef EDQUOT
        case EDQUOT:
#endif
            return ".Full";
        case EBUSY: case EADDRINUSE:
#ifdef ETXTBSY
        case ETXTBSY:
#endif
            return ".Busy";
        case EXDEV: return ".OtherDisk";
        /* EAGAIN is one more process than allowed: a call that would have had
         * to wait is no error. */
        case EMFILE: case ENFILE: case ENOMEM: case EAGAIN: case ENOBUFS: return ".Limit";
        case ECONNREFUSED: return ".Refused";
        case EPIPE: case ECONNRESET: case ECONNABORTED: case ENOTCONN:
#ifdef ESHUTDOWN
        case ESHUTDOWN:
#endif
            return ".Closed";
        case ENETUNREACH: case EHOSTUNREACH: case ENETDOWN: case EADDRNOTAVAIL:
#ifdef EHOSTDOWN
        case EHOSTDOWN:
#endif
            return ".Unreachable";
        case ETIMEDOUT: return ".Timeout";
        case EIO:
#ifdef EUCLEAN
        case EUCLEAN:
#endif
            return ".Damaged";
        case ENOSYS: case EOPNOTSUPP: case EAFNOSUPPORT: case EPROTONOSUPPORT:
#if defined(ENOTSUP) && ENOTSUP != EOPNOTSUPP
        case ENOTSUP:
#endif
            return ".Unsupported";
    }
    return "";
}

/* e is a value of errno. */
OMG_NORETURN static void omg_fail(const char *group, int e, const char *fmt, ...) {
    char what[512], kind[64];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(what, sizeof(what), fmt, ap);
    va_end(ap);
    snprintf(kind, sizeof(kind), "%s%s", group, e < 0 ? ".NotFound" : omg_err_part(e));
    if (e < 0) e = -e;                                 /* omg_path_why */
    omg_panicf(kind, "%s: %s (os error %d)", what, strerror(e), e);
}

#ifdef _WIN32
static const char *omg_win_part(unsigned long e) {
    switch (e) {
        case 2: case 3: case 15: case 21: case 53: case 67: case 123: case 126: case 127: case 161: case 1168: case 11001: case 11004: return ".NotFound";
        case 80: case 183: return ".Exists";
        case 5: case 19: case 65: case 86: case 225: case 740: case 1260: case 1314: case 1326: case 4551: case 10013: return ".Denied";
        case 193: case 216: case 267: case 336: case 1920: return ".WrongKind";
        case 145: return ".NotEmpty";
        case 39: case 112: case 1295: return ".Full";
        case 32: case 33: case 170: case 231: case 303: case 1224: case 10048: return ".Busy";
        case 17: return ".OtherDisk";
        case 4: case 8: case 14: case 1450: case 1455: case 1816: case 10024: case 10055: return ".Limit";
        case 1225: case 10061: return ".Refused";
        case 64: case 109: case 232: case 233: case 1236: case 10052: case 10053: case 10054: case 10057: case 10058: return ".Closed";
        case 1231: case 1232: case 10049: case 10050: case 10051: case 10064: case 10065: return ".Unreachable";
        case 121: case 1460: case 10060: case 11002: return ".Timeout";
        case 23: case 55: case 1117: case 1167: case 1392: case 1393: return ".Damaged";
        case 1: case 50: case 120: case 10043: case 10045: case 10046: case 10047: return ".Unsupported";
    }
    return "";
}

/* e is what GetLastError or WSAGetLastError says. */
/* What the system says about an error of its own, in UTF-8. */
static void omg_win_text(unsigned long e, char *text, int size) {
    wchar_t wtext[256];
    DWORD n = FormatMessageW(FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS, NULL, e, 0, wtext, 256, NULL);
    while (n > 0 && (wtext[n - 1] == L'\r' || wtext[n - 1] == L'\n' || wtext[n - 1] == L' ')) n--;
    if (n == 256) n--;
    wtext[n] = 0;
    if (n == 0 || WideCharToMultiByte(CP_UTF8, 0, wtext, -1, text, size, NULL, NULL) <= 0) strcpy(text, "error");
}

OMG_NORETURN static void omg_fail_win(const char *group, unsigned long e, const char *fmt, ...) {
    char what[512], kind[64], text[512];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(what, sizeof(what), fmt, ap);
    va_end(ap);
    snprintf(kind, sizeof(kind), "%s%s", group, omg_win_part(e));
    omg_win_text(e, text, (int)sizeof(text));
    omg_panicf(kind, "%s: %s (os error %lu)", what, text, e);
}
#endif

/* === Native stack guard ====================================================
 * Every OMG call is a C call, so OMG recursion consumes the C stack.
 * Without a check, recursing too deep is a segfault with no message.
 * Each emitted function starts with OMG_STACK_CHECK(file, line), which compares
 * its frame address against a limit computed once in main() and raises
 * a normal (catchable) RuntimeError when the stack is nearly used up.
 *
 * On Linux the main thread's stack grows on demand up to the soft
 * RLIMIT_STACK *currently* in force, so omg_stack_init first raises a
 * small soft limit to 64 MiB (the size of the thread the Rust VM runs
 * on) to allow deeper recursion. On macOS the size is written into the
 * executable, where `omg --build` asks the linker for 64 MiB as well; the
 * limit says nothing about it, so the system is asked. Elsewhere the size
 * is fixed when the process starts, and the limit is used as found.
 *
 * On Windows a thread's stack is reserved in one piece when the thread
 * is created, so the runtime asks the system where that reservation
 * ends. main() (at the end of the platform layer) runs the program on
 * a thread with a 64 MiB stack for the same reason as the Linux case. */
static uintptr_t omg_stack_limit = 0;

#ifdef _WIN32
static void omg_stack_init(void *base) {
    /* The region a local variable lives in is the thread's stack; its
     * AllocationBase is the lowest address of the whole reservation. */
    MEMORY_BASIC_INFORMATION mbi;
    uintptr_t b = (uintptr_t)base;
    if (VirtualQuery((LPCVOID)b, &mbi, sizeof(mbi)) == 0) { omg_stack_limit = 0; return; }
    uintptr_t low = (uintptr_t)mbi.AllocationBase;
    size_t size = b > low ? (size_t)(b - low) : 0;
    size_t reserve = size >= (size_t)4 * 1024 * 1024 ? (size_t)1024 * 1024 : size / 4;
    omg_stack_limit = low + reserve;
}
#else
static void omg_stack_init(void *base) {
    size_t size = (size_t)8 * 1024 * 1024;
    struct rlimit rl;
    if (getrlimit(RLIMIT_STACK, &rl) == 0) {
#ifdef __linux__
        rlim_t want = (rlim_t)64 * 1024 * 1024;
        if (rl.rlim_cur != RLIM_INFINITY && rl.rlim_cur < want) {
            struct rlimit raised = rl;
            raised.rlim_cur = (rl.rlim_max == RLIM_INFINITY || rl.rlim_max >= want) ? want : rl.rlim_max;
            if (setrlimit(RLIMIT_STACK, &raised) == 0) rl = raised;
        }
#endif
        if (rl.rlim_cur == RLIM_INFINITY) size = (size_t)256 * 1024 * 1024;
        else size = (size_t)rl.rlim_cur;
    }
#ifdef __APPLE__
    size_t whole = pthread_get_stacksize_np(pthread_self());
    if (whole > 0) size = whole;
#endif
    /* Keep room for the environment block above main's frame and for
     * the frames that format and report the error. */
    size_t reserve = size >= (size_t)4 * 1024 * 1024 ? (size_t)1024 * 1024 : size / 4;
    size -= reserve;
    uintptr_t b = (uintptr_t)base;
    omg_stack_limit = b > size ? b - size : 0;
}
#endif

OMG_NORETURN static void omg_stack_overflow(int file, int line) {
    omg_current_file_idx = file;
    omg_current_line = line;
    omg_panic("RuntimeError", "maximum recursion depth exceeded");
}

/* Room for the rows of as many procs as the C stack has room for: each
 * needs some of both. Only what is used is ever there. `most` is the length
 * of the longest row; procs without a check of their own call each other
 * less deep than 24 of those. */
static size_t omg_rows_spare = 0;       /* what lies behind omg_rows_end */
static void omg_rows_start(int most) {
    size_t spare = omg_rows_spare = ((size_t)most + OMG_ROW_HEAD) * 24;
    size_t n = (size_t)64 * 1024 * 1024 / sizeof(Value);
    while (!(omg_rows = (Value *)malloc((n + spare) * sizeof(Value)))) {
        if (n < 4096) omg_no_memory();
        n /= 2;
    }
    omg_rows_end = omg_rows + n;
}

#if defined(OMG_COROUTINES) && defined(_WIN32)
static int omg_rows_more(void);
static OMG_COLD void omg_rows_over(int file, int line) {
    if (!omg_rows_more()) omg_stack_overflow(file, line);
}
#else
#define omg_rows_over omg_stack_overflow
#endif

#define OMG_ROW_CHECK(file, line) \
    do { \
        if (__builtin_expect(omg_rows > omg_rows_end, 0)) omg_rows_over(file, line); \
    } while (0)

#define OMG_STACK_CHECK(file, line) \
    do { \
        if (__builtin_expect((uintptr_t)__builtin_frame_address(0) < omg_stack_limit, 0)) omg_stack_overflow(file, line); \
    } while (0)

static const char *omg_kind_prefix(int kind) {
    switch (kind) {
        case 0: return "RuntimeError";
        case 1: return "SyntaxError";
        case 2: return "TypeError";
        case 3: return "UndefinedIdentError";
        case 4: return "ValueError";
        case 5: return "ModuleImportError";
        default: return "RuntimeError";
    }
}

/* RAISE handler: stringify the value and panic with the caller-supplied
 * error-kind prefix. The value stays the caller's. Doesn't return. */
OMG_NORETURN static void omg_raise(int kind, Value msg) {
    char buf[64];
    size_t mlen = 0;
    const char *m = omg_value_to_bytes(msg, buf, sizeof(buf), &mlen);
    /* 6: one that comes again, after `finally` or by `raise()`; 7: one with a kind of
     * the program's own. The kind is in front of the text already. */
    omg_again = kind == 6 && msg.tag == OMG_STR && msg.v.s == omg_trail.of;
    OmgStr *full = omg_again ? msg.v.s : kind >= 6 ? omg_str_n(m, mlen).v.s : omg_format_error_n(omg_kind_prefix(kind), m, mlen);
    omg_bytes_done(msg, m);
    if (omg_again) omg_inc(msg);
    omg_throw(full);
}

/* Cold line-annotated panic helpers used by unboxed fast paths so hot code
 * never writes omg_current_line unless an error actually fires. */
OMG_NORETURN static void omg_panic_ln(int ln, const char *prefix, const char *msg) {
    omg_current_line = (uint32_t)ln;
    omg_panic(prefix, msg);
}

OMG_NORETURN static void omg_panic_overflow_ln(int ln, const char *op) {
    omg_current_line = (uint32_t)ln;
    omg_panicf("ValueError", "integer overflow in %s", op);
}

OMG_NORETURN static void omg_panic_shift_ln(int ln, int64_t b) {
    omg_current_line = (uint32_t)ln;
    omg_panicf("ValueError", "shift count out of range: %lld", (long long)b);
}

/* === Reference counting ===================================================
 * Strings, lists, byte lists, dicts, and closures live on the heap and
 * are managed by a simple non-cycle-collecting refcount. Literal strings
 * live in static C storage and have the count OMG_RC_STATIC, which
 * nothing changes.
 *
 * Codegen contract:
 *
 *   - Every "owning slot" (a local variable, a global, a list element,
 *     a dict value, a captured-env entry) holds one reference. Slots
 *     start initialised to omg_none() (rc-irrelevant) and `omg_assign`
 *     drops the old reference before installing a new one.
 *
 *   - The operand stack also holds one reference per slot. Pushing an
 *     existing value `inc`s; pushing a freshly-created one (rc=1
 *     already) doesn't. Popping-and-discarding `dec`s. Popping-and-
 *     transferring (into another owning slot) is just sp--; the new
 *     slot inherits the reference.
 *
 *   - Binary/unary ops dec their operands explicitly after computing
 *     the result.
 *
 *   - Function calls: caller pops args without dec'ing (transferred
 *     ownership); callee `inc`s on entry to store in v_param slots,
 *     `dec`s all locals/params/captured before returning.
 */

/* omg_tag puts INT, BOOL, FLOAT and NONE first, so a value that is not
 * counted costs one predicted branch. */
OMG_NOINLINE static void omg_free_object(Value v);

static inline void omg_inc(Value v) {
    if (v.tag > OMG_NONE && *v.v.rc > 0) ++*v.v.rc;
}

static inline void omg_dec(Value v) {
    if (v.tag > OMG_NONE && *v.v.rc > 0 && --*v.v.rc == 0) omg_free_object(v);
}

static inline void omg_assign(Value *slot, Value v) {
    Value old = *slot;
    *slot = v;
    omg_dec(old);
}

/* Give back what the procs own whose rows lie from `row` to `end`. An error that
 * goes to the `try` b does that for all that end, and gives back what the proc with
 * the `try` was working with since. */
OMG_NOINLINE static void omg_rows_drop(Value *row, Value *end) {
    while (row < end) {
        row += OMG_ROW_HEAD;
        OmgRow head = ((OmgRow *)row)[-1];
        uint32_t temps = head.temps & ~OMG_ROW_COUNTS;
        for (uint32_t i = 0; i < head.vars; i++) omg_dec(row[i]);
        row += head.vars;
        for (uint32_t i = 0; i < temps && head.held; i++) {
            if (head.temps & OMG_ROW_COUNTS) {
                if (i == head.held) break;
                omg_dec(row[i]);
            } else {
                if (head.held & 1) omg_dec(row[i]);
                head.held >>= 1;
            }
        }
        row += temps;
    }
}

static void omg_give_back(OmgBlock *b) {
    omg_rows_drop(b->saved_rows, omg_rows);
    omg_rows = b->saved_rows;
    if (b->row) {
        OmgRow *head = (OmgRow *)b->row - 1;
        Value *row = b->row + head->vars;
        for (uint64_t i = (uint64_t)b->saved_sp; i < head->held; i++) omg_dec(row[i]);
    }
}

#ifdef OMG_COROUTINES
/* === Several stacks =======================================================
 * A coroutine is a proc that can stand still, so it has a C stack of its own, rows,
 * frames and blocks (runtime/x64/coroutines.omg says more; the names are the same).
 * Only a program that calls co_make() has any of this.
 *
 * omg_go() leaves one stack and goes on with another. It is written for the usual
 * processors; Windows has fibers for it, and other systems have ucontext. */
typedef struct OmgSpot {        /* where somebody left a stack */
#if defined(_WIN32)
    LPVOID fiber;
#elif defined(OMG_UCONTEXT)
    ucontext_t at;
#else
    void *sp;
#endif
#ifdef OMG_ASAN
    void *shadow;
    const void *low;
    size_t size;
#endif
} OmgSpot;

#ifdef OMG_ASAN
static OmgSpot *omg_left;       /* the one that was left last */
#define OMG_ARRIVED(SPOT) __sanitizer_finish_switch_fiber((SPOT) ? ((OmgSpot *)(SPOT))->shadow : NULL, &omg_left->low, &omg_left->size)
#else
#define OMG_ARRIVED(SPOT) ((void)0)
#endif

#if !defined(_WIN32) && !defined(OMG_UCONTEXT)
extern void omg_switch(void **from, void *to) __asm__("omg_switch");
#ifdef __APPLE__
#define OMG_ASM_HEAD "\t.text\n\t.private_extern omg_switch\n\t.globl omg_switch\n\t.p2align 4\nomg_switch:\n"
#define OMG_ASM_TAIL ""
#else
#define OMG_ASM_HEAD "\t.pushsection .text\n\t.globl omg_switch\n\t.hidden omg_switch\n\t.p2align 4\nomg_switch:\n"
#define OMG_ASM_TAIL "\t.popsection\n"
#endif
/* What a C function may expect to find unchanged goes to the stack. */
#ifdef __x86_64__
#define OMG_SWITCH_WORDS 8      /* the last is as if somebody had called */
#define OMG_SWITCH_AT 6         /* where it goes on */
__asm__(OMG_ASM_HEAD
    "\tpushq %rbp\n\tpushq %rbx\n\tpushq %r12\n\tpushq %r13\n\tpushq %r14\n\tpushq %r15\n"
    "\tmovq %rsp, (%rdi)\n"
    "\tmovq %rsi, %rsp\n"
    "\tpopq %r15\n\tpopq %r14\n\tpopq %r13\n\tpopq %r12\n\tpopq %rbx\n\tpopq %rbp\n"
    "\tret\n" OMG_ASM_TAIL);
#else
#define OMG_SWITCH_WORDS 20
#define OMG_SWITCH_AT 11        /* x30 */
__asm__(OMG_ASM_HEAD
    "\tsub sp, sp, #160\n"
    "\tstp x19, x20, [sp]\n\tstp x21, x22, [sp, #16]\n\tstp x23, x24, [sp, #32]\n"
    "\tstp x25, x26, [sp, #48]\n\tstp x27, x28, [sp, #64]\n\tstp x29, x30, [sp, #80]\n"
    "\tstp d8, d9, [sp, #96]\n\tstp d10, d11, [sp, #112]\n"
    "\tstp d12, d13, [sp, #128]\n\tstp d14, d15, [sp, #144]\n"
    "\tmov x9, sp\n\tstr x9, [x0]\n"
    "\tmov sp, x1\n"
    "\tldp x19, x20, [sp]\n\tldp x21, x22, [sp, #16]\n\tldp x23, x24, [sp, #32]\n"
    "\tldp x25, x26, [sp, #48]\n\tldp x27, x28, [sp, #64]\n\tldp x29, x30, [sp, #80]\n"
    "\tldp d8, d9, [sp, #96]\n\tldp d10, d11, [sp, #112]\n"
    "\tldp d12, d13, [sp, #128]\n\tldp d14, d15, [sp, #144]\n"
    "\tadd sp, sp, #160\n"
    "\tret\n" OMG_ASM_TAIL);
#endif
#endif

/* Leave here, and go on with `to`. Comes back when somebody goes on with `from`; when
 * nobody will, `last` says so. */
OMG_NOINLINE static void omg_go(OmgSpot *from, OmgSpot *to, int last) {
    (void)last;
#ifdef OMG_ASAN
    omg_left = from;
    __sanitizer_start_switch_fiber(last ? NULL : &from->shadow, to->low, to->size);
#endif
#if defined(_WIN32)
    from->fiber = GetCurrentFiber();
    SwitchToFiber(to->fiber);
#elif defined(OMG_UCONTEXT)
    swapcontext(&from->at, &to->at);
#else
    omg_switch(&from->sp, to->sp);
#endif
    OMG_ARRIVED(from);
}

/* Libraries expect a large stack, so C runs on the first one of the program, which has room
 * where the program left it. Whoever waits there in omg_co_to() makes the call. Nothing can
 * stand still on top of it (omg_co_held), so what lies there goes away in the right order. */
static OmgSpot *omg_first = NULL;       /* who left the first stack last. NULL: we are there */
static uintptr_t omg_first_limit = 0;   /* omg_stack_limit there */
static struct { void (*call)(void *); void *with; OmgSpot *back; } omg_wanted;

static void omg_on_first(void (*call)(void *), void *with) {
    if (!omg_first) { call(with); return; }
    OmgSpot here, *first = omg_first;
    uintptr_t limit = omg_stack_limit;
    omg_wanted.call = call;
    omg_wanted.with = with;
    omg_wanted.back = &here;
    omg_first = NULL;
    omg_stack_limit = omg_first_limit;
    omg_go(&here, first, 0);
    omg_stack_limit = limit;
    omg_first = first;
}

static void omg_captured_free(OmgClosure *c);
#else
#define omg_on_first(CALL, WITH) CALL(WITH)
#define omg_captured_free(C) free((C)->captured)
#endif

/* Truthiness rules mirror OMG: 0, 0.0, "", false, None, [], {} are
 * falsy. NaN is truthy (matches Python). Closures, non-empty
 * lists/dicts, and other non-zero numbers are truthy. */
static inline int omg_truthy(Value v) {
    switch (v.tag) {
        case OMG_INT:     return v.v.i != 0;
        case OMG_FLOAT:   return v.v.f != 0.0;
        case OMG_STR:     return v.v.s->len != 0;
        case OMG_BOOL:    return v.v.b;
        case OMG_NONE:    return 0;
        case OMG_CLOSURE: return 1;
        case OMG_LIST:    return omg_list_len(v.v.l) != 0;
        case OMG_DICT:    return omg_dict_len(v.v.d) != 0;
        case OMG_BYTES:   return omg_bytes_len(v.v.y) != 0;
        default: break;
    }
    return 0;
}

/* The fewest decimal digits that read back as f (positive and finite),
 * and of those the nearest to it, as text at `digits`: at most 17.
 * Returns the power of ten of the first digit. */
static int omg_float_digits(double f, char *digits) {
    static const double pow10[] = {
        1e0, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11,
        1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22,
    };
    /* Most numbers that people write have 15 digits or fewer. No two of
     * those are the same double, so if some w / 10^k with a w of up to 15
     * digits is this one, w is the answer. */
    for (int k = 0; k <= 22 && f * pow10[k] < 1e15; k++) {
        int64_t w = (int64_t)(f * pow10[k] + 0.5);
        if (w > 0 && (double)w / pow10[k] == f) {
            while (w % 10 == 0) { w /= 10; k--; }
            return snprintf(digits, 24, "%lld", (long long)w) - 1 - k;
        }
    }
    /* From 1e-7 to 1e15 that has tried everything up to 15 digits. */
    int p = (f >= 1e-7 && f < 1e15) ? 16 : 1;
    char text[40];
    for (;; p++) {
        snprintf(text, sizeof(text), "%.*e", p - 1, f);
        if (p >= 17) break;
        double back = strtod(text, NULL);
        if (back == f) break;
        if (back < f) {
            /* Below a power of two the doubles are twice as close as above
             * it. There the nearest p digits can be too far down when the
             * next ones up are near enough. */
            int i = p == 1 ? 0 : p;
            while (i >= 0 && (text[i] == '9' || text[i] == '.')) i--;
            if (i < 0) continue;
            char up[40];
            memcpy(up, text, sizeof(up));
            up[i]++;
            for (int j = i + 1; j <= p && j != 1 && p > 1; j++) up[j] = '0';
            if (strtod(up, NULL) == f) {
                memcpy(text, up, sizeof(text));
                break;
            }
        }
    }
    int n = 0;
    const char *t = text;
    for (; *t != 'e'; t++) {
        if (*t >= '0' && *t <= '9') digits[n++] = *t;
    }
    while (n > 1 && digits[n - 1] == '0') n--;
    digits[n] = '\0';
    return atoi(t + 1);
}

/* The text of a Float: the fewest digits that read back as the same
 * number, in plain decimal from 0.0001 up to (not including) 10^17, and
 * outside of that with an exponent. A whole number ends in ".0", to keep
 * it apart from an Int. */
static const char *omg_float_format(double f, char *buf, size_t bufsize) {
    if (isnan(f)) { snprintf(buf, bufsize, "nan"); return buf; }
    const char *sign = signbit(f) ? "-" : "";
    f = fabs(f);
    if (isinf(f)) { snprintf(buf, bufsize, "%sinf", sign); return buf; }
    if (f < 1e15 && f == (double)(int64_t)f) {
        snprintf(buf, bufsize, "%s%lld.0", sign, (long long)f);
        return buf;
    }
    char d[24];
    int x = omg_float_digits(f, d);
    int n = (int)strlen(d);
    if (x < -4 || x >= 17) {
        snprintf(buf, bufsize, "%s%c%s%se%c%02d", sign, d[0], n > 1 ? "." : "", d + 1, x < 0 ? '-' : '+', abs(x));
    } else if (x < 0) {
        snprintf(buf, bufsize, "%s0.%.*s%s", sign, -x - 1, "000", d);
    } else if (n <= x + 1) {
        snprintf(buf, bufsize, "%s%s%.*s.0", sign, d, x + 1 - n, "0000000000000000");
    } else {
        snprintf(buf, bufsize, "%s%.*s.%s", sign, x + 1, d, d + x + 1);
    }
    return buf;
}

/* Forward declarations for stringification of compound values. */
static void omg_print_value(Value v);

/* stdout is line-buffered everywhere, so that output and a later error
 * on stderr come out in the order they happened (and so a long-running
 * program's progress shows through a pipe), as with the Rust runtime.
 * POSIX stdio can do that itself (setvbuf in main). The Windows C
 * runtime has no line-buffered mode, so there each emit ends with a
 * flush. */
/* A program that writes its result to a full disk must not end as if
 * all were well, so then emit and print() raise. Other reasons, such as
 * a reader or a terminal that has gone, or no output, are no error. */
static int omg_is_full(int e) {
#ifdef EDQUOT
    if (e == EDQUOT) return 1;
#endif
    return e == ENOSPC || e == EFBIG;
}

#ifndef _WIN32
static void omg_out_unread(void);
#endif

static void omg_out_failed(void) {
    int e = errno;
    clearerr(stdout);
#ifndef _WIN32
    if (e == EPIPE) omg_out_unread();
#else
    /* Nobody reads it any longer, as in `prog | head -1`: other systems end a
     * program by a signal then. */
    if (e == EPIPE || (e == EINVAL && (_doserrno == ERROR_NO_DATA || _doserrno == ERROR_PIPE_NOT_CONNECTED))) exit(1);
#endif
    if (omg_is_full(e)) {
        omg_fail("FileError", e, "cannot write the output");
    }
}

#ifdef _WIN32
#define OMG_EMIT_DONE() ((void)((fflush(stdout) != 0 || ferror(stdout)) && (omg_out_failed(), 0)))
#else
#define OMG_EMIT_DONE() ((void)(ferror(stdout) && (omg_out_failed(), 0)))
#endif

static void omg_emit(Value v) {
    char fbuf[64];
    switch (v.tag) {
        case OMG_INT:     printf("%lld\n", (long long)v.v.i); break;
        case OMG_FLOAT:   puts(omg_float_format(v.v.f, fbuf, sizeof(fbuf))); break;
        case OMG_STR:
            if (v.v.s->len > 0) fwrite(v.v.s->data, 1, v.v.s->len, stdout);
            putchar('\n');
            break;
        case OMG_BOOL:    puts(v.v.b ? "true" : "false"); break;
        case OMG_NONE:    puts("none"); break;
        case OMG_CLOSURE: printf("<proc>\n"); break;
        case OMG_LIST:
        case OMG_DICT:
        case OMG_BYTES:
            omg_print_value(v);
            putchar('\n');
            break;
        default: break;
    }
    OMG_EMIT_DONE();
}

/* === Integer arithmetic ====================================================
 * Phase 1.5: int+int only. String/list concat for ADD, float promotion,
 * and the rest of the arithmetic surface come in later phases.
 *
 * Division and modulo use floor semantics to match the OMG VM:
 * `(-7) / 2 == -4`, `(-7) % 2 == 1`. Plain C `/` and `%` truncate
 * toward zero, so we adjust when signs disagree and the remainder
 * is non-zero.
 */
/* `+` is polymorphic in OMG: string concat for any-string operand,
 * list concat for two-list, otherwise int math. The actual definition
 * is at the end of the runtime header (phase 5) — `omg_str_concat` and
 * `omg_list_concat` are both defined down there.
 * Forward-declared here so `omg_add` can use them without rearranging
 * everything. */
static Value omg_str_concat(Value a, Value b);

/* If either operand is a float, both are promoted to double. */
static inline int omg_is_float(Value v) { return v.tag == OMG_FLOAT; }

/* Read a whole decimal number from `len` bytes. strtoll and strtod take
 * more than OMG does (leading blanks, and for floats hexadecimal and
 * "nan(...)"), so what may be in the text is settled here, the same as in
 * the other back ends. Both give 0 when it is not a number. */
static int omg_parse_int(const char *s, size_t len, int64_t *out) {
    size_t i = (len > 0 && (s[0] == '-' || s[0] == '+')) ? 1 : 0;
    if (i == len) return 0;
    for (; i < len; i++) {
        if (s[i] < '0' || s[i] > '9') return 0;
    }
    errno = 0;
    long long n = strtoll(s, NULL, 10);
    if (errno == ERANGE) return 0;
    *out = (int64_t)n;
    return 1;
}

static int omg_parse_word(const char *s, size_t len, const char *word) {
    if (len != strlen(word)) return 0;
    for (size_t i = 0; i < len; i++) {
        char c = s[i];
        if (c >= 'A' && c <= 'Z') c = (char)(c - 'A' + 'a');
        if (c != word[i]) return 0;
    }
    return 1;
}

static int omg_parse_float(const char *s, size_t len, double *out) {
    size_t i = (len > 0 && (s[0] == '-' || s[0] == '+')) ? 1 : 0;
    if (!omg_parse_word(s + i, len - i, "inf") &&
        !omg_parse_word(s + i, len - i, "infinity") &&
        !omg_parse_word(s + i, len - i, "nan")) {
        int digits = 0, dot = 0;
        for (; i < len; i++) {
            if (s[i] >= '0' && s[i] <= '9') digits = 1;
            else if (s[i] == '.' && !dot) dot = 1;
            else break;
        }
        if (!digits) return 0;
        if (i < len && (s[i] == 'e' || s[i] == 'E')) {
            i++;
            if (i < len && (s[i] == '-' || s[i] == '+')) i++;
            if (i == len) return 0;
            while (i < len && s[i] >= '0' && s[i] <= '9') i++;
        }
        if (i != len) return 0;
    }
    /* ERANGE is no reason to refuse: strtod sets it both for a result too
     * small to be a normal double, which is still the right answer, and
     * for one too large, which is infinity. */
    *out = strtod(s, NULL);
    return 1;
}

/* A value in an error: "an Int", "none". */
static const char *omg_a_kind(Value v) {
    switch (v.tag) {
        case OMG_INT: return "an Int";
        case OMG_FLOAT: return "a Float";
        case OMG_BOOL: return "a Bool";
        case OMG_STR: return "a String";
        case OMG_LIST: case OMG_BYTES: return "a List";
        case OMG_DICT: return "a Dict";
        case OMG_CLOSURE: return "a Proc";
        default: return "none";
    }
}

static void omg_no_number(Value v) {
    omg_panicf("TypeError", "%s is not a number%s", omg_a_kind(v),
               v.tag == OMG_STR ? ": int() and float() make one of it" : "");
}

/* Coerce `v` to int64: ints, bools and finite in-range floats (truncated
 * toward zero). Everything else is a TypeError, also a text with a number in
 * it (docs/adr/0106), so a downstream arithmetic op doesn't silently treat a
 * heap pointer as an integer. */
static inline int64_t omg_as_int(Value v) {
    switch (v.tag) {
        case OMG_INT: return v.v.i;
        case OMG_BOOL: return v.v.b ? 1 : 0;
        case OMG_FLOAT: {
            double f = v.v.f;
            if (isnan(f) || isinf(f)) {
                omg_panicf("ValueError",
                           "cannot convert non-finite float to int: %g", f);
            }
            if (f < -9223372036854775808.0 || f >= 9223372036854775808.0) {
                omg_panicf("ValueError",
                           "float %g is outside the i64 range", f);
            }
            return (int64_t)f;   /* truncation toward zero */
        }
        default:
            omg_no_number(v);
    }
    return 0; /* unreachable */
}

/* Coerce `v` to double. Same shape as omg_as_int but produces a
 * double. Used by `+ - * / %` and the math builtins. */
OMG_NOINLINE static double omg_as_double_slow(Value v) {
    switch (v.tag) {
        case OMG_INT: return (double)v.v.i;
        case OMG_FLOAT: return v.v.f;
        case OMG_BOOL: return v.v.b ? 1.0 : 0.0;
        default:
            omg_no_number(v);
    }
    return 0.0; /* unreachable */
}

static inline double omg_as_double(Value v) {
    if (__builtin_expect(v.tag == OMG_FLOAT, 1)) return v.v.f;
    if (v.tag == OMG_INT) return (double)v.v.i;
    return omg_as_double_slow(v);
}

/* === Unboxed int64_t arithmetic & shift helpers ===========================
 * Used by native-c.omg when operands are statically proven to be integers.
 * All overflow, division-by-zero, and shift-range errors keep 100% exact OMG
 * error kinds and line numbers without touching omg_current_line on the hot
 * path. */
static inline int64_t omg_add_i64(int64_t a, int64_t b, int ln) {
    int64_t r;
    if (__builtin_expect(__builtin_add_overflow(a, b, &r), 0)) {
        omg_panic_overflow_ln(ln, "addition");
    }
    return r;
}

static inline int64_t omg_sub_i64(int64_t a, int64_t b, int ln) {
    int64_t r;
    if (__builtin_expect(__builtin_sub_overflow(a, b, &r), 0)) {
        omg_panic_overflow_ln(ln, "subtraction");
    }
    return r;
}

static inline int64_t omg_mul_i64(int64_t a, int64_t b, int ln) {
    int64_t r;
    if (__builtin_expect(__builtin_mul_overflow(a, b, &r), 0)) {
        omg_panic_overflow_ln(ln, "multiplication");
    }
    return r;
}

static inline int64_t omg_neg_i64(int64_t a, int ln) {
    if (__builtin_expect(a == INT64_MIN, 0)) {
        omg_panic_overflow_ln(ln, "negation");
    }
    return -a;
}

static inline int64_t omg_abs_i64(int64_t a, int ln) {
    if (__builtin_expect(a == INT64_MIN, 0)) {
        omg_panic_overflow_ln(ln, "abs()");
    }
    return a < 0 ? -a : a;
}

OMG_NOINLINE static int64_t omg_fdiv_i64_slow(int64_t a, int64_t b, int ln) {
    if (b == 0) omg_panic_ln(ln, "ZeroDivisionError", "integer division or modulo by zero");
    if (a == INT64_MIN && b == -1) omg_panic_overflow_ln(ln, "division");
    int64_t q = a / b;
    if ((a % b != 0) && ((a < 0) != (b < 0))) q -= 1;
    return q;
}

static inline int64_t omg_fdiv_i64(int64_t a, int64_t b, int ln) {
    if (__builtin_expect(a >= 0 && b > 0, 1)) return a / b;
    return omg_fdiv_i64_slow(a, b, ln);
}

OMG_NOINLINE static int64_t omg_mod_i64_slow(int64_t a, int64_t b, int ln) {
    if (b == 0) omg_panic_ln(ln, "ZeroDivisionError", "integer division or modulo by zero");
    if (a == INT64_MIN && b == -1) return 0;
    int64_t r = a % b;
    if (r != 0 && ((r < 0) != (b < 0))) r += b;
    return r;
}

static inline int64_t omg_mod_i64(int64_t a, int64_t b, int ln) {
    if (__builtin_expect(a >= 0 && b > 0, 1)) return a % b;
    return omg_mod_i64_slow(a, b, ln);
}

static inline int64_t omg_shl_i64(int64_t a, int64_t b, int ln) {
    if (__builtin_expect((uint64_t)b >= 64u, 0)) omg_panic_shift_ln(ln, b);
    return (int64_t)((uint64_t)a << (unsigned)b);
}

static inline int64_t omg_shr_i64(int64_t a, int64_t b, int ln) {
    if (__builtin_expect((uint64_t)b >= 64u, 0)) omg_panic_shift_ln(ln, b);
    return a >> (unsigned)b;
}

/* === Unboxed double arithmetic & conversion helpers =======================
 * Used by native-c.omg when operands are statically proven to be floats/ints.
 * Every domain, division-by-zero, and i64-range check preserves exact OMG
 * error kinds and line numbers without touching omg_current_line on the hot
 * path. */

#if defined(_WIN32) && defined(__GNUC__) && defined(__x86_64__)
/* gcc makes old floating point instructions (fprem) of fmod, which Windows on
 * ARM translates wrongly: 1.0 // 0.1 was 10.0. So it may not know the function. */
static double (*volatile omg_fmod)(double, double) = fmod;
#define fmod(a, b) omg_fmod(a, b)
#endif

/* a % b: the remainder with the sign of b, exact. A zero is 0.0. */
static double omg_f64_mod(double a, double b) {
    double r = fmod(a, b);
    if (r == 0.0) return 0.0;
    if ((r < 0.0) != (b < 0.0)) r += b;
    return r;
}

/* a // b: the largest whole Float not above the true quotient. The
 * rounded quotient has the same one, unless it is whole itself: then the
 * true one may be just below, which only the remainder tells. From 2^53
 * on every Float is whole, and the nearest one is the answer. With
 * exactly half of b left, the quotient was rounded to the even
 * neighbour, up if b goes an odd number of times. */
static double omg_f64_floor_div(double a, double b) {
    double d = a / b, f = floor(d);
    if (d != f || fabs(d) >= 9007199254740992.0) return f;
    double x = fabs(a), y = fabs(b), r = fmod(x, y);
    if (r == 0.0) return d;
    int more = r + r > y || (r + r == y && fmod(x, y + y) >= y);
    if ((a < 0.0) != (b < 0.0)) more = !more;
    return more ? d - 1.0 : d;
}

static inline double omg_div_f64(double a, double b, int ln) {
    if (__builtin_expect(b == 0.0, 0)) {
        omg_panic_ln(ln, "ZeroDivisionError", "integer division or modulo by zero");
    }
    return a / b;
}

static inline double omg_fdiv_f64(double a, double b, int ln) {
    if (__builtin_expect(b == 0.0, 0)) {
        omg_panic_ln(ln, "ZeroDivisionError", "integer division or modulo by zero");
    }
    return omg_f64_floor_div(a, b);
}

static inline double omg_mod_f64(double a, double b, int ln) {
    if (__builtin_expect(b == 0.0, 0)) {
        omg_panic_ln(ln, "ZeroDivisionError", "integer division or modulo by zero");
    }
    return omg_f64_mod(a, b);
}

static inline double omg_sqrt_f64(double x, int ln) {
    if (__builtin_expect(x < 0.0, 0)) {
        omg_panic_ln(ln, "ValueError", "sqrt() of a negative number");
    }
    return sqrt(x);
}

static inline double omg_log_f64(double x, int ln) {
    if (__builtin_expect(x <= 0.0, 0)) {
        omg_panic_ln(ln, "ValueError", "log() requires a positive number");
    }
    return log(x);
}

static inline double omg_pow_f64(double x, double y, int ln) {
    if (__builtin_expect(x <= 0.0, 0)) {
        if (x == 0.0 && y < 0.0) omg_panic_ln(ln, "ZeroDivisionError", "0 to a power below 0");
        if (x < 0.0 && isfinite(x) && isfinite(y) && y != floor(y)) {
            omg_panic_ln(ln, "ValueError", "a number below 0 to a power that is not whole");
        }
    }
    return pow(x, y);
}

OMG_NORETURN static void omg_f64_to_i64_fail(double f, const char *what, int ln) {
    omg_current_line = (uint32_t)ln;
    if (isnan(f) || isinf(f)) {
        if (what) omg_panicf("ValueError", "%s() of a non-finite float: %g", what, f);
        omg_panicf("ValueError", "cannot convert non-finite float to int: %g", f);
    }
    if (what) omg_panicf("ValueError", "%s() result %g is outside the i64 range", what, f);
    omg_panicf("ValueError", "float %g is outside the i64 range", f);
}

static inline int64_t omg_f64_to_i64(double f, int ln) {
    if (__builtin_expect(!(f >= -9223372036854775808.0 && f < 9223372036854775808.0), 0)) {
        omg_f64_to_i64_fail(f, NULL, ln);
    }
    return (int64_t)f;
}

static inline int64_t omg_floor_f64(double f, int ln) {
    double r = floor(f);
    if (__builtin_expect(!(r >= -9223372036854775808.0 && r < 9223372036854775808.0), 0)) {
        omg_f64_to_i64_fail(r, "floor", ln);
    }
    return (int64_t)r;
}

static inline int64_t omg_ceil_f64(double f, int ln) {
    double r = ceil(f);
    if (__builtin_expect(!(r >= -9223372036854775808.0 && r < 9223372036854775808.0), 0)) {
        omg_f64_to_i64_fail(r, "ceil", ln);
    }
    return (int64_t)r;
}

static inline int64_t omg_round_f64(double f, int ln) {
    if (__builtin_expect(isnan(f) || isinf(f), 0)) {
        omg_f64_to_i64_fail(f, "round", ln);
    }
    double r = round(f);
    double down = trunc(f);
    if (fabs(f - down) == 0.5) {
        double up = f >= 0.0 ? down + 1.0 : down - 1.0;
        r = (fmod(down, 2.0) == 0.0) ? down : up;
    }
    if (__builtin_expect(!(r >= -9223372036854775808.0 && r < 9223372036854775808.0), 0)) {
        omg_f64_to_i64_fail(r, "round", ln);
    }
    return (int64_t)r;
}

/* Arithmetic ops route through omg_as_int / omg_as_double so numeric
 * strings (`"255" / 16` = 15) and bools coerce the same way they do
 * in the Rust runtime. Without this, native dereferenced raw .v.i on
 * non-int operands and silently produced pointer-arithmetic garbage. */

OMG_NOINLINE static Value omg_sub_slow(Value a, Value b) {
    if (omg_is_float(a) || omg_is_float(b)) return omg_float(omg_as_double(a) - omg_as_double(b));
    int64_t x = omg_as_int(a), y = omg_as_int(b), r;
    if (__builtin_sub_overflow(x, y, &r)) {
        omg_panic("ValueError", "integer overflow in subtraction");
    }
    return omg_int(r);
}
static inline Value omg_sub(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) {
        int64_t r;
        if (__builtin_expect(__builtin_sub_overflow(a.v.i, b.v.i, &r), 0)) {
            omg_panic("ValueError", "integer overflow in subtraction");
        }
        return omg_int(r);
    }
    if (a.tag == OMG_FLOAT && b.tag == OMG_FLOAT) return omg_float(a.v.f - b.v.f);
    return omg_sub_slow(a, b);
}

OMG_NOINLINE static Value omg_mul_slow(Value a, Value b) {
    if (omg_is_float(a) || omg_is_float(b)) return omg_float(omg_as_double(a) * omg_as_double(b));
    int64_t x = omg_as_int(a), y = omg_as_int(b), r;
    if (__builtin_mul_overflow(x, y, &r)) {
        omg_panic("ValueError", "integer overflow in multiplication");
    }
    return omg_int(r);
}
static inline Value omg_mul(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) {
        int64_t r;
        if (__builtin_expect(__builtin_mul_overflow(a.v.i, b.v.i, &r), 0)) {
            omg_panic("ValueError", "integer overflow in multiplication");
        }
        return omg_int(r);
    }
    if (a.tag == OMG_FLOAT && b.tag == OMG_FLOAT) return omg_float(a.v.f * b.v.f);
    return omg_mul_slow(a, b);
}

/* `/` is true division: always returns a float, matching Python 3 and
 * the Rust VM. Integer operands are widened to double. Use `//` when
 * you want integer (floor) division. In all three, both operands have to
 * be numbers before a zero counts. */
static inline Value omg_div(Value a, Value b) {
    double ad = omg_as_double(a), bd = omg_as_double(b);
    if (bd == 0.0) omg_panic("ZeroDivisionError", "integer division or modulo by zero");
    return omg_float(ad / bd);
}

/* Explicit floor division. int÷int stays int; any-float returns the
 * floor as a double (matches the OMG VM's `10.5 // 3 == 3.0`). */
OMG_NOINLINE static Value omg_floor_div_slow(Value a, Value b) {
    if (omg_is_float(a) || omg_is_float(b)) {
        double ad = omg_as_double(a), bd = omg_as_double(b);
        if (bd == 0.0) omg_panic("ZeroDivisionError", "integer division or modulo by zero");
        return omg_float(omg_f64_floor_div(ad, bd));
    }
    int64_t x = omg_as_int(a), y = omg_as_int(b);
    if (y == 0) omg_panic("ZeroDivisionError", "integer division or modulo by zero");
    if (x == INT64_MIN && y == -1) {
        omg_panic("ValueError", "integer overflow in division");
    }
    int64_t q = x / y;
    if ((x % y != 0) && ((x < 0) != (y < 0))) q -= 1;
    return omg_int(q);
}
static inline Value omg_floor_div(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT && a.v.i >= 0 && b.v.i > 0, 1)) {
        return omg_int(a.v.i / b.v.i);
    }
    return omg_floor_div_slow(a, b);
}

OMG_NOINLINE static Value omg_mod_slow(Value a, Value b) {
    if (omg_is_float(a) || omg_is_float(b)) {
        double ad = omg_as_double(a), bd = omg_as_double(b);
        if (bd == 0.0) omg_panic("ZeroDivisionError", "integer division or modulo by zero");
        /* Python-style floor modulo: result has the sign of the divisor. */
        return omg_float(omg_f64_mod(ad, bd));
    }
    int64_t x = omg_as_int(a), y = omg_as_int(b);
    if (y == 0) omg_panic("ZeroDivisionError", "integer division or modulo by zero");
    if (x == INT64_MIN && y == -1) return omg_int(0);
    int64_t r = x % y;
    if (r != 0 && ((r < 0) != (y < 0))) r += y;
    return omg_int(r);
}
static inline Value omg_mod(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT && a.v.i >= 0 && b.v.i > 0, 1)) {
        return omg_int(a.v.i % b.v.i);
    }
    return omg_mod_slow(a, b);
}

static inline Value omg_neg(Value a) {
    if (__builtin_expect(a.tag == OMG_INT, 1)) {
        if (__builtin_expect(a.v.i == INT64_MIN, 0)) {
            omg_panic("ValueError", "integer overflow in negation");
        }
        return omg_int(-a.v.i);
    }
    if (a.tag == OMG_FLOAT) return omg_float(-a.v.f);
    int64_t x = omg_as_int(a);
    if (x == INT64_MIN) {
        omg_panic("ValueError", "integer overflow in negation");
    }
    return omg_int(-x);
}

/* === Comparisons ==========================================================
 * `eq`/`ne` are typed-structural: 5 == "5" is false. Ordered comparisons
 * accept str-vs-str (lex compare) or int-vs-int (numeric); other type
 * combinations are an error in OMG. Floats and cross-type numeric
 * comparisons come in a later phase.
 */
/* Forward declarations for structural compare of collections. */
static int omg_list_eq(struct OmgList *a, struct OmgList *b);
static int omg_dict_eq(struct OmgDict *a, struct OmgDict *b);
static int omg_bytes_eq(struct OmgBytes *a, struct OmgBytes *b);
static int omg_bytes_eq_list(struct OmgBytes *b, struct OmgList *l);

#define OMG_CMP_UNORDERED 2

/* Exact comparison of int64_t against double without rounding i to double.
 * Returns -1 (i < f), 0 (i == f), 1 (i > f), or OMG_CMP_UNORDERED (NaN). */
static inline int omg_cmp_int_double(int64_t i, double f) {
    if (isnan(f)) return OMG_CMP_UNORDERED;
    if (f < -9223372036854775808.0) return 1;
    if (f >= 9223372036854775808.0) return -1;
    double tf = floor(f);
    int64_t fi = (int64_t)tf;
    if (i < fi) return -1;
    if (i > fi) return 1;
    return (f > tf) ? -1 : 0;
}

/* Exact unboxed int64_t vs double comparisons. For |i| <= 2^53, (double)i is
 * exact so IEEE-754 comparison matches mathematical value (including NaN/Inf);
 * larger 64-bit ints fall back to omg_cmp_int_double. */
static inline int omg_eq_if(int64_t i, double f) {
    if (__builtin_expect((uint64_t)i + (1ULL << 53) <= (1ULL << 54), 1)) return (double)i == f;
    return omg_cmp_int_double(i, f) == 0;
}
static inline int omg_lt_if(int64_t i, double f) {
    if (__builtin_expect((uint64_t)i + (1ULL << 53) <= (1ULL << 54), 1)) return (double)i < f;
    return omg_cmp_int_double(i, f) == -1;
}
static inline int omg_le_if(int64_t i, double f) {
    if (__builtin_expect((uint64_t)i + (1ULL << 53) <= (1ULL << 54), 1)) return (double)i <= f;
    int c = omg_cmp_int_double(i, f);
    return c == -1 || c == 0;
}
static inline int omg_gt_if(int64_t i, double f) {
    if (__builtin_expect((uint64_t)i + (1ULL << 53) <= (1ULL << 54), 1)) return (double)i > f;
    return omg_cmp_int_double(i, f) == 1;
}
static inline int omg_ge_if(int64_t i, double f) {
    if (__builtin_expect((uint64_t)i + (1ULL << 53) <= (1ULL << 54), 1)) return (double)i >= f;
    int c = omg_cmp_int_double(i, f);
    return c == 1 || c == 0;
}

static int omg_same_method(OmgClosure *a, OmgClosure *b);

OMG_NOINLINE static int omg_values_equal_slow(Value a, Value b) {
    /* Cross-type numeric: int ↔ float compare exactly by mathematical value. */
    if (a.tag == OMG_INT && b.tag == OMG_FLOAT) return omg_cmp_int_double(a.v.i, b.v.f) == 0;
    if (a.tag == OMG_FLOAT && b.tag == OMG_INT) return omg_cmp_int_double(b.v.i, a.v.f) == 0;
    /* A byte list and a list are equal when they hold the same numbers. */
    if (a.tag == OMG_BYTES && b.tag == OMG_LIST) return omg_bytes_eq_list(a.v.y, b.v.l);
    if (a.tag == OMG_LIST && b.tag == OMG_BYTES) return omg_bytes_eq_list(b.v.y, a.v.l);
    if (a.tag != b.tag) return 0;
    switch (a.tag) {
        case OMG_INT:     return a.v.i == b.v.i;
        case OMG_FLOAT:   return a.v.f == b.v.f;
        case OMG_STR:     return omg_str_eq_raw(a.v.s, b.v.s);
        case OMG_BOOL:    return a.v.b == b.v.b;
        case OMG_NONE:    return 1;
        case OMG_CLOSURE:
            /* A bound method equals the same method of an equal object. */
            return a.v.c == b.v.c || omg_same_method(a.v.c, b.v.c);
        case OMG_LIST:    return omg_list_eq(a.v.l, b.v.l);
        case OMG_DICT:    return omg_dict_eq(a.v.d, b.v.d);
        case OMG_BYTES:   return omg_bytes_eq(a.v.y, b.v.y);
        default: break;
    }
    return 0;
}

static inline int omg_values_equal(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) {
        return a.v.i == b.v.i;
    }
    return omg_values_equal_slow(a, b);
}

static inline Value omg_eq(Value a, Value b) { return omg_bool(omg_values_equal(a, b)); }
static inline Value omg_ne(Value a, Value b) { return omg_bool(!omg_values_equal(a, b)); }

OMG_NOINLINE static int omg_compare_slow(Value a, Value b) {
    if (a.tag == OMG_STR && b.tag == OMG_STR) {
        return omg_str_cmp_raw(a.v.s->data, a.v.s->len, b.v.s->data, b.v.s->len);
    }
    if (a.tag == OMG_INT && b.tag == OMG_INT) {
        return (a.v.i > b.v.i) - (a.v.i < b.v.i);
    }
    if (a.tag == OMG_FLOAT && b.tag == OMG_FLOAT) {
        if (a.v.f < b.v.f) return -1;
        if (a.v.f > b.v.f) return 1;
        if (a.v.f == b.v.f) return 0;
        return OMG_CMP_UNORDERED;
    }
    if (a.tag == OMG_INT && b.tag == OMG_FLOAT) {
        return omg_cmp_int_double(a.v.i, b.v.f);
    }
    if (a.tag == OMG_FLOAT && b.tag == OMG_INT) {
        int c = omg_cmp_int_double(b.v.i, a.v.f);
        return c == OMG_CMP_UNORDERED ? OMG_CMP_UNORDERED : -c;
    }
    /* `a < b < c` compares what `a < b` gives with `c`. */
    omg_panicf("TypeError", "%s and %s have no order%s", omg_a_kind(a), omg_a_kind(b),
               a.tag == OMG_BOOL && (b.tag == OMG_INT || b.tag == OMG_FLOAT) ? ": a < b < c is written a < b and b < c" : "");
    return 0; /* unreachable */
}

static inline int omg_compare(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) {
        return (a.v.i > b.v.i) - (a.v.i < b.v.i);
    }
    if (a.tag == OMG_STR && b.tag == OMG_STR) {
        /* Most differ at once; an empty one begins with its zero. */
        int d = (unsigned char)a.v.s->data[0] - (unsigned char)b.v.s->data[0];
        if (d != 0) return d < 0 ? -1 : 1;
    }
    return omg_compare_slow(a, b);
}

static inline Value omg_lt(Value a, Value b) { return omg_bool(omg_compare(a, b) == -1); }
static inline Value omg_le(Value a, Value b) { int c = omg_compare(a, b); return omg_bool(c == -1 || c == 0); }
static inline Value omg_gt(Value a, Value b) { return omg_bool(omg_compare(a, b) ==  1); }
static inline Value omg_ge(Value a, Value b) { int c = omg_compare(a, b); return omg_bool(c ==  1 || c == 0); }

/* === Bitwise / shift / logical ===========================================
 * Bitwise ops are integer-only: floats are explicitly rejected (silent
 * truncation would be a footgun, matching Rust). Strings and bools
 * coerce via omg_as_int the same way arithmetic does. */

static inline void omg_reject_float(Value v, const char *op) {
    if (omg_is_float(v)) {
        omg_panicf("TypeError", "operator '%s' is not defined for floats", op);
    }
}

static inline Value omg_band(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) return omg_int(a.v.i & b.v.i);
    omg_reject_float(a, "&"); omg_reject_float(b, "&");
    return omg_int(omg_as_int(a) & omg_as_int(b));
}
static inline Value omg_bor (Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) return omg_int(a.v.i | b.v.i);
    omg_reject_float(a, "|"); omg_reject_float(b, "|");
    return omg_int(omg_as_int(a) | omg_as_int(b));
}
static inline Value omg_bxor(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) return omg_int(a.v.i ^ b.v.i);
    omg_reject_float(a, "^"); omg_reject_float(b, "^");
    return omg_int(omg_as_int(a) ^ omg_as_int(b));
}

static inline Value omg_shl(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT && (uint64_t)b.v.i < 64u, 1)) {
        return omg_int((int64_t)((uint64_t)a.v.i << (unsigned)b.v.i));
    }
    omg_reject_float(a, "<<"); omg_reject_float(b, "<<");
    int64_t ai = omg_as_int(a), bi = omg_as_int(b);
    if (bi < 0 || bi >= 64) {
        omg_panicf("ValueError", "shift count out of range: %lld", (long long)bi);
    }
    return omg_int((int64_t)((uint64_t)ai << (unsigned)bi));
}
static inline Value omg_shr(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT && (uint64_t)b.v.i < 64u, 1)) {
        return omg_int(a.v.i >> (unsigned)b.v.i);
    }
    omg_reject_float(a, ">>"); omg_reject_float(b, ">>");
    int64_t ai = omg_as_int(a), bi = omg_as_int(b);
    if (bi < 0 || bi >= 64) {
        omg_panicf("ValueError", "shift count out of range: %lld", (long long)bi);
    }
    return omg_int(ai >> (unsigned)bi);
}

static inline Value omg_bnot(Value a) {
    if (__builtin_expect(a.tag == OMG_INT, 1)) return omg_int(~a.v.i);
    omg_reject_float(a, "~");
    return omg_int(~omg_as_int(a));
}

/* `and`/`or` are eager at this level — the OMG compiler emits explicit
 * JumpIfFalse for short-circuit semantics; the bytecode AND/OR ops just
 * combine the two pre-evaluated operands. */
static inline Value omg_and(Value a, Value b) { return omg_bool(omg_truthy(a) && omg_truthy(b)); }
static inline Value omg_or (Value a, Value b) { return omg_bool(omg_truthy(a) || omg_truthy(b)); }

/* === Strings ==============================================================
 * Concat, index, slice. UTF-8-aware where it matters: indexing and
 * slicing operate on Unicode code points (matching the OMG VM), not raw
 * bytes; ASCII strings work as you'd expect.
 */

/* Forward declaration. */
static char *omg_compound_to_bytes(Value v, size_t *out_len);

/* The digits of v and a NUL, into at least 21 bytes. Returns how many
 * without the NUL. Dicts with Ints for keys ask for this all the time,
 * and snprintf reads its format each time. */
static size_t omg_int_text(char *buf, int64_t v) {
    char room[24];
    int at = 24;
    uint64_t u = v < 0 ? 0 - (uint64_t)v : (uint64_t)v;
    do {
        room[--at] = (char)('0' + u % 10);
        u /= 10;
    } while (u);
    if (v < 0) room[--at] = '-';
    memcpy(buf, room + at, (size_t)(24 - at));
    buf[24 - at] = 0;
    return (size_t)(24 - at);
}

/* Stringify any Value, returning both a pointer and exact byte length
 * (preserving embedded NUL bytes in strings and compound values). */
static const char *omg_value_to_bytes(Value v, char *buf, size_t bufsize, size_t *out_len) {
    switch (v.tag) {
        case OMG_STR:
            *out_len = v.v.s->len;
            return v.v.s->data;
        case OMG_INT: {
            *out_len = omg_int_text(buf, v.v.i);
            return buf;
        }
        case OMG_FLOAT: {
            const char *s = omg_float_format(v.v.f, buf, bufsize);
            *out_len = strlen(s);
            return s;
        }
        case OMG_BOOL:
            if (v.v.b) { *out_len = 4; return "true"; }
            *out_len = 5; return "false";
        case OMG_NONE:
            *out_len = 4; return "none";
        case OMG_CLOSURE:
            *out_len = 6; return "<proc>";
        case OMG_LIST:
        case OMG_BYTES:
        case OMG_DICT:
            return omg_compound_to_bytes(v, out_len);
        default: break;
    }
    *out_len = 0;
    return "";
}

/* The text omg_value_to_bytes gave for v is not needed any more. */
static void omg_bytes_done(Value v, const char *text) {
    if (v.tag == OMG_LIST || v.tag == OMG_DICT || v.tag == OMG_BYTES) free((char *)text);
}

static const char *omg_value_to_cstr(Value v, char *buf, size_t bufsize) {
    size_t len = 0;
    return omg_value_to_bytes(v, buf, bufsize, &len);
}

static Value omg_str_concat(Value a, Value b) {
    char abuf[64], bbuf[64];
    size_t la = 0, lb = 0;
    const char *as = omg_value_to_bytes(a, abuf, sizeof(abuf), &la);
    const char *bs = omg_value_to_bytes(b, bbuf, sizeof(bbuf), &lb);
    char *buf;
    OmgStr *r = omg_str_alloc_raw(la + lb, OMG_STR_CHARS_UNSET, &buf);
    if (la > 0) memcpy(buf, as, la);
    if (lb > 0) memcpy(buf + la, bs, lb);
    omg_bytes_done(a, as);
    omg_bytes_done(b, bs);
    return omg_str_from_obj(r);
}

/* Walk past one UTF-8 code point starting at `s` with `rem` bytes left.
 * Returns 0 iff rem == 0; otherwise 1..4 (including 1 for NUL 0x00). */
static inline size_t omg_utf8_advance(const char *s, size_t rem) {
    if (rem == 0) return 0;
    unsigned char b = (unsigned char)s[0];
    if (b < 0x80) return 1;
    if ((b & 0xE0) == 0xC0) {
        return (rem >= 2 && ((unsigned char)s[1] & 0xC0) == 0x80) ? 2 : 1;
    }
    if ((b & 0xF0) == 0xE0) {
        if (rem >= 3 && ((unsigned char)s[1] & 0xC0) == 0x80 &&
            ((unsigned char)s[2] & 0xC0) == 0x80) return 3;
        return 1;
    }
    if ((b & 0xF8) == 0xF0) {
        if (rem >= 4 && ((unsigned char)s[1] & 0xC0) == 0x80 &&
            ((unsigned char)s[2] & 0xC0) == 0x80 &&
            ((unsigned char)s[3] & 0xC0) == 0x80) return 4;
        return 1;
    }
    return 1;            /* malformed; advance one byte */
}

/* Count code points in an OmgStr (cached on first call). */
static size_t omg_str_char_count(OmgStr *s) {
    if (s->chars != OMG_STR_CHARS_UNSET) return s->chars;
    size_t n = 0, off = 0;
    while (off < s->len) {
        off += omg_utf8_advance(s->data + off, s->len - off);
        n++;
    }
    s->chars = n;
    return n;
}

/* The place that was looked up last in a string with characters of
 * several bytes. The next one is looked for from there, so going through
 * a text one character after the other takes a step for each and not a
 * walk from its start. The address of a string says which of the records
 * is its own. */
typedef struct { const OmgStr *s; int64_t idx; size_t off; } OmgPlace;
static OmgPlace omg_places[16];

static inline OmgPlace *omg_place(const OmgStr *s) {
    return &omg_places[((uint64_t)(uintptr_t)s * 0x9E3779B97F4A7C15ull) >> 60];
}

/* Compute byte offset of the `idx`-th code point (0 <= real <= total).
 * Negative `idx` counts from the end. Returns -1 if out of range. */
static int64_t omg_str_byte_offset(OmgStr *s, int64_t idx) {
    int64_t total = (int64_t)omg_str_char_count(s);
    if (idx < 0) idx += total;
    if (idx < 0 || idx > total) return -1;
    if ((size_t)total == s->len) return idx; /* pure single-byte fast path */
    /* From the start, the end or the last place, whichever is nearest. */
    size_t off = 0;
    int64_t i = 0, steps = idx;
    if (total - idx < steps) { i = total; off = s->len; steps = total - idx; }
    OmgPlace *place = omg_place(s);
    if (place->s == s && llabs(idx - place->idx) < steps) { i = place->idx; off = place->off; }
    for (; i < idx; i++) off += omg_utf8_advance(s->data + off, s->len - off);
    for (; i > idx; i--) {
        /* The character before: up to three bytes that go on with it, if
         * the byte in front of them starts one of just that length. */
        size_t at = off - 1;
        while (off - at < 4 && at > 0 && ((unsigned char)s->data[at] & 0xC0) == 0x80) at--;
        off = omg_utf8_advance(s->data + at, s->len - at) == off - at ? at : off - 1;
    }
    place->s = s;
    place->idx = idx;
    place->off = off;
    return (int64_t)off;
}

static Value omg_str_index(Value base, int64_t idx) {
    OmgStr *s = base.v.s;
    int64_t total = (int64_t)omg_str_char_count(s);
    int64_t real = idx < 0 ? idx + total : idx;
    if (real < 0 || real >= total) {
        omg_panicf("IndexError", "index %lld out of range for length %lld",
                   (long long)idx, (long long)total);
    }
    int64_t off = omg_str_byte_offset(s, real);
    size_t clen = omg_utf8_advance(s->data + off, s->len - (size_t)off);
    return omg_str_n_chars(s->data + off, clen, 1);
}

static void omg_check_slice_bounds(Value start, Value end) {
    if ((start.tag != OMG_NONE && start.tag != OMG_INT) || (end.tag != OMG_NONE && end.tag != OMG_INT)) {
        omg_panic("TypeError", "slice bounds must be integers");
    }
}

/* Slice s[start:end]. start/end may be OMG_NONE meaning "default"
 * (0 / length). Out-of-range bounds clamp into [0, len], matching
 * Python and the OMG VM. */
static Value omg_str_slice(Value base, Value start_v, Value end_v) {
    OmgStr *s = base.v.s;
    int64_t total = (int64_t)omg_str_char_count(s);
    omg_check_slice_bounds(start_v, end_v);
    int64_t start = start_v.tag == OMG_NONE ? 0     : start_v.v.i;
    int64_t end   = end_v.tag   == OMG_NONE ? total : end_v.v.i;
    if (start < 0) start += total;
    if (end   < 0) end   += total;
    if (start < 0)     start = 0;
    if (end   < 0)     end   = 0;
    if (start > total) start = total;
    if (end   > total) end   = total;
    if (end   < start) end   = start;
    int64_t start_off = omg_str_byte_offset(s, start);
    int64_t end_off   = omg_str_byte_offset(s, end);
    size_t blen = (size_t)(end_off - start_off);
    return omg_str_n_chars(s->data + start_off, blen, (size_t)(end - start));
}

/* `chr(cp)` — single-character UTF-8 string for Unicode scalar value `cp`
 * (0 <= cp <= 0x10FFFF, excluding UTF-16 surrogates 0xD800..0xDFFF). */
static Value omg_chr(Value vi) {
    if (vi.tag != OMG_INT) {
        omg_panic("TypeError", "chr() expects one integer");
    }
    int64_t cp = vi.v.i;
    if (cp < 0 || cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) {
        omg_panicf("ValueError", "chr() code point out of range: %lld", (long long)cp);
    }
    char buf[4];
    size_t len;
    if (cp < 0x80) {
        buf[0] = (char)cp;
        len = 1;
    } else if (cp < 0x800) {
        buf[0] = (char)(0xC0 | (cp >> 6));
        buf[1] = (char)(0x80 | (cp & 0x3F));
        len = 2;
    } else if (cp < 0x10000) {
        buf[0] = (char)(0xE0 | (cp >> 12));
        buf[1] = (char)(0x80 | ((cp >> 6) & 0x3F));
        buf[2] = (char)(0x80 | (cp & 0x3F));
        len = 3;
    } else {
        buf[0] = (char)(0xF0 | (cp >> 18));
        buf[1] = (char)(0x80 | ((cp >> 12) & 0x3F));
        buf[2] = (char)(0x80 | ((cp >> 6) & 0x3F));
        buf[3] = (char)(0x80 | (cp & 0x3F));
        len = 4;
    }
    return omg_str_n_chars(buf, len, 1);
}

/* `ascii(c)` — code point of a single-character string. Decodes 1..4-byte UTF-8. */
static Value omg_ascii(Value vs) {
    if (vs.tag != OMG_STR || omg_str_char_count(vs.v.s) != 1) {
        omg_panic("TypeError", "ascii() expects a single character");
    }
    const unsigned char *s = (const unsigned char *)vs.v.s->data;
    size_t len = vs.v.s->len;
    if (len == 1) {
        return omg_int((int64_t)s[0]);
    }
    if (len == 2 && (s[0] & 0xE0) == 0xC0) {
        return omg_int((int64_t)(((s[0] & 0x1F) << 6) | (s[1] & 0x3F)));
    }
    if (len == 3 && (s[0] & 0xF0) == 0xE0) {
        return omg_int((int64_t)(((s[0] & 0x0F) << 12) | ((s[1] & 0x3F) << 6) | (s[2] & 0x3F)));
    }
    if (len == 4 && (s[0] & 0xF8) == 0xF0) {
        return omg_int((int64_t)(((s[0] & 0x07) << 18) | ((s[1] & 0x3F) << 12) | ((s[2] & 0x3F) << 6) | (s[3] & 0x3F)));
    }
    return omg_int((int64_t)s[0]);
}

/* === Lists ===============================================================
 * Phase 5: dynamic Value array. Heap-allocated, leaked. List `+` allocates
 * a fresh list (matches OMG VM — never mutates either operand). All other
 * list operations mutate in place where the OMG VM does (e.g. STORE_INDEX). */

typedef struct OmgList {
    int rc;
    uint32_t at;        /* its place in omg_nodes */
    int len;
    int cap;
    Value *items;
} OmgList;

static void omg_collect(void);
#ifdef OMG_SEARCH_EVERY
#define OMG_MAY_SEARCH() do { if (++omg_chances % OMG_SEARCH_EVERY == 0) omg_collect(); } while (0)
#else
#define OMG_MAY_SEARCH() do { if (omg_cycles_due) omg_collect(); } while (0)
#endif

/* The room for n items or bytes. A list counts them with an int here, and more than that is
 * more than there is: machine code goes on beyond it. */
static int omg_room(int64_t n) {
    if (n > INT32_MAX) omg_no_memory();
    return n < 0 ? 0 : (int)n;
}

/* A program asks for n items of `size` bytes each at once. The number may have come
 * from anywhere, so what cannot be had is an error, not the end of the program. Large
 * blocks are asked for and given back, which takes a thousandth of the time it takes to
 * fill them. */
static void omg_no_room(const char *what, int64_t n) {
    omg_panicf("SystemError.Limit", "%s(): there is no memory for %lld items", what, (long long)n);
}
static void omg_ask_room(const char *what, int64_t n, size_t size) {
    if (n > INT32_MAX || (uint64_t)n > SIZE_MAX / size) omg_no_room(what, n);
    if ((size_t)n * size < 16777216) return;
    void *volatile p = malloc((size_t)n * size);        /* volatile: or no compiler would ask */
    if (!p) omg_no_room(what, n);
    free(p);
}

/* Twice as much, or as much as there can be. */
static int omg_room_more(int cap, int least) {
    if (cap == INT32_MAX) omg_room((int64_t)cap + 1);
    return cap < least ? least : cap > INT32_MAX / 2 ? INT32_MAX : cap * 2;
}

static OmgList *omg_list_alloc(int64_t room) {
    int cap = omg_room(room);
    OmgList *l = (OmgList *)malloc(sizeof(OmgList));
    if (!l) omg_no_memory();
    l->rc = 1;
    l->at = omg_node_add(l, OMG_NODE_LIST);
    l->len = 0;
    l->cap = cap;
    omg_block(0, (size_t)l->cap * sizeof(Value));
    l->items = l->cap > 0 ? (Value *)malloc(l->cap * sizeof(Value)) : NULL;
    if (l->cap > 0 && !l->items) omg_no_memory();
    return l;
}

static int omg_list_len(OmgList *l) { return l ? l->len : 0; }

static void omg_list_push(OmgList *l, Value v) {
    if (l->len == l->cap) {
        int newcap = omg_room_more(l->cap, 4);
        Value *items = (Value *)realloc(l->items, newcap * sizeof(Value));
        if (!items) omg_no_memory();
        omg_block((size_t)l->cap * sizeof(Value), (size_t)newcap * sizeof(Value));
        l->items = items;
        l->cap = newcap;
    }
    l->items[l->len++] = v;
}

/* For a program that knows that this is right: only the place can be missing, should
 * there be no memory left. */
static void omg_list_push_at(OmgList *l, Value v, uint32_t line) {
    if (l->len == l->cap) {
        uint32_t was = omg_current_line;
        omg_current_line = line;
        omg_list_push(l, v);
        omg_current_line = was;
        return;
    }
    l->items[l->len++] = v;
}

static Value omg_list_new(void) {
    OMG_MAY_SEARCH();
    Value v;
    v.tag = OMG_LIST;
    v.v.l = omg_list_alloc(0);
    return v;
}

/* Build a list from `n` Values popped off the operand stack. Caller
 * passes them in source order (so items[0] is the first item). */
static Value omg_list_build(Value *items, int n) {
    OMG_MAY_SEARCH();
    Value v;
    v.tag = OMG_LIST;
    v.v.l = omg_list_alloc(n);
    for (int i = 0; i < n; i++) omg_list_push(v.v.l, items[i]);
    return v;
}

/* list_repeat(item, count) — allocate a fresh list of length `count`
 * with every slot holding the same value. The OMG-side bytecode
 * writer uses this to pre-allocate its byte buffer in O(n) rather
 * than appending one byte at a time (which is O(n²)). Each
 * inc-ref of the item is counted as a separate reference because the
 * caller's `item` value will be dec'd by the standard transfer
 * protocol on builtin return. */
static Value omg_list_repeat(Value item, Value count) {
    if (count.tag != OMG_INT) {
        omg_panic("TypeError", "list_repeat() count must be an int");
    }
    if (count.v.i < 0) {
        omg_panicf("ValueError",
                   "list_repeat() count must be non-negative, got %lld",
                   (long long)count.v.i);
    }
    omg_ask_room("list_repeat", count.v.i, sizeof(Value));
    int n = (int)count.v.i;
    Value v;
    v.tag = OMG_LIST;
    v.v.l = omg_list_alloc(n);
    for (int i = 0; i < n; i++) {
        omg_inc(item);
        omg_list_push(v.v.l, item);
    }
    return v;
}

/* append(list, item) — push `item` onto the end of `list` in place, in
 * amortised constant time. The builtin protocol borrows its arguments,
 * so the list takes its own reference to the item. */
static void omg_bytes_push(struct OmgBytes *b, unsigned char c);
static unsigned char omg_byte_check(Value v);
static Value omg_builtin_append(Value list, Value item) {
    if (list.tag == OMG_BYTES) {
        omg_bytes_push(list.v.y, omg_byte_check(item));
        return omg_none();
    }
    if (list.tag != OMG_LIST) {
        omg_panic("TypeError", "append() expects (list, any)");
    }
    omg_inc(item);
    omg_list_push(list.v.l, item);
    return omg_none();
}

/* By-reference closure cells. A "cell" is a 1-element OMG_LIST that
 * lets a parent and its closures share the same storage slot for a
 * captured local. Mirrors `Rc<RefCell<Value>>` in the Rust runtime
 * and `[v]` in the OMG VM / native-js path. omg_cell_new takes
 * ownership of `v` (the cell becomes its sole owner). */
static Value omg_cell_new(Value v) {
    OMG_MAY_SEARCH();
    Value cell;
    cell.tag = OMG_LIST;
    cell.v.l = omg_list_alloc(1);
    omg_list_push(cell.v.l, v);
    return cell;
}

static Value omg_cell_get(Value cell) {
    /* Same semantics as omg_index(cell, omg_int(0)): returns a
     * fresh ref to the contents (caller will push to stack). */
    Value v = cell.v.l->items[0];
    omg_inc(v);
    return v;
}

static void omg_cell_set(Value cell, Value v) {
    /* Transfers `v` into the cell, dec'ing the previous occupant.
     * Doesn't touch the cell's own rc — the caller still owns it. */
    omg_assign(&cell.v.l->items[0], v);
}

/* A proc entered with the wrong number of arguments. Only a call
 * through a value can get here (direct calls are checked by the
 * compiler), and that call site has just pushed a traceback frame for
 * the callee; drop it so the error is reported at the call, as on the
 * VMs. */
static void omg_drop_args(int argc) {
    argc &= 65535;
    if (omg_block_top > 0) for (int i = 0; i < argc; i++) omg_dec(omg_args[i]);
}

OMG_NORETURN static void omg_arity_error(const char *name, int least, int most, int got) {
    omg_frame_pop();
    if (least < most) {
        omg_panicf("TypeError", "function '%s' expects %d to %d arguments, got %d",
                   name, least, most, got);
    }
    omg_panicf("TypeError", "function '%s' expects %d argument%s, got %d",
               name, most, most == 1 ? "" : "s", got);
}

/* Calls with names (docs/adr/0086): above the 16 lowest bits of argc stands the number of the names
 * that the last arguments have, "width,height". */
static const char *const *omg_call_names;

static const char *omg_nth_name(const char *names, int i, int *len) {
    for (; i > 0 && *names; i--) { names += strcspn(names, ","); if (*names) names++; }
    *len = (int)strcspn(names, ",");
    return *len ? names : NULL;
}

/* A call that no version of the proc takes. The compiler says the same about a proc that it knows. */
OMG_NORETURN static void omg_names_error(const char *name, const char *params, int hidden, int least, int argc) {
    const char *names = omg_call_names[argc >> 16], *one, *other;
    int count = 0, given = 0, len, plen, at, i;
    omg_frame_pop();
    while (omg_nth_name(names, given, &len)) given++;
    while (omg_nth_name(params, count, &len)) count++;
    int by_place = (argc & 65535) - given;
    for (i = 0; (one = omg_nth_name(names, i, &len)) != NULL; i++) {
        for (at = 0; (other = omg_nth_name(params, at, &plen)) != NULL && !(plen == len && memcmp(one, other, len) == 0); at++) { }
        if (!other || at < hidden) omg_panicf("TypeError", "'%s' has no parameter '%.*s'", name, len, one);
        if (at < by_place) omg_panicf("TypeError", "'%s' gets two values for '%.*s', the first one by its place", name, len, one);
    }
    if (by_place > count) omg_panicf("TypeError", "'%s' gets more arguments than it has parameters", name);
    for (at = by_place; at < least; at++) {
        other = omg_nth_name(params, at, &plen);
        for (i = 0; (one = omg_nth_name(names, i, &len)) != NULL && !(plen == len && memcmp(one, other, len) == 0); i++) { }
        if (!one) omg_panicf("TypeError", "'%s' gets no value for '%.*s'", name, plen, other);
    }
    omg_panicf("TypeError", "'%s' takes its arguments by their place", name);
}

/* A LOAD or STORE of a name that nothing has been stored into yet. */
OMG_NORETURN static void omg_undefined(const char *name) {
    omg_panicf("UndefinedIdentError", "%s has no value yet", name);
}

/* LOAD / STORE through a variable slot that holds a cell. The slot is
 * OMG_UNSET (not a cell) until its `alloc` has run, or when a closure
 * captured the name before the enclosing proc had declared it. */
static Value omg_cell_load(Value cell, const char *name) {
    if (cell.tag != OMG_LIST) omg_undefined(name);
    return omg_cell_get(cell);
}

static void omg_cell_store(Value cell, const char *name, Value v) {
    if (cell.tag != OMG_LIST) omg_undefined(name);
    omg_cell_set(cell, v);
}

/* The closure a running proc is, rebuilt from the pieces its C function
 * was called with. A nested proc that refers to itself (recursion, or
 * handing itself to someone else) gets this bound to its own name on
 * entry; the VMs do the same thing in the frame they build for a
 * closure call. The new closure shares the captured cells but owns its
 * own array, so there is no reference cycle. */
static Value omg_closure_self(OmgFn fn, const char *name, int nparams, Value *captured, int cap_count) {
    Value *cap = NULL;
    if (cap_count > 0) {
        cap = (Value *)malloc((size_t)cap_count * sizeof(Value));
        if (!cap) omg_no_memory();
        for (int i = 0; i < cap_count; i++) {
            cap[i] = captured[i];
            omg_inc(cap[i]);
        }
    }
    return omg_closure(fn, name, nparams, cap, cap_count);
}

static int64_t omg_normalise_index(int64_t idx, int len, const char *opname) {
    int64_t real = idx < 0 ? idx + len : idx;
    if (real < 0 || real >= len) {
        (void)opname;
        omg_panicf("IndexError", "index %lld out of range for length %d",
                   (long long)idx, len);
    }
    return real;
}

static Value omg_list_index(OmgList *l, int64_t idx) {
    int64_t real = omg_normalise_index(idx, l->len, "list");
    /* Caller is going to take ownership (push to stack). The list
     * still owns its slot, so inc to give the caller a fresh ref. */
    Value v = l->items[real];
    omg_inc(v);
    return v;
}

static void omg_list_set_index(OmgList *l, int64_t idx, Value v) {
    int64_t real = omg_normalise_index(idx, l->len, "list");
    /* Transferred ownership: dec the old occupant before overwriting. */
    omg_assign(&l->items[real], v);
}

static Value omg_list_concat(OmgList *a, OmgList *b) {
    Value v;
    v.tag = OMG_LIST;
    v.v.l = omg_list_alloc((int64_t)a->len + b->len);
    /* The result list takes its own references to each element; both
     * source lists keep theirs (a + b never mutates either operand). */
    for (int i = 0; i < a->len; i++) {
        omg_inc(a->items[i]);
        omg_list_push(v.v.l, a->items[i]);
    }
    for (int i = 0; i < b->len; i++) {
        omg_inc(b->items[i]);
        omg_list_push(v.v.l, b->items[i]);
    }
    return v;
}

static int omg_list_eq(OmgList *a, OmgList *b) {
    if (a == b) return 1;
    if (!a || !b) return 0;
    if (a->len != b->len) return 0;
    OMG_STACK_CHECK(omg_current_file_idx, omg_current_line);  /* two lists that contain themselves */
    for (int i = 0; i < a->len; i++) {
        if (!omg_values_equal(a->items[i], b->items[i])) return 0;
    }
    return 1;
}

/* === Byte lists ==========================================================
 * A list that can hold nothing but whole numbers from 0 to 255, one
 * byte each. Whatever reads a list reads a byte list the same way;
 * only storing is stricter. */

typedef struct OmgBytes {
    int rc;
    int len;
    int cap;
    unsigned char *data;
} OmgBytes;

static OmgBytes *omg_bytes_alloc(int64_t room) {
    int cap = omg_room(room);
    OmgBytes *b = (OmgBytes *)malloc(sizeof(OmgBytes));
    if (!b) omg_no_memory();
    b->rc = 1;
    b->len = 0;
    b->cap = cap;
    omg_block(0, (size_t)b->cap);
    b->data = b->cap > 0 ? (unsigned char *)malloc((size_t)b->cap) : NULL;
    if (b->cap > 0 && !b->data) omg_no_memory();
    return b;
}

static int omg_bytes_len(OmgBytes *b) { return b ? b->len : 0; }

#if defined(MAP_ANONYMOUS)
#define OMG_MAP_ANON MAP_ANONYMOUS
#elif defined(MAP_ANON)
#define OMG_MAP_ANON MAP_ANON
#elif defined(__APPLE__)    /* a strict -std= hides both names */
#define OMG_MAP_ANON 0x1000
#else
#define OMG_MAP_ANON 0x20
#endif

/* Bytes that copies of the program have together (bytes_shared) have the
 * number of bytes of their pages, less than 0, as `cap`. They cannot move, or
 * the others would not see them any more, so there can never be more or fewer
 * of them. NULL: there is not so much memory. */
static OmgBytes *omg_bytes_shared(int len) {
    int size = len > INT32_MAX - 4095 ? INT32_MAX : (len + 4095) & -4096;
    if (size == 0) size = 4096;
#ifdef _WIN32
    void *p = calloc((size_t)size, 1);   /* there are no copies here */
    if (!p) return NULL;
#else
    void *p = mmap(NULL, (size_t)size, PROT_READ | PROT_WRITE, MAP_SHARED | OMG_MAP_ANON, -1, 0);
    if (p == MAP_FAILED) return NULL;
#endif
    OmgBytes *b = omg_bytes_alloc(0);
    b->data = (unsigned char *)p;
    b->len = len;
    b->cap = -size;
    omg_block(0, (size_t)size);
    return b;
}
/* Let go of them. */
static void omg_unshare(OmgBytes *b) {
    omg_block((size_t)-(int64_t)b->cap, 0);
#ifdef _WIN32
    free(b->data);
#else
#ifndef __linux__
    /* Unmapping a segment (shared_make) counts as letting go of it only on
     * Linux. For any other memory shmdt says no and does nothing. */
    if (shmdt(b->data) == 0) return;
#endif
    munmap(b->data, (size_t)-(int64_t)b->cap);
#endif
}

static void omg_bytes_fixed(OmgBytes *b) {
    if (b->cap < 0) omg_panic("ValueError", "the length of shared bytes cannot change");
}

/* A new byte list holding the n bytes at p. */
static Value omg_bytes_from(const void *p, size_t n) {
    Value v;
    v.tag = OMG_BYTES;
    v.v.y = omg_bytes_alloc((int64_t)n);
    if (n > 0) memcpy(v.v.y->data, p, n);
    v.v.y->len = (int)n;
    return v;
}

/* The same without copying them: `p` has room for `room` bytes, comes from malloc
 * and belongs to the list from now on. */
static Value omg_bytes_take(char *p, size_t n, size_t room) {
    Value v;
    v.tag = OMG_BYTES;
    v.v.y = omg_bytes_alloc(0);
    omg_block(0, room);
    v.v.y->data = (unsigned char *)p;
    v.v.y->len = omg_room((int64_t)n);
    v.v.y->cap = omg_room((int64_t)room);
    return v;
}

/* error_trail(): where the error that was caught last came from.
 * error_trail_back(text, places) has the runtime know them again, right before
 * the error with this text is raised again. Only the compiler writes calls of
 * these two. */
static Value omg_builtin_error_trail(void) {
    return omg_bytes_from(omg_trail.at, (size_t)omg_trail.n * sizeof(OmgFrame));
}

static Value omg_builtin_error_trail_back(Value text, Value places) {
    memcpy(omg_trail.at, places.v.y->data, (size_t)places.v.y->len);
    omg_trail.n = places.v.y->len / (int)sizeof(OmgFrame);
    omg_trail.of = text.v.s;
    return omg_bool(0);
}

/* traceback(): what an uncaught error would have shown of the one that was
 * caught last, from the proc with the `try` on, and without its text. "" when
 * there was none. It is written where that is, and taken out of there. */
static Value omg_builtin_traceback(void) {
    size_t before = omg_err.len;
    if (omg_trail.n > 0) omg_err_text(OMG_TRACEBACK_HEAD);
    for (int i = 0; i < omg_trail.n; i++) {
        const OmgFrame *f = &omg_trail.at[i];
        omg_trace_line(f->call_file_idx, f->call_line, f->name);
    }
    char *buf;
    size_t n = omg_err.len - before;
    OmgStr *s = omg_str_alloc_raw(n, OMG_STR_CHARS_UNSET, &buf);
    if (n > 0) memcpy(buf, omg_err.p + before, n);
    omg_err.len = before;
    return omg_str_from_obj(s);
}

/* The error that an `except` without kinds has got. One that tells a task or a generator to
 * end is not for it, and goes on. */
static Value omg_builtin_error_taken(Value text) {
    if (text.v.s->len >= 15 && memcmp(text.v.s->data, "CancelledError", 14) == 0
            && (text.v.s->data[14] == ':' || text.v.s->data[14] == '.')) {
        omg_trail.of = text.v.s;
        omg_raise(6, text);
    }
    omg_inc(text);
    return text;
}

/* The value as something a byte list can hold, or an error. */
static unsigned char omg_byte_check(Value v) {
    if (v.tag != OMG_INT) {
        char buf[64], text[440];
        const char *whole = omg_value_to_cstr(v, buf, sizeof(buf));
        snprintf(text, sizeof(text), "%s", whole);
        omg_bytes_done(v, whole);
        omg_panicf("TypeError", "a byte list holds whole numbers from 0 to 255, not %s", text);
    }
    if (v.v.i < 0 || v.v.i > 255) {
        omg_panicf("ValueError", "a byte list holds whole numbers from 0 to 255, not %lld",
                   (long long)v.v.i);
    }
    return (unsigned char)v.v.i;
}

static void omg_bytes_push(OmgBytes *b, unsigned char c) {
    omg_bytes_fixed(b);
    if (b->len == b->cap) {
        int newcap = omg_room_more(b->cap, 16);
        unsigned char *data = (unsigned char *)realloc(b->data, (size_t)newcap);
        if (!data) omg_no_memory();
        omg_block((size_t)b->cap, (size_t)newcap);
        b->data = data;
        b->cap = newcap;
    }
    b->data[b->len++] = c;
}

static int omg_bytes_eq(OmgBytes *a, OmgBytes *b) {
    if (a == b) return 1;
    if (a->len != b->len) return 0;
    return a->len == 0 || memcmp(a->data, b->data, (size_t)a->len) == 0;
}

static int omg_bytes_eq_list(OmgBytes *b, OmgList *l) {
    if (b->len != l->len) return 0;
    for (int i = 0; i < b->len; i++) {
        if (!omg_values_equal(omg_int((int64_t)b->data[i]), l->items[i])) return 0;
    }
    return 1;
}

/* A list and a byte list joined, either way round: a list. */
static Value omg_mixed_concat(Value a, Value b) {
    Value v;
    v.tag = OMG_LIST;
    v.v.l = omg_list_alloc(0);
    for (int k = 0; k < 2; k++) {
        Value src = k == 0 ? a : b;
        if (src.tag == OMG_BYTES) {
            for (int i = 0; i < src.v.y->len; i++) {
                omg_list_push(v.v.l, omg_int((int64_t)src.v.y->data[i]));
            }
        } else {
            for (int i = 0; i < src.v.l->len; i++) {
                omg_inc(src.v.l->items[i]);
                omg_list_push(v.v.l, src.v.l->items[i]);
            }
        }
    }
    return v;
}

static Value omg_bytes_concat(OmgBytes *a, OmgBytes *b) {
    Value v;
    v.tag = OMG_BYTES;
    v.v.y = omg_bytes_alloc((int64_t)a->len + b->len);
    if (a->len > 0) memcpy(v.v.y->data, a->data, (size_t)a->len);
    if (b->len > 0) memcpy(v.v.y->data + a->len, b->data, (size_t)b->len);
    v.v.y->len = a->len + b->len;
    return v;
}

/* bytes_repeat(value, count): a byte list of `count` items, each `value`. */
static Value omg_builtin_bytes_repeat(Value item, Value count) {
    if (count.tag != OMG_INT) {
        omg_panic("TypeError", "bytes_repeat() expects (int, int)");
    }
    if (count.v.i < 0) {
        omg_panicf("ValueError",
                   "bytes_repeat() count must be non-negative, got %lld",
                   (long long)count.v.i);
    }
    unsigned char c = omg_byte_check(item);
    omg_ask_room("bytes_repeat", count.v.i, 1);
    Value v;
    v.tag = OMG_BYTES;
    v.v.y = omg_bytes_alloc(count.v.i);
    if (count.v.i > 0) memset(v.v.y->data, c, (size_t)count.v.i);
    v.v.y->len = (int)count.v.i;
    return v;
}

/* bytes_shared(count): `count` zeros in memory that this program and the
 * copies that fork() makes of it from then on have together. */
static Value omg_builtin_bytes_shared(Value count) {
    if (count.tag != OMG_INT) {
        omg_panic("TypeError", "bytes_shared() expects an int");
    }
    if (count.v.i < 0) {
        omg_panicf("ValueError",
                   "bytes_shared() count must be non-negative, got %lld",
                   (long long)count.v.i);
    }
    if (count.v.i > INT32_MAX) omg_no_room("bytes_shared", count.v.i);
    Value v;
    v.tag = OMG_BYTES;
    v.v.y = omg_bytes_shared((int)count.v.i);
    if (!v.v.y) omg_no_room("bytes_shared", count.v.i);
    return v;
}

/* shared_make(count): [number, bytes], where the bytes are as those of
 * bytes_shared() and any other program of this user can have them too, with
 * shared_open(number). shared_remove(number): nobody can open them any more.
 * The memory goes when the last program that has it lets go of it. */
#ifdef _WIN32
#define OMG_NO_SEGMENTS(WHAT) omg_fail_win("SystemError", ERROR_NOT_SUPPORTED, WHAT)
#else
static Value omg_segment(int id, size_t n, const char *what) {
    void *p = shmat(id, NULL, 0);
    if (p == (void *)-1) {
        int why = errno;
        if (strcmp(what, "shared_make") == 0) shmctl(id, IPC_RMID, NULL);
        omg_fail("SystemError", why, "%s", what);
    }
    Value v;
    v.tag = OMG_BYTES;
    v.v.y = omg_bytes_alloc(0);
    v.v.y->data = (unsigned char *)p;
    v.v.y->len = (int)n;
    v.v.y->cap = -((int)(n + 4095) & -4096);
    omg_block(0, (size_t)-(int64_t)v.v.y->cap);
    return v;
}
/* The most that has a number of pages an int can hold. */
#define OMG_SEGMENT_MOST (INT32_MAX - 4095)
#endif

static Value omg_builtin_shared_make(Value count) {
    if (count.tag != OMG_INT) omg_panic("TypeError", "shared_make() expects an int");
    if (count.v.i < 1) {
        omg_panicf("ValueError", "shared_make() expects at least 1 byte, got %lld", (long long)count.v.i);
    }
#ifdef _WIN32
    OMG_NO_SEGMENTS("shared_make");
    return omg_none();
#else
    if (count.v.i > OMG_SEGMENT_MOST) omg_fail("SystemError", ENOMEM, "shared_make");
    int id = shmget(IPC_PRIVATE, (size_t)count.v.i, IPC_CREAT | 0600);
    if (id < 0) omg_fail("SystemError", errno, "shared_make");
    Value bytes = omg_segment(id, (size_t)count.v.i, "shared_make");
    Value out;
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc(2);
    omg_list_push(out.v.l, omg_int(id));
    omg_list_push(out.v.l, bytes);
    return out;
#endif
}

static Value omg_builtin_shared_open(Value id) {
    if (id.tag != OMG_INT) omg_panic("TypeError", "shared_open() expects an int");
#ifdef _WIN32
    OMG_NO_SEGMENTS("shared_open");
    return omg_none();
#else
    struct shmid_ds about;
    int bad = id.v.i < 0 || id.v.i > INT32_MAX ? EIDRM : shmctl((int)id.v.i, IPC_STAT, &about) < 0 ? errno : 0;
#ifdef __linux__
    /* Linux still gives one that was removed (SHM_DEST) as long as somebody has it. */
    if (bad == 0 && (about.shm_perm.mode & 01000)) bad = EIDRM;
#endif
    if (bad == 0 && about.shm_segsz > OMG_SEGMENT_MOST) bad = ENOMEM;
    if (bad == EINVAL) bad = EIDRM;     /* the system's word for a number that nobody has */
    if (bad) omg_fail("SystemError", bad, "shared_open");
    return omg_segment((int)id.v.i, about.shm_segsz, "shared_open");
#endif
}

static Value omg_builtin_shared_remove(Value id) {
    if (id.tag != OMG_INT) omg_panic("TypeError", "shared_remove() expects an int");
#ifdef _WIN32
    OMG_NO_SEGMENTS("shared_remove");
#else
    int bad = id.v.i < 0 || id.v.i > INT32_MAX ? EIDRM : shmctl((int)id.v.i, IPC_RMID, NULL) < 0 ? errno : 0;
    if (bad == EINVAL) bad = EIDRM;
    if (bad) omg_fail("SystemError", bad, "shared_remove");
#endif
    return omg_none();
}

/* to_bytes(x): a new byte list holding the numbers of a list, the
 * UTF-8 bytes of a string, or a copy of another byte list. */
static Value omg_builtin_to_bytes(Value x) {
    if (x.tag == OMG_BYTES) return omg_bytes_from(x.v.y->data, (size_t)x.v.y->len);
    if (x.tag == OMG_STR)   return omg_bytes_from(x.v.s->data, x.v.s->len);
    if (x.tag != OMG_LIST) {
        omg_panic("TypeError", "to_bytes() expects a list, a string or a byte list");
    }
    Value v;
    v.tag = OMG_BYTES;
    v.v.y = omg_bytes_alloc(x.v.l->len);
    for (int i = 0; i < x.v.l->len; i++) {
        Value item = x.v.l->items[i];
        if (item.tag != OMG_INT || (uint64_t)item.v.i > 255) {
            omg_dec(v);
            omg_byte_check(item);       /* says what is wrong with it */
        }
        v.v.y->data[i] = (unsigned char)item.v.i;
    }
    v.v.y->len = x.v.l->len;
    return v;
}

/* bytes_copy(src, from, dst, to, count): `count` bytes of one byte list
 * written into another, or into the same one; the runs may overlap.
 * Nothing grows: both runs have to lie inside their lists. */
static Value omg_builtin_bytes_copy(Value src, Value from, Value dst, Value to, Value count) {
    if (src.tag != OMG_BYTES || dst.tag != OMG_BYTES ||
        from.tag != OMG_INT || to.tag != OMG_INT || count.tag != OMG_INT) {
        omg_panic("TypeError", "bytes_copy() expects (byte list, int, byte list, int, int)");
    }
    long long n = (long long)count.v.i, f = (long long)from.v.i, t = (long long)to.v.i;
    long long sn = src.v.y->len, dn = dst.v.y->len;
    if (n < 0) {
        omg_panicf("ValueError", "bytes_copy() count must be non-negative, got %lld", n);
    }
    if (f < 0 || f > sn || n > sn - f) {
        omg_panicf("IndexError", "bytes_copy(): %lld bytes from index %lld do not fit in a byte list of %lld", n, f, sn);
    }
    if (t < 0 || t > dn || n > dn - t) {
        omg_panicf("IndexError", "bytes_copy(): %lld bytes to index %lld do not fit in a byte list of %lld", n, t, dn);
    }
    if (n > 0) memmove(dst.v.y->data + t, src.v.y->data + f, (size_t)n);
    return omg_none();
}

/* --- Digests ------------------------------------------------------------------
 *
 * _omg_digest(what, state, data, from, count), for std/crypto: whole blocks of `data` go
 * into `state`. src/runtime/x64/ciphers.omg says what `what` is; 256 means nothing here. */

/* The first 64 bits behind the point of the cube roots of the first 80 primes. SHA-256
 * takes the upper halves. */
static const uint64_t omg_roots[80] = {
    0x428a2f98d728ae22u, 0x7137449123ef65cdu, 0xb5c0fbcfec4d3b2fu, 0xe9b5dba58189dbbcu,
    0x3956c25bf348b538u, 0x59f111f1b605d019u, 0x923f82a4af194f9bu, 0xab1c5ed5da6d8118u,
    0xd807aa98a3030242u, 0x12835b0145706fbeu, 0x243185be4ee4b28cu, 0x550c7dc3d5ffb4e2u,
    0x72be5d74f27b896fu, 0x80deb1fe3b1696b1u, 0x9bdc06a725c71235u, 0xc19bf174cf692694u,
    0xe49b69c19ef14ad2u, 0xefbe4786384f25e3u, 0x0fc19dc68b8cd5b5u, 0x240ca1cc77ac9c65u,
    0x2de92c6f592b0275u, 0x4a7484aa6ea6e483u, 0x5cb0a9dcbd41fbd4u, 0x76f988da831153b5u,
    0x983e5152ee66dfabu, 0xa831c66d2db43210u, 0xb00327c898fb213fu, 0xbf597fc7beef0ee4u,
    0xc6e00bf33da88fc2u, 0xd5a79147930aa725u, 0x06ca6351e003826fu, 0x142929670a0e6e70u,
    0x27b70a8546d22ffcu, 0x2e1b21385c26c926u, 0x4d2c6dfc5ac42aedu, 0x53380d139d95b3dfu,
    0x650a73548baf63deu, 0x766a0abb3c77b2a8u, 0x81c2c92e47edaee6u, 0x92722c851482353bu,
    0xa2bfe8a14cf10364u, 0xa81a664bbc423001u, 0xc24b8b70d0f89791u, 0xc76c51a30654be30u,
    0xd192e819d6ef5218u, 0xd69906245565a910u, 0xf40e35855771202au, 0x106aa07032bbd1b8u,
    0x19a4c116b8d2d0c8u, 0x1e376c085141ab53u, 0x2748774cdf8eeb99u, 0x34b0bcb5e19b48a8u,
    0x391c0cb3c5c95a63u, 0x4ed8aa4ae3418acbu, 0x5b9cca4f7763e373u, 0x682e6ff3d6b2b8a3u,
    0x748f82ee5defb2fcu, 0x78a5636f43172f60u, 0x84c87814a1f0ab72u, 0x8cc702081a6439ecu,
    0x90befffa23631e28u, 0xa4506cebde82bde9u, 0xbef9a3f7b2c67915u, 0xc67178f2e372532bu,
    0xca273eceea26619cu, 0xd186b8c721c0c207u, 0xeada7dd6cde0eb1eu, 0xf57d4f7fee6ed178u,
    0x06f067aa72176fbau, 0x0a637dc5a2c898a6u, 0x113f9804bef90daeu, 0x1b710b35131c471bu,
    0x28db77f523047d84u, 0x32caab7b40c72493u, 0x3c9ebe0a15c9bebcu, 0x431d67c49c100d4cu,
    0x4cc5d4becb3e42b6u, 0x597f299cfc657e2au, 0x5fcb6fab3ad6faecu, 0x6c44198c4a475817u
};

static inline uint32_t omg_ror32(uint32_t x, int n) { return x >> n | x << (32 - n); }
static inline uint64_t omg_ror64(uint64_t x, int n) { return x >> n | x << (64 - n); }
static inline uint32_t omg_be32(const uint8_t *p) {
    return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3];
}
static inline uint64_t omg_be64(const uint8_t *p) { return (uint64_t)omg_be32(p) << 32 | omg_be32(p + 4); }
static inline uint32_t omg_le32(const uint8_t *p) {
    return (uint32_t)p[3] << 24 | (uint32_t)p[2] << 16 | (uint32_t)p[1] << 8 | p[0];
}
static inline void omg_put_be32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)(v >> 24); p[1] = (uint8_t)(v >> 16); p[2] = (uint8_t)(v >> 8); p[3] = (uint8_t)v;
}
static inline void omg_put_be64(uint8_t *p, uint64_t v) {
    omg_put_be32(p, (uint32_t)(v >> 32));
    omg_put_be32(p + 4, (uint32_t)v);
}
static inline void omg_put_le32(uint8_t *p, uint32_t v) {
    p[3] = (uint8_t)(v >> 24); p[2] = (uint8_t)(v >> 16); p[1] = (uint8_t)(v >> 8); p[0] = (uint8_t)v;
}

static void omg_md5_blocks(uint8_t *state, const uint8_t *p, int64_t count) {
    /* floor(2 ** 32 * |sin(i + 1)|) */
    static const uint32_t k[64] = {
        0xd76aa478u, 0xe8c7b756u, 0x242070dbu, 0xc1bdceeeu,
        0xf57c0fafu, 0x4787c62au, 0xa8304613u, 0xfd469501u,
        0x698098d8u, 0x8b44f7afu, 0xffff5bb1u, 0x895cd7beu,
        0x6b901122u, 0xfd987193u, 0xa679438eu, 0x49b40821u,
        0xf61e2562u, 0xc040b340u, 0x265e5a51u, 0xe9b6c7aau,
        0xd62f105du, 0x02441453u, 0xd8a1e681u, 0xe7d3fbc8u,
        0x21e1cde6u, 0xc33707d6u, 0xf4d50d87u, 0x455a14edu,
        0xa9e3e905u, 0xfcefa3f8u, 0x676f02d9u, 0x8d2a4c8au,
        0xfffa3942u, 0x8771f681u, 0x6d9d6122u, 0xfde5380cu,
        0xa4beea44u, 0x4bdecfa9u, 0xf6bb4b60u, 0xbebfbc70u,
        0x289b7ec6u, 0xeaa127fau, 0xd4ef3085u, 0x04881d05u,
        0xd9d4d039u, 0xe6db99e5u, 0x1fa27cf8u, 0xc4ac5665u,
        0xf4292244u, 0x432aff97u, 0xab9423a7u, 0xfc93a039u,
        0x655b59c3u, 0x8f0ccc92u, 0xffeff47du, 0x85845dd1u,
        0x6fa87e4fu, 0xfe2ce6e0u, 0xa3014314u, 0x4e0811a1u,
        0xf7537e82u, 0xbd3af235u, 0x2ad7d2bbu, 0xeb86d391u
    };
    static const uint8_t turns[4][4] = {{7, 12, 17, 22}, {5, 9, 14, 20}, {4, 11, 16, 23}, {6, 10, 15, 21}};
    uint32_t h[4], w[16];
    for (int i = 0; i < 4; i++) h[i] = omg_le32(state + 4 * i);
    for (; count > 0; count--, p += 64) {
        for (int i = 0; i < 16; i++) w[i] = omg_le32(p + 4 * i);
        uint32_t a = h[0], b = h[1], c = h[2], d = h[3];
        for (int i = 0; i < 64; i++) {
            uint32_t f;
            int g;
            if (i < 16) { f = d ^ (b & (c ^ d)); g = i; }
            else if (i < 32) { f = c ^ (d & (b ^ c)); g = 5 * i + 1; }
            else if (i < 48) { f = b ^ c ^ d; g = 3 * i + 5; }
            else { f = c ^ (b | ~d); g = 7 * i; }
            f += a + k[i] + w[g & 15];
            a = d; d = c; c = b;
            b += omg_ror32(f, 32 - turns[i >> 4][i & 3]);
        }
        h[0] += a; h[1] += b; h[2] += c; h[3] += d;
    }
    for (int i = 0; i < 4; i++) omg_put_le32(state + 4 * i, h[i]);
}

static void omg_sha1_blocks(uint8_t *state, const uint8_t *p, int64_t count) {
    uint32_t h[5], w[80];
    for (int i = 0; i < 5; i++) h[i] = omg_be32(state + 4 * i);
    for (; count > 0; count--, p += 64) {
        for (int i = 0; i < 16; i++) w[i] = omg_be32(p + 4 * i);
        for (int i = 16; i < 80; i++) w[i] = omg_ror32(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 31);
        uint32_t a = h[0], b = h[1], c = h[2], d = h[3], e = h[4];
        for (int i = 0; i < 80; i++) {
            uint32_t f = i < 20 ? (d ^ (b & (c ^ d))) + 0x5A827999u : i < 40 ? (b ^ c ^ d) + 0x6ED9EBA1u :
                i < 60 ? ((b & c) | (d & (b | c))) + 0x8F1BBCDCu : (b ^ c ^ d) + 0xCA62C1D6u;
            uint32_t t = omg_ror32(a, 27) + f + e + w[i];
            e = d; d = c; c = omg_ror32(b, 2); b = a; a = t;
        }
        h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e;
    }
    for (int i = 0; i < 5; i++) omg_put_be32(state + 4 * i, h[i]);
}

/* SHA-256 and SHA-512 are the same but for the size of a word and the numbers. */
#define OMG_SHA2(name, word, ror, get, rounds, root, E1, E2, E3, A1, A2, A3, X1, X2, X3, Y1, Y2, Y3) \
    static void name(uint8_t *state, const uint8_t *p, int64_t count) { \
        const int size = (int)sizeof(word); \
        word h[8], w[rounds]; \
        for (int i = 0; i < 8; i++) h[i] = get(state + size * i); \
        for (; count > 0; count--, p += 16 * size) { \
            for (int i = 0; i < 16; i++) w[i] = get(p + size * i); \
            for (int i = 16; i < rounds; i++) { \
                word x = w[i - 15], y = w[i - 2]; \
                w[i] = w[i - 16] + w[i - 7] + (ror(x, X1) ^ ror(x, X2) ^ x >> X3) + (ror(y, Y1) ^ ror(y, Y2) ^ y >> Y3); \
            } \
            word a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], z = h[7]; \
            for (int i = 0; i < rounds; i++) { \
                word t = z + (ror(e, E1) ^ ror(e, E2) ^ ror(e, E3)) + (g ^ (e & (f ^ g))) + (word)(root) + w[i]; \
                word u = (ror(a, A1) ^ ror(a, A2) ^ ror(a, A3)) + ((a & b) | (c & (a | b))); \
                z = g; g = f; f = e; e = d + t; d = c; c = b; b = a; a = t + u; \
            } \
            h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e; h[5] += f; h[6] += g; h[7] += z; \
        } \
        for (int i = 0; i < 8 * size; i++) state[i] = (uint8_t)(h[i / size] >> 8 * (size - 1 - i % size)); \
    }
OMG_SHA2(omg_sha256_blocks, uint32_t, omg_ror32, omg_be32, 64, omg_roots[i] >> 32, 6, 11, 25, 2, 13, 22, 7, 18, 3, 17, 19, 10)
OMG_SHA2(omg_sha512_blocks, uint64_t, omg_ror64, omg_be64, 80, omg_roots[i], 14, 18, 41, 28, 34, 39, 1, 8, 7, 19, 61, 6)

static Value omg_builtin_digest(Value what, Value state, Value data, Value from, Value count) {
    if (what.tag != OMG_INT || state.tag != OMG_BYTES || data.tag != OMG_BYTES || from.tag != OMG_INT || count.tag != OMG_INT) {
        omg_panic("TypeError", "_omg_digest() expects (int, byte list, byte list, int, int)");
    }
    static void (*const runs[5])(uint8_t *, const uint8_t *, int64_t) = {
        NULL, omg_md5_blocks, omg_sha1_blocks, omg_sha256_blocks, omg_sha512_blocks
    };
    static const int sizes[5] = {0, 16, 20, 32, 64};
    int kind = (int)(what.v.i & 15), turns = (int)(what.v.i & 16), size = kind <= 4 ? sizes[kind] : 0;
    int64_t block = kind == 4 ? 128 : 64, n = data.v.y->len, f = from.v.i, c = count.v.i;
    uint8_t *h = state.v.y->data, *p = data.v.y->data;
    if (size == 0 || c < 0 || state.v.y->len != (turns ? 2 * size : size) ||
        (turns ? f != 0 || (n & 7) || n == 0 || n > 2 * size : f < 0 || f > n || c > (n - f) / block)) {
        omg_panic("ValueError", "_omg_digest(): this does not fit together");
    }
    void (*run)(uint8_t *, const uint8_t *, int64_t) = runs[kind];
    if (c == 0) return omg_none();
    if (!turns) {
        run(h, p + f, c);
        return omg_none();
    }
    /* The block for the inner digest and the one for the outer: each takes the bytes that
     * came before and has the same end every time. */
    uint8_t b[128] = {0}, work[64];
    int half = (int)(n / 2), bits = 8 * ((int)block + half);
    memcpy(b, p, (size_t)half);
    b[half] = 0x80;
    if (kind == 1) { b[block - 8] = (uint8_t)bits; b[block - 7] = (uint8_t)(bits >> 8); }
    else { b[block - 1] = (uint8_t)bits; b[block - 2] = (uint8_t)(bits >> 8); }
    for (; c > 0; c--) {
        memcpy(work, h, (size_t)size);
        run(work, b, 1);
        memcpy(b, work, (size_t)half);
        memcpy(work, h + size, (size_t)size);
        run(work, b, 1);
        memcpy(b, work, (size_t)half);
        for (int i = 0; i < half; i++) p[half + i] ^= b[i];
    }
    memcpy(p, b, (size_t)half);
    return omg_none();
}

/* --- Ciphers -------------------------------------------------------------------
 *
 * _omg_cipher(what, context, data, from, count), for std/crypto: `count` bytes of `data` are
 * enciphered, deciphered, sealed or opened in place. src/runtime/x64/ciphers.omg says what
 * `what` is and what the first 32 bytes of the context are; 256 means nothing here.
 *
 * AES is worked out here with steps of logic, for four blocks at once, whose bits with the same
 * number lie in one word: a table would have to be looked into at places that depend on
 * the key. The order of the bits is that of BearSSL's aes_ct64 (Thomas Pornin), the steps are
 * those of Boyar and Peralta (2009). */

enum {
    OMG_CTX_COUNT = 0, OMG_CTX_CHAIN = 16, OMG_CTX_ROUNDS = 32, OMG_CTX_KEYS = 48, OMG_CTX_HASH = 1968,
    OMG_CTX_EXTRA = 1984, OMG_AES_CTX = 1992
};

/* The table of AES without the xor with 0x63 at its end: that is in the keys. */
static void omg_aes_table(uint64_t *q) {
    uint64_t x0 = q[7], x1 = q[6], x2 = q[5], x3 = q[4], x4 = q[3], x5 = q[2], x6 = q[1], x7 = q[0];
    uint64_t y14 = x3 ^ x5, y13 = x0 ^ x6, y9 = x0 ^ x3, y8 = x0 ^ x5, t0 = x1 ^ x2, y1 = t0 ^ x7;
    uint64_t y4 = y1 ^ x3, y12 = y13 ^ y14, y2 = y1 ^ x0, y5 = y1 ^ x6, y3 = y5 ^ y8, t1 = x4 ^ y12;
    uint64_t y15 = t1 ^ x5, y20 = t1 ^ x1, y6 = y15 ^ x7, y10 = y15 ^ t0, y11 = y20 ^ y9, y7 = x7 ^ y11;
    uint64_t y17 = y10 ^ y11, y19 = y10 ^ y8, y16 = t0 ^ y11, y21 = y13 ^ y16, y18 = x0 ^ y16;
    uint64_t t2 = y12 & y15, t4 = (y3 & y6) ^ t2, t6 = (y4 & x7) ^ t2, t7 = y13 & y16, t9 = (y5 & y1) ^ t7;
    uint64_t t11 = (y2 & y7) ^ t7, t12 = y9 & y11, t14 = (y14 & y17) ^ t12, t16 = (y8 & y10) ^ t12;
    uint64_t t21 = (t4 ^ t14) ^ y20, t22 = (t6 ^ t16) ^ y19, t23 = (t9 ^ t14) ^ y21, t24 = (t11 ^ t16) ^ y18;
    uint64_t t25 = t21 ^ t22, t26 = t21 & t23, t27 = t24 ^ t26, t29 = (t25 & t27) ^ t22, t30 = t23 ^ t24;
    uint64_t t31 = t22 ^ t26, t33 = (t31 & t30) ^ t24, t34 = t23 ^ t33, t35 = t27 ^ t33, t36 = t24 & t35;
    uint64_t t37 = t36 ^ t34, t38 = t27 ^ t36, t40 = t25 ^ (t29 & t38), t41 = t40 ^ t37, t42 = t29 ^ t33;
    uint64_t t43 = t29 ^ t40, t44 = t33 ^ t37, t45 = t42 ^ t41, z0 = t44 & y15, z1 = t37 & y6, z2 = t33 & x7;
    uint64_t z3 = t43 & y16, z4 = t40 & y1, z5 = t29 & y7, z6 = t42 & y11, z7 = t45 & y17, z8 = t41 & y10;
    uint64_t z9 = t44 & y12, z10 = t37 & y3, z11 = t33 & y4, z12 = t43 & y13, z13 = t40 & y5, z14 = t29 & y2;
    uint64_t z15 = t42 & y9, z16 = t45 & y14, z17 = t41 & y8, t46 = z15 ^ z16, t47 = z10 ^ z11;
    uint64_t t48 = z5 ^ z13, t49 = z9 ^ z10, t50 = z2 ^ z12, t51 = z2 ^ z5, t52 = z7 ^ z8, t53 = z0 ^ z3;
    uint64_t t54 = z6 ^ z7, t55 = z16 ^ z17, t56 = z12 ^ t48, t57 = t50 ^ t53, t58 = z4 ^ t46;
    uint64_t t59 = z3 ^ t54, t60 = t46 ^ t57, t61 = z14 ^ t57, t62 = t52 ^ t58, t63 = t49 ^ t58;
    uint64_t t64 = z4 ^ t59, t65 = t61 ^ t62, t66 = z1 ^ t63, s0 = t59 ^ t63, s6 = t56 ^ t62, s7 = t48 ^ t60;
    uint64_t t67 = t64 ^ t65, s3 = t53 ^ t66, s4 = t51 ^ t66, s5 = t47 ^ t65, s1 = t64 ^ s3, s2 = t55 ^ t67;
    q[0] = s7; q[1] = s6; q[2] = s5; q[3] = s4; q[4] = s3; q[5] = s2; q[6] = s1; q[7] = s0;
}

static void omg_aes_table_back(uint64_t *q) {
    for (int turn = 0; turn < 2; turn++) {
        uint64_t a[8];
        memcpy(a, q, sizeof a);
        for (int i = 0; i < 8; i++) q[i] = a[(i + 7) & 7] ^ a[(i + 5) & 7] ^ a[(i + 2) & 7];
        if (turn == 0) omg_aes_table(q);
    }
}

static void omg_aes_shift(uint64_t *q, int back) {
    int one = back ? 4 : 12, three = 16 - one;
    for (int i = 0; i < 8; i++) {
        uint64_t x = q[i], v = x & 0xFFFFu, r = x >> 16 & 0xFFFFu;
        v |= ((r << one | r >> three) & 0xFFFFu) << 16;
        r = x >> 32 & 0xFFFFu;
        v |= ((r << 8 | r >> 8) & 0xFFFFu) << 32;
        r = x >> 48;
        q[i] = v | (r << three | r >> one) << 48;
    }
}

static void omg_aes_mix(uint64_t *q, int back) {
    uint64_t next[8], both[8];
    if (back) {                                  /* a small step before, and it is the same as forwards */
        uint64_t d[8];
        for (int i = 0; i < 8; i++) d[i] = q[i] ^ omg_ror64(q[i], 32);
        q[0] ^= d[6]; q[1] ^= d[6] ^ d[7]; q[2] ^= d[0] ^ d[7]; q[3] ^= d[1] ^ d[6];
        q[4] ^= d[2] ^ d[6] ^ d[7]; q[5] ^= d[3] ^ d[7]; q[6] ^= d[4]; q[7] ^= d[5];
    }
    for (int i = 0; i < 8; i++) { next[i] = omg_ror64(q[i], 16); both[i] = q[i] ^ next[i]; }
    for (int i = 0; i < 8; i++) q[i] = both[(i + 7) & 7] ^ next[i] ^ omg_ror64(both[i], 32);
    q[1] ^= both[7]; q[3] ^= both[7]; q[4] ^= both[7];
}

/* Eight words of four blocks <-> eight with a bit of each of their bytes. */
static void omg_aes_places(uint64_t *q) {
    static const uint64_t masks[3] = {0x5555555555555555u, 0x3333333333333333u, 0x0F0F0F0F0F0F0F0Fu};
    for (int s = 0; s < 3; s++) {
        int step = 1 << s;
        for (int i = 0; i < 8; i++) {
            if (i & step) continue;
            uint64_t t = ((q[i] >> step) ^ q[i + step]) & masks[s];
            q[i + step] ^= t;
            q[i] ^= t << step;
        }
    }
}

static void omg_aes_in(uint64_t *q, const uint8_t *p) {
    for (int i = 0; i < 4; i++) {
        uint64_t x[4];
        for (int k = 0; k < 4; k++) {
            uint64_t w = omg_le32(p + 16 * i + 4 * k);
            w = (w | w << 16) & 0x0000FFFF0000FFFFu;
            x[k] = (w | w << 8) & 0x00FF00FF00FF00FFu;
        }
        q[i] = x[0] | x[2] << 8;
        q[i + 4] = x[1] | x[3] << 8;
    }
    omg_aes_places(q);
}

static void omg_aes_out(uint8_t *p, uint64_t *q) {
    omg_aes_places(q);
    for (int i = 0; i < 4; i++) {
        uint64_t x[4] = {q[i], q[i + 4], q[i] >> 8, q[i + 4] >> 8};
        for (int k = 0; k < 4; k++) {
            uint64_t w = x[k] & 0x00FF00FF00FF00FFu;
            w = (w | w >> 8) & 0x0000FFFF0000FFFFu;
            omg_put_le32(p + 16 * i + 4 * k, (uint32_t)(w | w >> 16));
        }
    }
}

/* Four blocks at once; `keys` has eight words for each round. */
static void omg_aes_four(const uint64_t *keys, int rounds, uint8_t *p, int back) {
    uint64_t q[8];
    int way = back ? -8 : 8;
    const uint64_t *k = keys + (back ? 8 * rounds : 0);
    omg_aes_in(q, p);
    for (int i = 0; i < 8; i++) q[i] ^= k[i];
    for (int r = 1; r <= rounds; r++) {
        k += way;
        omg_aes_shift(q, back);
        if (back) omg_aes_table_back(q); else omg_aes_table(q);
        if (!back && r < rounds) omg_aes_mix(q, 0);
        for (int i = 0; i < 8; i++) q[i] ^= k[i];
        if (back && r < rounds) omg_aes_mix(q, 1);
    }
    omg_aes_out(p, q);
}

static void omg_wipe(void *p, size_t n) {
    volatile uint8_t *b = (volatile uint8_t *)p;
    while (n--) *b++ = 0;
}

static void omg_aes_blocks(const uint8_t *c, uint8_t *p, int64_t n, int back) {
    uint64_t keys[120];
    uint8_t work[64];
    int rounds = c[OMG_CTX_ROUNDS];
    memcpy(keys, c + OMG_CTX_KEYS, sizeof keys);
    for (; n >= 4; n -= 4, p += 64) omg_aes_four(keys, rounds, p, back);
    if (n > 0) {
        memset(work, 0, sizeof work);
        memcpy(work, p, (size_t)n * 16);
        omg_aes_four(keys, rounds, work, back);
        memcpy(p, work, (size_t)n * 16);
        omg_wipe(work, sizeof work);
    }
    omg_wipe(keys, sizeof keys);
}

static uint32_t omg_aes_word(uint32_t w) {
    uint64_t q[8];
    uint8_t b[64] = {0};
    omg_put_le32(b, w);
    omg_aes_in(q, b);
    omg_aes_table(q);
    omg_aes_out(b, q);
    return omg_le32(b) ^ 0x63636363u;
}

static void omg_aes_key(uint8_t *c, const uint8_t *key, int count) {
    uint32_t w[60];
    uint8_t b[64];
    int words = count / 4, rounds = words + 6;
    uint32_t more = 1;
    for (int i = 0; i < words; i++) w[i] = omg_le32(key + 4 * i);
    for (int i = words; i < 4 * (rounds + 1); i++) {
        uint32_t v = w[i - 1];
        if (i % words == 0) {
            v = omg_aes_word(omg_ror32(v, 8)) ^ more;
            more = more << 1 ^ (more >> 7) * 0x11Bu;
        } else if (words == 8 && i % words == 4) {
            v = omg_aes_word(v);
        }
        w[i] = w[i - words] ^ v;
    }
    memset(c, 0, OMG_AES_CTX);
    c[OMG_CTX_ROUNDS] = (uint8_t)rounds;
    for (int r = 0; r <= rounds; r++) {
        uint64_t q[8];
        for (int i = 0; i < 16; i++) omg_put_le32(b + 4 * i, w[4 * r + (i & 3)]);
        omg_aes_in(q, b);
        for (int i = 0; i < 8; i++) if (r > 0 && (0x63 >> i & 1)) q[i] = ~q[i];
        memcpy(c + OMG_CTX_KEYS + 64 * r, q, sizeof q);
    }
    /* The key of GCM's hash is 16 zeros, enciphered. */
    omg_aes_blocks(c, c + OMG_CTX_HASH, 1, 0);
    omg_wipe(w, sizeof w);
    omg_wipe(b, sizeof b);
}

static inline void omg_xor_bytes(uint8_t *to, const uint8_t *from, int64_t n) {
    for (int64_t i = 0; i < n; i++) to[i] ^= from[i];
}

/* The enciphered count over the bytes. All 128 bits count. */
static void omg_aes_count(uint8_t *c, uint8_t *p, int64_t count) {
    uint8_t work[512];
    uint64_t high = omg_be64(c + OMG_CTX_COUNT), low = omg_be64(c + OMG_CTX_COUNT + 8);
    while (count > 0) {
        int64_t some = count < 512 ? count : 512, n = (some + 15) / 16;
        for (int64_t i = 0; i < n; i++) {
            omg_put_be64(work + 16 * i, high);
            omg_put_be64(work + 16 * i + 8, low);
            if (++low == 0) high++;
        }
        omg_aes_blocks(c, work, n, 0);
        omg_xor_bytes(p, work, some);
        p += some;
        count -= some;
    }
    omg_put_be64(c + OMG_CTX_COUNT, high);
    omg_put_be64(c + OMG_CTX_COUNT + 8, low);
    omg_wipe(work, sizeof work);
}

static void omg_aes_chain(uint8_t *c, uint8_t *p, int64_t n, int write) {
    for (; n > 0; n--, p += 16) {
        omg_xor_bytes(c + OMG_CTX_CHAIN, p, 16);
        omg_aes_blocks(c, c + OMG_CTX_CHAIN, 1, 0);
        if (write) memcpy(p, c + OMG_CTX_CHAIN, 16);
    }
}

static void omg_aes_unchain(uint8_t *c, uint8_t *p, int64_t n) {
    uint8_t kept[528];
    memcpy(kept, c + OMG_CTX_CHAIN, 16);
    while (n > 0) {
        int64_t some = n < 32 ? n : 32;
        memcpy(kept + 16, p, (size_t)some * 16);
        omg_aes_blocks(c, p, some, 1);
        omg_xor_bytes(p, kept, some * 16);
        memcpy(kept, kept + some * 16, 16);
        p += some * 16;
        n -= some;
    }
    memcpy(c + OMG_CTX_CHAIN, kept, 16);
}

static void omg_aes_xts(uint8_t *c, uint8_t *p, int64_t n, int back) {
    uint8_t tweaks[512], *t = c + OMG_CTX_COUNT;
    while (n > 0) {
        int64_t some = n < 32 ? n : 32;
        for (int64_t i = 0; i < some; i++) {
            memcpy(tweaks + 16 * i, t, 16);
            uint8_t over = t[15] >> 7;
            for (int k = 15; k > 0; k--) t[k] = (uint8_t)(t[k] << 1 | t[k - 1] >> 7);
            t[0] = (uint8_t)(t[0] << 1 ^ over * 0x87);
        }
        omg_xor_bytes(p, tweaks, some * 16);
        omg_aes_blocks(c, p, some, back);
        omg_xor_bytes(p, tweaks, some * 16);
        p += some * 16;
        n -= some;
    }
    omg_wipe(tweaks, sizeof tweaks);
}

/* The lower half of a product without carries. In each part of the numbers only every fourth bit is
 * used, so no carry gets to the next one that counts. The upper half is the lower one of both
 * turned round. (As in BearSSL's ghash_ctmul64.) */
static uint64_t omg_product_low(uint64_t a, uint64_t b) {
    uint64_t out = 0, m[4], x[4], y[4];
    for (int i = 0; i < 4; i++) {
        m[i] = 0x1111111111111111u << i;
        x[i] = a & m[i];
        y[i] = b & m[i];
    }
    for (int i = 0; i < 4; i++) {
        out |= (x[0] * y[i] ^ x[1] * y[(i + 3) & 3] ^ x[2] * y[(i + 2) & 3] ^ x[3] * y[(i + 1) & 3]) & m[i];
    }
    return out;
}

static uint64_t omg_bits_back(uint64_t v) {
    uint8_t b[8];
    v = (v & 0x5555555555555555u) << 1 | (v >> 1 & 0x5555555555555555u);
    v = (v & 0x3333333333333333u) << 2 | (v >> 2 & 0x3333333333333333u);
    v = (v & 0x0F0F0F0F0F0F0F0Fu) << 4 | (v >> 4 & 0x0F0F0F0F0F0F0F0Fu);
    omg_put_be64(b, v);
    return (uint64_t)omg_le32(b + 4) << 32 | omg_le32(b);
}

/* GCM's hash: the bytes go into the sum, with zeros behind them up to a whole block. */
static void omg_ghash(uint8_t *c, const uint8_t *p, int64_t count) {
    uint64_t y1 = omg_be64(c + OMG_CTX_CHAIN), y0 = omg_be64(c + OMG_CTX_CHAIN + 8);
    uint64_t h1 = omg_be64(c + OMG_CTX_HASH), h0 = omg_be64(c + OMG_CTX_HASH + 8);
    uint64_t h0r = omg_bits_back(h0), h1r = omg_bits_back(h1);
    uint8_t last[16] = {0};
    for (; count > 0; count -= 16, p += 16) {
        if (count < 16) {
            memcpy(last, p, (size_t)count);
            p = last;
        }
        y1 ^= omg_be64(p);
        y0 ^= omg_be64(p + 8);
        uint64_t y0r = omg_bits_back(y0), y1r = omg_bits_back(y1);
        uint64_t low = omg_product_low(y0, h0), high = omg_product_low(y1, h1);
        uint64_t mid = omg_product_low(y0 ^ y1, h0 ^ h1) ^ low ^ high;
        uint64_t low_r = omg_product_low(y0r, h0r), high_r = omg_product_low(y1r, h1r);
        uint64_t mid_r = omg_product_low(y0r ^ y1r, h0r ^ h1r) ^ low_r ^ high_r;
        uint64_t v0 = low, v1 = omg_bits_back(low_r) >> 1 ^ mid;
        uint64_t v2 = high ^ omg_bits_back(mid_r) >> 1, v3 = omg_bits_back(high_r) >> 1;
        v3 = v3 << 1 | v2 >> 63;
        v2 = v2 << 1 | v1 >> 63;
        v1 = v1 << 1 | v0 >> 63;
        v0 <<= 1;
        v2 ^= v0 ^ v0 >> 1 ^ v0 >> 2 ^ v0 >> 7;
        v1 ^= v0 << 63 ^ v0 << 62 ^ v0 << 57;
        v3 ^= v1 ^ v1 >> 1 ^ v1 >> 2 ^ v1 >> 7;
        v2 ^= v1 << 63 ^ v1 << 62 ^ v1 << 57;
        y0 = v2;
        y1 = v3;
        if (count < 16) break;
    }
    omg_put_be64(c + OMG_CTX_CHAIN, y1);
    omg_put_be64(c + OMG_CTX_CHAIN + 8, y0);
}

static void omg_gcm_tag(uint8_t *c, int64_t count) {
    uint8_t work[16];
    uint64_t extra;
    memcpy(&extra, c + OMG_CTX_EXTRA, 8);
    omg_put_be64(work, extra << 3);
    omg_put_be64(work + 8, (uint64_t)count << 3);
    omg_ghash(c, work, 16);
    omg_put_be32(c + OMG_CTX_COUNT + 12, 1);
    memcpy(work, c + OMG_CTX_COUNT, 16);
    omg_aes_blocks(c, work, 1, 0);
    omg_xor_bytes(c + OMG_CTX_CHAIN, work, 16);
    omg_wipe(work, sizeof work);
}

/* ChaCha20 and Poly1305 (RFC 8439). In the context: the key, how many bytes were only proved,
 * and for the tag the sum, the first half of the key for it (both in five parts of 26 bits)
 * and the second. */
enum { OMG_CTX_SECRET = 32, OMG_CTX_PROVED = 64, OMG_CTX_POLY = 72, OMG_CHACHA_CTX = 128 };

/* `OMG_LANES` blocks at once: each step is done for all of them, which compilers know how to join. */
#define OMG_LANES 4
#define OMG_CHACHA_STEP(a, b, d, bits) \
    for (int i = 0; i < OMG_LANES; i++) x[a][i] += x[b][i]; \
    for (int i = 0; i < OMG_LANES; i++) x[d][i] ^= x[a][i]; \
    for (int i = 0; i < OMG_LANES; i++) x[d][i] = x[d][i] << bits | x[d][i] >> (32 - bits);
#define OMG_CHACHA_QUARTER(a, b, c, d) \
    OMG_CHACHA_STEP(a, b, d, 16) OMG_CHACHA_STEP(c, d, b, 12) OMG_CHACHA_STEP(a, b, d, 8) OMG_CHACHA_STEP(c, d, b, 7)

/* What four blocks become. `add`: with what they began with, as always but for HChaCha20. */
static void omg_chacha_blocks(const uint8_t *c, uint32_t number, uint8_t *out, int add) {
    uint32_t x[16][OMG_LANES], first[16][OMG_LANES];
    for (int w = 0; w < 16; w++) {
        uint32_t v = w < 4 ? omg_le32((const uint8_t *)"expand 32-byte k" + 4 * w)
                   : w < 12 ? omg_le32(c + OMG_CTX_SECRET + 4 * (w - 4))
                   : w == 12 ? number : omg_le32(c + OMG_CTX_COUNT + 4 * (w - 12));
        for (int i = 0; i < OMG_LANES; i++) first[w][i] = v + (w == 12 ? (uint32_t)i : 0);
    }
    memcpy(x, first, sizeof x);
    for (int round = 0; round < 10; round++) {
        OMG_CHACHA_QUARTER(0, 4, 8, 12) OMG_CHACHA_QUARTER(1, 5, 9, 13)
        OMG_CHACHA_QUARTER(2, 6, 10, 14) OMG_CHACHA_QUARTER(3, 7, 11, 15)
        OMG_CHACHA_QUARTER(0, 5, 10, 15) OMG_CHACHA_QUARTER(1, 6, 11, 12)
        OMG_CHACHA_QUARTER(2, 7, 8, 13) OMG_CHACHA_QUARTER(3, 4, 9, 14)
    }
    for (int i = 0; i < OMG_LANES; i++) {
        for (int w = 0; w < 16; w++) omg_put_le32(out + 64 * i + 4 * w, x[w][i] + (add ? first[w][i] : 0));
    }
    omg_wipe(x, sizeof x);
    omg_wipe(first, sizeof first);
}

static void omg_chacha_over(uint8_t *c, uint8_t *p, int64_t count) {
    uint8_t made[64 * OMG_LANES];
    uint32_t number = omg_le32(c + OMG_CTX_COUNT);
    for (int64_t left = count; left > 0; left -= (int64_t)sizeof made, p += sizeof made) {
        int64_t some = left < (int64_t)sizeof made ? left : (int64_t)sizeof made;
        omg_chacha_blocks(c, number, made, 1);
        omg_xor_bytes(p, made, some);
        number += (uint32_t)((some + 63) / 64);
    }
    omg_put_le32(c + OMG_CTX_COUNT, number);
    omg_wipe(made, sizeof made);
}

static void omg_poly_begin(uint8_t *c, const uint8_t *key) {
    uint32_t poly[10] = {0}, *r = poly + 5;
    r[0] = omg_le32(key) & 0x3FFFFFF;
    r[1] = omg_le32(key + 3) >> 2 & 0x3FFFF03;
    r[2] = omg_le32(key + 6) >> 4 & 0x3FFC0FF;
    r[3] = omg_le32(key + 9) >> 6 & 0x3F03FFF;
    r[4] = omg_le32(key + 12) >> 8 & 0x00FFFFF;
    memcpy(c + OMG_CTX_POLY, poly, 40);
    memcpy(c + OMG_CTX_POLY + 40, key + 16, 16);
    omg_wipe(poly, sizeof poly);
}

/* `n` blocks more; `above` is the 1 that stands above each, or 0 for one that has it in it. */
static void omg_poly_blocks(uint8_t *c, const uint8_t *p, int64_t n, uint32_t above) {
    const uint32_t low = 0x3FFFFFF;
    uint32_t h[5], r[5], more[5];
    memcpy(h, c + OMG_CTX_POLY, 20);
    memcpy(r, c + OMG_CTX_POLY + 20, 20);
    /* What is above 130 bits counts five times. */
    for (int i = 0; i < 5; i++) more[i] = r[i] * 5;
    for (; n > 0; n--, p += 16) {
        uint64_t h0 = h[0] + (omg_le32(p) & low), h1 = h[1] + (omg_le32(p + 3) >> 2 & low);
        uint64_t h2 = h[2] + (omg_le32(p + 6) >> 4 & low), h3 = h[3] + (omg_le32(p + 9) >> 6);
        uint64_t h4 = h[4] + (omg_le32(p + 12) >> 8 | above << 24);
        uint64_t d0 = h0 * r[0] + h1 * more[4] + h2 * more[3] + h3 * more[2] + h4 * more[1];
        uint64_t d1 = h0 * r[1] + h1 * r[0] + h2 * more[4] + h3 * more[3] + h4 * more[2];
        uint64_t d2 = h0 * r[2] + h1 * r[1] + h2 * r[0] + h3 * more[4] + h4 * more[3];
        uint64_t d3 = h0 * r[3] + h1 * r[2] + h2 * r[1] + h3 * r[0] + h4 * more[4];
        uint64_t d4 = h0 * r[4] + h1 * r[3] + h2 * r[2] + h3 * r[1] + h4 * r[0];
        d1 += d0 >> 26; d2 += d1 >> 26; d3 += d2 >> 26; d4 += d3 >> 26;
        d0 = (d0 & low) + (d4 >> 26) * 5;
        h[0] = (uint32_t)d0 & low;
        h[1] = ((uint32_t)d1 & low) + (uint32_t)(d0 >> 26);
        h[2] = (uint32_t)d2 & low;
        h[3] = (uint32_t)d3 & low;
        h[4] = (uint32_t)d4 & low;
    }
    memcpy(c + OMG_CTX_POLY, h, 20);
    omg_wipe(h, sizeof h);
    omg_wipe(r, sizeof r);
    omg_wipe(more, sizeof more);
}

/* The bytes with zeros behind them up to a whole block; or, for `one`, with a 1 first. */
static void omg_poly_bytes(uint8_t *c, const uint8_t *p, int64_t count, int one) {
    omg_poly_blocks(c, p, count / 16, 1);
    if (count % 16) {
        uint8_t last[17] = {0};
        memcpy(last, p + count / 16 * 16, (size_t)(count % 16));
        if (one) last[count % 16] = 1;
        omg_poly_blocks(c, last, 1, !one);
        omg_wipe(last, sizeof last);
    }
}

static void omg_poly_end(uint8_t *c) {
    const uint32_t low = 0x3FFFFFF;
    uint32_t h[5], g[5], over = 0;
    memcpy(h, c + OMG_CTX_POLY, 20);
    for (int turn = 0; turn < 2; turn++) {
        for (int i = 0; i < 5; i++) { h[i] += over; over = h[i] >> 26; h[i] &= low; }
        over *= 5;
    }
    h[0] += over;
    /* Five more: is it 2 ** 130 then, that is it, without what is above. */
    over = 5;
    for (int i = 0; i < 5; i++) { g[i] = h[i] + over; over = g[i] >> 26; g[i] &= low; }
    for (int i = 0; i < 5; i++) h[i] ^= (h[i] ^ g[i]) & (0 - over);
    uint32_t words[4] = {h[0] | h[1] << 26, h[1] >> 6 | h[2] << 20, h[2] >> 12 | h[3] << 14, h[3] >> 18 | h[4] << 8};
    uint64_t sum = 0;
    for (int i = 0; i < 4; i++) {
        sum = (sum >> 32) + words[i] + omg_le32(c + OMG_CTX_POLY + 40 + 4 * i);
        omg_put_le32(c + OMG_CTX_CHAIN + 4 * i, (uint32_t)sum);
    }
    omg_wipe(c + OMG_CTX_POLY, 56);
    omg_wipe(h, sizeof h);
    omg_wipe(g, sizeof g);
    omg_wipe(words, sizeof words);
}

static void omg_chacha_tag(uint8_t *c, int64_t count) {
    uint8_t sizes[16];
    uint64_t proved;
    memcpy(&proved, c + OMG_CTX_PROVED, 8);
    for (int i = 0; i < 8; i++) {
        sizes[i] = (uint8_t)(proved >> 8 * i);
        sizes[8 + i] = (uint8_t)((uint64_t)count >> 8 * i);
    }
    omg_poly_blocks(c, sizes, 1, 1);
    omg_poly_end(c);
}

static int omg_other_tag(const uint8_t *c, const uint8_t *tag) {
    uint8_t differs = 0;
    for (int i = 0; i < 16; i++) differs |= tag[i] ^ c[OMG_CTX_CHAIN + i];
    return differs != 0;
}

static Value omg_chacha(int64_t op, OmgBytes *state, OmgBytes *data, int64_t f, int64_t size) {
    int64_t n = data->len;
    uint8_t *c = state->data, *p;
    int fits = state->len == OMG_CHACHA_CTX && f >= 0 && size >= 0 && f <= n && size <= n - f && op <= 26;
    if (fits) {
        if (op == 20) fits = size == 32;
        /* The number of a block has 32 bits. */
        if (op == 21) fits = size / 64 + (size % 64 != 0) <= 0x100000000 - (int64_t)omg_le32(c);
        if (op == 23 || op == 24) fits = n - f - size >= 16 && size <= 0x3FFFFFFFC0;
    }
    if (!fits) omg_panic("ValueError", "_omg_cipher(): this does not fit together");
    p = data->data + f;
    switch (op) {
        case 20:
            memset(c, 0, OMG_CHACHA_CTX);
            memcpy(c + OMG_CTX_SECRET, p, 32);
            break;
        case 21: omg_chacha_over(c, p, size); break;
        case 22: {
            /* The key for the tag is the block with the number 0. */
            uint8_t made[64 * OMG_LANES];
            uint64_t proved = (uint64_t)size;
            omg_chacha_blocks(c, 0, made, 1);
            omg_poly_begin(c, made);
            omg_wipe(made, sizeof made);
            memcpy(c + OMG_CTX_PROVED, &proved, 8);
            omg_poly_bytes(c, p, size, 0);
            break;
        }
        case 23:
            omg_put_le32(c, 1);
            omg_chacha_over(c, p, size);
            omg_poly_bytes(c, p, size, 0);
            omg_chacha_tag(c, size);
            memcpy(p + size, c + OMG_CTX_CHAIN, 16);
            break;
        case 24:
            omg_poly_bytes(c, p, size, 0);
            omg_chacha_tag(c, size);
            if (omg_other_tag(c, p + size)) return omg_int(0);
            omg_put_le32(c, 1);
            omg_chacha_over(c, p, size);
            break;
        case 25:
            omg_poly_begin(c, c + OMG_CTX_SECRET);
            omg_poly_bytes(c, p, size, 1);
            omg_poly_end(c);
            break;
        default: {
            uint8_t made[64 * OMG_LANES];
            omg_chacha_blocks(c, omg_le32(c), made, 0);
            memcpy(c + OMG_CTX_SECRET, made, 16);
            memcpy(c + OMG_CTX_SECRET + 16, made + 48, 16);
            omg_wipe(made, sizeof made);
        }
    }
    return omg_int(1);
}

static Value omg_builtin_cipher(Value what, Value state, Value data, Value from, Value count) {
    if (what.tag != OMG_INT || state.tag != OMG_BYTES || data.tag != OMG_BYTES || from.tag != OMG_INT || count.tag != OMG_INT) {
        omg_panic("TypeError", "_omg_cipher() expects (int, byte list, byte list, int, int)");
    }
    int64_t n = data.v.y->len, f = from.v.i, size = count.v.i, op = what.v.i & 255;
    if (op >= 20) return omg_chacha(op, state.v.y, data.v.y, f, size);
    uint8_t *c = state.v.y->data, *p;
    int fits = state.v.y->len == OMG_AES_CTX && f >= 0 && size >= 0 && f <= n && size <= n - f;
    if (fits) {
        int rounds = c[OMG_CTX_ROUNDS];
        if (op == 1) fits = size == 16 || size == 24 || size == 32;
        else if (rounds != 10 && rounds != 12 && rounds != 14) fits = 0;
        else if (op == 11 || op == 12) fits = n - f - size >= 16;
        else if (op != 4 && op != 10) fits = (size & 15) == 0 && op >= 2 && op <= 9;
    }
    if (!fits) omg_panic("ValueError", "_omg_cipher(): this does not fit together");
    p = data.v.y->data + f;
    switch (op) {
        case 1: omg_aes_key(c, p, (int)size); break;
        case 2: case 3: omg_aes_blocks(c, p, size / 16, op == 3); break;
        case 4: omg_aes_count(c, p, size); break;
        case 5: case 7: omg_aes_chain(c, p, size / 16, op == 5); break;
        case 6: omg_aes_unchain(c, p, size / 16); break;
        case 8: case 9: omg_aes_xts(c, p, size / 16, op == 9); break;
        case 10: {
            uint64_t extra = (uint64_t)size;
            memset(c + OMG_CTX_CHAIN, 0, 16);
            memcpy(c + OMG_CTX_EXTRA, &extra, 8);
            omg_ghash(c, p, size);
            break;
        }
        case 11:
            omg_put_be32(c + OMG_CTX_COUNT + 12, 2);
            omg_aes_count(c, p, size);
            omg_ghash(c, p, size);
            omg_gcm_tag(c, size);
            memcpy(p + size, c + OMG_CTX_CHAIN, 16);
            break;
        default:
            omg_ghash(c, p, size);
            omg_gcm_tag(c, size);
            if (omg_other_tag(c, p + size)) return omg_int(0);
            omg_put_be32(c + OMG_CTX_COUNT + 12, 2);
            omg_aes_count(c, p, size);
    }
    return omg_int(1);
}

/* Where the `m` bytes at `sub` stand first in the `n` bytes at `data`, from `pos` on, or -1.
 * The first byte is looked for and then the others compared. When that has been in vain
 * too often ("aaaaaaab" in a long row of "a"), the second way takes no more than a few
 * steps for each byte, whatever they are (Knuth, Morris, Pratt). */
static int64_t omg_find_slowly(const uint8_t *data, int64_t n, int64_t pos, const uint8_t *sub, int64_t m) {
    /* back[i]: how many bytes at the front of `sub` are also the last ones of its first i + 1. */
    int64_t *back = (int64_t *)malloc((size_t)m * sizeof(int64_t));
    if (!back) { fprintf(stderr, "out of memory\n"); exit(1); }
    int64_t k = 0, found = -1;
    back[0] = 0;
    for (int64_t i = 1; i < m; i++) {
        while (k > 0 && sub[k] != sub[i]) k = back[k - 1];
        if (sub[k] == sub[i]) k++;
        back[i] = k;
    }
    k = 0;
    for (; pos < n; pos++) {
        while (k > 0 && sub[k] != data[pos]) k = back[k - 1];
        if (sub[k] == data[pos]) k++;
        if (k == m) { found = pos - m + 1; break; }
    }
    free(back);
    return found;
}

static int64_t omg_find_bytes(const uint8_t *data, int64_t n, int64_t pos, const uint8_t *sub, int64_t m) {
    if (m == 0) return pos;
    int64_t start = pos, work = 0;
    while (pos <= n - m) {
        const uint8_t *at = (const uint8_t *)memchr(data + pos, sub[0], (size_t)(n - m - pos + 1));
        if (!at) return -1;
        pos = at - data;
        if (m == 1 || (at[1] == sub[1] && memcmp(at, sub, (size_t)m) == 0)) return pos;
        pos++;
        if (at[1] == sub[1]) work += m;
        if (work > 4096 + 4 * (pos - start)) return omg_find_slowly(data, n, pos, sub, m);
    }
    return -1;
}

/* bytes_find(b, what[, from]): where a byte, some bytes or a text stand first, or -1. */
static Value omg_builtin_bytes_find3(Value b, Value what, Value from) {
    if (b.tag != OMG_BYTES || from.tag != OMG_INT ||
        (what.tag != OMG_INT && what.tag != OMG_STR && what.tag != OMG_BYTES)) {
        omg_panic("TypeError", "bytes_find() expects (byte list, int, str or byte list[, int])");
    }
    int64_t n = b.v.y->len, at = from.v.i;
    if (at < 0) at += n;
    if (at < 0) at = 0;
    if (what.tag == OMG_INT) {
        if (what.v.i < 0 || what.v.i > 255) {
            omg_panicf("ValueError", "bytes_find(): a byte is 0 to 255, got %lld", (long long)what.v.i);
        }
        uint8_t one = (uint8_t)what.v.i;
        return omg_int(omg_find_bytes(b.v.y->data, n, at, &one, 1));
    }
    if (at > n) return omg_int(-1);
    if (what.tag == OMG_STR) return omg_int(omg_find_bytes(b.v.y->data, n, at, (const uint8_t *)what.v.s->data, (int64_t)what.v.s->len));
    return omg_int(omg_find_bytes(b.v.y->data, n, at, what.v.y->data, what.v.y->len));
}
static Value omg_builtin_bytes_find2(Value b, Value what) { return omg_builtin_bytes_find3(b, what, omg_int(0)); }

/* === Dicts ===============================================================
 * Entries in insertion order, and a hash index over them once there are
 * more than OMG_DICT_SCAN_MAX: the same design as the x86-64 runtime's
 * (src/runtime/x64/core.omg). An index slot holds an entry number + 1,
 * or 0 when it is empty. Deleting a key from an indexed dict leaves a
 * hole, an entry whose key is NULL, so that no other entry moves; a walk
 * over a dict goes up to `used` and skips the holes, while `len` counts
 * what is really there. The `frozen` flag is set by `freeze()` and
 * forbids further mutation. */

#define OMG_DICT_SCAN_MAX 8

typedef struct {
    char *key;          /* owned, NUL-terminated; NULL marks a hole */
    size_t klen;
    uint64_t hash;      /* see omg_str_hash_n */
    Value val;
} OmgDictEntry;

typedef struct OmgDict {
    int rc;
    uint32_t at;        /* its place in omg_nodes */
    int len;            /* keys in the dict */
    int used;           /* entries in use, holes included */
    int cap;
    OmgDictEntry *entries;
    uint32_t *index;    /* NULL while the dict is small enough to scan */
    uint32_t mask;
    uint8_t frozen;
    uint8_t types;      /* whether stores are tested: OMG_TYPED and the like */
    uint8_t has_class;  /* a key "__class__" has been stored: perhaps an object */
    struct OmgDict *tests;  /* what is stored has to fit this: `__types__` of its class, or its own */
} OmgDict;

/* The hash of a key. A text that is a whole number, written as `"" + n`
 * writes it, has n itself for a hash, with one bit more: no other text has
 * the same, so whoever looks for a number in a dict needs no text. All
 * others have FNV-1a of their bytes, 32 bits, NULs included. */
#define OMG_HASH_NUMBER ((uint64_t)1 << 62)

/* The hash of the number n, or 0 for one of more than 18 characters. */
static inline uint64_t omg_number_hash(int64_t n) {
    if (n >= 1000000000000000000 || n <= -100000000000000000) return 0;
    return ((uint64_t)n & (OMG_HASH_NUMBER - 1)) | OMG_HASH_NUMBER;
}

/* The hash of a text that is a whole number, or 0. */
static uint64_t omg_digits_hash(const char *s, size_t len) {
    size_t minus = len > 0 && s[0] == '-';
    if (len > 18 || len == minus) return 0;
    if (s[minus] == '0' && len > 1) return 0;
    int64_t v = 0;
    for (size_t i = minus; i < len; i++) {
        if (s[i] < '0' || s[i] > '9') return 0;
        v = v * 10 + (s[i] - '0');
    }
    return omg_number_hash(minus ? -v : v);
}

static inline uint64_t omg_str_hash_n(const char *s, size_t len) {
    if (len > 0 && (unsigned char)s[0] <= '9') {
        uint64_t number = omg_digits_hash(s, len);
        if (number) return number;
    }
    uint32_t h = 2166136261u;
    for (size_t i = 0; i < len; i++) {
        h ^= (unsigned char)s[i];
        h *= 16777619u;
    }
    return h;
}

/* That hash of the names the runtime itself looks up. */
#define OMG_HASH_CLASS   883371219u  /* "__class__" */
#define OMG_HASH_METHODS 1790165729u  /* "__methods__" */
#define OMG_HASH_CALL    2848915329u  /* "__call__" */
#define OMG_HASH_NEW     2727904705u  /* "__new__" */

static OmgDict *omg_dict_alloc(void) {
    OmgDict *d = (OmgDict *)malloc(sizeof(OmgDict));
    if (!d) omg_no_memory();
    d->rc = 1;
    d->at = omg_node_add(d, OMG_NODE_DICT);
    d->len = 0;
    d->used = 0;
    d->cap = 0;
    d->entries = NULL;
    d->index = NULL;
    d->mask = 0;
    d->frozen = 0;
    d->types = 0;
    d->tests = NULL;
    d->has_class = 0;
    return d;
}

/* For generated code, which is a place to look for cycles. */
static OmgDict *omg_dict_make(void) {
    OMG_MAY_SEARCH();
    return omg_dict_alloc();
}

static int omg_dict_len(OmgDict *d) { return d ? d->len : 0; }

/* === Refcount helpers (slow-path definitions) ===========================
 * Fast inline wrappers (`omg_inc`, `omg_dec`, `omg_assign`) live near the
 * top and skip calling these for non-heap primitives (INT/STR/BOOL/NONE).
 */
/* Objects whose last reference went while others were being freed deep
 * down. Freeing a list frees what it holds, and so on: a linked list of a
 * million dicts would take a million calls inside each other. After a
 * hundred the object waits here for the outermost call. */
#define OMG_FREE_DEPTH 100
static Value *omg_dying = NULL;
static size_t omg_dying_len = 0, omg_dying_cap = 0;
static int omg_free_depth = 0;

static void omg_free_later(Value v) {
    if (omg_dying_len == omg_dying_cap) {
        omg_dying_cap = omg_dying_cap ? omg_dying_cap * 2 : 256;
        omg_dying = (Value *)realloc(omg_dying, omg_dying_cap * sizeof(Value));
        if (!omg_dying) omg_no_memory();
    }
    omg_dying[omg_dying_len++] = v;
}

/* Take a node out of omg_nodes. */
static inline void omg_node_gone(uint32_t at) {
    if (at < omg_old) {
        omg_nodes[at] = (uintptr_t)omg_old_free << 2 | OMG_NODE_NONE;
        omg_old_free = at + 1;
        omg_old_used--;
        return;
    }
    uintptr_t last = omg_nodes[--omg_nodes_len];
    if (at != omg_nodes_len) omg_node_to(at, last);
}

/* Free an object without references, and drop what it holds. */
OMG_NOINLINE static void omg_free_object(Value v) {
    if (v.tag == OMG_STR) {
        OmgStr *t = v.v.s;
        OmgPlace *place = omg_place(t);
        if (place->s == t) place->s = NULL;
        omg_block(omg_str_block(t), 0);
        if (t->data != (const char *)(t + 1)) free((char *)t->data);
        free(t);
        return;
    }
    if (v.tag == OMG_BYTES) {
        if (v.v.y->cap >= 0) {
            omg_block((size_t)v.v.y->cap, 0);
            if (v.v.y->cap > 0) free(v.v.y->data);
        } else {
            omg_unshare(v.v.y);
        }
        free(v.v.y);
        return;
    }
    if (omg_free_depth >= OMG_FREE_DEPTH) { omg_free_later(v); return; }
    omg_free_depth++;
    if (v.tag == OMG_LIST) {
        OmgList *l = v.v.l;
        for (int i = 0; i < l->len; i++) omg_dec(l->items[i]);
        omg_block((size_t)l->cap * sizeof(Value), 0);
        if (l->cap > 0) free(l->items);
        omg_node_gone(l->at);
        free(l);
    } else if (v.tag == OMG_DICT) {
        OmgDict *d = v.v.d;
        for (int i = 0; i < d->used; i++) {
            if (!d->entries[i].key) continue;
            free(d->entries[i].key);
            omg_dec(d->entries[i].val);
        }
        omg_block((size_t)d->cap * sizeof(OmgDictEntry), 0);
        free(d->entries);
        free(d->index);
        omg_node_gone(d->at);
        free(d);
    } else {
        OmgClosure *c = v.v.c;
        for (int i = 0; i < c->cap_count; i++) omg_dec(c->captured[i]);
        omg_captured_free(c);
        omg_node_gone(c->at);
        free(c);
    }
    /* The outermost call takes the ones that wait, still counting as
     * one level, so that what they free does not come here too. */
    while (omg_free_depth == 1 && omg_dying_len > 0) omg_free_object(omg_dying[--omg_dying_len]);
    omg_free_depth--;
}

/* === Values that hold each other ==========================================
 * Two objects that hold each other keep a count of 1 each when nobody else
 * holds them any more. omg_collect finds them, as rt_collect does in
 * x64/core.omg, where it is explained: the young nodes often and in one go,
 * and all of them seldom, in small steps with the program going on in between
 * (docs/adr/0110-the-search-goes-in-small-steps.md).
 *
 * It runs only where generated code is about to make a list, a dict or a
 * cell, when omg_cycles_due says so: there no function of the runtime is in
 * the middle of changing one, and all that holds a value has a count for it. */
#define OMG_MARKED (1 << 30)
#define OMG_LEAF   (1u << 31)       /* in a node's `at`, which follows its count, */
#define OMG_GARBAGE UINT32_MAX      /* and this, when it is about to be freed */

#ifdef OMG_SEARCH_EVERY             /* everything is large sooner */
#define OMG_LARGE_NODE 20
#define OMG_STEP_ITEMS 3
#define OMG_RING_ITEMS 2
#define OMG_RING_SMALL 5
#define OMG_TOGETHER_MOST (omg_chances % 3 == 0 ? OMG_TOGETHER : 1u)
#else
#define OMG_LARGE_NODE 1000         /* one with more items is not looked into by a search of the young */
#define OMG_STEP_ITEMS 1000         /* so many items of a node at a time, */
#define OMG_RING_ITEMS 50           /* and so many while rings are looked for */
#define OMG_RING_SMALL 1000u
#define OMG_TOGETHER_MOST OMG_TOGETHER
#endif
#define OMG_TOGETHER 1000u
#define OMG_TOGETHER_UNITS 8000
#define OMG_STEP_EVERY 300          /* a step comes each time that so many nodes were made, */
#define OMG_STEP_UNITS 30000        /* with so many units of 10 ns, */
#define OMG_STEP_MOST 60000         /* and up to so many when large blocks were asked for */

static int *omg_node_count(uintptr_t node) { return (int *)(node & ~(uintptr_t)OMG_NODE_BITS); }

/* The values that a node holds: a row of them, `step` bytes apart. */
static inline Value *omg_node_holds(uintptr_t node, int *n, size_t *step) {
    void *p = (void *)(node & ~(uintptr_t)OMG_NODE_BITS);
    *step = sizeof(Value);
    switch (node & OMG_NODE_BITS) {
        case OMG_NODE_LIST:
            *n = ((OmgList *)p)->len;
            return ((OmgList *)p)->items;
        case OMG_NODE_DICT:
            *n = ((OmgDict *)p)->used;
            *step = sizeof(OmgDictEntry);
            return *n ? &((OmgDict *)p)->entries[0].val : NULL;
        case OMG_NODE_CLOSURE:
            *n = ((OmgClosure *)p)->cap_count;
            return ((OmgClosure *)p)->captured;
        default:
            *n = 0;
            return NULL;
    }
}

static inline int omg_is_node(Value v) {
    return v.tag == OMG_LIST || v.tag == OMG_DICT || v.tag == OMG_CLOSURE;
}

static int omg_is_large(uintptr_t node) {
    int n; size_t step;
    omg_node_holds(node, &n, &step);
    return n > OMG_LARGE_NODE;
}

#define OMG_EACH_HELD(node, held) \
    int n_; size_t step_; \
    Value *held = omg_node_holds(node, &n_, &step_); \
    for (; n_ > 0; n_--, held = (Value *)((char *)held + step_))

/* Nearly all the time of a search is spent waiting for memory, so ask for
 * it some nodes ahead: first for a node, then for what it holds. */
static inline void omg_node_soon(uint32_t i, uint32_t end) {
    if (i + 16 >= end) return;
    __builtin_prefetch((void *)omg_nodes[i + 16]);
    int n; size_t step;
    __builtin_prefetch(omg_node_holds(omg_nodes[i + 8], &n, &step));
}

/* Something holds a node and has no count for it. Then nothing can be told from
 * the counts: never look again. */
static int omg_miscounted = 0;
static void omg_search_no_more(void) {
#ifdef OMG_SEARCH_EVERY
    fprintf(stderr, "a count is too small\n");
    abort();
#endif
    omg_miscounted = 1;
    omg_old_limit = omg_nodes_limit = UINT32_MAX;
    omg_big_limit = INT64_MAX;
}

/* --- The young ones, in one go -------------------------------------------
 *
 *   1. From the count of each node it takes away what other young nodes
 *      hold. What is left is held from outside. A node that holds no other is
 *      marked as a leaf: there is nothing to follow. A large one is not looked
 *      into, and counts as held from outside.
 *   2. From each node with something left it follows what that holds, marks
 *      all it comes to, and gives back the counts on the way.
 *   3. What has no mark is freed. */

/* Add `by` for everything that young nodes hold, and say which are leaves.
 * Returns whether each count was large enough. */
static int omg_recount_young(int by) {
    int right = 1;
    for (uint32_t i = omg_old; i < omg_nodes_len; i++) {
        uint32_t leaf = OMG_LEAF;
        omg_node_soon(i, omg_nodes_len);
        if (omg_is_large(omg_nodes[i])) {
            *omg_node_count(omg_nodes[i]) += by < 0 ? OMG_MARKED : -OMG_MARKED;
            continue;
        }
        OMG_EACH_HELD(omg_nodes[i], held) {
            if (!omg_is_node(*held) || OMG_AT((uintptr_t)held->v.rc) < omg_old) continue;
            leaf = 0;
            if ((*held->v.rc += by) < 0) right = 0;
        }
        OMG_AT(omg_nodes[i]) = by < 0 ? i | leaf : i;
    }
    return right;
}

/* Take apart a node that nobody holds any more, but for the node itself.
 * `young`: it is one of those that omg_search_young has found. */
static void omg_node_empty(uintptr_t node, int young) {
    void *p = (void *)(node & ~(uintptr_t)OMG_NODE_BITS);
    {
        int n; size_t step;
        omg_node_holds(node, &n, &step);
        omg_step_left -= 10 + (int64_t)n * 5;
    }
    {
        /* The others that go with it are all taken apart too, and those that stay
         * have no count for it any more. */
        OMG_EACH_HELD(node, held) {
            if (!young || held->tag == OMG_STR || held->tag == OMG_BYTES ||
                (omg_is_node(*held) && OMG_AT((uintptr_t)held->v.rc) < omg_old)) omg_dec(*held);
        }
    }
    switch (node & OMG_NODE_BITS) {
        case OMG_NODE_LIST: {
            OmgList *l = (OmgList *)p;
            omg_block((size_t)l->cap * sizeof(Value), 0);
            if (l->cap > 0) free(l->items);
            l->len = l->cap = 0;
            l->items = NULL;
            break;
        }
        case OMG_NODE_DICT: {
            OmgDict *d = (OmgDict *)p;
            for (int k = 0; k < d->used; k++) free(d->entries[k].key);
            omg_block((size_t)d->cap * sizeof(OmgDictEntry), 0);
            free(d->entries);
            free(d->index);
            d->len = d->used = d->cap = 0;
            d->entries = NULL;
            d->index = NULL;
            d->mask = 0;
            break;
        }
        default: {
            OmgClosure *c = (OmgClosure *)p;
            omg_captured_free(c);
            c->captured = NULL;
            c->cap_count = 0;
            break;
        }
    }
}

/* The C library may put off the work on small blocks that are freed until somebody asks
 * for a larger one, and then do it for all of them at once: half a second for some
 * millions. So one is asked for after each step. */
static void omg_blocks_settle(void) {
    void *volatile block = malloc(2048);
    free(block);
}

/* `usual`: it is done because of the nodes that were made. */
static void omg_search_young(int usual) {
    if (omg_seen > omg_nodes_len) omg_seen = omg_nodes_len;
    if (omg_seen < omg_old) omg_seen = omg_old;
    uint32_t n = omg_nodes_len, first = omg_old;
    uintptr_t *wait = (uintptr_t *)malloc((size_t)(n - first) * sizeof(uintptr_t) + 1);
    if (!wait) {                            /* The program goes on without a search. */
        omg_nodes_limit = n + OMG_YOUNG_MOST;
        return;
    }
    if (!omg_recount_young(-1)) {
        omg_recount_young(1);
        free(wait);
        omg_search_no_more();
        return;
    }
    for (uint32_t i = first; i < n; i++) {
        int *rc = omg_node_count(omg_nodes[i]);
        if (*rc == 0 || *rc >= OMG_MARKED) continue;
        *rc += OMG_MARKED;
        if (OMG_AT(omg_nodes[i]) & OMG_LEAF) continue;
        uint32_t top = 0;
        wait[top++] = omg_nodes[i];
        while (top > 0) {
            uintptr_t node = wait[--top];
            OMG_EACH_HELD(node, held) {
                if (!omg_is_node(*held) || OMG_AT((uintptr_t)held->v.rc) < first) continue;
                if (++*held->v.rc >= OMG_MARKED) continue;
                *held->v.rc += OMG_MARKED;
                if (OMG_AT((uintptr_t)held->v.rc) & OMG_LEAF) continue;
                wait[top++] = (uintptr_t)held->v.rc |
                    (held->tag == OMG_LIST ? OMG_NODE_LIST : held->tag == OMG_DICT ? OMG_NODE_DICT : OMG_NODE_CLOSURE);
            }
        }
    }
    /* What to free goes to `wait`, and the others move together. */
    uint32_t kept = first, gone = 0, seen = first;
    for (uint32_t i = first; i < n; i++) {
        uintptr_t node = omg_nodes[i];
        int *rc = omg_node_count(node);
        if (*rc < OMG_MARKED) {
            OMG_AT(node) = OMG_GARBAGE;
            wait[gone++] = node;
            continue;
        }
        *rc -= OMG_MARKED;
        omg_node_to(kept++, node);
        if (i < omg_seen) seen = kept;
    }
    omg_nodes_len = kept;
    omg_seen = seen;
    kept -= first;
    /* An old one can go with them, and take some of the young with it. */
    for (uint32_t i = 0; i < gone; i++) omg_node_empty(wait[i], 1);
    for (uint32_t i = 0; i < gone; i++) free((void *)(wait[i] & ~(uintptr_t)OMG_NODE_BITS));
    free(wait);
    if (gone) omg_blocks_settle();
    if (usual && gone > kept) {
        omg_search_poor = omg_search_skip = 0;
    } else if (usual) {
        if (omg_search_poor < 3) omg_search_poor++;
        omg_search_skip = (1 << omg_search_poor) - 1;
    }
    omg_nodes_age(omg_seen < omg_nodes_len ? omg_seen : omg_nodes_len);
}

/* --- All of them, in steps ------------------------------------------------
 *
 * What the steps have read may be wrong a moment later, so they only make a
 * guess. But garbage stays garbage, and stays as it is: all that was garbage
 * when they began is in the guess. A few nodes that hold each other are then
 * tested in one go, right before they are freed.
 *
 * GATHER is not needed here: the places in omg_nodes are the numbers of the
 * nodes, and `omg_side` has 32 bits for each. */
enum {
    OMG_STEP_NONE, OMG_STEP_COUNT, OMG_STEP_FOLLOW, OMG_STEP_GROUPS, OMG_STEP_SIZE,
    OMG_STEP_LIST, OMG_STEP_RINGS, OMG_STEP_FREE, OMG_STEP_TIDY
};
#define OMG_SIDE_LEAF (1u << 31)
#define OMG_SIDE_LIVE 0x7fffffffu
#define OMG_SIDE_GONE 0x7ffffffeu
#define OMG_SIDE_LEFT (1u << 30)    /* it is garbage maybe, and not freed yet */
static int omg_step_wait = 0;       /* how many nodes are made before the next step */
static uint32_t omg_step_at = 0;    /* the node whose turn it is, */
static int omg_step_item = 0;       /* how many of its items are done, */
static int omg_step_more = 0;       /* whether there are others, */
static int omg_step_any = 0;        /* and whether it held a node */
static int64_t omg_step_big = 0;    /* omg_big_bytes at the beginning */
static uint32_t omg_step_live = 0, omg_step_dead = 0;
static uint32_t *omg_side = NULL;
static uint32_t omg_side_len = 0;
static uint32_t *omg_stack = NULL;  /* those that wait to be followed */
static uint32_t omg_stack_top = 0;
static uint32_t omg_step_now = 0;   /* 1 more than the one that is followed */

static int64_t omg_step_units(void) {
    int64_t units = (omg_step_due >> 3) * 15;
    omg_step_due = 0;
#ifdef OMG_SEARCH_EVERY
    if (units < OMG_STEP_UNITS) return omg_chances % 5 == 0 ? 3000 : omg_chances * 7919 % 60 + 1;
#endif
    return units < OMG_STEP_UNITS ? OMG_STEP_UNITS : units > OMG_STEP_MOST ? OMG_STEP_MOST : units;
}

/* On with the next kind of step, from the first node. */
static void omg_step_next(int kind) {
    omg_step_kind = omg_miscounted ? OMG_STEP_TIDY : kind;
    omg_step_at = 0;
    omg_step_item = 0;
}

/* There is no memory for the search. The program goes on without. */
static void omg_step_give_up(void) {
    omg_step_live = omg_old_used;
    omg_step_next(OMG_STEP_TIDY);
}

/* The first step comes right after a search of the young. `big` is omg_big_bytes before it. */
static void omg_step_first(int64_t big) {
    if (omg_miscounted) return;
    omg_old_limit = UINT32_MAX;
    omg_nodes_age(omg_nodes_len);
    omg_cycles_due = 0;
    omg_side = omg_old ? (uint32_t *)calloc(omg_old, sizeof(uint32_t)) : NULL;
    if (!omg_side) {
        omg_old_limit = omg_old_used * 2 + OMG_OLD_FIRST;
        omg_big_limit = omg_big_bytes * 2 + OMG_BIG_FIRST;
        return;
    }
    omg_big_limit = INT64_MAX;
    omg_side_len = omg_old;
    omg_step_big = big;
    omg_step_live = omg_step_dead = 0;
    omg_step_due = 0;
    omg_step_wait = 0;
    omg_cycles_due = OMG_DUE_STEP;
    omg_step_next(OMG_STEP_COUNT);
}

#ifdef OMG_COROUTINES
static Value *omg_co_all(OmgClosure *c, int *n);
#endif

/* The next `most` items of a node at most, from omg_step_item on. */
static inline Value *omg_step_holds(uintptr_t node, int *n, size_t *step, int most) {
    Value *held = omg_node_holds(node, n, step);
#ifdef OMG_COROUTINES
    if ((node & OMG_NODE_BITS) == OMG_NODE_CLOSURE) held = omg_co_all((OmgClosure *)(node - OMG_NODE_CLOSURE), n);
#endif
    omg_step_more = 0;
    if (*n > most) {
        *n = *n > omg_step_item ? *n - omg_step_item : 0;
        held = (Value *)((char *)held + *step * (size_t)omg_step_item);
        if (*n > most) {
            *n = most;
            omg_step_item += most;
            omg_step_more = 1;
        }
    }
    omg_step_left -= 2 + *n / 2;
    return held;
}

/* The place of a value that is a node, if it has a side, or UINT32_MAX. With many in a
 * row one that comes later is asked for from memory. */
static inline uint32_t omg_step_place(const Value *held, int n, size_t step) {
    if (n > 12) __builtin_prefetch(((const Value *)((const char *)held + step * 12))->v.rc);
    if (!omg_is_node(*held)) return UINT32_MAX;
    omg_step_left--;
    uint32_t at = OMG_AT((uintptr_t)held->v.rc);
    return at < omg_side_len ? at : UINT32_MAX;
}
#define OMG_EACH_STEP(node, most, at) \
    int n_; size_t step_; uint32_t at; \
    Value *held_ = omg_step_holds(node, &n_, &step_, most); \
    for (; n_ > 0; n_--, held_ = (Value *)((char *)held_ + step_)) \
        if ((at = omg_step_place(held_, n_, step_)) != UINT32_MAX)

/* To the side of each node goes its count, and 1 less for each node that holds it. */
static void omg_step_count(void) {
    while (omg_step_at < omg_side_len) {
        if (omg_step_left <= 0) return;
        uint32_t i = omg_step_at;
        uintptr_t node = omg_nodes[i];
        omg_node_soon(i, omg_side_len);
        if ((node & OMG_NODE_BITS) == OMG_NODE_NONE) {
            omg_side[i] += OMG_SIDE_LEFT;       /* any but 0 */
            omg_step_left--;
            omg_step_item = 0;
            omg_step_at++;
            continue;
        }
        if (omg_step_item == 0) {
            omg_side[i] += (uint32_t)*omg_node_count(node);
            omg_step_any = 0;
        }
        OMG_EACH_STEP(node, OMG_STEP_ITEMS, at) {
            omg_side[at]--;
            omg_step_any = 1;
        }
        if (omg_step_more) continue;
        if (!omg_step_any) omg_side[i] += OMG_SIDE_LEAF;
        omg_step_item = 0;
        omg_step_at++;
    }
    omg_stack = (uint32_t *)malloc((size_t)omg_side_len * sizeof(uint32_t));
    if (!omg_stack) { omg_step_give_up(); return; }
    omg_stack_top = 0;
    omg_step_now = 0;
    omg_step_next(OMG_STEP_FOLLOW);
}

/* What is not 0 is held from outside. All that can be reached from there is in use. */
static void omg_step_follow(void) {
    while (omg_step_left > 0) {
        if (!omg_step_now && omg_stack_top) omg_step_now = omg_stack[--omg_stack_top];
        while (!omg_step_now && omg_step_at < omg_side_len) {
            uint32_t i = omg_step_at++, side = omg_side[i];
            if ((i & 7) == 0 && --omg_step_left <= 0) { omg_step_at--; return; }
            if (side != 0 && side < OMG_SIDE_LIVE) {
                omg_side[i] = OMG_SIDE_LIVE;
                omg_step_now = i + 1;
            }
        }
        if (!omg_step_now) {
            free(omg_stack);
            omg_stack = NULL;
            omg_step_next(OMG_STEP_GROUPS);
            return;
        }
        if (omg_stack_top > 1) __builtin_prefetch((void *)omg_nodes[omg_stack[omg_stack_top - 2] - 1]);
        OMG_EACH_STEP(omg_nodes[omg_step_now - 1], OMG_STEP_ITEMS, at) {
            if (omg_side[at] == 0) {
                omg_side[at] = OMG_SIDE_LIVE;
                omg_stack[omg_stack_top++] = at + 1;
            } else if (omg_side[at] == OMG_SIDE_LEAF) {
                omg_side[at] = OMG_SIDE_LEAF + OMG_SIDE_LIVE;
            }
        }
        if (!omg_step_more) {
            omg_step_now = 0;
            omg_step_item = 0;
        }
    }
}

/* Free nodes that hold each other and that nobody else holds. Each is kept until all
 * of them are empty. */
#define OMG_NODES_FREE(n, AT) do { \
    for (uint32_t k_ = 0; k_ < (n); k_++) ++*omg_node_count(omg_nodes[AT(k_)]); \
    for (uint32_t k_ = 0; k_ < (n); k_++) omg_node_empty(omg_nodes[AT(k_)], 0); \
    for (uint32_t k_ = 0; k_ < (n); k_++) { \
        uint32_t at_ = AT(k_); \
        void *p_ = (void *)omg_node_count(omg_nodes[at_]); \
        omg_side[at_] = OMG_SIDE_GONE; \
        omg_node_gone(at_); \
        free(p_); \
    } \
} while (0)

/* Most rings are small, and most garbage hangs on one that is. So first each node with 0
 * is taken together with all others that can be reached from it, and these are read and
 * tested in one go. In their sides is 1 more than how often others of them hold them. */
static uint32_t omg_group[OMG_TOGETHER];

static void omg_group_test(uint32_t first) {
    uint32_t n = 1, most = OMG_TOGETHER_MOST;
    int64_t least = omg_step_left - OMG_TOGETHER_UNITS;
    int left = (omg_nodes[first] & OMG_NODE_BITS) == OMG_NODE_NONE;
    omg_group[0] = first;
    omg_side[first] = 1;
    for (uint32_t k = 0; k < n && !left; k++) {
        if (k + 3 < n) {
            int count; size_t step;
            __builtin_prefetch(omg_node_holds(omg_nodes[omg_group[k + 3]], &count, &step));
        }
        omg_step_item = 0;
        OMG_EACH_STEP(omg_nodes[omg_group[k]], OMG_STEP_ITEMS, at) {
            uint32_t side = omg_side[at];
            if (side == 0) {
                if (n == most) { left = 1; break; }
                omg_side[at] = 2;
                omg_group[n++] = at;
                __builtin_prefetch((void *)omg_nodes[at]);
            } else if (side < OMG_SIDE_LEFT) {
                omg_side[at]++;
            }
        }
        if (omg_step_more || omg_step_left < least) left = 1;
    }
    omg_step_item = 0;
    for (uint32_t k = 0; k < n && !left; k++) {
        int64_t more = (int64_t)*omg_node_count(omg_nodes[omg_group[k]]) + 1 - omg_side[omg_group[k]];
        if (more < 0) omg_search_no_more();
        if (more != 0) left = 1;
    }
    if (left) {
        for (uint32_t k = 0; k < n; k++) omg_side[omg_group[k]] = OMG_SIDE_LEFT;
        return;
    }
#define OMG_GROUP_AT(k) omg_group[k]
    OMG_NODES_FREE(n, OMG_GROUP_AT);
}

static void omg_step_groups(void) {
    while (omg_step_at < omg_side_len) {
        if ((omg_step_at & 7) == 0) omg_step_left--;
        if (omg_step_left <= 0) return;
        if (omg_side[omg_step_at] == 0) omg_group_test(omg_step_at);
        omg_step_at++;
    }
    omg_step_next(OMG_STEP_SIZE);
}

/* The guess: what is left of the garbage, or was none. */
typedef struct { uint32_t at, order, low; } OmgGuess;   /* order and low as in Tarjan's algorithm */
typedef struct { uint32_t guess; int item, itself; } OmgPath;
static OmgGuess *omg_guess = NULL;
static uint32_t *omg_guess_rings = NULL;    /* from the front the nodes that are in no ring yet, from
                                             * the end the rings; the first of each has OMG_RING_FIRST */
static OmgPath *omg_guess_path = NULL;
static uint32_t omg_guess_room = 0, omg_guess_n = 0;
#define OMG_RING_FIRST (1u << 31)
#define OMG_GUESS_DONE UINT32_MAX           /* in `order`: this, or any number from OMG_RING_FIRST on */

static uint32_t omg_ring_next, omg_ring_marks, omg_ring_open, omg_ring_path, omg_ring_from, omg_ring_top;
static uint32_t omg_ring_a, omg_ring_b, omg_ring_at, omg_ring_pass;
static int omg_ring_state;
enum { OMG_RING_NONE, OMG_RING_TRY, OMG_RING_TEST, OMG_RING_EMPTY, OMG_RING_DROP, OMG_RING_GONE };
enum { OMG_RING_LATER, OMG_RING_FREE, OMG_RING_HELD };

static void omg_step_size(void) {
    while (omg_step_at < omg_side_len) {
        if ((omg_step_at & 7) == 0) omg_step_left--;
        if (omg_step_left <= 0) return;
        uint32_t side = omg_side[omg_step_at];
        if (side == OMG_SIDE_GONE || side == OMG_SIDE_LEAF) omg_step_dead++;
        else if ((omg_nodes[omg_step_at] & OMG_NODE_BITS) == OMG_NODE_NONE) { }
        else if (side == OMG_SIDE_LEFT) omg_guess_room++;
        else omg_step_live++;
        omg_step_at++;
    }
    omg_step_dead += omg_guess_room;
    if (omg_guess_room == 0) { omg_step_next(OMG_STEP_TIDY); return; }
    omg_guess = (OmgGuess *)calloc(omg_guess_room, sizeof(OmgGuess));
    omg_guess_rings = (uint32_t *)malloc((size_t)omg_guess_room * sizeof(uint32_t));
    omg_guess_path = (OmgPath *)malloc((size_t)omg_guess_room * sizeof(OmgPath));
    if (!omg_guess || !omg_guess_rings || !omg_guess_path) { omg_step_give_up(); return; }
    omg_step_next(OMG_STEP_LIST);
}

static void omg_step_list(void) {
    while (omg_step_at < omg_side_len) {
        if ((omg_step_at & 7) == 0) omg_step_left--;
        if (omg_step_left <= 0) return;
        uint32_t i = omg_step_at++;
        if (omg_side[i] != OMG_SIDE_LEFT) continue;
        if ((omg_nodes[i] & OMG_NODE_BITS) == OMG_NODE_NONE || omg_guess_n == omg_guess_room) {
            omg_side[i] = OMG_SIDE_GONE;
            continue;
        }
        omg_side[i] = omg_guess_n;
        omg_guess[omg_guess_n++].at = i;
        omg_step_left--;
    }
    omg_ring_next = omg_ring_marks = omg_ring_open = omg_ring_path = omg_ring_top = 0;
    omg_ring_from = omg_guess_room;
    omg_ring_state = OMG_RING_NONE;
    omg_step_next(OMG_STEP_RINGS);
}

static void omg_ring_visit(uint32_t g) {
    omg_guess[g].order = omg_guess[g].low = ++omg_ring_marks;
    omg_guess_rings[omg_ring_open++] = g;
    omg_guess_path[omg_ring_path++] = (OmgPath){g, 0, 0};
    omg_step_left -= 2;
}

/* Go on with the node at the end of the path: to the first that it holds and that was
 * not visited yet, or back. */
static void omg_ring_look(void) {
    OmgPath *place = &omg_guess_path[omg_ring_path - 1];
    uint32_t i = place->guess;
    OmgGuess *g = &omg_guess[i];
    omg_step_item = place->item;
    {
        OMG_EACH_STEP(omg_nodes[g->at], OMG_RING_ITEMS, at) {
            uint32_t to = omg_side[at];
            if (to >= omg_guess_n) continue;
            /* The same items are read again after it. */
            if (omg_guess[to].order == 0) { omg_ring_visit(to); return; }
            if (omg_guess[to].order < g->low) g->low = omg_guess[to].order;
            if (to == i) place->itself = 1;
        }
    }
    place->item = omg_step_item;
    if (omg_step_more) return;
    omg_ring_path--;
    if (g->low != g->order) {
        /* It is in the ring of one before it. */
        OmgGuess *before = &omg_guess[place[-1].guess];
        if (g->low < before->low) before->low = g->low;
    } else if (omg_guess_rings[omg_ring_open - 1] == i && !place->itself) {
        /* Alone. It goes when the ring goes that holds it. */
        omg_ring_open--;
        g->order = OMG_GUESS_DONE;
    } else {
        omg_ring_top = i + 1;
    }
}

static void omg_ring_to(int state) {
    omg_ring_state = state;
    omg_ring_pass = 0;
    omg_ring_at = omg_ring_a;
    omg_step_item = 0;
}

static uint32_t omg_ring_node(uint32_t k) { return omg_guess[omg_guess_rings[k] & ~OMG_RING_FIRST].at; }

/* The ring that begins at a has its turn. A large one is tested in steps first. That proves
 * nothing, but when it fails there is no need for the test in one go. */
static void omg_ring_first(uint32_t a) {
    uint32_t b = a + 1;
    while (b < omg_guess_room && omg_guess_rings[b] < OMG_RING_FIRST) b++;
    omg_ring_a = a;
    omg_ring_b = b;
    int large = b - a > OMG_RING_SMALL;
    for (uint32_t k = a; k < b && !large; k++) large = omg_is_large(omg_nodes[omg_ring_node(k)]);
    omg_ring_to(large ? OMG_RING_TRY : OMG_RING_TEST);
}

/* Is the ring garbage? It is if the count of each of its nodes is as large as the
 * number of times that nodes of the ring hold it. All of this has to be read in one go;
 * with `steps` it is not, and the answer is only a guess. */
static int omg_ring_test(int steps) {
    uint32_t mark = omg_ring_a + OMG_RING_FIRST;        /* above all that omg_ring_visit() gives */
    for (; omg_ring_pass < 3; omg_ring_pass++, omg_ring_at = omg_ring_a) {
        while (omg_ring_at < omg_ring_b) {
            if (steps && omg_step_left <= 0) return OMG_RING_LATER;
            OmgGuess *g = &omg_guess[omg_guess_rings[omg_ring_at] & ~OMG_RING_FIRST];
            uintptr_t node = omg_nodes[g->at];
            if ((node & OMG_NODE_BITS) == OMG_NODE_NONE) return OMG_RING_HELD;
            if (omg_ring_pass == 0) {
                g->order = mark;
                g->low = 0;
                omg_step_left--;
            } else if (omg_ring_pass == 1) {
                OMG_EACH_STEP(node, OMG_STEP_ITEMS, at) {
                    uint32_t to = omg_side[at];
                    if (to < omg_guess_n && omg_guess[to].order == mark) omg_guess[to].low++;
                }
                if (omg_step_more) continue;
                omg_step_item = 0;
            } else {
                int64_t count = *omg_node_count(node);
                if (count < g->low && !steps) omg_search_no_more();
                if (count != g->low) return OMG_RING_HELD;
                omg_step_left--;
            }
            omg_ring_at++;
        }
    }
    return OMG_RING_FREE;
}

static void omg_ring_go(void) {
    if (omg_ring_state == OMG_RING_TRY) {
        int said = omg_ring_test(1);
        if (said != OMG_RING_LATER) omg_ring_to(said == OMG_RING_FREE ? OMG_RING_TEST : OMG_RING_NONE);
        return;
    }
    if (omg_ring_state == OMG_RING_TEST) {
        if (omg_ring_test(0) != OMG_RING_FREE) { omg_ring_to(OMG_RING_NONE); return; }
        /* It is garbage. We hold its nodes and empty them, and then they go. */
        for (uint32_t k = omg_ring_a; k < omg_ring_b; k++) ++*omg_node_count(omg_nodes[omg_ring_node(k)]);
        omg_ring_to(OMG_RING_EMPTY);
        return;
    }
    while (omg_step_left > 0 && omg_ring_at < omg_ring_b) {
        uint32_t at = omg_ring_node(omg_ring_at++);
        omg_step_left -= 4;
        if (omg_ring_state == OMG_RING_EMPTY) {
            omg_node_empty(omg_nodes[at], 0);
        } else {
            void *p = (void *)omg_node_count(omg_nodes[at]);
            omg_side[at] = OMG_SIDE_GONE;
            omg_node_gone(at);
            free(p);
        }
    }
    if (omg_ring_at < omg_ring_b) return;
    omg_ring_to(omg_ring_state == OMG_RING_EMPTY ? OMG_RING_DROP : OMG_RING_GONE);
}

/* Tarjan's algorithm finds the rings among the guess: sets of nodes in which each can be
 * reached from each other one. */
static void omg_step_rings(void) {
    while (omg_step_left > 0) {
        if (omg_ring_state != OMG_RING_NONE) {
            omg_ring_go();
            /* What is gone need not be written down. */
            if (omg_ring_state == OMG_RING_GONE) {
                omg_ring_state = OMG_RING_NONE;
                omg_ring_from = omg_ring_b;
            }
        } else if (omg_ring_top) {
            /* The nodes after it that are in no ring yet are in this one. */
            uint32_t i = omg_guess_rings[--omg_ring_open];
            omg_guess[i].order = OMG_GUESS_DONE;
            omg_step_left--;
            omg_guess_rings[--omg_ring_from] = i;
            if (i == omg_ring_top - 1) {
                omg_guess_rings[omg_ring_from] |= OMG_RING_FIRST;
                omg_ring_top = 0;
                /* If the path goes on, a node on it holds the ring. */
                if (omg_ring_path == 0) omg_ring_first(omg_ring_from);
            }
        } else if (omg_ring_path == 0) {
            while (omg_ring_next < omg_guess_n && omg_guess[omg_ring_next].order != 0) {
                if ((++omg_ring_next & 7) == 0 && --omg_step_left <= 0) return;
            }
            if (omg_ring_next == omg_guess_n) {
                omg_ring_b = omg_ring_from;
                omg_step_next(OMG_STEP_FREE);
                return;
            }
            omg_ring_visit(omg_ring_next);
        } else {
            omg_ring_look();
        }
    }
}

/* A ring that was held by others of the guess is tested once more, when those are gone. A
 * ring is found after all that it holds, so they were written down from the end. */
static void omg_step_free(void) {
    while (omg_step_left > 0) {
        if (omg_ring_state != OMG_RING_NONE && omg_ring_state != OMG_RING_GONE) {
            omg_ring_go();
        } else if (omg_ring_b == omg_guess_room) {
            omg_step_next(OMG_STEP_TIDY);
            return;
        } else {
            omg_ring_first(omg_ring_b);
        }
    }
}

/* What the search has taken goes back, and it is said when the next one comes. */
static void omg_step_tidy(void) {
    free(omg_side);
    free(omg_stack);
    free(omg_guess);
    free(omg_guess_rings);
    free(omg_guess_path);
    omg_side = omg_stack = omg_guess_rings = NULL;
    omg_guess = NULL;
    omg_guess_path = NULL;
    omg_side_len = omg_guess_room = omg_guess_n = 0;
    omg_step_kind = OMG_STEP_NONE;
    if (omg_miscounted) return;
    uint64_t live = omg_step_live, more = live < OMG_OLD_FIRST ? OMG_OLD_FIRST : live;
    omg_whole_poor = omg_step_dead <= live / 16;
    omg_whole_ms = omg_ticks();
    omg_old_limit = live + more > UINT32_MAX ? UINT32_MAX : (uint32_t)(live + more);
    omg_old_most = more * 4 > UINT32_MAX ? UINT32_MAX : (uint32_t)(more * 4);
    /* A few nodes can hold much memory, so there is also a search when there
     * is twice as much as now; or 8 times, but no more than 1 GiB on top of
     * it, when this search did not find an eighth of it. */
    int64_t big = omg_big_bytes, gib = (int64_t)1 << 30;
    if ((omg_step_big - omg_big_bytes) * 8 <= omg_step_big && big < gib) big = big * 7 > gib ? gib : big * 7;
    omg_big_limit = omg_big_bytes + (big < OMG_BIG_FIRST ? OMG_BIG_FIRST : big);
}

static void omg_search_step(int64_t units) {
    omg_step_left = units;
    while (omg_step_left > 0 && omg_step_kind != OMG_STEP_NONE) {
        switch (omg_step_kind) {
            case OMG_STEP_COUNT: omg_step_count(); break;
            case OMG_STEP_FOLLOW: omg_step_follow(); break;
            case OMG_STEP_GROUPS: omg_step_groups(); break;
            case OMG_STEP_SIZE: omg_step_size(); break;
            case OMG_STEP_LIST: omg_step_list(); break;
            case OMG_STEP_RINGS: omg_step_rings(); break;
            case OMG_STEP_FREE: omg_step_free(); break;
            default: omg_step_tidy(); break;
        }
    }
    omg_blocks_settle();
}

OMG_NOINLINE static void omg_collect(void) {
#ifdef OMG_SEARCH_EVERY
    omg_cycles_due = omg_chances / OMG_SEARCH_EVERY % 4 == 0 ? OMG_DUE_YOUNG : OMG_DUE_ALL;
    omg_step_wait = 0;
#endif
    if (omg_step_wait > 0 && omg_step_due < 32768) { omg_step_wait--; return; }
    int due = omg_cycles_due;
    omg_cycles_due = 0;
    if (omg_miscounted) return;
    if (omg_step_kind != OMG_STEP_NONE) {
        /* One thing at a time. */
        if (due & OMG_DUE_YOUNG) omg_search_young(1);
        else omg_search_step(omg_step_units());
        if (omg_step_kind != OMG_STEP_NONE) {
            omg_cycles_due |= OMG_DUE_STEP;
            omg_step_wait = OMG_STEP_EVERY;
        }
        return;
    }
    int64_t big = omg_big_bytes;
    omg_search_young(due & OMG_DUE_YOUNG);
    /* Have the larger blocks grown because of values that are gone now? Then
     * there is no need to look at the old ones. */
    if (due & OMG_DUE_ALL || omg_cycles_due & OMG_DUE_ALL ||
        (due & OMG_DUE_GROWN && omg_big_bytes > omg_big_limit - OMG_BIG_FIRST / 2)) omg_step_first(big);
}

/* Is the key of an entry this one? For a number the hash says it all, and
 * `key` can be NULL. */
static inline int omg_dict_entry_is(const OmgDictEntry *e, const char *key, size_t klen, uint64_t h) {
    if (e->hash != h || !e->key) return 0;
    return h >= OMG_HASH_NUMBER || (e->klen == klen && (klen == 0 || memcmp(e->key, key, klen) == 0));
}

/* An entry is in the index where the lowest bits of its hash say, so numbers
 * that follow each other are next to each other. If that place is taken, it
 * is at the first free one from where all the bits of the hash together say. */
static inline uint32_t omg_second_place(uint64_t h) {
    return (uint32_t)(h * 2177342782468422677u >> 32);
}

/* The number of the entry for a key whose hash is known, or -1. */
static int omg_dict_find_nh(OmgDict *d, const char *key, size_t klen, uint64_t h) {
    if (!d->index) {
        for (int i = 0; i < d->used; i++) {
            if (omg_dict_entry_is(&d->entries[i], key, klen, h)) return i;
        }
        return -1;
    }
    uint32_t first = d->index[h & d->mask];
    if (!first) return -1;
    if (omg_dict_entry_is(&d->entries[first - 1], key, klen, h)) return (int)(first - 1);
    for (uint32_t i = omg_second_place(h) & d->mask; d->index[i]; i = (i + 1) & d->mask) {
        int at = (int)(d->index[i] - 1);
        if (omg_dict_entry_is(&d->entries[at], key, klen, h)) return at;
    }
    return -1;
}

static int omg_dict_find_n(OmgDict *d, const char *key, size_t klen) {
    return omg_dict_find_nh(d, key, klen, omg_str_hash_n(key, klen));
}

/* The same for a key of any kind. Nothing is kept under `none`. */
static int omg_dict_find_val(OmgDict *d, Value key) {
    if (key.tag == OMG_NONE) return -1;
    uint64_t h = key.tag == OMG_INT ? omg_number_hash(key.v.i) : 0;
    if (h) return omg_dict_find_nh(d, NULL, 0, h);
    char buf[64];
    size_t klen = 0;
    const char *k = omg_value_to_bytes(key, buf, sizeof(buf), &klen);
    int at = omg_dict_find_n(d, k, klen);
    omg_bytes_done(key, k);
    return at;
}

static void omg_dict_index_add(OmgDict *d, int at) {
    uint64_t h = d->entries[at].hash;
    uint32_t i = h & d->mask;
    if (d->index[i]) {
        i = omg_second_place(h) & d->mask;
        while (d->index[i]) i = (i + 1) & d->mask;
    }
    d->index[i] = (uint32_t)at + 1;
}

/* Close the holes and resize to the smallest capacity (4, 8, 16, ...)
 * that leaves the dict no more than half full, with an index at least
 * twice as large. What this costs has then always been paid for by as
 * many insertions or deletions since the last time. */
static void omg_dict_refit(OmgDict *d) {
    int n = 0;
    for (int i = 0; i < d->used; i++) {
        if (!d->entries[i].key) continue;
        if (n != i) d->entries[n] = d->entries[i];
        n++;
    }
    d->used = n;
    int cap = 4, many = n > 1 << 29;        /* as many as there can be, see omg_room */
    while (!many && cap < n * 2) cap *= 2;
    OmgDictEntry *entries = many ? NULL : (OmgDictEntry *)realloc(d->entries, (size_t)cap * sizeof(OmgDictEntry));
    if (!entries) omg_no_memory();
    omg_block((size_t)d->cap * sizeof(OmgDictEntry), (size_t)cap * sizeof(OmgDictEntry));
    d->entries = entries;
    d->cap = cap;
    free(d->index);
    d->index = NULL;
    if (cap <= OMG_DICT_SCAN_MAX) return;
    uint32_t size = 32;
    while (size < (uint32_t)cap * 2) size *= 2;
    d->index = (uint32_t *)calloc(size, sizeof(uint32_t));
    if (!d->index) omg_no_memory();
    d->mask = size - 1;
    for (int i = 0; i < n; i++) omg_dict_index_add(d, i);
}

/* Fields with types. A class that has some has a frozen dict `__types__`: name -> a
 * list of [kinds, classes, "Dog.legs must be Int"], which a value has to fit all of. For
 * its own fields there is `__static_types__`. */
/* Such a dict stays where it is: an object holds its class, which cannot let go of it. So
 * d->tests of the object needs no reference of its own. */
#define OMG_TYPED       1   /* an object of such a class */
#define OMG_OWN_TYPED   2   /* a class with types for its own fields */
#define OMG_GIVES_TYPES 4   /* a class with types for those of its objects */
OMG_NOINLINE static void omg_types_store(OmgDict *d, const char *key, size_t klen, uint64_t h, Value v);

/* Store under a key whose entry is number idx, or -1 for a new one. */
static void omg_dict_put(OmgDict *d, int idx, const char *key, size_t klen, uint64_t h, Value v) {
    if (__builtin_expect(d->types || (v.tag == OMG_DICT && (v.v.d->types | v.v.d->frozen)), 0) && !d->frozen)
        omg_types_store(d, key, klen, h, v);
    if (idx >= 0) {
        if (d->frozen) {
            omg_panic("FrozenWriteError", "Imported modules are read-only");
        }
        /* Transferred ownership: dec the old value, install the new one. */
        omg_assign(&d->entries[idx].val, v);
        return;
    }
    if (d->frozen) {
        omg_panic("FrozenWriteError", "Imported modules are read-only");
    }
    if (d->used == d->cap) omg_dict_refit(d);
    /* keys are owned: copy so caller's storage can be temporary. */
    char *kc = (char *)malloc(klen + 1);
    if (!kc) omg_no_memory();
    if (klen > 0) memcpy(kc, key, klen);
    kc[klen] = '\0';
    OmgDictEntry *e = &d->entries[d->used];
    e->key = kc;
    e->klen = klen;
    e->hash = h;
    e->val = v;  /* transferred — no inc */
    if (d->index) omg_dict_index_add(d, d->used);
    d->used++;
    d->len++;
    if (h == OMG_HASH_CLASS) d->has_class = 1;
}

static void omg_dict_set_nh(OmgDict *d, const char *key, size_t klen, uint64_t h, Value v) {
    omg_dict_put(d, omg_dict_find_nh(d, key, klen, h), key, klen, h, v);
}

static void omg_dict_set_n(OmgDict *d, const char *key, size_t klen, Value v) {
    omg_dict_set_nh(d, key, klen, omg_str_hash_n(key, klen), v);
}

static void omg_dict_set(OmgDict *d, const char *key, Value v) {
    omg_dict_set_n(d, key, strlen(key), v);
}

static void omg_dict_set_val(OmgDict *d, Value key, Value v) {
    char buf[64];
    size_t klen = 0;
    uint64_t h = key.tag == OMG_INT ? omg_number_hash(key.v.i) : 0;
    if (h) {
        int idx = omg_dict_find_nh(d, NULL, 0, h);
        if (idx < 0) klen = omg_int_text(buf, key.v.i);
        omg_dict_put(d, idx, buf, klen, h, v);
        return;
    }
    if (d->frozen) omg_panic("FrozenWriteError", "Imported modules are read-only");
    if (key.tag == OMG_NONE) omg_panic("TypeError", "none is no key");
    const char *k = omg_value_to_bytes(key, buf, sizeof(buf), &klen);
    omg_dict_set_n(d, k, klen, v);
    omg_bytes_done(key, k);
}

/* A dict from n keys and values that follow each other. It takes the
 * values over and lets go of the keys. When one does not fit the types of the class
 * that is among them, omg_refuse() throws all of it away. */
static struct { Value dict; Value *rest, *end; } omg_in_work;

OMG_NOINLINE static Value omg_dict_build(Value *kv, int n) {
    OMG_MAY_SEARCH();
    Value d;
    d.tag = OMG_DICT;
    d.v.d = omg_dict_alloc();
    for (Value *end = kv + 2 * n; kv < end; kv += 2) {
        if (d.v.d->types | (kv[1].tag == OMG_DICT && kv[1].v.d->types)) {
            omg_in_work.dict = d;
            omg_in_work.rest = kv;
            omg_in_work.end = end;
        }
        omg_dict_set_val(d.v.d, kv[0], kv[1]);
        omg_in_work.end = NULL;
        omg_dec(kv[0]);
    }
    return d;
}

/* A value does not fit where it was to go, or a class wants to go. */
OMG_NORETURN static void omg_refuse(const char *fmt, const char *a, const char *b) {
    char text[512];
    snprintf(text, sizeof(text), fmt, a, b);
    if (omg_in_work.end) {
        for (Value *v = omg_in_work.rest; v < omg_in_work.end; v++) omg_dec(*v);
        omg_in_work.end = NULL;
        omg_dec(omg_in_work.dict);
    }
    omg_panic("TypeError", text);
}

/* === Classes ===
 *
 * An instance is a dict that holds its fields and, under "__class__", its
 * class. A class is a dict too; its "__methods__" has every method by
 * name, inherited ones included, and "__new__" makes an instance. A
 * method takes the object as its first argument. An instance does not
 * hold its methods (that would make every object a cycle, which counting
 * references never frees): whoever does not find a name in a dict asks
 * omg_method_of. */

/* The method of an object: its class keeps the reference. Or NULL. */
static OmgClosure *omg_method_of(OmgDict *d, const char *key, size_t klen, uint64_t h) {
    if (!d->has_class) return NULL;
    int i = omg_dict_find_nh(d, "__class__", 9, OMG_HASH_CLASS);
    if (i < 0 || d->entries[i].val.tag != OMG_DICT) return NULL;
    d = d->entries[i].val.v.d;
    i = omg_dict_find_nh(d, "__methods__", 11, OMG_HASH_METHODS);
    if (i < 0 || d->entries[i].val.tag != OMG_DICT) return NULL;
    d = d->entries[i].val.v.d;
    i = omg_dict_find_nh(d, key, klen, h);
    if (i < 0 || d->entries[i].val.tag != OMG_CLOSURE) return NULL;
    return d->entries[i].val.v.c;
}

/* What the class of an object is called, or NULL. */
static const char *omg_class_name(OmgDict *d) {
    if (!d->has_class) return NULL;
    int i = omg_dict_find_nh(d, "__class__", 9, OMG_HASH_CLASS);
    if (i < 0 || d->entries[i].val.tag != OMG_DICT) return NULL;
    d = d->entries[i].val.v.d;
    i = omg_dict_find_n(d, "__name__", 8);
    return i >= 0 && d->entries[i].val.tag == OMG_STR ? d->entries[i].val.v.s->data : NULL;
}

/* The dict that d has under a name, or NULL. */
static OmgDict *omg_dict_in(OmgDict *d, const char *key) {
    int i = omg_dict_find_n(d, key, strlen(key));
    return i >= 0 && d->entries[i].val.tag == OMG_DICT ? d->entries[i].val.v.d : NULL;
}

/* Is `up` the class c, or one below it? The class itself counts, not a copy of it. */
static int omg_is_below(OmgDict *up, OmgDict *c) {
    for (int steps = 0; up && steps < 100000; up = omg_dict_in(up, "__parent__"), steps++) {
        if (up == c) return 1;
    }
    return 0;
}

/* Is the value of this type? The bits of `kinds` are the numbers of type_of(), 256 is
 * a list of bytes, 512 what can be called and is no proc. */
/* Has the dict all these names, itself or as methods? */
static int omg_has_all(OmgDict *d, const OmgList *names) {
    for (int i = 0; i < names->len; i++) {
        if (names->items[i].tag != OMG_STR) return 0;
        const OmgStr *s = names->items[i].v.s;
        uint64_t h = omg_str_hash_n(s->data, s->len);
        if (omg_dict_find_nh(d, s->data, s->len, h) < 0 && !omg_method_of(d, s->data, s->len, h)) return 0;
    }
    return 1;
}

/* In `classes` stand classes, and for an interface a list with the names that it asks for. */
static int omg_fits(Value v, int64_t kinds, const OmgList *classes) {
    static const unsigned char kind[] = {
        [OMG_NONE] = 0, [OMG_BOOL] = 1, [OMG_INT] = 2, [OMG_FLOAT] = 3, [OMG_STR] = 4,
        [OMG_LIST] = 5, [OMG_BYTES] = 5, [OMG_DICT] = 6, [OMG_CLOSURE] = 7
    };
    if ((kinds >> kind[v.tag]) & 1) return 1;
    if (v.tag == OMG_BYTES) return (kinds & 256) != 0;
    if (v.tag != OMG_DICT) return 0;
    if (kinds & 512) {
        if (omg_dict_find_nh(v.v.d, "__call__", 8, OMG_HASH_CALL) >= 0 || omg_method_of(v.v.d, "__call__", 8, OMG_HASH_CALL)) return 1;
        if (omg_dict_find_n(v.v.d, "__omg_class__", 13) >= 0) return 1;
    }
    for (int i = 0; classes && i < classes->len; i++) {
        Value c = classes->items[i];
        if (c.tag == OMG_DICT ? omg_is_below(omg_dict_in(v.v.d, "__class__"), c.v.d) : c.tag == OMG_LIST && omg_has_all(v.v.d, c.v.l)) return 1;
    }
    return 0;
}

/* What stands where a class has to: 0, or an error if it is none. */
static int omg_need_class(Value c) {
    if (c.tag == OMG_DICT) {
        int i = omg_dict_find_n(c.v.d, "__omg_class__", 13);
        if (i >= 0 && c.v.d->entries[i].val.tag == OMG_BOOL && c.v.d->entries[i].val.v.b) return 0;
    }
    omg_panic("TypeError", "is operator right-hand side must be a class");
    return 0;
}

/* Is v of a type? `classes` is a class, a list, or none. With 1024 in `kinds` this is
 * `v is classes`, which needs a class there whatever v is. */
static Value omg_builtin_omg_fits(Value v, Value kinds, Value classes) {
    Value r;
    r.tag = OMG_BOOL;
    int is = (kinds.v.i & 1024) != 0;
    if (classes.tag == OMG_LIST) {
        r.v.b = omg_fits(v, kinds.v.i, classes.v.l);
        for (int i = 0; !r.v.b && v.tag == OMG_DICT && i < classes.v.l->len; i++) {
            if (classes.v.l->items[i].tag != OMG_LIST) omg_need_class(classes.v.l->items[i]);
        }
        return r;
    }
    if (!is && omg_fits(v, kinds.v.i, NULL)) r.v.b = 1;
    else if (classes.tag == OMG_DICT && v.tag == OMG_DICT && omg_is_below(omg_dict_in(v.v.d, "__class__"), classes.v.d)) r.v.b = 1;
    else r.v.b = is || classes.tag != OMG_NONE ? omg_need_class(classes) : 0;
    return r;
}

/* The text of what this value does not fit, or NULL. */
static const char *omg_misfit(OmgDict *types, const char *name, size_t klen, uint64_t h, Value v) {
    int i = types ? omg_dict_find_nh(types, name, klen, h) : -1;
    if (i < 0 || types->entries[i].val.tag != OMG_LIST) return NULL;
    const OmgList *tests = types->entries[i].val.v.l;
    for (int k = 0; k < tests->len; k++) {
        if (tests->items[k].tag != OMG_LIST || tests->items[k].v.l->len != 3) return NULL;
        const Value *one = tests->items[k].v.l->items;
        if (one[0].tag != OMG_INT || one[1].tag != OMG_LIST || one[2].tag != OMG_STR) return NULL;
        if (!omg_fits(v, one[0].v.i, one[1].v.l)) return one[2].v.s->data;
    }
    return NULL;
}

static void omg_misfit_error(const char *what, Value v) {
    static const char *names[] = {
        [OMG_NONE] = "None", [OMG_BOOL] = "Bool", [OMG_INT] = "Int", [OMG_FLOAT] = "Float", [OMG_STR] = "String",
        [OMG_LIST] = "List", [OMG_BYTES] = "List", [OMG_DICT] = "Dict", [OMG_CLOSURE] = "Proc"
    };
    const char *name = v.tag == OMG_DICT ? omg_class_name(v.v.d) : NULL;
    omg_refuse("%s, not %s", what, name ? name : names[v.tag]);
}

/* What d has that does not fit the types of the class c: the text of the type, or NULL. */
static const char *omg_types_bad(OmgDict *d, OmgDict *c, Value *found) {
    OmgDict *types = omg_dict_in(c, "__types__");
    for (int i = 0; types && i < types->used; i++) {
        const OmgDictEntry *t = &types->entries[i];
        int at = t->key ? omg_dict_find_nh(d, t->key, t->klen, t->hash) : -1;
        const char *what = at >= 0 ? omg_misfit(types, t->key, t->klen, t->hash, d->entries[at].val) : NULL;
        if (what) {
            *found = d->entries[at].val;
            return what;
        }
    }
    return NULL;
}

/* Does the class c ask all of its fields that `old` asks? One that extends it does. One that got its
 * `__parent__` by hand has types of its own, or none. */
static int omg_types_cover(OmgDict *c, OmgDict *old) {
    OmgDict *types = omg_dict_in(old, "__types__"), *its = omg_dict_in(c, "__types__");
    for (int i = 0; types && types != its && i < types->used; i++) {
        const OmgDictEntry *t = &types->entries[i];
        if (!t->key || t->val.tag != OMG_LIST) continue;
        int at = its ? omg_dict_find_nh(its, t->key, t->klen, t->hash) : -1;
        if (at < 0 || its->entries[at].val.tag != OMG_LIST) return 0;
        const OmgList *tests = t->val.v.l, *more = its->entries[at].val.v.l;
        if (more->len < tests->len) return 0;
        for (int k = 0; k < tests->len; k++) {
            if (tests->items[k].tag != OMG_LIST || more->items[k].tag != OMG_LIST || tests->items[k].v.l->len != 3 || more->items[k].v.l->len != 3) return 0;
            const Value *a = tests->items[k].v.l->items, *b = more->items[k].v.l->items;
            if (!omg_values_equal(a[0], b[0]) || !omg_values_equal(a[2], b[2])) return 0;
        }
    }
    return 1;
}

/* Who has a Dog goes by the types of its fields. So it cannot become something else. */
static void omg_stays_error(OmgDict *d) {
    const char *name = omg_class_name(d);
    omg_refuse("a %s stays a %s, because its fields have types", name ? name : "Dict", name ? name : "Dict");
}

static void omg_types_stay(void) {
    omg_refuse("a class keeps the types of its fields", NULL, NULL);
}

/* While a value is made from its bytes, what does not fit is not an error yet. */
static int omg_types_later = 0;

/* v goes into d under this key, and one of the two has to do with types. */
OMG_NOINLINE static void omg_types_store(OmgDict *d, const char *key, size_t klen, uint64_t h, Value v) {
    if (d->tests && !omg_types_later) {
        const char *what = omg_misfit(d->tests, key, klen, h, v);
        /* A class that is an object of such a class as well. */
        if (!what && d->types & OMG_TYPED && d->types & OMG_OWN_TYPED) what = omg_misfit(omg_dict_in(d, "__static_types__"), key, klen, h, v);
        if (what) omg_misfit_error(what, v);
    }
    if (klen < 9 || key[0] != '_' || key[1] != '_' || h >= OMG_HASH_NUMBER) return;
    int is_class = klen == 9 && memcmp(key, "__class__", 9) == 0;
    if (is_class && d->types & OMG_TYPED && !omg_types_later) {
        OmgDict *c = omg_dict_in(d, "__class__");
        if (c && !(v.tag == OMG_DICT && omg_is_below(v.v.d, c) && omg_types_cover(v.v.d, c))) omg_stays_error(d);
    }
    int is_types = klen == 9 && memcmp(key, "__types__", 9) == 0;
    int is_own = klen == 16 && memcmp(key, "__static_types__", 16) == 0;
    if (omg_types_later) {
        /* What is made from bytes can have the same name twice: the first one goes, and its types with it. */
        d->types &= ~(is_class ? OMG_TYPED : is_types ? OMG_GIVES_TYPES : is_own ? OMG_OWN_TYPED : 0);
        d->tests = d->types & OMG_TYPED ? omg_dict_in(omg_dict_in(d, "__class__"), "__types__")
                 : d->types & OMG_OWN_TYPED ? omg_dict_in(d, "__static_types__") : NULL;
    }
    if ((is_types && d->types & OMG_GIVES_TYPES) || (is_own && d->types & OMG_OWN_TYPED)) omg_types_stay();
    if (v.tag != OMG_DICT) return;
    if (is_class && v.v.d->types & OMG_GIVES_TYPES) {
        Value found = omg_none();
        /* What d has must fit before it is an object of this class. */
        const char *what = omg_types_later ? NULL : omg_types_bad(d, v.v.d, &found);
        if (what) omg_misfit_error(what, found);
        d->types |= OMG_TYPED;
        d->tests = omg_dict_in(v.v.d, "__types__");
    }
    if (v.v.d->frozen && is_types) d->types |= OMG_GIVES_TYPES;
    if (v.v.d->frozen && is_own) {
        d->types |= OMG_OWN_TYPED;
        if (!d->tests) d->tests = v.v.d;
    }
}

/* The code of a bound method: `captured` is the object and the method. */
static Value omg_bound_call(Value *captured, int cap_count, int argc,
                            Value a0, Value a1, Value a2, Value a3, Value a4, Value a5 OMG_MORE_PARAMS) {
    (void)cap_count;
    OmgClosure *m = captured[1].v.c;
    if (__builtin_expect((argc >= m->nparams && argc < 65536) || argc < m->nparams - 1 - m->optional, 0)) {
        /* Here, where omg_args has what there is to give back. */
        omg_drop_args(argc);
        omg_arity_error(m->name, m->nparams - 1 - m->optional, m->nparams - 1, argc);
    }
    if (argc > 65535 && omg_args) {
        /* Whether the names fit is asked in the proc, which gives the object back too when they do not. */
        static Value *row = NULL;
        static int room = 0;
        int n = argc & 65535;
        if (n >= room) {
            room = 2 * n + 8;
            row = (Value *)realloc(row, (size_t)room * sizeof(Value));
            if (!row) { fprintf(stderr, "out of memory\n"); exit(1); }
        }
        row[0] = captured[0];
        memcpy(row + 1, omg_args, (size_t)n * sizeof(Value));
        omg_args = row;
    }
    omg_inc(captured[0]);
    return m->fn(m->captured, m->cap_count, argc + 1, captured[0],
                 a0, a1, a2, a3, a4 OMG_MORE_SHIFTED);
}

static int omg_same_method(OmgClosure *a, OmgClosure *b) {
    return a->fn == omg_bound_call && b->fn == omg_bound_call &&
           a->captured[1].v.c == b->captured[1].v.c && omg_dict_eq(a->captured[0].v.d, b->captured[0].v.d);
}

/* The method m of the object d as a value. */
static Value omg_bind(OmgDict *d, OmgClosure *m) {
    Value *cap = (Value *)malloc(2 * sizeof(Value));
    if (!cap) omg_no_memory();
    cap[0].tag = OMG_DICT;
    cap[0].v.d = d;
    cap[1].tag = OMG_CLOSURE;
    cap[1].v.c = m;
    omg_inc(cap[0]);
    omg_inc(cap[1]);
    return omg_with_optional(omg_closure(omg_bound_call, m->name, m->nparams - 1, cap, 2), m->optional);
}

/* at_no_memory(f): when there is no memory left, the program ends with the text
 * that f() gives. Only for the interpreter: it knows where the program is that
 * it runs, and nobody wants to know where it was itself. None: no more. */
static Value omg_where_proc;
static char *omg_where_room = NULL;     /* what f() has to do it with */

OMG_NOINLINE static void omg_ask_where(void) {
    Value n = omg_none();
    free(omg_where_room);
    omg_block_top = 0;                  /* no `try` of the interpreter is meant */
    Value *const omg_row = OMG_ROW_NEW();
    omg_row[0] = omg_where_proc;
    OMG_ROW(1, 0, 0);
    OmgClosure *c = omg_where_proc.v.c;
    omg_args = &n;
    omg_frame_push(c->name, omg_current_file_idx, omg_current_line);
    Value v = c->fn(c->captured, c->cap_count, 0, n, n, n, n, n, n OMG_MORE_NONE);
    if (v.tag != OMG_STR) return;
    omg_err_line(v.v.s->data, v.v.s->len);
    exit(1);
}

static Value omg_builtin_at_no_memory(Value f) {
    if (f.tag != OMG_CLOSURE) {
        omg_where_else = NULL;
        return omg_none();
    }
    omg_inc(f);
    omg_where_proc = f;
    omg_where_else = omg_ask_where;
    if (!omg_where_room) omg_where_room = (char *)malloc(65536);
    return omg_none();
}

/* method_self(p): the object of a method that was taken from one, or
 * none. Only for call_builtin: the VM asks. */
static Value omg_builtin_method_self(Value p) {
    if (p.tag != OMG_CLOSURE || p.v.c->fn != omg_bound_call) return omg_none();
    omg_inc(p.v.c->captured[0]);
    return p.v.c->captured[0];
}

OMG_NORETURN static void omg_no_key(OmgDict *d, const char *key, size_t klen) {
    const char *of = omg_class_name(d);
    if (of) omg_panicf("KeyError", "%s has no field or method '%.*s'", of, (int)klen, key);
    omg_panicf("KeyError", "Key '%.*s' not found", (int)klen, key);
}

static Value omg_dict_get_nh(OmgDict *d, const char *key, size_t klen, uint64_t h) {
    int idx = omg_dict_find_nh(d, key, klen, h);
    if (idx < 0) {
        OmgClosure *m = omg_method_of(d, key, klen, h);
        if (m) return omg_bind(d, m);
        omg_no_key(d, key, klen);
    }
    /* Caller takes ownership; dict's slot keeps its own. */
    Value v = d->entries[idx].val;
    omg_inc(v);
    return v;
}

static Value omg_dict_get_n(OmgDict *d, const char *key, size_t klen) {
    return omg_dict_get_nh(d, key, klen, omg_str_hash_n(key, klen));
}

/* What calling a dict calls: what is under its "__call__" key (up to 16
 * hops), an object's "__call__" method, or what makes instances of a
 * class. `callee` stays the caller's; returns an owned value that is
 * not a dict. Any other dict, and a chain that is longer, is a TypeError. */
static Value omg_unwrap_callable(Value callee) {
    int hops = 0;
    omg_inc(callee);
    while (callee.tag == OMG_DICT) {
        if (hops >= 16) {
            omg_dec(callee);
            omg_panic("TypeError", "__call__ chain too deep");
        }
        OmgDict *d = callee.v.d;
        int idx = omg_dict_find_nh(d, "__call__", 8, OMG_HASH_CALL);
        Value next;
        if (idx >= 0) {
            next = d->entries[idx].val;
            omg_inc(next);
        } else {
            OmgClosure *m = omg_method_of(d, "__call__", 8, OMG_HASH_CALL);
            if (!m) {
                idx = omg_dict_find_nh(d, "__new__", 7, OMG_HASH_NEW);
                if (idx >= 0 && d->entries[idx].val.tag == OMG_CLOSURE) m = d->entries[idx].val.v.c;
            }
            if (!m) {
                omg_dec(callee);
                omg_panic("TypeError", "a Dict is not a proc and cannot be called");
            }
            next = omg_bind(d, m);
        }
        omg_dec(callee);
        callee = next;
        hops++;
    }
    return callee;
}

static Value omg_dict_freeze(Value v) {
    if (v.tag != OMG_DICT) {
        omg_panic("TypeError", "freeze() expects a dict");
    }
    OmgDict *src = v.v.d;
    OmgDict *dst = omg_dict_alloc();
    for (int i = 0; i < src->used; i++) {
        OmgDictEntry *e = &src->entries[i];
        if (!e->key) continue;
        /* dict_set takes ownership of the value, so inc src's so it
         * stays alive after freeze() returns. */
        omg_inc(e->val);
        omg_dict_set_n(dst, e->key, e->klen, e->val);
    }
    dst->frozen = 1;
    Value out;
    out.tag = OMG_DICT;
    out.v.d = dst;
    return out;
}

static int omg_dict_eq(OmgDict *a, OmgDict *b) {
    if (a == b) return 1;
    if (!a || !b) return 0;
    if (a->len != b->len) return 0;
    OMG_STACK_CHECK(omg_current_file_idx, omg_current_line);
    for (int i = 0; i < a->used; i++) {
        OmgDictEntry *e = &a->entries[i];
        if (!e->key) continue;
        int j = omg_dict_find_nh(b, e->key, e->klen, e->hash);
        if (j < 0) return 0;
        if (!omg_values_equal(e->val, b->entries[j].val)) return 0;
    }
    return 1;
}

static Value omg_has_key(Value v, Value k) {
    Value r;
    r.tag = OMG_BOOL;
    if (v.tag != OMG_DICT) {
        r.v.b = 0;
        return r;
    }
    if (k.tag == OMG_INT) {
        r.v.b = omg_dict_find_val(v.v.d, k) >= 0;
        if (r.v.b || !v.v.d->has_class) return r;
    }
    if (k.tag == OMG_NONE) { r.v.b = 0; return r; }
    char kbuf[64];
    size_t klen = 0;
    const char *ks = omg_value_to_bytes(k, kbuf, sizeof(kbuf), &klen);
    uint64_t h = omg_str_hash_n(ks, klen);
    r.v.b = (omg_dict_find_nh(v.v.d, ks, klen, h) >= 0 || omg_method_of(v.v.d, ks, klen, h)) ? 1 : 0;
    omg_bytes_done(k, ks);
    return r;
}

/* What `??` asks before it looks: false when v[k] would be a KeyError of a dict or an
 * IndexError. For what cannot be looked into it says true, and looking raises the error. */
static Value omg_has_item(Value v, Value k) {
    if (v.tag == OMG_DICT) return omg_has_key(v, k);
    Value r;
    r.tag = OMG_BOOL;
    r.v.b = 1;
    if (k.tag != OMG_INT) return r;
    int64_t n;
    if (v.tag == OMG_LIST) n = v.v.l->len;
    else if (v.tag == OMG_BYTES) n = v.v.y->len;
    else if (v.tag == OMG_STR) n = (int64_t)omg_str_char_count(v.v.s);
    else return r;
    r.v.b = k.v.i < n && k.v.i >= -n;
    return r;
}

static Value omg_dict_keys(Value v) {
    if (v.tag != OMG_DICT) {
        omg_panic("TypeError", "dict_keys() expects a dict");
    }
    OmgDict *d = v.v.d;
    Value out;
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc(d->len);
    for (int i = 0; i < d->used; i++) {
        OmgDictEntry *e = &d->entries[i];
        if (e->key) omg_list_push(out.v.l, omg_str_n(e->key, e->klen));
    }
    return out;
}

/* === Collection & string mutation/search builtins ======================= */

/* list_pop(xs) — remove and return the last item of a list or byte list. */
static Value omg_builtin_list_pop1(Value xs) {
    if (xs.tag == OMG_LIST) {
        OmgList *l = xs.v.l;
        if (l->len == 0) {
            omg_panic("IndexError", "list_pop() from empty list");
        }
        Value item = l->items[l->len - 1];
        l->len--;
        return item;
    }
    if (xs.tag == OMG_BYTES) {
        OmgBytes *b = xs.v.y;
        if (b->len == 0) {
            omg_panic("IndexError", "list_pop() from empty list");
        }
        omg_bytes_fixed(b);
        unsigned char byte = b->data[b->len - 1];
        b->len--;
        return omg_int((int64_t)byte);
    }
    omg_panic("TypeError", "list_pop() expects a list");
    return omg_none(); /* unreachable */
}

/* list_pop(xs, idx) — remove and return item at `idx` (negative from end). */
static Value omg_builtin_list_pop2(Value xs, Value idx) {
    if (xs.tag != OMG_LIST && xs.tag != OMG_BYTES) {
        omg_panic("TypeError", "list_pop() expects (list[, int])");
    }
    if (idx.tag != OMG_INT) {
        omg_panic("TypeError", "list_pop() index must be an int");
    }
    if (xs.tag == OMG_LIST) {
        OmgList *l = xs.v.l;
        int64_t real = idx.v.i < 0 ? idx.v.i + (int64_t)l->len : idx.v.i;
        if (real < 0 || real >= (int64_t)l->len) {
            omg_panicf("IndexError", "list_pop() index %lld out of range for length %d",
                       (long long)idx.v.i, l->len);
        }
        int pos = (int)real;
        Value item = l->items[pos];
        if (pos < l->len - 1) {
            memmove(&l->items[pos], &l->items[pos + 1],
                    (size_t)(l->len - 1 - pos) * sizeof(Value));
        }
        l->len--;
        return item;
    }
    OmgBytes *b = xs.v.y;
    int64_t real = idx.v.i < 0 ? idx.v.i + (int64_t)b->len : idx.v.i;
    if (real < 0 || real >= (int64_t)b->len) {
        omg_panicf("IndexError", "list_pop() index %lld out of range for length %d",
                   (long long)idx.v.i, b->len);
    }
    omg_bytes_fixed(b);
    int pos = (int)real;
    unsigned char byte = b->data[pos];
    if (pos < b->len - 1) {
        memmove(&b->data[pos], &b->data[pos + 1], (size_t)(b->len - 1 - pos));
    }
    b->len--;
    return omg_int((int64_t)byte);
}

/* list_truncate(xs, n) — shrink list or byte list to at most `n` items. */
static Value omg_builtin_list_truncate(Value xs, Value n) {
    if (xs.tag != OMG_LIST && xs.tag != OMG_BYTES) {
        omg_panic("TypeError", "list_truncate() expects (list, int)");
    }
    if (n.tag != OMG_INT) {
        omg_panic("TypeError", "list_truncate() expects (list, int)");
    }
    if (n.v.i < 0) {
        omg_panicf("ValueError", "list_truncate() length must be non-negative, got %lld",
                   (long long)n.v.i);
    }
    if (xs.tag == OMG_LIST) {
        OmgList *l = xs.v.l;
        if (n.v.i < (int64_t)l->len) {
            int new_len = (int)n.v.i;
            int old_len = l->len;
            l->len = new_len;
            for (int i = new_len; i < old_len; i++) {
                omg_dec(l->items[i]);
            }
        }
    } else {
        OmgBytes *b = xs.v.y;
        if (n.v.i < (int64_t)b->len) {
            omg_bytes_fixed(b);
            b->len = (int)n.v.i;
        }
    }
    return omg_none();
}

/* dict_delete(d, k) — remove key `k` from `d`, preserving order; returns
 * true if the key existed, false otherwise. Rejects frozen dicts first. */
static Value omg_builtin_dict_delete(Value d, Value k) {
    if (d.tag != OMG_DICT) {
        omg_panic("TypeError", "dict_delete() expects (dict, key)");
    }
    OmgDict *dict = d.v.d;
    if (dict->frozen) {
        omg_panic("FrozenWriteError", "Cannot delete from a frozen dict");
    }
    int idx = omg_dict_find_val(dict, k);
    if (idx < 0) {
        return omg_bool(0);
    }
    OmgDictEntry *e = &dict->entries[idx];
    if (dict->types && e->klen >= 9 && e->hash < OMG_HASH_NUMBER) {
        if (dict->types & OMG_TYPED && e->klen == 9 && memcmp(e->key, "__class__", 9) == 0) omg_stays_error(dict);
        if (dict->types & OMG_GIVES_TYPES && e->klen == 9 && memcmp(e->key, "__types__", 9) == 0) omg_types_stay();
        if (dict->types & OMG_OWN_TYPED && e->klen == 16 && memcmp(e->key, "__static_types__", 16) == 0) omg_types_stay();
    }
    Value old_val = e->val;
    free(e->key);
    dict->len--;
    if (!dict->index) {
        /* Few entries and no index: close the gap. */
        dict->used--;
        memmove(e, e + 1, (size_t)(dict->used - idx) * sizeof(OmgDictEntry));
    } else {
        /* Leave a hole; when most of the entries are holes, close them. */
        e->key = NULL;
        e->val = omg_none();
        if (dict->used > dict->len * 2) omg_dict_refit(dict);
    }
    omg_dec(old_val);
    return omg_bool(1);
}

/* Does a character of the text end at byte `end`, seen from `at`, where
 * one starts? In UTF-8 it does wherever a word was found. A few bytes tell:
 * one that goes on (10xxxxxx) belongs to the last three before it, or is a
 * character of its own. */
static int omg_ends_whole(const char *s, size_t n, size_t at, size_t end) {
    if (end >= n || ((unsigned char)s[end] & 0xC0) != 0x80) return 1;
    size_t back = end - 1;
    while (back > at && back + 4 > end && ((unsigned char)s[back] & 0xC0) == 0x80) back--;
    while (back < end) back += omg_utf8_advance(s + back, n - back);
    return back == end;
}

/* Do characters of the text begin at byte `at` and end at `end`? One begins at `begins`. */
static int omg_is_word(const char *s, size_t n, size_t begins, size_t at, size_t end) {
    if (((unsigned char)s[at] & 0xC0) == 0x80 && at > begins && !omg_ends_whole(s, n, begins, at)) return 0;
    return omg_ends_whole(s, n, at, end);
}

/* Where the last suffix of the m bytes at p begins, in the order of an alphabet, or with
 * `turned` of the same one backwards, and the period of that. */
static size_t omg_last_suffix(const unsigned char *p, size_t m, int turned, size_t *period) {
    size_t best = 0, at = 1, k = 0;
    *period = 1;
    while (at + k < m) {
        unsigned char a = p[at + k], b = p[best + k];
        if (a == b) {
            if (++k == *period) {
                at += *period;
                k = 0;
            }
        } else if (turned ? a > b : a < b) {
            at += k + 1;
            k = 0;
            *period = at - best;
        } else {
            best = at++;
            k = 0;
            *period = 1;
        }
    }
    return best;
}

/* The first place from `from` on where the m bytes at `what` stand in the n bytes at s, or -1:
 * the two-way method (Crochemore and Perrin, 1991), which looks at no byte of the text more than
 * twice and needs no memory. rt_find_hard in x64/builtins.omg is the same and says how it
 * goes. `text`: characters have to begin and end there, and one begins at `begins`. */
static int64_t omg_find_hard(const char *s, size_t n, size_t from, const char *sub, size_t m, int text, size_t begins) {
    const unsigned char *what = (const unsigned char *)sub;
    size_t period, turned_period;
    size_t cut = omg_last_suffix(what, m, 0, &period);
    size_t turned = omg_last_suffix(what, m, 1, &turned_period);
    if (turned > cut) {
        cut = turned;
        period = turned_period;
    }
    int keeps = memcmp(what, what + period, cut) == 0;
    if (!keeps) period = (cut > m - cut ? cut : m - cut) + 1;
    size_t known = 0;
    for (size_t pos = from; pos + m <= n;) {
        const unsigned char *at = (const unsigned char *)s + pos;
        size_t i = cut > known ? cut : known;
        while (i < m && what[i] == at[i]) i++;
        if (i < m) {
            pos += i - cut + 1;
            known = 0;
            continue;
        }
        i = cut;
        while (i > known && what[i - 1] == at[i - 1]) i--;
        if (i <= known && (!text || omg_is_word(s, n, begins, pos, pos + m))) return (int64_t)pos;
        pos += period;
        if (keeps) known = m - period;
    }
    return -1;
}

/* str_find(s, sub[, start]) — first code-point index of `sub` in `s` at
 * or after `start` (negative from end, clamped to 0), or -1 if not found.
 *
 * Where many places begin like `sub` and go on like it for long, comparing would take the
 * length of the one times that of the other. As soon as it has cost more than going over the
 * text twice, omg_find_hard goes on. */
static Value omg_builtin_str_find3(Value s, Value sub, Value start_v) {
    if (s.tag != OMG_STR || sub.tag != OMG_STR || start_v.tag != OMG_INT) {
        omg_panic("TypeError", "str_find() expects (str, str[, int])");
    }
    OmgStr *hay = s.v.s;
    OmgStr *needle = sub.v.s;
    int64_t n = (int64_t)omg_str_char_count(hay);
    int64_t start = start_v.v.i;
    if (start < 0) start += n;
    if (start < 0) start = 0;
    if (start > n) return omg_int(-1);
    size_t sub_len = needle->len;
    if (sub_len == 0) return omg_int(start);
    if (start == n) return omg_int(-1);
    size_t slen = hay->len;
    size_t start_byte = (size_t)omg_str_byte_offset(hay, start);
    if (sub_len > slen - start_byte) return omg_int(-1);
    const char *sdata = hay->data;
    const char *subdata = needle->data;
    size_t limit = slen - sub_len;
    int text = (size_t)n != slen;
    size_t spent = 0;
    int64_t found = -1;
    for (size_t pos = start_byte; pos <= limit; pos++) {
        const char *next = (const char *)memchr(sdata + pos, subdata[0], limit - pos + 1);
        if (!next) break;
        pos = (size_t)(next - sdata);
        size_t same = 1;
        while (same < sub_len && next[same] == subdata[same]) same++;
        if (same == sub_len && (!text || omg_is_word(sdata, slen, start_byte, pos, pos + sub_len))) {
            found = (int64_t)pos;
            break;
        }
        if (same < 8) continue;
        spent += same;
        if (spent > (pos - start_byte) * 2 + 1000) {
            found = omg_find_hard(sdata, slen, pos + 1, subdata, sub_len, text, start_byte);
            break;
        }
    }
    if (found < 0 || !text) return omg_int(found);
    size_t off = start_byte;
    while (off < (size_t)found) {
        off += omg_utf8_advance(sdata + off, slen - off);
        start++;
    }
    /* What is there will probably be looked at next. */
    OmgPlace *place = omg_place(hay);
    place->s = hay;
    place->idx = start;
    place->off = (size_t)found;
    return omg_int(start);
}

static Value omg_builtin_str_find2(Value s, Value sub) {
    return omg_builtin_str_find3(s, sub, omg_int(0));
}

/* list_join(parts, sep) — join a list of strings with `sep` in O(total). */
static Value omg_builtin_list_join(Value parts, Value sep) {
    if (parts.tag != OMG_LIST || sep.tag != OMG_STR) {
        omg_panic("TypeError", "list_join() expects (list, str)");
    }
    OmgList *l = parts.v.l;
    if (l->len == 0) {
        return omg_str_n_chars("", 0, 0);
    }
    OmgStr *sep_s = sep.v.s;
    size_t sep_len = sep_s->len;
    size_t total_bytes = 0;
    for (int i = 0; i < l->len; i++) {
        if (l->items[i].tag != OMG_STR) {
            omg_panic("TypeError", "list_join() expects a list of strings");
        }
        if (__builtin_add_overflow(total_bytes, l->items[i].v.s->len, &total_bytes)) {
            omg_panic("ValueError", "list_join() result too large");
        }
    }
    if (l->len > 1) {
        size_t gaps = (size_t)(l->len - 1);
        size_t sep_bytes = 0;
        if (__builtin_mul_overflow(gaps, sep_len, &sep_bytes) ||
            __builtin_add_overflow(total_bytes, sep_bytes, &total_bytes)) {
            omg_panic("ValueError", "list_join() result too large");
        }
    }
    if (total_bytes > SIZE_MAX - sizeof(OmgStr) - 1) {
        omg_panic("ValueError", "list_join() result too large");
    }
    char *buf;
    OmgStr *out = omg_str_alloc_raw(total_bytes, OMG_STR_CHARS_UNSET, &buf);
    size_t off = 0;
    for (int i = 0; i < l->len; i++) {
        if (i > 0 && sep_len > 0) {
            memcpy(buf + off, sep_s->data, sep_len);
            off += sep_len;
        }
        OmgStr *p = l->items[i].v.s;
        if (p->len > 0) {
            memcpy(buf + off, p->data, p->len);
            off += p->len;
        }
    }
    return omg_str_from_obj(out);
}

/* === Print compound values ============================================== */

/* Containers on the path from the value being printed down to the one
 * currently being visited. A container found on its own path is a
 * cycle and prints as `[...]` / `{...}` instead of recursing until the
 * stack runs out; one that merely appears twice (`[a, a]`) is not on
 * the path the second time and prints in full. Mirrors the `seen` set
 * in the Rust VM's Value::to_string. */
#define OMG_PRINT_MAX_DEPTH 256
static const void *omg_print_path[OMG_PRINT_MAX_DEPTH];
static int omg_print_depth = 0;

static int omg_print_enter(const void *p) {
    for (int i = 0; i < omg_print_depth; i++) {
        if (omg_print_path[i] == p) return 0;
    }
    /* Absurdly deep nesting is cut off the same way a cycle is. */
    if (omg_print_depth >= OMG_PRINT_MAX_DEPTH) return 0;
    omg_print_path[omg_print_depth++] = p;
    return 1;
}

/* Where a printed value goes: a stdio stream, or (fp == NULL) a heap
 * buffer that grows as needed. One writer for both keeps `emit xs` and
 * `"" + xs` identical, and needs nothing beyond standard C (the old
 * version used POSIX open_memstream, which Windows does not have). */
typedef struct {
    FILE *fp;
    char *p;
    size_t len, cap;
} OmgOut;

static void omg_out_write(OmgOut *o, const char *s, size_t n) {
    if (o->fp) { fwrite(s, 1, n, o->fp); return; }
    if (o->len + n + 1 > o->cap) {
        size_t cap = o->cap ? o->cap : 64;
        while (o->len + n + 1 > cap) cap *= 2;
        char *np = (char *)realloc(o->p, cap);
        if (!np) omg_no_memory();
        o->p = np;
        o->cap = cap;
    }
    memcpy(o->p + o->len, s, n);
    o->len += n;
    o->p[o->len] = 0;
}

static void omg_out_puts(OmgOut *o, const char *s) {
    omg_out_write(o, s, strlen(s));
}

/* A String as it is written in a program. */
static void omg_out_quoted(OmgOut *out, const char *p, size_t n) {
    size_t from = 0;            /* not written yet */
    omg_out_write(out, "\"", 1);
    for (size_t i = 0; i < n; i++) {
        unsigned char c = (unsigned char)p[i];
        if (c >= 32 && c != '"' && c != '\\' && c != 127) continue;
        char as[8];
        int len = 2;
        as[0] = '\\';
        switch (c) {
            case '\n': as[1] = 'n'; break;
            case '\t': as[1] = 't'; break;
            case '\r': as[1] = 'r'; break;
            case '"': case '\\': as[1] = (char)c; break;
            default: len = snprintf(as, sizeof(as), "\\x%02x", (unsigned)c); break;
        }
        omg_out_write(out, p + from, i - from);
        omg_out_write(out, as, (size_t)len);
        from = i + 1;
    }
    omg_out_write(out, p + from, n - from);
    omg_out_write(out, "\"", 1);
}

/* A key as it can stand in a program: without quotes when it is a word. */
static void omg_out_key(OmgOut *out, const char *p, size_t n) {
    int word = n > 0 && !(p[0] >= '0' && p[0] <= '9');
    for (size_t i = 0; word && i < n; i++) {
        char c = p[i];
        word = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_';
    }
    if (word) omg_out_write(out, p, n);
    else omg_out_quoted(out, p, n);
}

static void omg_out_value(OmgOut *out, Value v);

/* What a List or Dict holds: as it is written in a program (ADR 103). */
static void omg_out_inside(OmgOut *out, Value v) {
    if (v.tag == OMG_STR) omg_out_quoted(out, v.v.s->data, v.v.s->len);
    else omg_out_value(out, v);
}

static void omg_out_value(OmgOut *out, Value v) {
    char buf[64];
    switch (v.tag) {
        case OMG_INT:
            omg_out_write(out, buf, omg_int_text(buf, v.v.i));
            break;
        case OMG_FLOAT:   omg_out_puts(out, omg_float_format(v.v.f, buf, sizeof(buf))); break;
        case OMG_STR:     omg_out_write(out, v.v.s->data, v.v.s->len); break;
        case OMG_BOOL:    omg_out_puts(out, v.v.b ? "true" : "false"); break;
        case OMG_NONE:    omg_out_puts(out, "none"); break;
        case OMG_CLOSURE: omg_out_puts(out, "<proc>"); break;
        case OMG_LIST: {
            if (!omg_print_enter(v.v.l)) { omg_out_puts(out, "[...]"); break; }
            omg_out_write(out, "[", 1);
            for (int i = 0; i < v.v.l->len; i++) {
                if (i) omg_out_write(out, ", ", 2);
                omg_out_inside(out, v.v.l->items[i]);
            }
            omg_out_write(out, "]", 1);
            omg_print_depth--;
            break;
        }
        case OMG_BYTES: {
            omg_out_write(out, "[", 1);
            for (int i = 0; i < v.v.y->len; i++) {
                if (i) omg_out_write(out, ", ", 2);
                snprintf(buf, sizeof(buf), "%d", (int)v.v.y->data[i]);
                omg_out_puts(out, buf);
            }
            omg_out_write(out, "]", 1);
            break;
        }
        case OMG_DICT: {
            /* An object is `P {x: 1}`, and a class `<class P>`. */
            const char *name = omg_class_name(v.v.d);
            if (!name && omg_dict_find_n(v.v.d, "__omg_class__", 13) >= 0) {
                int at = omg_dict_find_n(v.v.d, "__name__", 8);
                if (at >= 0 && v.v.d->entries[at].val.tag == OMG_STR) {
                    omg_out_puts(out, "<class ");
                    omg_out_value(out, v.v.d->entries[at].val);
                    omg_out_write(out, ">", 1);
                    break;
                }
            }
            if (name) { omg_out_puts(out, name); omg_out_write(out, " ", 1); }
            if (!omg_print_enter(v.v.d)) { omg_out_puts(out, "{...}"); break; }
            omg_out_write(out, "{", 1);
            for (int i = 0, first = 1; i < v.v.d->used; i++) {
                OmgDictEntry *e = &v.v.d->entries[i];
                if (!e->key || (name && e->klen == 9 && memcmp(e->key, "__class__", 9) == 0)) continue;
                if (!first) omg_out_write(out, ", ", 2);
                first = 0;
                omg_out_key(out, e->key, e->klen);
                omg_out_write(out, ": ", 2);
                omg_out_inside(out, e->val);
            }
            omg_out_write(out, "}", 1);
            omg_print_depth--;
            break;
        }
        default: break;
    }
}

static void omg_fprint_value(FILE *out, Value v) {
    OmgOut o = {out, NULL, 0, 0};
    omg_out_value(&o, v);
}

static void omg_print_value(Value v) {
    omg_fprint_value(stdout, v);
}

/* Stringify a list/dict for use in a string-concat context (NUL-safe). */
static char *omg_compound_to_bytes(Value v, size_t *out_len) {
    OmgOut o = {NULL, NULL, 0, 0};
    omg_out_write(&o, "", 0);   /* allocate, so the result is never NULL */
    omg_out_value(&o, v);
    if (out_len) *out_len = o.len;
    return o.p;
}

/* === Zero-refcount fast direct OmgBytes* & OmgList* indexing helpers =====
 * Used by native-c.omg on statically typed byte lists, proven int-only
 * lists (TY_INT_LIST), and general lists (TY_LIST). Negative indices,
 * out-of-range accesses, and out-of-range byte values route to cold noinline
 * slow paths that set omg_current_line before raising the exact OMG error.
 *
 * Where the items are and how many come as arguments of their own, because
 * both are constants for a list whose items have a place in the program. */

/* The items of a list or byte list go to `place`. It is for one that never gets
 * or loses an item from then on: without a capacity the place counts as nobody's
 * memory, which is not freed. */
static inline void omg_items_to(Value v, void *place) {
    if (v.tag == OMG_BYTES) {
        OmgBytes *b = v.v.y;
        memcpy(place, b->data, (size_t)b->len);
        omg_block((size_t)b->cap, 0);
        free(b->data);
        b->data = (unsigned char *)place;
        b->cap = 0;
    } else {
        OmgList *l = v.v.l;
        memcpy(place, l->items, (size_t)l->len * sizeof(Value));
        omg_block((size_t)l->cap * sizeof(Value), 0);
        free(l->items);
        l->items = (Value *)place;
        l->cap = 0;
    }
}

OMG_NOINLINE static int64_t omg_bget_i64_slow(const OmgBytes *b, int64_t idx, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, b->len, "list");
    omg_current_line = saved_ln;
    return (int64_t)b->data[real];
}

static inline int64_t omg_bget_i64(const OmgBytes *b, const unsigned char *data, int64_t len,
                                   int64_t idx, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        return (int64_t)data[idx];
    }
    return omg_bget_i64_slow(b, idx, ln);
}

OMG_NOINLINE static void omg_bset_i64_slow(OmgBytes *b, int64_t idx, int64_t val, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, b->len, "list");
    if ((uint64_t)val > 255u) {
        omg_panicf("ValueError", "a byte list holds whole numbers from 0 to 255, not %lld",
                   (long long)val);
    }
    b->data[real] = (unsigned char)val;
    omg_current_line = saved_ln;
}

static inline void omg_bset_i64(OmgBytes *b, unsigned char *data, int64_t len,
                                int64_t idx, int64_t val, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len && (uint64_t)val <= 255u, 1)) {
        data[idx] = (unsigned char)val;
        return;
    }
    omg_bset_i64_slow(b, idx, val, ln);
}

OMG_NOINLINE static void omg_bset_val_slow(OmgBytes *b, int64_t idx, Value val, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, b->len, "list");
    b->data[real] = omg_byte_check(val);
    omg_current_line = saved_ln;
}

static inline void omg_bset_val(OmgBytes *b, unsigned char *data, int64_t len,
                                int64_t idx, Value val, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len && val.tag == OMG_INT && (uint64_t)val.v.i <= 255u, 1)) {
        data[idx] = (unsigned char)val.v.i;
        return;
    }
    omg_bset_val_slow(b, idx, val, ln);
}

/* Item at + add of the byte list, for a number that is made of several. */
static int64_t omg_byte_at(const OmgBytes *b, int64_t at, int add, int add_ln, int ln) {
    int64_t i = omg_add_i64(at, add, add_ln);
    omg_current_line = (uint32_t)ln;
    return omg_normalise_index(i, b->len, "list");
}

/* `places` has two numbers for each byte: where `at + n` is and where the byte is read. */
OMG_NOINLINE static int64_t omg_bytes_join_slow(const OmgBytes *b, int64_t at, int first, int many, int high_first, const char *places) {
    uint32_t saved_ln = omg_current_line;
    uint64_t out = 0;
    for (int k = 0; k < many; k++) {
        char *next;
        int add_ln = (int)strtol(places, &next, 10);
        int ln = (int)strtol(next, &next, 10);
        uint64_t v = b->data[omg_byte_at(b, at, first + k, add_ln, ln)];
        places = next;
        out = high_first ? out << 8 | v : out | v << 8 * k;
    }
    omg_current_line = saved_ln;
    return (int64_t)out;
}

#if defined(__BYTE_ORDER__) && __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
#define OMG_HIGH_FIRST 1
#else
#define OMG_HIGH_FIRST 0
#endif

/* The number of 2, 4 or 8 bytes that is in the byte list from item at + first on. */
static inline int64_t omg_bytes_join(const OmgBytes *b, const unsigned char *data, int64_t len,
                                     int64_t at, int first, int many, int high_first, const char *places) {
    if (__builtin_expect(len >= first + many && (uint64_t)at <= (uint64_t)(len - first - many), 1)) {
        const unsigned char *from = data + at + first;
        if (many == 2) {
            uint16_t v;
            memcpy(&v, from, 2);
            return high_first == OMG_HIGH_FIRST ? v : __builtin_bswap16(v);
        }
        if (many == 4) {
            uint32_t v;
            memcpy(&v, from, 4);
            return high_first == OMG_HIGH_FIRST ? v : __builtin_bswap32(v);
        }
        uint64_t v;
        memcpy(&v, from, 8);
        return (int64_t)(high_first == OMG_HIGH_FIRST ? v : __builtin_bswap64(v));
    }
    return omg_bytes_join_slow(b, at, first, many, high_first, places);
}

/* The other way round. Gives 0 if these items are not all there; then the
 * program stores one after the other, with omg_bytes_put. */
static inline int omg_bytes_split(OmgBytes *b, unsigned char *data, int64_t len,
                                  int64_t at, int first, int many, int high_first, int64_t v) {
    (void)b;
    if (__builtin_expect(len < first + many || (uint64_t)at > (uint64_t)(len - first - many), 0)) return 0;
    unsigned char *to = data + at + first;
    if (many == 2) {
        uint16_t w = (uint16_t)v;
        if (high_first != OMG_HIGH_FIRST) w = __builtin_bswap16(w);
        memcpy(to, &w, 2);
    } else if (many == 4) {
        uint32_t w = (uint32_t)v;
        if (high_first != OMG_HIGH_FIRST) w = __builtin_bswap32(w);
        memcpy(to, &w, 4);
    } else {
        uint64_t w = (uint64_t)v;
        if (high_first != OMG_HIGH_FIRST) w = __builtin_bswap64(w);
        memcpy(to, &w, 8);
    }
    return 1;
}

OMG_NOINLINE static void omg_bytes_put(OmgBytes *b, int64_t at, int add, int64_t v, int shift, int add_ln, int ln) {
    uint32_t saved_ln = omg_current_line;
    b->data[omg_byte_at(b, at, add, add_ln, ln)] = (unsigned char)(v >> shift);
    omg_current_line = saved_ln;
}

OMG_NOINLINE static int64_t omg_lget_i64_slow(const OmgList *l, int64_t idx, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, l->len, "list");
    omg_current_line = saved_ln;
    return l->items[real].v.i;
}

static inline int64_t omg_lget_i64(const OmgList *l, const Value *items, int64_t len,
                                   int64_t idx, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        return items[idx].v.i;
    }
    return omg_lget_i64_slow(l, idx, ln);
}

OMG_NOINLINE static void omg_lset_i64_fast_slow(OmgList *l, int64_t idx, int64_t val, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, l->len, "list");
    l->items[real].v.i = val;
    omg_current_line = saved_ln;
}

static inline void omg_lset_i64_fast(OmgList *l, Value *items, int64_t len,
                                     int64_t idx, int64_t val, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        items[idx].v.i = val;
        return;
    }
    omg_lset_i64_fast_slow(l, idx, val, ln);
}

OMG_NOINLINE static void omg_lset_int_safe_slow(OmgList *l, int64_t idx, int64_t val, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, l->len, "list");
    omg_assign(&l->items[real], omg_int(val));
    omg_current_line = saved_ln;
}

static inline void omg_lset_int_safe(OmgList *l, Value *items, int64_t len,
                                     int64_t idx, int64_t val, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        Value old = items[idx];
        items[idx] = omg_int(val);
        omg_dec(old);
        return;
    }
    omg_lset_int_safe_slow(l, idx, val, ln);
}

OMG_NOINLINE static double omg_lget_f64_slow(const OmgList *l, int64_t idx, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, l->len, "list");
    omg_current_line = saved_ln;
    return l->items[real].v.f;
}

static inline double omg_lget_f64(const OmgList *l, const Value *items, int64_t len,
                                  int64_t idx, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        return items[idx].v.f;
    }
    return omg_lget_f64_slow(l, idx, ln);
}

OMG_NOINLINE static void omg_lset_f64_fast_slow(OmgList *l, int64_t idx, double val, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, l->len, "list");
    l->items[real].v.f = val;
    omg_current_line = saved_ln;
}

static inline void omg_lset_f64_fast(OmgList *l, Value *items, int64_t len,
                                     int64_t idx, double val, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        items[idx].v.f = val;
        return;
    }
    omg_lset_f64_fast_slow(l, idx, val, ln);
}

OMG_NOINLINE static void omg_lset_f64_safe_slow(OmgList *l, int64_t idx, double val, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, l->len, "list");
    omg_assign(&l->items[real], omg_float(val));
    omg_current_line = saved_ln;
}

static inline void omg_lset_f64_safe(OmgList *l, Value *items, int64_t len,
                                     int64_t idx, double val, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        Value old = items[idx];
        items[idx] = omg_float(val);
        omg_dec(old);
        return;
    }
    omg_lset_f64_safe_slow(l, idx, val, ln);
}

OMG_NOINLINE static void omg_lset_val_slow(OmgList *l, int64_t idx, Value val, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, l->len, "list");
    omg_assign(&l->items[real], val);
    omg_current_line = saved_ln;
}

static inline void omg_lset_val(OmgList *l, Value *items, int64_t len,
                                int64_t idx, Value val, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        omg_assign(&items[idx], val);
        return;
    }
    omg_lset_val_slow(l, idx, val, ln);
}

OMG_NOINLINE static Value omg_lget_val_slow(const OmgList *l, int64_t idx, int ln) {
    uint32_t saved_ln = omg_current_line;
    omg_current_line = (uint32_t)ln;
    int64_t real = omg_normalise_index(idx, l->len, "list");
    Value v = l->items[real];
    omg_inc(v);
    omg_current_line = saved_ln;
    return v;
}

static inline Value omg_lget_val(const OmgList *l, const Value *items, int64_t len,
                                 int64_t idx, int ln) {
    if (__builtin_expect((uint64_t)idx < (uint64_t)len, 1)) {
        Value v = items[idx];
        omg_inc(v);
        return v;
    }
    return omg_lget_val_slow(l, idx, ln);
}

/* === Polymorphic operators (extended) ==================================== */

/* Update INDEX dispatch (was string-only in phase 4). */
#undef omg_index
OMG_NOINLINE static Value omg_index_slow(Value base, Value idx) {
    if (base.tag == OMG_BYTES && idx.tag == OMG_INT) {
        return omg_int((int64_t)base.v.y->data[omg_normalise_index(idx.v.i, base.v.y->len, "list")]);
    }
    if (base.tag == OMG_LIST && idx.tag == OMG_INT) return omg_list_index(base.v.l, idx.v.i);
    if (base.tag == OMG_STR && idx.tag == OMG_INT) return omg_str_index(base, idx.v.i);
    if (base.tag == OMG_DICT) {
        char buf[64];
        size_t klen = 0;
        if (idx.tag == OMG_INT) {
            int at = omg_dict_find_val(base.v.d, idx);
            if (at >= 0) {
                omg_inc(base.v.d->entries[at].val);
                return base.v.d->entries[at].val;
            }
        }
        if (idx.tag == OMG_NONE) omg_panic("KeyError", "none is no key");
        const char *k = omg_value_to_bytes(idx, buf, sizeof(buf), &klen);
        uint64_t h = omg_str_hash_n(k, klen);
        if (omg_dict_find_nh(base.v.d, k, klen, h) < 0 && !omg_method_of(base.v.d, k, klen, h)) {
            /* As much of the text as an error has room for: the text goes first. */
            char text[512];
            size_t n = klen < sizeof(text) ? klen : sizeof(text);
            memcpy(text, k, n);
            omg_bytes_done(idx, k);
            omg_no_key(base.v.d, text, n);
        }
        Value found = omg_dict_get_nh(base.v.d, k, klen, h);
        omg_bytes_done(idx, k);
        return found;
    }
    if (base.tag == OMG_LIST || base.tag == OMG_STR || base.tag == OMG_BYTES) {
        omg_panicf("TypeError", "%s is indexed with an Int, not with %s", omg_a_kind(base), omg_a_kind(idx));
    }
    omg_panicf("TypeError", "%s cannot be indexed", omg_a_kind(base));
    return omg_none(); /* unreachable */
}

static inline Value omg_index(Value base, Value idx) {
    if (__builtin_expect(idx.tag == OMG_INT, 1)) {
        if (base.tag == OMG_BYTES) {
            OmgBytes *b = base.v.y;
            if (__builtin_expect((uint64_t)idx.v.i < (uint64_t)b->len, 1)) {
                return omg_int((int64_t)b->data[idx.v.i]);
            }
        } else if (base.tag == OMG_LIST) {
            OmgList *l = base.v.l;
            if (__builtin_expect((uint64_t)idx.v.i < (uint64_t)l->len, 1)) {
                Value v = l->items[idx.v.i];
                omg_inc(v);
                return v;
            }
        }
    }
    return omg_index_slow(base, idx);
}

/* Update SLICE dispatch (was string-only in phase 4). */
static Value omg_list_slice(OmgList *l, Value start_v, Value end_v) {
    omg_check_slice_bounds(start_v, end_v);
    int total = l->len;
    int64_t start = start_v.tag == OMG_NONE ? 0     : start_v.v.i;
    int64_t end   = end_v.tag   == OMG_NONE ? total : end_v.v.i;
    if (start < 0) start += total;
    if (end   < 0) end   += total;
    if (start < 0)     start = 0;
    if (end   < 0)     end   = 0;
    if (start > total) start = total;
    if (end   > total) end   = total;
    if (end   < start) end   = start;
    Value out;
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc((int)(end - start));
    /* Slice doesn't mutate `l`. The new list takes its own refs. */
    for (int64_t i = start; i < end; i++) {
        omg_inc(l->items[i]);
        omg_list_push(out.v.l, l->items[i]);
    }
    return out;
}

static Value omg_bytes_slice(OmgBytes *b, Value start_v, Value end_v) {
    omg_check_slice_bounds(start_v, end_v);
    int total = b->len;
    int64_t start = start_v.tag == OMG_NONE ? 0     : start_v.v.i;
    int64_t end   = end_v.tag   == OMG_NONE ? total : end_v.v.i;
    if (start < 0) start += total;
    if (end   < 0) end   += total;
    if (start < 0)     start = 0;
    if (end   < 0)     end   = 0;
    if (start > total) start = total;
    if (end   > total) end   = total;
    if (end   < start) end   = start;
    return omg_bytes_from(b->data + start, (size_t)(end - start));
}

#undef omg_slice
static Value omg_slice(Value base, Value start, Value end) {
    if (base.tag == OMG_STR)  return omg_str_slice(base, start, end);
    if (base.tag == OMG_LIST) return omg_list_slice(base.v.l, start, end);
    if (base.tag == OMG_BYTES) return omg_bytes_slice(base.v.y, start, end);
    omg_panic("TypeError", "cannot slice this value");
    return omg_none(); /* unreachable */
}

/* STORE_INDEX dispatch — list[i] := v or dict[k] := v. */
OMG_NOINLINE static void omg_store_index_slow(Value base, Value idx, Value v) {
    if (base.tag == OMG_BYTES && idx.tag == OMG_INT) {
        int64_t real = omg_normalise_index(idx.v.i, base.v.y->len, "list");
        base.v.y->data[real] = omg_byte_check(v);
        return;
    }
    if (base.tag == OMG_LIST && idx.tag == OMG_INT) {
        omg_list_set_index(base.v.l, idx.v.i, v);
        return;
    }
    if (base.tag == OMG_DICT) {
        omg_dict_set_val(base.v.d, idx, v);
        return;
    }
    if (base.tag == OMG_LIST || base.tag == OMG_BYTES) {
        omg_panicf("TypeError", "a List is indexed with an Int, not with %s", omg_a_kind(idx));
    }
    omg_panicf("TypeError", "%s cannot be %s", omg_a_kind(base), base.tag == OMG_STR ? "changed" : "indexed");
}

static inline void omg_store_index(Value base, Value idx, Value v) {
    if (__builtin_expect(idx.tag == OMG_INT, 1)) {
        if (base.tag == OMG_BYTES) {
            OmgBytes *b = base.v.y;
            if (__builtin_expect((uint64_t)idx.v.i < (uint64_t)b->len && v.tag == OMG_INT && (uint64_t)v.v.i <= 255u, 1)) {
                b->data[idx.v.i] = (unsigned char)v.v.i;
                return;
            }
        } else if (base.tag == OMG_LIST) {
            OmgList *l = base.v.l;
            if (__builtin_expect((uint64_t)idx.v.i < (uint64_t)l->len, 1)) {
                omg_assign(&l->items[idx.v.i], v);
                return;
            }
        }
    }
    omg_store_index_slow(base, idx, v);
}

/* ATTR / STORE_ATTR — only meaningful on dicts. The compiler knows the
 * name, so it passes the length and the hash. */
static Value omg_attr_nh(Value base, const char *name, size_t klen, uint64_t h) {
    if (base.tag == OMG_DICT) return omg_dict_get_nh(base.v.d, name, klen, h);
    omg_panicf("TypeError", "%s has no field or method '%s'", omg_a_kind(base), name);
    return omg_none(); /* unreachable */
}

/* What `base.name(...)` calls with base as its first argument, or NULL
 * when that is not a method (then the value of the field is called). */
static inline OmgClosure *omg_find_method(Value base, const char *name, size_t klen, uint64_t h) {
    if (base.tag != OMG_DICT || omg_dict_find_nh(base.v.d, name, klen, h) >= 0) return NULL;
    return omg_method_of(base.v.d, name, klen, h);
}

static void omg_store_attr_nh(Value base, const char *name, size_t klen, uint64_t h, Value v) {
    if (base.tag == OMG_DICT) {
        omg_dict_set_nh(base.v.d, name, klen, h, v);
        return;
    }
    omg_panicf("TypeError", "%s has no fields: '%s' cannot be set", omg_a_kind(base), name);
}

/* `length(x)` — extended for lists. (Dicts are deliberately *not*
 * supported, matching the OMG runtime's behaviour: `length` rejects
 * dicts so users have to be explicit. Use `length(dict_keys(d))` if
 * you actually want a dict's size.) */
#undef omg_length
static Value omg_length(Value v) {
    switch (v.tag) {
        case OMG_STR:  return omg_int((int64_t)omg_str_char_count(v.v.s));
        case OMG_LIST: return omg_int((int64_t)v.v.l->len);
        case OMG_BYTES: return omg_int((int64_t)v.v.y->len);
        case OMG_DICT: return omg_int((int64_t)omg_dict_len(v.v.d));
        default: break;
    }
    omg_panicf("TypeError", "%s has no length and nothing to go through", omg_a_kind(v));
    return omg_none(); /* unreachable */
}

/* Extend `+`: list + list → fresh list. (String concat already handled.) */
#undef omg_add
OMG_NOINLINE static Value omg_add_slow(Value a, Value b) {
    if (a.tag == OMG_STR  || b.tag == OMG_STR)  return omg_str_concat(a, b);
    if (a.tag == OMG_LIST && b.tag == OMG_LIST) return omg_list_concat(a.v.l, b.v.l);
    if (a.tag == OMG_BYTES && b.tag == OMG_BYTES) return omg_bytes_concat(a.v.y, b.v.y);
    if ((a.tag == OMG_LIST || a.tag == OMG_BYTES) && (b.tag == OMG_LIST || b.tag == OMG_BYTES)) {
        return omg_mixed_concat(a, b);
    }
    if (omg_is_float(a) || omg_is_float(b)) return omg_float(omg_as_double(a) + omg_as_double(b));
    int64_t x = omg_as_int(a), y = omg_as_int(b), r;
    if (__builtin_add_overflow(x, y, &r)) {
        omg_panic("ValueError", "integer overflow in addition");
    }
    return omg_int(r);
}

static inline Value omg_add(Value a, Value b) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) {
        int64_t r;
        if (__builtin_expect(__builtin_add_overflow(a.v.i, b.v.i, &r), 0)) {
            omg_panic("ValueError", "integer overflow in addition");
        }
        return omg_int(r);
    }
    if (a.tag == OMG_FLOAT && b.tag == OMG_FLOAT) return omg_float(a.v.f + b.v.f);
    return omg_add_slow(a, b);
}

/* Write the text of b at the end of the string a, whose only holder wants
 * the two together. From then on the text of a has memory of its own,
 * 1 << room bytes, which doubles when it is full. */
static void omg_str_extend(OmgStr *a, Value b) {
    char small[64];
    size_t n = 0;
    const char *text = omg_value_to_bytes(b, small, sizeof(small), &n);
    int own = text == a->data;              /* s + s */
    if (a->room == 0 || ((size_t)1 << a->room) <= a->len + n) {
        int room = 5;
        while (((size_t)1 << room) <= a->len + n) room++;
        char *old = a->data == (const char *)(a + 1) ? NULL : (char *)a->data;
        char *data = (char *)realloc(old, (size_t)1 << room);
        if (!data) omg_no_memory();
        if (!old) memcpy(data, a->data, a->len);
        omg_block(omg_str_block(a), (size_t)1 << room);
        a->data = data;
        a->room = room;
        if (own) text = data;
    }
    char *end = (char *)a->data + a->len;
    if (n > 0) memcpy(end, text, n);
    if (n > 0 && ((unsigned char)*end & 0xC0) == 0x80) {
        /* It may go on with the last character of a. */
        OmgPlace *place = omg_place(a);
        if (place->s == a) place->s = NULL;
        a->chars = OMG_STR_CHARS_UNSET;
    } else if (a->chars != OMG_STR_CHARS_UNSET) {
        OmgStr added = { 1, 0, n, OMG_STR_CHARS_UNSET, end };
        a->chars += omg_str_char_count(&added);
    }
    a->len += n;
    end[n] = '\0';
    if (!own) omg_bytes_done(b, text);
}

/* Put the items of the list b, which may be a itself, at the end of a. */
static void omg_list_extend(OmgList *a, OmgList *b) {
    int n = b->len;
    if (a->cap - a->len < n) {
        int cap = a->cap < 1 << 29 ? a->cap * 2 : a->cap, need = omg_room((int64_t)a->len + n);
        if (cap < need) cap = need;
        Value *items = (Value *)realloc(a->items, (size_t)cap * sizeof(Value));
        if (!items) omg_no_memory();
        omg_block((size_t)a->cap * sizeof(Value), (size_t)cap * sizeof(Value));
        a->items = items;
        a->cap = cap;
    }
    for (int i = 0; i < n; i++) {
        omg_inc(b->items[i]);
        a->items[a->len + i] = b->items[i];
    }
    a->len += n;
}

static void omg_bytes_extend(OmgBytes *a, OmgBytes *b) {
    int n = b->len;
    if (a->cap - a->len < n) {
        int cap = a->cap < 1 << 29 ? a->cap * 2 : a->cap, need = omg_room((int64_t)a->len + n);
        if (cap < need) cap = need;
        unsigned char *data = (unsigned char *)realloc(a->data, (size_t)cap);
        if (!data) omg_no_memory();
        omg_block((size_t)a->cap, (size_t)cap);
        a->data = data;
        a->cap = cap;
    }
    if (n > 0) memcpy(a->data + a->len, b->data, (size_t)n);
    a->len += n;
}

/* a + b where the sum may take a's place. One count of a is the caller's
 * to give up, and what the variable `slot`, which the sum goes to next,
 * holds until then is given up as well (NULL: it goes elsewhere). When
 * nobody else holds a, b is written at its end, and going round a loop
 * with `x := x + [y]` or `s := s + t` does not copy all of it each time. */
OMG_NOINLINE static Value omg_add_onto_slow(Value a, Value b, const Value *slot) {
    if (a.tag == OMG_LIST && b.tag == OMG_LIST) {
        int held = 1 + (slot && slot->tag == OMG_LIST && slot->v.l == a.v.l);
        if (a.v.l->rc == held) {
            omg_list_extend(a.v.l, b.v.l);
            omg_inc(a);
            return a;
        }
    } else if (a.tag == OMG_BYTES && b.tag == OMG_BYTES) {
        int held = 1 + (slot && slot->tag == OMG_BYTES && slot->v.y == a.v.y);
        if (a.v.y->rc == held && a.v.y->cap >= 0) {
            omg_bytes_extend(a.v.y, b.v.y);
            omg_inc(a);
            return a;
        }
    } else if (a.tag == OMG_STR && slot && slot->tag == OMG_STR && slot->v.s == a.v.s && a.v.s->rc == 2) {
        /* Only for a variable: a text that is made once needs no memory
         * of its own. */
        omg_str_extend(a.v.s, b);
        omg_inc(a);
        return a;
    }
    return omg_add_slow(a, b);
}

static inline Value omg_add_onto(Value a, Value b, const Value *slot) {
    if (__builtin_expect(a.tag == OMG_INT && b.tag == OMG_INT, 1)) return omg_add(a, b);
    if (a.tag == OMG_FLOAT && b.tag == OMG_FLOAT) return omg_float(a.v.f + b.v.f);
    return omg_add_onto_slow(a, b, slot);
}

/* === Numeric / math builtins ============================================= */

/* int(x) — truncate float toward zero, parse string, pass-through int. */
static Value omg_builtin_int(Value v) {
    /* A text is the right kind for int(), and not for an operator: what it says is wrong. */
    if (v.tag == OMG_STR) {
        int64_t n;
        if (!omg_parse_int(v.v.s->data, v.v.s->len, &n)) {
            omg_panicf("ValueError", "cannot make an Int of '%.*s'", (int)v.v.s->len, v.v.s->data);
        }
        return omg_int(n);
    }
    return omg_int(omg_as_int(v));
}

/* float(x) — widen int, parse string, pass-through float. */
static Value omg_builtin_float(Value v) {
    if (v.tag == OMG_STR) {
        double d;
        if (!omg_parse_float(v.v.s->data, v.v.s->len, &d)) {
            omg_panicf("ValueError", "cannot make a Float of '%.*s'", (int)v.v.s->len, v.v.s->data);
        }
        return omg_float(d);
    }
    return omg_float(omg_as_double(v));
}

static inline int64_t omg_float_to_i64_checked(double f, const char *what) {
    if (isnan(f) || isinf(f)) {
        omg_panicf("ValueError", "%s() of a non-finite float: %g", what, f);
    }
    if (f < -9223372036854775808.0 || f >= 9223372036854775808.0) {
        omg_panicf("ValueError", "%s() result %g is outside the i64 range", what, f);
    }
    return (int64_t)f;
}

/* floor / ceil / round return int. round uses banker's rounding (ties
 * to even) to match Python 3 / the OMG VM. */
static Value omg_builtin_floor(Value v) {
    if (v.tag == OMG_INT) return v;
    if (v.tag == OMG_FLOAT) return omg_int(omg_float_to_i64_checked(floor(v.v.f), "floor"));
    omg_panic("TypeError", "floor() expects one number"); return omg_none();
}
static Value omg_builtin_ceil(Value v) {
    if (v.tag == OMG_INT) return v;
    if (v.tag == OMG_FLOAT) return omg_int(omg_float_to_i64_checked(ceil(v.v.f), "ceil"));
    omg_panic("TypeError", "ceil() expects one number"); return omg_none();
}
static Value omg_builtin_round(Value v) {
    if (v.tag == OMG_INT) return v;
    if (v.tag == OMG_FLOAT) {
        double f = v.v.f;
        if (isnan(f) || isinf(f)) {
            omg_panicf("ValueError", "round() of a non-finite float: %g", f);
        }
        double r = round(f);                    /* half away from zero */
        double down = trunc(f);
        /* A tie is a fractional part of *exactly* one half, which is
         * exactly representable, so no tolerance: with one,
         * round(1.4999999999) came out as 2. */
        if (fabs(f - down) == 0.5) {
            double up = f >= 0.0 ? down + 1.0 : down - 1.0;
            r = (fmod(down, 2.0) == 0.0) ? down : up;
        }
        return omg_int(omg_float_to_i64_checked(r, "round"));
    }
    omg_panic("TypeError", "round() expects one number"); return omg_none();
}
static Value omg_builtin_abs(Value v) {
    if (v.tag == OMG_INT) {
        if (v.v.i == INT64_MIN) {
            omg_panic("ValueError", "integer overflow in abs()");
        }
        return omg_int(v.v.i < 0 ? -v.v.i : v.v.i);
    }
    if (v.tag == OMG_FLOAT) return omg_float(fabs(v.v.f));
    omg_panic("TypeError", "abs() expects one number"); return omg_none();
}

/* Math kit — always return float. */
static Value omg_builtin_sqrt(Value v) {
    double x = omg_as_double(v);
    if (x < 0.0) omg_panic("ValueError", "sqrt() of a negative number");
    return omg_float(sqrt(x));
}
static Value omg_builtin_pow(Value a, Value b) {
    /* int**non_negative_int returns int (overflow-checked); else float. */
    if (a.tag == OMG_INT && b.tag == OMG_INT && b.v.i >= 0) {
        int64_t base = a.v.i, exp = b.v.i;
        if (exp == 0) return omg_int(1);
        if (base == 0) return omg_int(0);
        if (base == 1) return omg_int(1);
        if (base == -1) return omg_int((exp & 1) ? -1 : 1);
        int64_t result = 1;
        while (exp > 0) {
            if (exp & 1) {
                if (__builtin_mul_overflow(result, base, &result)) {
                    omg_panic("ValueError", "integer overflow in pow()");
                }
            }
            exp >>= 1;
            if (exp > 0) {
                if (__builtin_mul_overflow(base, base, &base)) {
                    omg_panic("ValueError", "integer overflow in pow()");
                }
            }
        }
        return omg_int(result);
    }
    double x = omg_as_double(a), y = omg_as_double(b);
    return omg_float(omg_pow_f64(x, y, omg_current_line));
}
static Value omg_builtin_log(Value v) {
    double x = omg_as_double(v);
    if (x <= 0.0) omg_panic("ValueError", "log() requires a positive number");
    return omg_float(log(x));
}
#ifdef __MINGW32__
/* MinGW brings its own sin, which leaves the angle to the processor: that
 * knows 66 bits of pi, and sin(1e22) comes out as 0.46 instead of -0.85.
 * The library of Windows does it right. */
static double omg_angle(const char *name, double x, double (*other)(double)) {
    typedef double (*Fn)(double);
    static HMODULE lib = NULL;
    static int looked = 0;
    if (!looked) {
        looked = 1;
        lib = LoadLibraryW(L"ucrtbase.dll");
        if (!lib) lib = LoadLibraryW(L"msvcrt.dll");
    }
    Fn fn = lib ? (Fn)(void *)GetProcAddress(lib, name) : NULL;
    return fn ? fn(x) : other(x);
}
#define OMG_ANGLE(fn, x) omg_angle(#fn, x, fn)
#else
#define OMG_ANGLE(fn, x) fn(x)
#endif
static Value omg_builtin_sin(Value v) { return omg_float(OMG_ANGLE(sin, omg_as_double(v))); }
static Value omg_builtin_cos(Value v) { return omg_float(OMG_ANGLE(cos, omg_as_double(v))); }
static Value omg_builtin_tan(Value v) { return omg_float(OMG_ANGLE(tan, omg_as_double(v))); }

/* === Long-tail conversion builtins ======================================= */

/* hex(i) -> "ff" / "-1" (matches Rust's `{:x}`). */
static Value omg_builtin_hex(Value v) {
    if (v.tag != OMG_INT) omg_panic("TypeError", "hex() expects one integer (arity mismatch)");
    char buf[32];
    if (v.v.i < 0) {
        snprintf(buf, sizeof(buf), "-%llx", (unsigned long long)(0ULL - (uint64_t)v.v.i));
    } else {
        snprintf(buf, sizeof(buf), "%llx", (unsigned long long)v.v.i);
    }
    size_t len = strlen(buf);
    return omg_str_n_chars(buf, len, len);
}

/* binary(n[, width]) -> binary string. With width, mask & zero-pad. */
static Value omg_binary_format(int64_t n, int has_width, int64_t width) {
    if (has_width) {
        if (width <= 0) omg_panic("ValueError", "binary() width must be positive");
        if (width > 4096) omg_panicf("ValueError", "binary() width %lld is too large (max 4096)", (long long)width);
        /* Two's-complement bits of n, truncated to `width` and
         * zero-padded. Values are 64-bit: shifting by 64 or more is
         * undefined in C, so bits past 63 are written as zeros. */
        uint64_t masked = (uint64_t)n;
        if (width < 64) masked &= (((uint64_t)1 << width) - 1);
        char *buf;
        OmgStr *s = omg_str_alloc_raw((size_t)width, (size_t)width, &buf);
        for (int64_t i = 0; i < width; i++) {
            buf[width - 1 - i] = (i < 64 && ((masked >> i) & 1)) ? '1' : '0';
        }
        return omg_str_from_obj(s);
    }
    /* No width: print as Rust's `{:b}` (no leading zeros, but `-` for negatives). */
    int negative = n < 0;
    uint64_t u = negative ? (0ULL - (uint64_t)n) : (uint64_t)n;
    if (u == 0) {
        return omg_str_n_chars("0", 1, 1);
    }
    char tmp[65];
    int len = 0;
    while (u > 0) { tmp[len++] = (u & 1) ? '1' : '0'; u >>= 1; }
    size_t total = (size_t)len + (negative ? 1 : 0);
    char *buf;
    OmgStr *s = omg_str_alloc_raw(total, total, &buf);
    int o = 0;
    if (negative) buf[o++] = '-';
    for (int i = 0; i < len; i++) buf[o++] = tmp[len - 1 - i];
    return omg_str_from_obj(s);
}

static Value omg_builtin_binary1(Value v) {
    if (v.tag != OMG_INT) omg_panic("TypeError", "binary() expects one or two integers (arity mismatch)");
    return omg_binary_format(v.v.i, 0, 0);
}
static Value omg_builtin_binary2(Value n, Value w) {
    if (n.tag != OMG_INT || w.tag != OMG_INT) {
        omg_panic("TypeError", "binary() expects one or two integers (arity mismatch)");
    }
    return omg_binary_format(n.v.i, 1, w.v.i);
}

/* string_bytes(s) -> byte list of the UTF-8 byte values (NUL-safe). */
static Value omg_builtin_string_bytes(Value v) {
    if (v.tag != OMG_STR) omg_panic("TypeError", "string_bytes() expects a string");
    return omg_bytes_from(v.v.s->data, v.v.s->len);
}

/* bytes_to_string([bytes]) -> string (NUL-safe). */
static Value omg_builtin_bytes_to_string(Value v) {
    if (v.tag == OMG_BYTES) {
        return omg_str_n((const char *)v.v.y->data, (size_t)v.v.y->len);
    }
    if (v.tag != OMG_LIST) omg_panic("TypeError", "bytes_to_string() expects a list of bytes");
    OmgList *l = v.v.l;
    char *buf;
    OmgStr *s = omg_str_alloc_raw((size_t)l->len, OMG_STR_CHARS_UNSET, &buf);
    for (int i = 0; i < l->len; i++) {
        if (l->items[i].tag != OMG_INT || l->items[i].v.i < 0 || l->items[i].v.i > 255) {
            free(s);
            omg_panic("TypeError", "bytes_to_string() expects a list of bytes (0-255)");
        }
        buf[i] = (char)(unsigned char)l->items[i].v.i;
    }
    return omg_str_from_obj(s);
}

/* float_bits("3.14") -> i64 of IEEE-754 bits. */
static Value omg_builtin_float_bits(Value v) {
    if (v.tag != OMG_STR) omg_panic("TypeError", "float_bits() expects a numeric string");
    const char *s = v.v.s->data;
    size_t slen = v.v.s->len;
    /* Blanks around the number are allowed here (and nowhere else). */
    size_t from = 0, to = slen;
    while (from < to && s[from] && strchr(" \t\n\r", s[from])) from++;
    while (to > from && s[to - 1] && strchr(" \t\n\r", s[to - 1])) to--;
    double f;
    if (!omg_parse_float(s + from, to - from, &f)) {
        omg_panicf("ValueError", "float_bits(): invalid literal '%.*s'", (int)slen, s);
    }
    int64_t bits;
    memcpy(&bits, &f, sizeof(double));
    return omg_int(bits);
}

/* Whole numbers that wrap round, as registers do. mul_high: the upper 64 bits of the
 * product of both without a sign. */
static inline int64_t omg_add_wrap(int64_t a, int64_t b) { return (int64_t)((uint64_t)a + (uint64_t)b); }
static inline int64_t omg_sub_wrap(int64_t a, int64_t b) { return (int64_t)((uint64_t)a - (uint64_t)b); }
static inline int64_t omg_mul_wrap(int64_t a, int64_t b) { return (int64_t)((uint64_t)a * (uint64_t)b); }
static inline int64_t omg_mul_high(int64_t a, int64_t b) {
#ifdef __SIZEOF_INT128__
    return (int64_t)(uint64_t)(((unsigned __int128)(uint64_t)a * (uint64_t)b) >> 64);
#else
    uint64_t al = (uint32_t)a, ah = (uint64_t)a >> 32, bl = (uint32_t)b, bh = (uint64_t)b >> 32;
    uint64_t low = al * bl, one = ah * bl + (low >> 32), two = al * bh + (uint32_t)one;
    return (int64_t)(ah * bh + (one >> 32) + (two >> 32));
#endif
}
#define OMG_WRAPS(name) \
    static Value omg_builtin_##name(Value a, Value b) { \
        if (a.tag != OMG_INT || b.tag != OMG_INT) omg_panic("TypeError", #name "() expects two integers"); \
        return omg_int(omg_##name(a.v.i, b.v.i)); \
    }
OMG_WRAPS(add_wrap)
OMG_WRAPS(sub_wrap)
OMG_WRAPS(mul_wrap)
OMG_WRAPS(mul_high)

/* bits_to_float(i64) -> f64. */
static Value omg_builtin_bits_to_float(Value v) {
    if (v.tag != OMG_INT) omg_panic("TypeError", "bits_to_float() expects an integer");
    return omg_float_from_bits(v.v.i);
}

/* === panic / raise builtins ============================================== */

static Value omg_builtin_raise(Value v) {
    omg_raise(0, v);
    return omg_none(); /* unreachable */
}
#define omg_builtin_panic omg_builtin_raise

/* Print msg to stderr verbatim (no kind prefix) and exit 1. Used by
 * vm.omg to surface an already-formatted error string at top level
 * without `panic`'s "RuntimeError:" wrapper. */
static Value omg_builtin_exit_with_error(Value v) {
    if (v.tag != OMG_STR) omg_panic("TypeError", "exit_with_error() expects a string");
    fflush(stdout);
    omg_err_line(v.v.s->data, v.v.s->len);
    exit(1);
    return omg_none(); /* unreachable */
}

/* exit(code): exit the current process with the given status code.
 * Used by the OMG-native `omg` driver to propagate child
 * exit codes from subprocess() back up to the shell. */
static Value omg_builtin_exit(Value v) {
    if (v.tag != OMG_INT) omg_panic("TypeError", "exit() expects an integer");
    fflush(stdout);
    fflush(stderr);
    exit((int)v.v.i);
    return omg_none(); /* unreachable */
}

/* === Platform layer =======================================================
 * The operating-system calls the builtins below are written against.
 * Each helper has a POSIX and a Windows body and reports failure through
 * its return value (and errno where that makes sense), never by raising,
 * so the builtins keep one copy of their argument checks and messages.
 *
 * On Windows every path and argument crosses the boundary as UTF-8 on
 * the OMG side and UTF-16 on the system side, files are always opened
 * in binary mode (no "\n" <-> "\r\n" translation, as in the Rust
 * runtime), and paths are returned the way the system spells them.
 */
#ifdef _WIN32
/* UTF-8 -> UTF-16. Caller frees. NULL on invalid input / out of memory. */
static wchar_t *omg_os_wide(const char *s) {
    int n = MultiByteToWideChar(CP_UTF8, 0, s, -1, NULL, 0);
    if (n <= 0) return NULL;
    wchar_t *w = (wchar_t *)malloc((size_t)n * sizeof(wchar_t));
    if (!w) return NULL;
    if (MultiByteToWideChar(CP_UTF8, 0, s, -1, w, n) <= 0) { free(w); return NULL; }
    return w;
}

/* The same for the path of a file or a folder. Windows ends at 260 characters,
 * and for folders at 248, unless a path says that it may be longer:
 * \\?\C:\..., from the root on and with nothing in it that has to be worked out. */
static wchar_t *omg_os_wide_path(const char *s) {
    wchar_t *w = omg_os_wide(s);
    if (!w || ((w[0] == '\\' || w[0] == '/' || (w[0] && w[1] == ':')) && wcslen(w) < 245)) return w;
    DWORD n = GetFullPathNameW(w, 0, NULL, NULL);
    if (n < 248) return w;
    wchar_t *to = (wchar_t *)malloc(((size_t)n + 8) * sizeof(wchar_t));
    if (!to) { free(w); return NULL; }
    GetFullPathNameW(w, n, to + 4, NULL);
    if (to[4] == '\\') {
        if (to[6] == '?' || to[6] == '.') { free(to); return w; }       /* \\?\ or \\.\ already */
        /* Another computer: \\server\folder is \\?\UNC\server\folder. */
        GetFullPathNameW(w, n, to + 6, NULL);
        memcpy(to + 4, L"UNC", 3 * sizeof(wchar_t));
    }
    memcpy(to, L"\\\\?\\", 4 * sizeof(wchar_t));
    free(w);
    return to;
}

/* UTF-16 -> UTF-8. Caller owns the result. NULL on failure. */
static char *omg_os_utf8(const wchar_t *w) {
    int n = WideCharToMultiByte(CP_UTF8, 0, w, -1, NULL, 0, NULL, NULL);
    if (n <= 0) return NULL;
    char *s = (char *)malloc((size_t)n);
    if (!s) return NULL;
    if (WideCharToMultiByte(CP_UTF8, 0, w, -1, s, n, NULL, NULL) <= 0) { free(s); return NULL; }
    return s;
}

/* Attributes, times and size of what is at a path. Of a file that the system
 * keeps for itself, such as C:/pagefile.sys, only the folder tells. 0 when
 * there is nothing, or it may not be known. */
static int omg_attrs_data(const wchar_t *w, WIN32_FILE_ATTRIBUTE_DATA *d) {
    if (GetFileAttributesExW(w, GetFileExInfoStandard, d)) return 1;
    WIN32_FIND_DATAW f;
    HANDLE h = GetLastError() == ERROR_SHARING_VIOLATION ? FindFirstFileW(w, &f) : INVALID_HANDLE_VALUE;
    if (h == INVALID_HANDLE_VALUE) return 0;
    FindClose(h);
    memcpy(d, &f, sizeof *d);           /* it begins with the same */
    return 1;
}

/* Attributes of `path`, or INVALID_FILE_ATTRIBUTES. */
static DWORD omg_os_attrs(const char *path) {
    wchar_t *w = omg_os_wide_path(path);
    if (!w) return INVALID_FILE_ATTRIBUTES;
    DWORD a = GetFileAttributesW(w);
    WIN32_FILE_ATTRIBUTE_DATA d;
    if (a == INVALID_FILE_ATTRIBUTES && GetLastError() == ERROR_SHARING_VIOLATION && omg_attrs_data(w, &d)) a = d.dwFileAttributes;
    free(w);
    return a;
}
#endif

/* The process's working directory as a heap string; "." if unknown. */
static const char *omg_os_getcwd(void) {
#ifdef _WIN32
    DWORD n = GetCurrentDirectoryW(0, NULL);
    if (n > 0) {
        wchar_t *w = (wchar_t *)malloc((size_t)n * sizeof(wchar_t));
        if (w && GetCurrentDirectoryW(n, w) > 0) {
            char *s = omg_os_utf8(w);
            free(w);
            if (s) return s;
        } else {
            free(w);
        }
    }
    return ".";
#else
    char *cwdbuf = (char *)malloc(4096);
    if (cwdbuf && getcwd(cwdbuf, 4096)) return cwdbuf;
    free(cwdbuf);
    return ".";
#endif
}

/* Every call here that takes a path also takes the folder in which the path
 * starts: OMG_HERE, or an open one. With such a folder a link at the path is
 * not followed. On Windows the path is whole in both cases, because its
 * calls know no folder to start from, and any other number than OMG_HERE
 * only says that links are not followed. */
#ifdef _WIN32
#define OMG_HERE 0
#else
#define OMG_HERE AT_FDCWD
#define OMG_NO_FOLLOW(at) ((at) == OMG_HERE ? 0 : AT_SYMLINK_NOFOLLOW)

static int omg_os_openat(int at, const char *path, int how, int allowed) {
    return openat(at, path, how | O_CLOEXEC | (at == OMG_HERE ? 0 : O_NOFOLLOW), (mode_t)allowed);
}
#endif

#ifdef _WIN32
/* Is there a link, or a directory mounted, that must not be followed? */
static int omg_os_link_there(int at, const char *path) {
    if (at == OMG_HERE) return 0;
    DWORD a = omg_os_attrs(path);
    if (a == INVALID_FILE_ATTRIBUTES || !(a & FILE_ATTRIBUTE_REPARSE_POINT)) return 0;
    wchar_t *w = omg_os_wide_path(path);
    WIN32_FIND_DATAW f;
    HANDLE h = w ? FindFirstFileW(w, &f) : INVALID_HANDLE_VALUE;
    free(w);
    if (h == INVALID_HANDLE_VALUE) return 0;
    FindClose(h);
    return f.dwReserved0 == 0xA000000C || f.dwReserved0 == 0xA0000003;
}
#endif

#ifdef _WIN32
/* The errno of the same kind as an error of Windows. */
static int omg_win_errno(DWORD e) {
    static const struct { const char *part; int e; } same[] = {
        { ".NotFound", ENOENT }, { ".Exists", EEXIST }, { ".Denied", EACCES }, { ".WrongKind", ENOTDIR }, { ".Full", ENOSPC },
        { ".Busy", EBUSY }, { ".Limit", EMFILE }, { ".Damaged", EIO }, { ".Unsupported", ENOSYS },
    };
    for (int i = 0; i < (int)(sizeof same / sizeof same[0]); i++) {
        if (strcmp(same[i].part, omg_win_part(e)) == 0) return same[i].e;
    }
    return EINVAL;
}
#endif

/* fopen. `mode` is one of r, w, a, rb, wb, ab, rb+, wb+, and xb and xb+ for
 * a file that must not be there yet; `allowed` the permissions of a file
 * that this makes. */
static FILE *omg_os_fopen(int at, const char *path, const char *mode, int allowed) {
#ifdef _WIN32
    if (omg_os_link_there(at, path)) { errno = mode[0] == 'x' ? EEXIST : ELOOP; return NULL; }
    if (!path[0]) { errno = ENOENT; return NULL; }
    int plus = strchr(mode, '+') != NULL;
    DWORD access = mode[0] == 'a' ? FILE_APPEND_DATA : plus ? GENERIC_READ | GENERIC_WRITE : mode[0] == 'r' ? GENERIC_READ : GENERIC_WRITE;
    DWORD how = mode[0] == 'r' ? OPEN_EXISTING : mode[0] == 'a' ? OPEN_ALWAYS : mode[0] == 'x' ? CREATE_NEW : CREATE_ALWAYS;
    wchar_t *w = omg_os_wide_path(path);
    if (!w) { errno = EINVAL; return NULL; }
    /* Not _wfopen, because others may remove or replace the file meanwhile, and
     * a program that this one starts does not get it. */
    HANDLE h = CreateFileW(w, access, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, how, FILE_ATTRIBUTE_NORMAL, NULL);
    DWORD e = GetLastError(), a = h == INVALID_HANDLE_VALUE ? GetFileAttributesW(w) : 0;
    if (h == INVALID_HANDLE_VALUE && e == ERROR_ACCESS_DENIED && how == CREATE_ALWAYS && a != INVALID_FILE_ATTRIBUTES &&
        !(a & FILE_ATTRIBUTE_DIRECTORY) && (a & (FILE_ATTRIBUTE_HIDDEN | FILE_ATTRIBUTE_SYSTEM))) {
        /* A hidden file cannot be made again, only be emptied. */
        h = CreateFileW(w, access, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, TRUNCATE_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
        e = GetLastError();
    }
    free(w);
    if (h == INVALID_HANDLE_VALUE) { errno = omg_win_errno(e); return NULL; }
    /* Always binary: text mode would rewrite line endings. */
    int fd = _open_osfhandle((intptr_t)h, _O_BINARY | _O_NOINHERIT | (mode[0] == 'a' ? _O_APPEND : 0) | (mode[0] == 'r' && !plus ? _O_RDONLY : 0));
    if (fd < 0) { CloseHandle(h); errno = EMFILE; return NULL; }
    FILE *fp = _wfdopen(fd, mode[0] == 'a' ? L"ab" : mode[0] == 'r' ? (plus ? L"rb+" : L"rb") : plus ? L"wb+" : L"wb");
    if (!fp) _close(fd);
    (void)allowed;
    return fp;
#else
    int how = strchr(mode, '+') ? O_RDWR : mode[0] == 'r' ? O_RDONLY : O_WRONLY;
    if (mode[0] != 'r') how |= O_CREAT | (mode[0] == 'x' ? O_EXCL : mode[0] == 'a' ? O_APPEND : O_TRUNC);
    int fd = omg_os_openat(at, path, how, allowed);
    if (fd < 0) return NULL;
    return fdopen(fd, mode[0] == 'r' ? mode : mode[0] == 'a' ? "ab" : strchr(mode, '+') ? "wb+" : "wb");
#endif
}

static int omg_os_exists(int at, const char *path) {
#ifdef _WIN32
    (void)at;
    return omg_os_attrs(path) != INVALID_FILE_ATTRIBUTES;
#else
    struct stat st;
    return fstatat(at, path, &st, OMG_NO_FOLLOW(at)) == 0;
#endif
}

static int omg_os_is_dir(int at, const char *path) {
#ifdef _WIN32
    DWORD a = omg_os_attrs(path);
    return a != INVALID_FILE_ATTRIBUTES && (a & FILE_ATTRIBUTE_DIRECTORY) != 0 && !omg_os_link_there(at, path);
#else
    struct stat st;
    if (fstatat(at, path, &st, OMG_NO_FOLLOW(at)) != 0) return 0;
    return (st.st_mode & S_IFMT) == S_IFDIR;
#endif
}

#ifdef _WIN32
/* A Windows time as ms since 1970, below zero for one before that. */
static int64_t omg_os_file_ms(FILETIME f) {
    int64_t t = (int64_t)(((uint64_t)f.dwHighDateTime << 32) | (uint64_t)f.dwLowDateTime) - 116444736000000000LL;
    return t >= 0 ? t / 10000 : -((9999 - t) / 10000);
}
#endif

/* Size in bytes and time of the last write (ms since 1970) of `path`.
 * 0 on success; -1 with errno set otherwise. */
static int omg_os_stat(int at, const char *path, int64_t *size, int64_t *mtime_ms) {
#ifdef _WIN32
    (void)at;
    wchar_t *w = omg_os_wide_path(path);
    if (!w) { errno = EINVAL; return -1; }
    WIN32_FILE_ATTRIBUTE_DATA d;
    int ok = omg_attrs_data(w, &d);
    if (!ok) errno = omg_win_errno(GetLastError());
    free(w);
    if (!ok) return -1;
    *size = (int64_t)(((uint64_t)d.nFileSizeHigh << 32) | (uint64_t)d.nFileSizeLow);
    *mtime_ms = omg_os_file_ms(d.ftLastWriteTime);
    return 0;
#else
    struct stat st;
    if (fstatat(at, path, &st, OMG_NO_FOLLOW(at)) != 0) return -1;
    *size = (int64_t)st.st_size;
#ifdef __APPLE__
    *mtime_ms = (int64_t)st.st_mtimespec.tv_sec * 1000 + (int64_t)(st.st_mtimespec.tv_nsec / 1000000);
#else
    *mtime_ms = (int64_t)st.st_mtim.tv_sec * 1000 + (int64_t)(st.st_mtim.tv_nsec / 1000000);
#endif
    return 0;
#endif
}

/* What is at a path, for file_info: 0, or -1 with errno. With `follow`
 * a link is what it leads to. */
typedef struct {
    const char *kind, *special;
    int64_t size, mtime, mode, uid, gid, links;
    int64_t dev, inode, blocks, atime, ctime, rdev, block_size;
} OmgFileInfo;

#ifndef _WIN32
static int64_t omg_os_ms(struct timespec t) {
    return (int64_t)t.tv_sec * 1000 + (int64_t)(t.tv_nsec / 1000000);
}
#endif

#ifdef _WIN32
/* What every way to ask fills in. The one permission of this sort that
 * Windows keeps is the one to write; the others are always there. */
static void omg_os_info_put(OmgFileInfo *out, DWORD attributes, int link, int64_t size) {
    int dir = (attributes & FILE_ATTRIBUTE_DIRECTORY) != 0;
    out->kind = link ? "link" : dir ? "dir" : "file";
    out->size = size;
    out->mode = dir ? 0777 : 0666;
    if (attributes & FILE_ATTRIBUTE_READONLY) out->mode &= 0555;
    out->uid = out->gid = 0;    /* it has no numbers for these */
    out->special = "";
    out->rdev = 0;
    out->block_size = 4096;        /* a page: what Windows writes at once */
}

/* All of it in one call, which Windows has since Windows 11 24H2 and Server
 * 2025: opening a file to look at it takes four times as long. 0 when the
 * longer way has to be taken: on older versions, for links and other things
 * that lead elsewhere, for devices, and when it fails. */
static int omg_os_info_quick(const wchar_t *w, OmgFileInfo *out) {
    typedef struct {            /* FILE_STAT_BASIC_INFORMATION, not in every compiler's headers */
        LARGE_INTEGER id;
        FILETIME made, read, written, changed;
        LARGE_INTEGER room, size;
        ULONG attributes, tag, links, device, traits, reserved;
        LARGE_INTEGER volume;
        unsigned char id128[16];
    } Stat;
    typedef BOOL(WINAPI *Ask)(const wchar_t *, int, void *, ULONG);
    static Ask ask = NULL;
    static int looked = 0;
    if (!looked) {
        ask = (Ask)(void *)GetProcAddress(GetModuleHandleW(L"kernelbase.dll"), "GetFileInformationByName");
        looked = 1;
    }
    Stat s;
    if (!ask || !ask(w, 3 /* FileStatBasicByNameInfo */, &s, sizeof s)) return 0;
    if ((s.attributes & FILE_ATTRIBUTE_REPARSE_POINT) || (s.device != 7 && s.device != 36)) return 0;     /* a disk, or one of memory */
    omg_os_info_put(out, s.attributes, 0, s.size.QuadPart);
    out->mtime = omg_os_file_ms(s.written);
    out->atime = omg_os_file_ms(s.read);
    out->ctime = s.changed.dwLowDateTime || s.changed.dwHighDateTime ? omg_os_file_ms(s.changed) : out->mtime;
    out->links = (int64_t)s.links;
    out->dev = (int64_t)s.volume.LowPart;
    out->inode = s.id.QuadPart;
    out->blocks = s.room.QuadPart / 512;
    return 1;
}
#endif

static int omg_os_info(int from, const char *path, int follow, OmgFileInfo *out) {
#ifdef _WIN32
    (void)from;
    wchar_t *w = omg_os_wide_path(path);
    if (!w) { errno = EINVAL; return -1; }
    if (omg_os_info_quick(w, out)) { free(w); return 0; }
    WIN32_FILE_ATTRIBUTE_DATA d;
    int ok = omg_attrs_data(w, &d), link = 0;
    if (ok && (d.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT)) {
        if (follow) {
            BY_HANDLE_FILE_INFORMATION at;
            HANDLE h = CreateFileW(w, 0, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                                   NULL, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, NULL);
            ok = h != INVALID_HANDLE_VALUE;
            if (ok) {
                ok = GetFileInformationByHandle(h, &at);
                DWORD e = GetLastError();
                CloseHandle(h);
                SetLastError(e);
            }
            if (ok) {
                d.dwFileAttributes = at.dwFileAttributes;
                d.ftLastWriteTime = at.ftLastWriteTime;
                d.ftLastAccessTime = at.ftLastAccessTime;
                d.nFileSizeHigh = at.nFileSizeHigh;
                d.nFileSizeLow = at.nFileSizeLow;
            }
        } else {
            /* A link or a directory mounted here is one; a file that is
             * kept elsewhere until it is needed is not. */
            WIN32_FIND_DATAW f;
            HANDLE h = FindFirstFileW(w, &f);
            if (h != INVALID_HANDLE_VALUE) {
                FindClose(h);
                link = f.dwReserved0 == 0xA000000C || f.dwReserved0 == 0xA0000003;
            }
        }
    }
    DWORD e = GetLastError();
    if (!ok) {
        free(w);
        errno = omg_win_errno(e);
        return -1;
    }
    omg_os_info_put(out, d.dwFileAttributes, link, (int64_t)(((uint64_t)d.nFileSizeHigh << 32) | (uint64_t)d.nFileSizeLow));
    out->mtime = omg_os_file_ms(d.ftLastWriteTime);
    out->atime = omg_os_file_ms(d.ftLastAccessTime);
    /* The rest only an open file tells, which here means: opened to look
     * at it, not to read. Where that is refused, this is what is left. */
    out->links = 1;
    out->dev = out->inode = 0;
    out->blocks = (out->size + 511) / 512;
    out->ctime = out->mtime;
    HANDLE h = CreateFileW(w, 0, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING,
                           FILE_FLAG_BACKUP_SEMANTICS | (follow ? 0 : FILE_FLAG_OPEN_REPARSE_POINT), NULL);
    if (h != INVALID_HANDLE_VALUE) {
        BY_HANDLE_FILE_INFORMATION at;
        FILE_STANDARD_INFO room;
        FILE_BASIC_INFO times;
        if (GetFileInformationByHandle(h, &at)) {
            out->links = (int64_t)at.nNumberOfLinks;
            out->dev = (int64_t)at.dwVolumeSerialNumber;
            out->inode = (int64_t)(((uint64_t)at.nFileIndexHigh << 32) | (uint64_t)at.nFileIndexLow);
        }
        if (GetFileInformationByHandleEx(h, FileStandardInfo, &room, sizeof room)) {
            out->blocks = (int64_t)(room.AllocationSize.QuadPart / 512);
        }
        if (GetFileInformationByHandleEx(h, FileBasicInfo, &times, sizeof times) && times.ChangeTime.QuadPart > 0) {
            FILETIME t = { times.ChangeTime.LowPart, (DWORD)times.ChangeTime.HighPart };
            out->ctime = omg_os_file_ms(t);
        }
        CloseHandle(h);
    }
    free(w);
#else
    struct stat st;
    if (fstatat(from, path, &st, follow ? 0 : AT_SYMLINK_NOFOLLOW) != 0) return -1;
    out->kind = S_ISREG(st.st_mode) ? "file" : S_ISDIR(st.st_mode) ? "dir" : S_ISLNK(st.st_mode) ? "link" : "other";
    out->special = S_ISCHR(st.st_mode) ? "char" : S_ISBLK(st.st_mode) ? "block"
                 : S_ISFIFO(st.st_mode) ? "pipe" : S_ISSOCK(st.st_mode) ? "socket" : "";
    out->size = (int64_t)st.st_size;
#ifdef __APPLE__
    out->mtime = omg_os_ms(st.st_mtimespec);
    out->atime = omg_os_ms(st.st_atimespec);
    out->ctime = omg_os_ms(st.st_ctimespec);
#else
    out->mtime = omg_os_ms(st.st_mtim);
    out->atime = omg_os_ms(st.st_atim);
    out->ctime = omg_os_ms(st.st_ctim);
#endif
    out->mode = (int64_t)(st.st_mode & 07777);
    out->uid = (int64_t)st.st_uid;
    out->gid = (int64_t)st.st_gid;
    out->links = (int64_t)st.st_nlink;
    out->dev = (int64_t)st.st_dev;
    out->inode = (int64_t)st.st_ino;
    out->blocks = (int64_t)st.st_blocks;
    out->rdev = (int64_t)st.st_rdev;
    out->block_size = (int64_t)st.st_blksize;
#endif
    return 0;
}

/* Another handle for a stream of the program itself: 0 input, 1 output,
 * 2 errors, and from 3 on what whoever started it gave it. NULL with errno when it cannot be had, or when it does not go
 * the way that `write` says. */
static FILE *omg_os_own_stream(int which, int write) {
#ifdef _WIN32
    static const DWORD std[3] = { STD_INPUT_HANDLE, STD_OUTPUT_HANDLE, STD_ERROR_HANDLE };
    HANDLE us = GetCurrentProcess(), h = NULL;
    if (which > 2 || !DuplicateHandle(us, GetStdHandle(std[which]), us, &h, 0, FALSE, DUPLICATE_SAME_ACCESS)) {
        errno = ENOENT;             /* nobody gave one with that number */
        return NULL;
    }
    int fd = _open_osfhandle((intptr_t)h, _O_BINARY);
    if (fd < 0) { CloseHandle(h); return NULL; }
    FILE *fp = _fdopen(fd, write ? "wb" : "rb");
    if (!fp) _close(fd);
#else
    int fd = fcntl(which, F_DUPFD_CLOEXEC, 3);
    if (fd < 0) return NULL;                    /* EBADF: nobody gave one with that number */
    FILE *fp = fdopen(fd, write ? "w" : "r");
    if (!fp) { int e = errno; close(fd); errno = e; }
#endif
    return fp;
}

/* Which of the program's own streams a path means, or -1. The first
 * three names are the same on every system, "/dev/fd/" and a number is
 * the descriptor that whoever started this program gave it. The system
 * is not asked for these names: Windows has no such files, and Linux
 * would open the file behind the stream once more, from its start. */
static int omg_own_stream(const char *path) {
    static const char *const names[3] = { "/dev/stdin", "/dev/stdout", "/dev/stderr" };
    for (int i = 0; i < 3; i++) {
        if (strcmp(path, names[i]) == 0) return i;
    }
    if (strncmp(path, "/dev/fd/", 8) != 0) return -1;
    size_t n = strlen(path + 8);
    if (n < 1 || n > 6 || strspn(path + 8, "0123456789") != n) return -1;
    return atoi(path + 8);
}

/* Create one directory. 0 on success or if it is already there. */
static int omg_os_mkdir(int at, const char *path) {
#ifdef _WIN32
    wchar_t *w = omg_os_wide_path(path);
    if (!w) { errno = EINVAL; return -1; }
    int rc = _wmkdir(w);
    free(w);
#else
    int rc = mkdirat(at, path, 0777);
#endif
    if (rc == 0) return 0;
    /* Whatever errno says: for "C:" or "/" as the first part of a longer
     * path it need not be EEXIST. */
    int saved = errno;
    if (omg_os_is_dir(at, path)) return 0;
#ifndef _WIN32
    /* Who gave up its rights on macOS hears that the name is taken, and may
     * not look by what. */
    struct stat st;
    if (saved == EEXIST && fstatat(at, path, &st, 0) != 0 && errno == EPERM) saved = EPERM;
#endif
    errno = saved;
    return -1;
}

/* An open file is read and written here past the buffer of its FILE: what a
 * program writes is there for everybody at once, and what others wrote for
 * it. The buffer is never used, so there is nothing in it to flush. */
static int omg_os_seek(FILE *fp, int64_t off) {
#ifdef _WIN32
    return _lseeki64(_fileno(fp), off, SEEK_SET) < 0 ? -1 : 0;
#else
    return lseek(fileno(fp), (off_t)off, SEEK_SET) < 0 ? -1 : 0;
#endif
}

static int64_t omg_os_tell(FILE *fp) {
#ifdef _WIN32
    return (int64_t)_lseeki64(_fileno(fp), 0, SEEK_CUR);
#else
    return (int64_t)lseek(fileno(fp), 0, SEEK_CUR);
#endif
}

/* How many bytes there are from where the handle stands to the end, as far as
 * the system says it before they are read: 0 for a pipe and for files of /proc. */
static int64_t omg_os_left(FILE *fp) {
    int64_t size = 0;
#ifdef _WIN32
    LARGE_INTEGER whole;
    if (GetFileSizeEx((HANDLE)_get_osfhandle(_fileno(fp)), &whole)) size = whole.QuadPart;
#else
    struct stat st;
    if (fstat(fileno(fp), &st) == 0 && S_ISREG(st.st_mode)) size = (int64_t)st.st_size;
#endif
    if (size <= 0) return 0;
    int64_t at = omg_os_tell(fp);
    return at < 0 || at > size ? 0 : size - at;
}

/* At most n bytes, as the system has them: 0 at the end, -1 for an error. */
static int64_t omg_os_read(FILE *fp, void *p, size_t n) {
    if (n > 1073741824) n = 1073741824;
#ifdef _WIN32
    /* Not _read(): once at the end of a file, some versions of it say "the
     * end" for ever, also when the file has grown. */
    DWORD got = 0;
    if (ReadFile((HANDLE)_get_osfhandle(_fileno(fp)), p, (DWORD)n, &got, NULL)) return got;
    DWORD why = GetLastError();
    if (why == ERROR_BROKEN_PIPE || why == ERROR_HANDLE_EOF) return 0;
    errno = why == ERROR_ACCESS_DENIED || why == ERROR_INVALID_HANDLE ? EBADF : EIO;
    return -1;
#else
    ssize_t got;
    do { got = read(fileno(fp), p, n); } while (got < 0 && errno == EINTR);
    return got;
#endif
}

/* All n bytes. 0, or the reason why not. */
static int omg_os_write_all(FILE *fp, const void *p, size_t n) {
    const char *at = (const char *)p;
    while (n > 0) {
        size_t step = n > 1073741824 ? 1073741824 : n;
#ifdef _WIN32
        int put = _write(_fileno(fp), at, (unsigned int)step);
        if (put == 0) { errno = ENOSPC; put = -1; }
#else
        ssize_t put = write(fileno(fp), at, step);
        if (put < 0 && errno == EINTR) continue;
#endif
        if (put < 0) return errno ? errno : EIO;
        at += put;
        n -= (size_t)put;
    }
    return 0;
}

/* Microseconds since the UNIX epoch; 0 if the clock cannot be read. */
static int64_t omg_os_time_us(void) {
#ifdef _WIN32
    /* The precise time came with Windows 8. On an older one it moves in
     * steps of up to 16 ms. */
    typedef VOID (WINAPI *Precise)(LPFILETIME);
    static Precise precise = NULL;
    static int looked = 0;
    FILETIME ft;
    if (!looked) {
        looked = 1;
        precise = (Precise)(void *)GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "GetSystemTimePreciseAsFileTime");
    }
    if (precise) precise(&ft);
    else GetSystemTimeAsFileTime(&ft);
    uint64_t t = ((uint64_t)ft.dwHighDateTime << 32) | (uint64_t)ft.dwLowDateTime;
    /* FILETIME counts 100 ns ticks from 1601-01-01. */
    return (int64_t)((t - 116444736000000000ULL) / 10ULL);
#else
    struct timespec ts;
    if (clock_gettime(CLOCK_REALTIME, &ts) != 0) return 0;
    return (int64_t)ts.tv_sec * 1000000 + (int64_t)(ts.tv_nsec / 1000);
#endif
}

static int64_t omg_os_time_ms(void) {
    return omg_os_time_us() / 1000;
}

#ifdef _WIN32
static HANDLE omg_nap_timer = NULL;     /* INVALID_HANDLE_VALUE where there is none of this kind */
static int omg_ticks_asked = 0;         /* was Windows asked for short ticks? */

/* Sleep for some milliseconds. Sleep() counts in ticks, which are 15.6 ms
 * long, so a short time takes a timer of high resolution, which Windows has
 * since version 1803 of Windows 10. */
static void omg_short_sleep(DWORD ms) {
    if (ms > 0 && ms < 1000 && !omg_nap_timer) {
        typedef HANDLE(WINAPI *Make)(void *, const wchar_t *, DWORD, DWORD);
        Make make = (Make)(void *)GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "CreateWaitableTimerExW");
        /* CREATE_WAITABLE_TIMER_HIGH_RESOLUTION, TIMER_ALL_ACCESS */
        if (make) omg_nap_timer = make(NULL, NULL, 2, 0x1F0003);
        if (!omg_nap_timer) omg_nap_timer = INVALID_HANDLE_VALUE;
    }
    if (ms == 0 || ms >= 1000 || omg_nap_timer == INVALID_HANDLE_VALUE) { Sleep(ms); return; }
    LARGE_INTEGER rate, now, due;
    QueryPerformanceFrequency(&rate);
    QueryPerformanceCounter(&now);
    /* It may be a moment too early. */
    int64_t until = now.QuadPart + (int64_t)ms * rate.QuadPart / 1000;
    while (now.QuadPart < until) {
        due.QuadPart = -((until - now.QuadPart) * 10000000 / rate.QuadPart + 1);        /* from now on, in 100 ns */
        SetWaitableTimer(omg_nap_timer, &due, 0, NULL, NULL, FALSE);
        WaitForSingleObject(omg_nap_timer, INFINITE);
        QueryPerformanceCounter(&now);
    }
}

/* The calls that wait for sockets count in ticks as well, but these can be
 * made 1 ms long, until the program ends. */
static void omg_short_ticks(int64_t wait) {
    if (wait <= 0 || wait >= 50 || omg_ticks_asked) return;
    omg_ticks_asked = 1;
    HMODULE winmm = LoadLibraryW(L"winmm.dll");
    typedef UINT(WINAPI *Begin)(UINT);
    Begin begin = winmm ? (Begin)(void *)GetProcAddress(winmm, "timeBeginPeriod") : NULL;
    if (begin) begin(1);
}
#endif

static void omg_os_sleep_ms(int64_t n) {
#ifdef _WIN32
    while (n > 0) {
        DWORD step = n > 0x7fffffff ? 0x7fffffff : (DWORD)n;
        omg_short_sleep(step);
        n -= step;
    }
#else
    struct timespec ts;
    ts.tv_sec = (time_t)(n / 1000);
    ts.tv_nsec = (long)((n % 1000) * 1000000);
    while (nanosleep(&ts, &ts) != 0 && errno == EINTR) {}      /* a signal came; the rest */
#endif
}

/* getpid(): return the process ID. Used by the OMG-native driver to
 * generate unique tempfile paths (e.g. /tmp/omg-<pid>.omgb) without
 * needing a mktemp builtin. */
static Value omg_builtin_getpid(void) {
#ifdef _WIN32
    return omg_int((int64_t)GetCurrentProcessId());
#else
    return omg_int((int64_t)getpid());
#endif
}

#if defined(_WIN32)
/* Where the link at w leads to in the end, into w, which holds 32768 units.
 * Nothing happens to the path of anything but a link. winget starts a
 * program through a link in a folder of its own, and what belongs to the
 * program lies beside the program. */
static void omg_link_end(wchar_t *w) {
    static wchar_t far_end[32768];
    DWORD a = GetFileAttributesW(w);
    if (a == INVALID_FILE_ATTRIBUTES || !(a & FILE_ATTRIBUTE_REPARSE_POINT)) return;
    HANDLE h = CreateFileW(w, 0, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, 0, NULL);
    if (h == INVALID_HANDLE_VALUE) return;
    DWORD n = GetFinalPathNameByHandleW(h, far_end, 32768, 0);
    CloseHandle(h);
    if (n <= 8 || n >= 32768) return;
    /* It says \\?\C:\... and \\?\UNC\server\...: people write neither. */
    wchar_t *from = far_end + 4;
    if (from[1] != L':') {
        from = far_end + 6;
        from[0] = L'\\';
    }
    memmove(w, from, (wcslen(from) + 1) * sizeof(wchar_t));
}
#endif

/* executable_path(): absolute path of the currently running binary, so
 * the toolchain can locate sibling files (omg_rt.h) regardless of how
 * it was invoked. Returns `false` on platforms where we don't have a
 * way to look this up — callers fall back to dirname(args[0]).
 *
 * Linux reads /proc/self/exe; macOS asks dyld (_NSGetExecutablePath);
 * Windows asks the loader (GetModuleFileNameW).
 * BSDs vary and aren't implemented: the fallback path keeps the
 * toolchain working there when invoked via an absolute or relative
 * path. */
static Value omg_builtin_executable_path(void) {
#if defined(_WIN32)
    wchar_t wbuf[32768];
    DWORD n = GetModuleFileNameW(NULL, wbuf, (DWORD)(sizeof(wbuf) / sizeof(wbuf[0])));
    if (n == 0 || n >= sizeof(wbuf) / sizeof(wbuf[0])) return omg_bool(0);
    omg_link_end(wbuf);
    char *out = omg_os_utf8(wbuf);
    if (!out) return omg_bool(0);
    return omg_str_take(out, strlen(out));
#elif defined(__linux__)
    char buf[4096];
    ssize_t n = readlink("/proc/self/exe", buf, sizeof(buf) - 1);
    if (n < 0) return omg_bool(0);
    return omg_str_n(buf, (size_t)n);
#elif defined(__APPLE__)
    char buf[4096];
    uint32_t size = (uint32_t)sizeof(buf);
    if (_NSGetExecutablePath(buf, &size) != 0) return omg_bool(0);
    /* Resolve symlinks and `..` so dirname() of the result is the real
     * directory holding omg_rt.h. Fall back to the raw path. */
    char resolved[4096];
    const char *src = realpath(buf, resolved) ? resolved : buf;
    return omg_str_n(src, strlen(src));
#else
    return omg_bool(0);
#endif
}

#ifdef _WIN32
static int omg_con_typed(void);
static int omg_con_line_byte(void);
#endif

/* What was read of the standard input and is unread still. */
static struct { char *p; size_t at, end, cap; int64_t times; } omg_in;

/* Read some more of it: 0 at the end. On macOS a program that was stopped while
 * it waited for the terminal finds its read broken off when it goes on:
 * that is no end of the input. */
static int omg_in_more(void) {
    omg_in.times++;
    if (omg_in.at > 0) {
        memmove(omg_in.p, omg_in.p + omg_in.at, omg_in.end - omg_in.at);
        omg_in.end -= omg_in.at;
        omg_in.at = 0;
    }
    if (omg_in.cap - omg_in.end < 32768) {
        omg_in.cap = omg_in.cap * 2 + 65536;
        omg_in.p = (char *)realloc(omg_in.p, omg_in.cap);
        if (!omg_in.p) omg_no_memory();
    }
#ifdef _WIN32
    if (omg_con_typed()) {
        int b = omg_con_line_byte();
        if (b != EOF) omg_in.p[omg_in.end++] = (char)b;
        return b != EOF;
    }
#endif
    for (;;) {
#ifdef _WIN32
        int got = _read(0, omg_in.p + omg_in.end, (unsigned)(omg_in.cap - omg_in.end));
#else
        ssize_t got = read(0, omg_in.p + omg_in.end, omg_in.cap - omg_in.end);
#endif
        if (got > 0) omg_in.end += (size_t)got;
        if (got >= 0 || errno != EINTR) return got > 0;
    }
}

/* The next byte of stdin, or EOF. */
static int omg_stdin_byte(void) {
    if (omg_in.at == omg_in.end && !omg_in_more()) return EOF;
    return (unsigned char)omg_in.p[omg_in.at++];
}

#ifdef OMG_COROUTINES
static void omg_in_wait(void);
#endif

/* stdin_readline(): read one line from stdin (no trailing newline).
 * Returns `false` on EOF (same convention as read_file). Used by the
 * OMG-native REPL. A line is taken out of the buffer when all of it is there, so
 * nothing is lost if a task is told to end while it waits for the rest. */
static Value omg_builtin_stdin_readline(void) {
    size_t looked = 0, n, over;
    int64_t times = omg_in.times;
    for (;;) {
        char *from = omg_in.p + omg_in.at;
        n = omg_in.end - omg_in.at;
        char *end = n > looked ? (char *)memchr(from + looked, '\n', n - looked) : NULL;
        over = end != NULL;
        if (end) { n = (size_t)(end - from); break; }
        looked = n;
#ifdef OMG_COROUTINES
        omg_in_wait();
        if (omg_in.times != times) {            /* somebody else has read meanwhile */
            times = omg_in.times;
            looked = 0;
            continue;
        }
#endif
        if (!omg_in_more()) break;
        times = omg_in.times;
    }
    if (n == 0 && !over) return omg_bool(0);
    /* Strip trailing \r if present (Windows line endings). */
    size_t len = n > 0 && omg_in.p[omg_in.at + n - 1] == '\r' ? n - 1 : n;
    Value line = omg_str_n(omg_in.p + omg_in.at, len);
    omg_in.at += n + over;
    return line;
}

/* === Values as bytes ===================================================
 *
 * value_to_bytes and bytes_to_value. The format is described in
 * src/runtime/x64/builtins.omg; it is the same on every back end. */
#define OMG_PK_DEPTH 1000
enum { OMG_PK_OK, OMG_PK_PROC, OMG_PK_DEEP };

typedef struct { unsigned char *p; size_t len, cap; } OmgPacked;

static unsigned char *omg_pk_room(OmgPacked *b, size_t n) {
    if (b->len + n > b->cap) {
        while (b->len + n > b->cap) b->cap = b->cap ? b->cap * 2 : 64;
        b->p = (unsigned char *)realloc(b->p, b->cap);
        if (!b->p) omg_no_memory();
    }
    return b->p + b->len;
}

static void omg_pk_byte(OmgPacked *b, int c) { *omg_pk_room(b, 1) = (unsigned char)c; b->len++; }

static void omg_pk_num(OmgPacked *b, uint64_t u) {
    unsigned char *p = omg_pk_room(b, 10);
    for (; u > 127; u >>= 7) { *p++ = (unsigned char)(u | 128); b->len++; }
    *p = (unsigned char)u;
    b->len++;
}

static void omg_pk_text(OmgPacked *b, const void *p, size_t n) {
    omg_pk_num(b, n);
    if (n) memcpy(omg_pk_room(b, n), p, n);
    b->len += n;
}

static int omg_pk_put(OmgPacked *b, Value v, const OmgList *known, int depth) {
    switch (v.tag) {
        case OMG_NONE: omg_pk_byte(b, 0); return OMG_PK_OK;
        case OMG_BOOL: omg_pk_byte(b, v.v.b ? 2 : 1); return OMG_PK_OK;
        case OMG_INT:
            omg_pk_byte(b, 3);
            omg_pk_num(b, v.v.i < 0 ? ((uint64_t)(-1 - v.v.i) << 1) | 1 : (uint64_t)v.v.i << 1);
            return OMG_PK_OK;
        case OMG_FLOAT: {
            uint64_t bits;
            memcpy(&bits, &v.v.f, 8);
            if (v.v.f != v.v.f) bits = UINT64_C(0x7ff8000000000000);
            omg_pk_byte(b, 4);
            unsigned char *p = omg_pk_room(b, 8);
            for (int i = 0; i < 8; i++) p[i] = (unsigned char)(bits >> (8 * i));
            b->len += 8;
            return OMG_PK_OK;
        }
        case OMG_STR:
            omg_pk_byte(b, 5);
            omg_pk_text(b, v.v.s->data, v.v.s->len);
            return OMG_PK_OK;
        case OMG_BYTES:
            omg_pk_byte(b, 7);
            omg_pk_text(b, v.v.y->data, (size_t)v.v.y->len);
            return OMG_PK_OK;
        case OMG_LIST:
            if (depth == OMG_PK_DEPTH) return OMG_PK_DEEP;
            omg_pk_byte(b, 6);
            omg_pk_num(b, (uint64_t)v.v.l->len);
            for (int i = 0; i < v.v.l->len; i++) {
                int r = omg_pk_put(b, v.v.l->items[i], known, depth + 1);
                if (r) return r;
            }
            return OMG_PK_OK;
        case OMG_DICT:
            for (int i = 0; known && i < known->len; i++) {
                if (known->items[i].v.d == v.v.d) {
                    omg_pk_byte(b, 10);
                    omg_pk_num(b, (uint64_t)i);
                    return OMG_PK_OK;
                }
            }
            if (depth == OMG_PK_DEPTH) return OMG_PK_DEEP;
            omg_pk_byte(b, v.v.d->frozen ? 9 : 8);
            omg_pk_num(b, (uint64_t)v.v.d->len);
            for (int i = 0; i < v.v.d->used; i++) {
                OmgDictEntry *e = &v.v.d->entries[i];
                if (!e->key) continue;
                omg_pk_text(b, e->key, e->klen);
                int r = omg_pk_put(b, e->val, known, depth + 1);
                if (r) return r;
            }
            return OMG_PK_OK;
        default: return OMG_PK_PROC;
    }
}

/* The list of dicts that both sides have. */
static const OmgList *omg_pk_known(Value v) {
    if (v.tag != OMG_LIST) omg_panic("TypeError", "the second argument is a list of classes");
    for (int i = 0; i < v.v.l->len; i++) {
        if (v.v.l->items[i].tag != OMG_DICT) omg_panic("TypeError", "the second argument is a list of classes");
    }
    return v.v.l;
}

static Value omg_pk_make(Value v, const OmgList *known) {
    OmgPacked b = { NULL, 0, 0 };
    int r = omg_pk_put(&b, v, known, 0);
    if (r == OMG_PK_OK && b.len > INT32_MAX) {
        free(b.p);
        omg_panic("ValueError", "value_to_bytes: more than 2 GB");
    }
    if (r != OMG_PK_OK) {
        free(b.p);
        if (r == OMG_PK_DEEP) {
            omg_panic("ValueError", "value_to_bytes: more than 1000 lists and dicts in each other, or one that contains itself");
        }
        omg_panic("TypeError", "value_to_bytes: a proc cannot be bytes, nor a class or an object of one that is not among the second argument");
    }
    Value out;
    out.tag = OMG_BYTES;
    out.v.y = omg_bytes_alloc(0);
    out.v.y->data = b.p;
    out.v.y->len = omg_room((int64_t)b.len);
    out.v.y->cap = b.cap > INT32_MAX ? INT32_MAX : (int)b.cap;
    omg_block(0, (size_t)out.v.y->cap);
    return out;
}

static Value omg_builtin_value_to_bytes(Value v) { return omg_pk_make(v, NULL); }
static Value omg_builtin_value_to_bytes2(Value v, Value known) { return omg_pk_make(v, omg_pk_known(known)); }

typedef struct { const unsigned char *p, *end; const OmgList *known; int broken; } OmgUnpack;

/* A number; what is broken gives 0 and says so. */
static uint64_t omg_pk_get_num(OmgUnpack *u) {
    uint64_t n = 0;
    for (int shift = 0; shift < 64 && u->p < u->end; shift += 7) {
        unsigned char c = *u->p++;
        if (shift == 63 && c > 1) break;
        n |= (uint64_t)(c & 127) << shift;
        if (c < 128) return n;
    }
    u->broken = 1;
    return 0;
}

/* A length: no more than there are bytes left, since each item has one. */
static size_t omg_pk_get_len(OmgUnpack *u) {
    uint64_t n = omg_pk_get_num(u);
    if (n > (uint64_t)(u->end - u->p)) { u->broken = 1; return 0; }
    return (size_t)n;
}

static Value omg_pk_get(OmgUnpack *u, int depth) {
    int what = u->p < u->end ? *u->p++ : 255;
    Value out;
    size_t n;
    switch (what) {
        case 0: return omg_none();
        case 1: case 2: return omg_bool(what - 1);
        case 3: {
            uint64_t z = omg_pk_get_num(u);
            return omg_int(z & 1 ? -1 - (int64_t)(z >> 1) : (int64_t)(z >> 1));
        }
        case 4: {
            if (u->end - u->p < 8) break;
            uint64_t bits = 0;
            double f;
            for (int i = 0; i < 8; i++) bits |= (uint64_t)*u->p++ << (8 * i);
            memcpy(&f, &bits, 8);
            return omg_float(f);
        }
        case 5:
            n = omg_pk_get_len(u);
            out = omg_str_n((const char *)u->p, n);
            u->p += n;
            return out;
        case 7:
            n = omg_pk_get_len(u);
            out.tag = OMG_BYTES;
            out.v.y = omg_bytes_alloc((int64_t)n);
            if (n) memcpy(out.v.y->data, u->p, n);
            out.v.y->len = (int)n;
            u->p += n;
            return out;
        case 10: {
            uint64_t i = omg_pk_get_num(u);
            if (!u->known || i >= (uint64_t)u->known->len) break;
            out = u->known->items[i];
            omg_inc(out);
            return out;
        }
        case 6:
            if (depth == OMG_PK_DEPTH) break;
            n = omg_pk_get_len(u);
            /* Not all of the room at once: the length is only what it says. */
            out.tag = OMG_LIST;
            out.v.l = omg_list_alloc((int)(n < 4096 ? n : 4096));
            while (n-- > 0 && !u->broken) omg_list_push(out.v.l, omg_pk_get(u, depth + 1));
            return out;
        case 8: case 9:
            if (depth == OMG_PK_DEPTH) break;
            n = omg_pk_get_len(u);
            out.tag = OMG_DICT;
            out.v.d = omg_dict_alloc();
            while (n-- > 0 && !u->broken) {
                size_t size = omg_pk_get_len(u);
                const char *key = (const char *)u->p;
                u->p += size;
                omg_dict_set_n(out.v.d, key, size, omg_pk_get(u, depth + 1));
            }
            if (out.v.d->types & OMG_TYPED && !u->broken) {
                Value found;
                OmgDict *c = omg_dict_in(out.v.d, "__class__");
                if (c && omg_types_bad(out.v.d, c, &found)) u->broken = 1;
            }
            out.v.d->frozen = what == 9;
            return out;
    }
    u->broken = 1;
    return omg_none();
}

static Value omg_pk_read(Value v, const OmgList *known) {
    Value held = v;
    if (v.tag == OMG_LIST) held = omg_builtin_to_bytes(v);     /* a plain list of bytes does as well */
    else if (v.tag != OMG_BYTES) omg_panic("TypeError", "bytes_to_value() expects a byte list");
    OmgUnpack u = { held.v.y->data, held.v.y->data + held.v.y->len, known, 0 };
    omg_types_later = 1;
    Value out = omg_pk_get(&u, 0);
    omg_types_later = 0;
    if (u.p != u.end) u.broken = 1;
    if (v.tag == OMG_LIST) omg_dec(held);
    if (u.broken) {
        omg_dec(out);
        omg_panic("ValueError", "bytes_to_value: these are not the bytes of a value");
    }
    return out;
}

static Value omg_builtin_bytes_to_value(Value v) { return omg_pk_read(v, NULL); }
static Value omg_builtin_bytes_to_value2(Value v, Value known) { return omg_pk_read(v, omg_pk_known(known)); }

/* stdin_read(): slurp all of stdin to EOF as a UTF-8 string. The
 * pipe-friendly counterpart to read_file() — `cat input | tool` works
 * once the tool calls stdin_read(). Returns the empty string when stdin
 * is already at EOF (no input piped in). */
static Value omg_builtin_stdin_read(void) {
    size_t cap = 4096, len = 0;
    char *buf = (char *)malloc(cap);
    if (!buf) omg_no_memory();
    int c;
    while ((c = omg_stdin_byte()) != EOF) {
        if (len + 1 >= cap) {
            cap *= 2;
            char *nb = (char *)realloc(buf, cap);
            if (!nb) { free(buf); omg_no_memory(); }
            buf = nb;
        }
        buf[len++] = (char)c;
    }
    buf[len] = 0;
    return omg_str_take(buf, len);
}

/* stdin_read_bytes(): slurp all of stdin to EOF as a list of byte
 * values (0-255). Pipe-friendly counterpart to file_open(path, "rb") +
 * file_read(). Empty list on no input. */
static Value omg_builtin_stdin_read_bytes(void) {
    Value v;
    v.tag = OMG_BYTES;
    v.v.y = omg_bytes_alloc(0);
    int c;
    while ((c = omg_stdin_byte()) != EOF) {
        omg_bytes_push(v.v.y, (unsigned char)c);
    }
    return v;
}

/* print(s): like emit, but no trailing newline. Used for REPL prompts. */
static Value omg_builtin_print(Value v) {
    if (v.tag != OMG_STR) omg_panic("TypeError", "print() expects a string (emit writes any value)");
    if (v.v.s->len > 0) fwrite(v.v.s->data, 1, v.v.s->len, stdout);
    if (fflush(stdout) != 0 || ferror(stdout)) omg_out_failed();
    return omg_none();
}

/* === Real-time terminal I/O ============================================
 * time_ms / sleep_ms / stdin_set_raw / stdin_read_key form the platform
 * primitives needed by interactive terminal programs (see
 * examples/games/snake.omg). They mirror the Rust runtime's builtins of the
 * same names.
 */

/* time_ms(): milliseconds since the UNIX epoch. It jumps when somebody
 * sets the clock. */
static Value omg_builtin_time_ms(void) {
    return omg_int(omg_os_time_ms());
}

/* time_zone(): where this machine is, as the variable TZ would say it: a name
 * (Europe/Berlin), a rule (CET-1CEST,M3.5.0,M10.5.0/3), or a colon and the
 * file that has it. */
#ifdef _WIN32
/* A clock that is so many minutes behind UTC: "<+0530>-5:30". */
static int omg_zone_clock(char *to, size_t room, long behind) {
    long far_ = behind < 0 ? -behind : behind;
    int n = snprintf(to, room, far_ % 60 ? "<%c%02ld%02ld>" : "<%c%02ld>", behind > 0 ? '-' : '+', far_ / 60, far_ % 60);
    return n + snprintf(to + n, room - n, far_ % 60 ? "%s%ld:%02ld" : "%s%ld", behind < 0 ? "-" : "", far_ / 60, far_ % 60);
}

/* When it begins: ",M3.5.0/2", the last Sunday of March at two. */
static int omg_zone_day(char *to, size_t room, const SYSTEMTIME *t) {
    /* With a year it is one date. 23:59:59.999 is how some say midnight. */
    int which = t->wYear ? (t->wDay - 1) / 7 + 1 : t->wDay;
    int sec = t->wHour * 3600 + t->wMinute * 60 + t->wSecond + (t->wMilliseconds + 500) / 1000;
    int n = snprintf(to, room, ",M%d.%d.%d/%d", t->wMonth, which, t->wDayOfWeek, sec / 3600);
    if (sec % 3600) n += snprintf(to + n, room - n, ":%02d", sec / 60 % 60);
    if (sec % 60) n += snprintf(to + n, room - n, ":%02d", sec % 60);
    return n;
}
#endif

static Value omg_builtin_time_zone(void) {
#ifdef _WIN32
    TIME_ZONE_INFORMATION z;
    char out[256];
    int n = 0, changes;
    if (GetTimeZoneInformation(&z) == TIME_ZONE_ID_INVALID) return omg_str("UTC0");
    changes = z.StandardDate.wMonth && z.DaylightDate.wMonth;
    if (z.Bias + z.StandardBias == 0 && !changes) return omg_str("UTC0");
    n = omg_zone_clock(out, sizeof out, z.Bias + z.StandardBias);
    if (changes) {
        n += omg_zone_clock(out + n, sizeof out - n, z.Bias + z.DaylightBias);
        n += omg_zone_day(out + n, sizeof out - n, &z.DaylightDate);
        n += omg_zone_day(out + n, sizeof out - n, &z.StandardDate);
    }
    return omg_str_n(out, (size_t)n);
#else
    return omg_str(":/etc/localtime");
#endif
}

/* time_set(ms): set the clock of the machine, for time_ms and everybody
 * else. The system lets only an administrator do that. */
static Value omg_builtin_time_set(Value ms_v) {
    if (ms_v.tag != OMG_INT) omg_panic("TypeError", "time_set() expects milliseconds since 1970");
    int64_t ms = ms_v.v.i;
    if (ms < 0 || ms > 253402300799999LL) {
        omg_panic("ValueError", "time_set: the time is from 1970 to the end of 9999");
    }
#ifdef _WIN32
    uint64_t t = (uint64_t)(ms * 10000 + 116444736000000000LL);
    FILETIME ft;
    SYSTEMTIME st;
    ft.dwLowDateTime = (DWORD)t;
    ft.dwHighDateTime = (DWORD)(t >> 32);
    if (!FileTimeToSystemTime(&ft, &st) || !SetSystemTime(&st)) {
        omg_fail_win("SystemError", GetLastError(), "time_set");
    }
#else
    struct timespec ts;
    ts.tv_sec = (time_t)(ms / 1000);
    ts.tv_nsec = (long)(ms % 1000 * 1000000);
    if (clock_settime(CLOCK_REALTIME, &ts) != 0) {
        omg_fail("SystemError", errno, "time_set");
    }
#endif
    return omg_none();
}

/* clock_ms(): milliseconds on a clock that nobody sets, from a moment that
 * means nothing. */
static Value omg_builtin_clock_ms(void) {
    return omg_int(omg_ticks());
}

/* time_us() and clock_us(): the same two in microseconds. */
static Value omg_builtin_time_us(void) {
    return omg_int(omg_os_time_us());
}

static Value omg_builtin_clock_us(void) {
#ifdef _WIN32
    LARGE_INTEGER rate, now;
    QueryPerformanceFrequency(&rate);
    QueryPerformanceCounter(&now);
    return omg_int((int64_t)(now.QuadPart / rate.QuadPart * 1000000 + now.QuadPart % rate.QuadPart * 1000000 / rate.QuadPart));
#else
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return omg_int((int64_t)ts.tv_sec * 1000000 + ts.tv_nsec / 1000);
#endif
}

/* clock_adjust(changes): how the system steers its clock, for a program that
 * keeps the time (adjtimex(2)). An empty dict only asks, which everybody
 * may. Only Linux has this. */
static Value omg_builtin_clock_adjust(Value changes) {
    if (changes.tag != OMG_DICT) omg_panic("TypeError", "clock_adjust() expects a dict");
#ifdef __linux__
    struct timex t;
    int wrong = 0, twice = 0;
    memset(&t, 0, sizeof(t));
    for (int i = 0; i < changes.v.d->used; i++) {
        const OmgDictEntry *e = &changes.v.d->entries[i];
        if (!e->key) continue;
        int64_t v = e->val.v.i;
        if (e->val.tag != OMG_INT) omg_panic("TypeError", "clock_adjust: what it changes are ints");
        if (strcmp(e->key, "offset") == 0) { t.modes |= ADJ_OFFSET | ADJ_MICRO; t.offset = (long)v; }
        else if (strcmp(e->key, "freq") == 0) { t.modes |= ADJ_FREQUENCY; t.freq = (long)v; }
        else if (strcmp(e->key, "maxerror") == 0) { t.modes |= ADJ_MAXERROR; t.maxerror = (long)v; }
        else if (strcmp(e->key, "esterror") == 0) { t.modes |= ADJ_ESTERROR; t.esterror = (long)v; }
        else if (strcmp(e->key, "status") == 0) { t.modes |= ADJ_STATUS; t.status = (int)v; }
        else if (strcmp(e->key, "constant") == 0) { t.modes |= ADJ_TIMECONST; t.constant = (long)v; twice++; }
        else if (strcmp(e->key, "tai") == 0) { t.modes |= ADJ_TAI; t.constant = (long)v; twice++; }
        else if (strcmp(e->key, "tick") == 0) { t.modes |= ADJ_TICK; t.tick = (long)v; }
        else if (strcmp(e->key, "jump") == 0) {
            t.modes |= ADJ_SETOFFSET;
            t.time.tv_sec = (time_t)(v / 1000000);
            t.time.tv_usec = (suseconds_t)(v % 1000000);
            if (t.time.tv_usec < 0) { t.time.tv_usec += 1000000; t.time.tv_sec--; }
        } else wrong = 1;
    }
    if (wrong) omg_panic("ValueError", "clock_adjust: it changes offset, freq, maxerror, esterror, status, constant, tai, tick and jump");
    if (twice > 1) omg_panic("ValueError", "clock_adjust: constant and tai cannot change in one call");
    int state = adjtimex(&t);
    if (state < 0) omg_fail("SystemError", errno, "clock_adjust");
    struct timespec steady;
    clock_gettime(CLOCK_MONOTONIC_RAW, &steady);
    int64_t raw = (int64_t)steady.tv_sec * 1000000 + steady.tv_nsec / 1000;
    int64_t unit = t.status & STA_NANO ? 1000 : 1;
    Value out;
    out.tag = OMG_DICT;
    out.v.d = omg_dict_alloc();
    omg_dict_set(out.v.d, "state", omg_int(state));
    omg_dict_set(out.v.d, "offset", omg_int(t.offset / unit));
    omg_dict_set(out.v.d, "freq", omg_int(t.freq));
    omg_dict_set(out.v.d, "maxerror", omg_int(t.maxerror));
    omg_dict_set(out.v.d, "esterror", omg_int(t.esterror));
    omg_dict_set(out.v.d, "status", omg_int(t.status));
    omg_dict_set(out.v.d, "constant", omg_int(t.constant));
    omg_dict_set(out.v.d, "tai", omg_int(t.tai));
    omg_dict_set(out.v.d, "tick", omg_int(t.tick));
    omg_dict_set(out.v.d, "time", omg_int((int64_t)t.time.tv_sec * 1000000 + (int64_t)t.time.tv_usec / unit));
    omg_dict_set(out.v.d, "raw", omg_int(raw));
    return out;
#else
    static const char *const known[] = { "offset", "freq", "maxerror", "esterror", "status", "constant", "tai", "tick", "jump" };
    for (int i = 0; i < changes.v.d->used; i++) {
        const OmgDictEntry *e = &changes.v.d->entries[i];
        int found = 0;
        for (int k = 0; e->key && k < 9; k++) found |= strcmp(e->key, known[k]) == 0;
        if (e->key && !found) omg_panicf("ValueError", "clock_adjust: it does not change %s", e->key);
    }
    omg_panic("SystemError.Unsupported", "clock_adjust: only Linux has this");
    return omg_none();
#endif
}

/* sleep_ms(n): pause this process for n ms. Negative / zero is a no-op. */
#ifdef OMG_COROUTINES
static int omg_co_sleeps(int64_t ms);
#endif
static Value omg_builtin_sleep_ms(Value v) {
    if (v.tag != OMG_INT) omg_panic("TypeError", "sleep_ms() expects an int");
    int64_t n = v.v.i;
    if (n <= 0) return omg_none();
#ifdef OMG_COROUTINES
    if (omg_co_sleeps(n)) return omg_none();
#endif
    omg_os_sleep_ms(n);
    return omg_none();
}

#ifdef _WIN32
/* --- Windows console ------------------------------------------------------
 * The same two builtins on the Windows console. This is the C twin of
 * the Windows backend in rust/src/vm/sys.rs: raw mode is three
 * console-mode flags, keys arrive as input records, and the bytes handed
 * to the program are the UTF-8 / VT sequences a Unix terminal would
 * have sent, so the games and the editor need no Windows code. */
#ifndef ENABLE_VIRTUAL_TERMINAL_INPUT
#define ENABLE_VIRTUAL_TERMINAL_INPUT 0x0200
#endif
#ifndef ENABLE_VIRTUAL_TERMINAL_PROCESSING
#define ENABLE_VIRTUAL_TERMINAL_PROCESSING 0x0004
#endif

#define OMG_CON_QUEUE 1024
static struct {
    int have_saved;        /* saved_mode is valid: raw mode is active   */
    DWORD saved_mode;      /* input mode before the first set_raw(true) */
    int vt_input;          /* the console itself sends VT sequences     */
    int atexit_set;
    WCHAR high_surrogate;  /* first half of a UTF-16 pair, or 0         */
    unsigned char pending[OMG_CON_QUEUE];  /* bytes decoded, not yet read */
    int head, len;
} omg_con;

static void omg_con_push(unsigned char b) {
    if (omg_con.len < OMG_CON_QUEUE) {
        omg_con.pending[(omg_con.head + omg_con.len) % OMG_CON_QUEUE] = b;
        omg_con.len++;
    }
}

static int omg_con_pop(void) {
    if (omg_con.len == 0) return -1;
    int b = omg_con.pending[omg_con.head];
    omg_con.head = (omg_con.head + 1) % OMG_CON_QUEUE;
    omg_con.len--;
    return b;
}

/* Queue one UTF-16 unit as UTF-8, pairing surrogates. */
static void omg_con_push_utf16(WCHAR unit) {
    uint32_t c;
    if (unit >= 0xD800 && unit <= 0xDBFF) { omg_con.high_surrogate = unit; return; }
    if (unit >= 0xDC00 && unit <= 0xDFFF) {
        if (omg_con.high_surrogate == 0) return;
        c = 0x10000 + (((uint32_t)omg_con.high_surrogate - 0xD800) << 10) + ((uint32_t)unit - 0xDC00);
    } else {
        c = unit;
    }
    omg_con.high_surrogate = 0;
    if (c < 0x80) {
        omg_con_push((unsigned char)c);
    } else if (c < 0x800) {
        omg_con_push((unsigned char)(0xC0 | (c >> 6)));
        omg_con_push((unsigned char)(0x80 | (c & 0x3F)));
    } else if (c < 0x10000) {
        omg_con_push((unsigned char)(0xE0 | (c >> 12)));
        omg_con_push((unsigned char)(0x80 | ((c >> 6) & 0x3F)));
        omg_con_push((unsigned char)(0x80 | (c & 0x3F)));
    } else {
        omg_con_push((unsigned char)(0xF0 | (c >> 18)));
        omg_con_push((unsigned char)(0x80 | ((c >> 12) & 0x3F)));
        omg_con_push((unsigned char)(0x80 | ((c >> 6) & 0x3F)));
        omg_con_push((unsigned char)(0x80 | (c & 0x3F)));
    }
}

/* The escape sequence a VT terminal sends for a navigation key. Only
 * used when the console refused ENABLE_VIRTUAL_TERMINAL_INPUT. */
static const char *omg_con_vk_to_vt(WORD vk) {
    switch (vk) {
        case 0x26: return "\x1b[A";   /* VK_UP */
        case 0x28: return "\x1b[B";   /* VK_DOWN */
        case 0x27: return "\x1b[C";   /* VK_RIGHT */
        case 0x25: return "\x1b[D";   /* VK_LEFT */
        case 0x24: return "\x1b[H";   /* VK_HOME */
        case 0x23: return "\x1b[F";   /* VK_END */
        case 0x2D: return "\x1b[2~";  /* VK_INSERT */
        case 0x2E: return "\x1b[3~";  /* VK_DELETE */
        case 0x21: return "\x1b[5~";  /* VK_PRIOR (Page Up) */
        case 0x22: return "\x1b[6~";  /* VK_NEXT (Page Down) */
        default:   return NULL;
    }
}

/* Is stdin a console? */
static int omg_con_typed(void) {
    DWORD mode;
    return GetConsoleMode(GetStdHandle(STD_INPUT_HANDLE), &mode) != 0;
}

/* The next byte of what is typed at the console, or EOF at its end. The C
 * library would give it in the code page that the console has for what is
 * typed, an old one with few letters. So this asks for UTF-16. Ctrl-Z at the
 * start of a line is the end, and lines end as in a text file. */
static int omg_con_line_byte(void) {
    static int at_start = 1;
    while (omg_con.len == 0) {
        WCHAR units[256];       /* as UTF-8 never more than OMG_CON_QUEUE */
        DWORD got = 0;
        SetLastError(0);
        BOOL ok = ReadConsoleW(GetStdHandle(STD_INPUT_HANDLE), units, 256, &got, NULL);
        /* Ctrl-C ends the call and not what is typed. If the program does not
         * count it, it is about to be ended. */
        if (ok && got == 0 && GetLastError() == ERROR_OPERATION_ABORTED) continue;
        if (!ok || got == 0) return EOF;
        if (at_start && units[0] == 26 && !omg_con.have_saved) return EOF;
        for (DWORD i = 0; i < got; i++) {
            if (units[i] != L'\r' || i + 1 >= got || units[i + 1] != L'\n') omg_con_push_utf16(units[i]);
        }
        at_start = units[got - 1] == L'\n';
    }
    return omg_con_pop();
}

/* Put the console back the way it was. Registered with atexit() the
 * first time raw mode is switched on, so a program that exits (or dies
 * with an uncaught error) in raw mode does not leave the shell broken. */
static void omg_con_restore(void) {
    if (!omg_con.have_saved) return;
    HANDLE h = GetStdHandle(STD_INPUT_HANDLE);
    if (h != NULL && h != INVALID_HANDLE_VALUE) SetConsoleMode(h, omg_con.saved_mode);
    omg_con.have_saved = 0;
}

static Value omg_builtin_stdin_set_raw(Value v) {
    if (v.tag != OMG_BOOL) omg_panic("TypeError", "stdin_set_raw() expects a bool");
    HANDLE h = GetStdHandle(STD_INPUT_HANDLE);
    DWORD mode = 0;
    if (h == NULL || h == INVALID_HANDLE_VALUE || !GetConsoleMode(h, &mode)) {
        omg_panic("SystemError.WrongKind", "stdin_set_raw: stdin is not a console");
    }
    const DWORD cooked = ENABLE_LINE_INPUT | ENABLE_ECHO_INPUT | ENABLE_PROCESSED_INPUT;
    if (v.v.b) {
        if (!omg_con.have_saved) {
            omg_con.saved_mode = mode;
            omg_con.have_saved = 1;
            if (!omg_con.atexit_set) { atexit(omg_con_restore); omg_con.atexit_set = 1; }
        }
        /* LINE_INPUT ~ ICANON, ECHO_INPUT ~ ECHO, PROCESSED_INPUT ~ ISIG
         * (Ctrl-C arrives as byte 0x03 instead of ending the program). */
        DWORD raw = mode & ~cooked;
        if (SetConsoleMode(h, raw | ENABLE_VIRTUAL_TERMINAL_INPUT)) omg_con.vt_input = 1;
        else if (SetConsoleMode(h, raw)) omg_con.vt_input = 0;
        else omg_fail_win("SystemError", GetLastError(), "stdin_set_raw");
    } else {
        DWORD restore = omg_con.have_saved
            ? omg_con.saved_mode
            : ((mode | cooked) & ~(DWORD)ENABLE_VIRTUAL_TERMINAL_INPUT);
        omg_con.have_saved = 0;
        omg_con.vt_input = 0;
        omg_con.head = 0;
        omg_con.len = 0;
        omg_con.high_surrogate = 0;
        if (!SetConsoleMode(h, restore)) omg_fail_win("SystemError", GetLastError(), "stdin_set_raw");
    }
    return omg_none();
}

/* One byte of keyboard input, or -1 when no key is waiting. */
static int omg_con_read_byte(void) {
    int b = omg_con_pop();
    if (b >= 0) return b;
    HANDLE h = GetStdHandle(STD_INPUT_HANDLE);
    DWORD mode = 0;
    if (h == NULL || h == INVALID_HANDLE_VALUE) return -1;
    if (!GetConsoleMode(h, &mode)) {
        /* Redirected stdin (a pipe or a file) has no "no key yet"
         * state: behave like a blocking one-byte read, which is what
         * read(0) does for a pipe on Unix. */
        unsigned char c;
        return _read(0, &c, 1) == 1 ? (int)c : -1;
    }
    /* Drain queued console events until one yields a byte. Mouse, focus
     * and resize events, key releases and bare modifier presses are
     * consumed and skipped; left queued, the count would never reach 0. */
    for (;;) {
        DWORD count = 0, got = 0;
        INPUT_RECORD rec;
        if (!GetNumberOfConsoleInputEvents(h, &count) || count == 0) return -1;
        if (!ReadConsoleInputW(h, &rec, 1, &got) || got == 0) return -1;
        if (rec.EventType != KEY_EVENT) continue;
        WCHAR unit = rec.Event.KeyEvent.uChar.UnicodeChar;
        /* A letter that the keyboard does not have, from the clipboard or
         * typed as a number, comes when the Alt key goes up. */
        if (!rec.Event.KeyEvent.bKeyDown && !(rec.Event.KeyEvent.wVirtualKeyCode == VK_MENU && unit)) continue;
        if (unit == L'\r') unit = L'\n';      /* Enter, as the terminals of Unix have it */
        int repeat = rec.Event.KeyEvent.wRepeatCount > 0 ? rec.Event.KeyEvent.wRepeatCount : 1;
        if (unit != 0) {
            for (int i = 0; i < repeat; i++) omg_con_push_utf16(unit);
        } else if (!omg_con.vt_input) {
            const char *seq = omg_con_vk_to_vt(rec.Event.KeyEvent.wVirtualKeyCode);
            if (seq) {
                for (int i = 0; i < repeat; i++) {
                    for (const char *q = seq; *q; q++) omg_con_push((unsigned char)*q);
                }
            }
        }
        b = omg_con_pop();
        if (b >= 0) return b;
    }
}

/* stdin_read_key(): non-blocking single-byte read; see the POSIX
 * version below for the contract. */
static Value omg_builtin_stdin_read_key(void) {
    int b = omg_con_read_byte();
    if (b < 0) return omg_bool(0);
    char ch = (char)b;
    return omg_str_n(&ch, 1);
}
#else
/* stdin_set_raw(on): toggle cbreak / no-echo on the controlling TTY.
 * In raw mode reads return immediately (VMIN=VTIME=0) so they pair with
 * stdin_read_key(). Off again, and at the end of the program, it is as it
 * was before. */
static struct termios omg_raw_before;
static int omg_raw_known = 0, omg_raw_on = 0;

static void omg_raw_leave(void) {
    if (omg_raw_on) tcsetattr(0, TCSANOW, &omg_raw_before);
    omg_raw_on = 0;
}

static Value omg_builtin_stdin_set_raw(Value v) {
    if (v.tag != OMG_BOOL) omg_panic("TypeError", "stdin_set_raw() expects a bool");
    struct termios t;
    if (tcgetattr(0, &t) != 0) omg_fail("SystemError", errno, "stdin_set_raw");
    if (v.v.b) {
        if (!omg_raw_known) atexit(omg_raw_leave);
        if (!omg_raw_on) omg_raw_before = t;
        omg_raw_known = 1;
        /* ICANON / ECHO: standard raw-mode (line buffering / echo off).
         * ISIG: keep Ctrl-C / Ctrl-Z / Ctrl-\ from generating signals
         * — TUI apps want those as plain bytes (e.g. ^Z for undo).
         * IXON: keep Ctrl-S / Ctrl-Q from triggering XON/XOFF flow
         * control, which would otherwise freeze terminal output.
         * IEXTEN: Ctrl-V takes the next key literally, and on macOS
         * Ctrl-O throws output away; both are keys of the program. */
        t.c_lflag &= ~(ICANON | ECHO | ISIG | IEXTEN);
        t.c_iflag &= ~IXON;
        t.c_cc[VMIN] = 0;
        t.c_cc[VTIME] = 0;
    } else if (omg_raw_known) {
        t = omg_raw_before;
    } else {
        t.c_lflag |= ICANON | ECHO | ISIG | IEXTEN;
        t.c_iflag |= IXON;
    }
    if (tcsetattr(0, TCSANOW, &t) != 0) omg_fail("SystemError", errno, "stdin_set_raw");
    omg_raw_on = v.v.b;
    return omg_none();
}

/* stdin_read_key(): non-blocking single-byte read. Returns a one-char
 * OMG_STR if a key is available, else OMG_BOOL false. Requires
 * stdin_set_raw(true) — in cooked mode the kernel buffers until newline
 * and read() still blocks. */
static Value omg_builtin_stdin_read_key(void) {
    unsigned char buf;
    ssize_t n = read(0, &buf, 1);
    if (n != 1) return omg_bool(0);
    char ch = (char)buf;
    return omg_str_n(&ch, 1);
}

#endif /* _WIN32 */

/* === What the system is given ===========================================
 * The system reads a name up to a zero byte, so a string with one in it
 * would be another name there than in the program. */
static int omg_has_nul(const OmgStr *s) {
    return memchr(s->data, '\0', s->len) != NULL;
}

/* The arguments of a program that `what` starts, ending with NULL. The
 * strings stay with the list. */
static char **omg_argv_of(Value v, const char *what) {
    if (v.tag != OMG_LIST) omg_panicf("TypeError", "%s() expects a list of strings", what);
    OmgList *l = v.v.l;
    for (int i = 0; i < l->len; i++) {
        if (l->items[i].tag != OMG_STR) omg_panicf("TypeError", "%s() expects a list of strings", what);
        if (omg_has_nul(l->items[i].v.s)) omg_panicf("ValueError", "%s(): a zero byte cannot be passed on", what);
    }
    if (l->len == 0) omg_panicf("ValueError", "%s() needs at least the command", what);
    char **argv = (char **)malloc(((size_t)l->len + 1) * sizeof(char *));
    if (!argv) omg_no_memory();
    for (int i = 0; i < l->len; i++) argv[i] = (char *)l->items[i].v.s->data;
    argv[l->len] = NULL;
    return argv;
}

#ifndef _WIN32
/* Become the program argv[0], looked for along PATH when it is no path itself.
 * Comes back only when that failed, with errno. execvp would give a file that
 * is no program to /bin/sh, whatever stands in it. */
static void omg_exec(char **argv) {
    extern char **environ;
    static char full[8192];
    const char *path = getenv("PATH");
    size_t len = strlen(argv[0]);
    int why = ENOENT;
    if (strchr(argv[0], '/')) {
        execve(argv[0], argv, environ);
        if (errno == ENOTDIR) errno = ENOENT;       /* a name below a file */
        return;
    }
    if (!path) path = "/usr/local/bin:/usr/bin:/bin";
    for (;;) {
        size_t n = strcspn(path, ":");
        if (n > 0 && n + len + 2 <= sizeof(full)) {
            memcpy(full, path, n);
            full[n] = '/';
            memcpy(full + n + 1, argv[0], len + 1);
            execve(full, argv, environ);
            if (errno == EACCES) why = EACCES;
            else if (errno != ENOENT && errno != ENOTDIR) return;
        }
        if (!path[n]) break;
        path += n + 1;
    }
    errno = why;
}
#endif

/* === Signals =============================================================
 *
 * A program can have a signal ignored, or counted: then it no longer has
 * its usual effect, and signals_seen() and interrupted() tell of it. */

typedef enum { OMG_SIG_USUAL, OMG_SIG_IGNORE, OMG_SIG_COUNT } OmgSigHow;
static const char *const omg_sig_hows[3] = { "default", "ignore", "count" };

#define OMG_SIGNALS 65

#ifdef _WIN32
/* The names of the others are known, so that a program can ask. */
static const struct { const char *name; int sig; } omg_signal_names[] = {
    { "HUP", 1 }, { "INT", 2 }, { "QUIT", 3 }, { "KILL", 9 }, { "USR1", 10 }, { "USR2", 12 }, { "PIPE", 13 },
    { "ALRM", 14 }, { "TERM", 15 }, { "CHLD", 17 }, { "CONT", 18 }, { "STOP", 19 }, { "TSTP", 20 },
    { "TTIN", 21 }, { "TTOU", 22 }, { "WINCH", 28 }
};
#else
static const struct { const char *name; int sig; } omg_signal_names[] = {
    { "HUP", SIGHUP }, { "INT", SIGINT }, { "QUIT", SIGQUIT }, { "ILL", SIGILL }, { "TRAP", SIGTRAP },
    { "ABRT", SIGABRT }, { "BUS", SIGBUS }, { "FPE", SIGFPE }, { "KILL", SIGKILL }, { "USR1", SIGUSR1 },
    { "SEGV", SIGSEGV }, { "USR2", SIGUSR2 }, { "PIPE", SIGPIPE }, { "ALRM", SIGALRM }, { "TERM", SIGTERM },
    { "CHLD", SIGCHLD }, { "CONT", SIGCONT }, { "STOP", SIGSTOP }, { "TSTP", SIGTSTP }, { "TTIN", SIGTTIN },
    { "TTOU", SIGTTOU }, { "URG", SIGURG }, { "XCPU", SIGXCPU }, { "XFSZ", SIGXFSZ }, { "VTALRM", SIGVTALRM },
    { "PROF", SIGPROF }, { "WINCH", SIGWINCH }, { "IO", SIGIO }, { "SYS", SIGSYS },
#ifdef SIGSTKFLT
    { "STKFLT", SIGSTKFLT },
#endif
#ifdef SIGPWR
    { "PWR", SIGPWR },
#endif
#ifdef SIGEMT
    { "EMT", SIGEMT },
#endif
#ifdef SIGINFO
    { "INFO", SIGINFO },
#endif
};
#endif
#define OMG_SIGNAL_NAMES (sizeof(omg_signal_names) / sizeof(omg_signal_names[0]))

/* The name of a signal; one that has none is its number. */
static Value omg_signal_name(int sig) {
    for (size_t i = 0; i < OMG_SIGNAL_NAMES; i++) {
        if (omg_signal_names[i].sig == sig) return omg_str(omg_signal_names[i].name);
    }
    char buf[16];
    snprintf(buf, sizeof(buf), "%d", sig);
    return omg_str(buf);
}

/* The signal of that name, or of that number as a text; the number 0 is
 * none, and process_signal only looks then. Raises for any other text. */
static int omg_signal_number(const OmgStr *s, const char *what) {
    if (!omg_has_nul(s)) {
        for (size_t i = 0; i < OMG_SIGNAL_NAMES; i++) {
            if (strcmp(s->data, omg_signal_names[i].name) == 0) return omg_signal_names[i].sig;
        }
        for (int n = 0; n < OMG_SIGNALS; n++) {
            char buf[16];
            snprintf(buf, sizeof(buf), "%d", n);
            if (strcmp(s->data, buf) == 0) return n;
        }
    }
    omg_panicf("ValueError", "%s: there is no signal %s", what, s->data);
    return -1;
}

/* How often the program was asked to stop: Ctrl-C and SIGTERM, and on Windows
 * that the console is closed, the user logs off or it shuts down. */
#ifdef _WIN32
static volatile LONG omg_interrupt_count = 0;       /* counted on a thread of its own */
static int omg_interrupt_armed = 0;

static volatile LONG omg_end_count = 0;             /* those of them that were no keys */

/* After Ctrl-C and Ctrl-Break the program goes on. When the console is closed,
 * the user logs off or Windows shuts down, it is ended as soon as this is
 * back, so there it waits: the program has five seconds to end by itself. */
static BOOL WINAPI omg_on_ctrl(DWORD kind) {
    if (kind > CTRL_BREAK_EVENT) InterlockedIncrement(&omg_end_count);
    InterlockedIncrement(&omg_interrupt_count);
    if (kind > CTRL_BREAK_EVENT) Sleep(INFINITE);
    return TRUE;
}
#else
static volatile sig_atomic_t omg_interrupt_count = 0;
static int omg_interrupt_armed = 0;

static volatile sig_atomic_t omg_sig_came[OMG_SIGNALS];     /* since signals_seen() */
static struct { unsigned char how, start, touched; } omg_sig[OMG_SIGNALS];
/* What comes is also written to a pipe, so that a wait in tcp_poll ends
 * also when a signal comes just before it begins. */
static int omg_sig_pipe[2] = { -1, -1 };

static void omg_on_signal(int sig) {
    int e = errno;
    if (sig == SIGINT || sig == SIGTERM) omg_interrupt_count++;
    omg_sig_came[sig] = 1;
    if (omg_sig_pipe[1] >= 0) {
        ssize_t n = write(omg_sig_pipe[1], "", 1);
        (void)n;
    }
    errno = e;
}

static void omg_sig_pipe_make(void) {
    int ends[2];
    if (pipe(ends) != 0) return;            /* then only waits that have begun end */
    for (int i = 0; i < 2; i++) {
        fcntl(ends[i], F_SETFD, FD_CLOEXEC);
        fcntl(ends[i], F_SETFL, O_NONBLOCK);
    }
    omg_sig_pipe[0] = ends[0];
    omg_sig_pipe[1] = ends[1];
}

static void omg_sig_collect(void) {
    char buf[64];
    while (omg_sig_pipe[0] >= 0 && read(omg_sig_pipe[0], buf, sizeof(buf)) == (ssize_t)sizeof(buf)) {}
}

static int omg_sig_act(int sig, OmgSigHow how) {
    struct sigaction sa;
    memset(&sa, 0, sizeof(sa));
    sa.sa_handler = how == OMG_SIG_COUNT ? omg_on_signal : how == OMG_SIG_IGNORE ? SIG_IGN : SIG_DFL;
    sa.sa_flags = SA_RESTART;
    sigemptyset(&sa.sa_mask);
    return sigaction(sig, &sa, NULL);
}

/* What happens at a signal from now on (-1: leave it). What it was, or -1
 * with errno. */
static int omg_sig_change(int sig, int how) {
    if (!omg_sig[sig].touched) {
        struct sigaction sa;
        if (sigaction(sig, NULL, &sa) != 0) return -1;
        omg_sig[sig].start = omg_sig[sig].how = sa.sa_handler == SIG_IGN ? OMG_SIG_IGNORE : OMG_SIG_USUAL;
    }
    int former = omg_sig[sig].how;
    if (how < 0) return former;
    if (how == former) {
        omg_sig[sig].touched = 1;           /* the program wants it so */
        return former;
    }
    if (how == OMG_SIG_COUNT && omg_sig_pipe[0] < 0) omg_sig_pipe_make();
    if (omg_sig_act(sig, (OmgSigHow)how) != 0) return -1;
    omg_sig[sig].how = (unsigned char)how;
    omg_sig[sig].touched = 1;
    return former;
}

/* Nobody reads the output any longer, as in `prog | head -1`, and the signal
 * that ends a program then did not: who started it has it ignored, as
 * systemd does for services. A program that would write for ever must end all the
 * same, unless it was the one that asked for that. */
static void omg_out_unread(void) {
    if (omg_sig[SIGPIPE].touched) return;
    omg_sig_act(SIGPIPE, OMG_SIG_USUAL);
    sigset_t only;
    sigemptyset(&only);
    sigaddset(&only, SIGPIPE);
    sigprocmask(SIG_UNBLOCK, &only, NULL);
    kill(getpid(), SIGPIPE);
}

/* In a child about to become another program: every signal is what it was
 * when this program started. That program does not get what this one made
 * of them, but the ones in `ignore` (bit n - 1) it does not hear. With
 * `fresh` it hears all the others, also when this program did not: in a
 * terminal of its own Ctrl-C has to work, whatever started us. */
static void omg_sig_release(uint64_t ignore, int fresh) {
    if (fresh) {
        sigset_t none;
        sigemptyset(&none);
        sigprocmask(SIG_SETMASK, &none, NULL);
    }
    for (int sig = 1; sig < OMG_SIGNALS; sig++) {
        if (fresh) omg_sig_act(sig, OMG_SIG_USUAL);
        else if (omg_sig[sig].touched) omg_sig_act(sig, (OmgSigHow)omg_sig[sig].start);
        if ((ignore >> (sig - 1)) & 1) omg_sig_act(sig, OMG_SIG_IGNORE);
    }
}

/* A child that only becomes another program needs no copy of our memory, which takes the longer
 * the more of it there is. On Linux it borrows ours, and we stand still until it is that program or
 * has ended. What it stores is stored for us too, so it stores nothing that matters. Nor may it run our
 * signal handlers: all signals wait until it has put them away (omg_quick_child). */
#ifdef __linux__
#define OMG_VFORK vfork
#else
#define OMG_VFORK fork
#endif
static sigset_t omg_quick_mask;

static void omg_quick_begin(void) {
    sigset_t all;
    sigfillset(&all);
    sigprocmask(SIG_SETMASK, &all, &omg_quick_mask);
}

static void omg_quick_over(void) {      /* in both of them */
    int e = errno;
    sigprocmask(SIG_SETMASK, &omg_quick_mask, NULL);
    errno = e;
}

/* Before and after that in a process that wants to become the program itself:
 * when it cannot, every signal is again what it was made here. */
static void omg_sig_keep(struct sigaction *kept) {
    for (int sig = 1; sig < OMG_SIGNALS; sig++) {
        if (sigaction(sig, NULL, &kept[sig]) != 0) memset(&kept[sig], 0, sizeof(kept[sig]));
    }
}

static void omg_sig_again(const struct sigaction *kept, uint64_t ignore) {
    for (int sig = 1; sig < OMG_SIGNALS; sig++) {
        if (omg_sig[sig].touched || ((ignore >> (sig - 1)) & 1)) sigaction(sig, &kept[sig], NULL);
    }
}
#endif

/* interrupted(): how many times the program has been asked to stop (Ctrl-C,
 * or a request to terminate) since it first called this. The first call
 * takes these requests over: from then on they no longer end the program,
 * they are counted for it to act on. */
static Value omg_builtin_interrupted(void) {
#ifdef _WIN32
    if (!omg_interrupt_armed) SetConsoleCtrlHandler(omg_on_ctrl, TRUE);
#else
    if (!omg_interrupt_armed) {
        omg_sig_change(SIGINT, OMG_SIG_COUNT);
        omg_sig_change(SIGTERM, OMG_SIG_COUNT);
    }
    omg_sig_collect();
#endif
    omg_interrupt_armed = 1;
    return omg_int((int64_t)omg_interrupt_count);
}

/* signal_action(name): what happens when a signal comes: "default",
 * "ignore" or "count". signal_action(name, how) changes that and returns
 * what it was. The counted ones are told by signals_seen(). */
static Value omg_signal_action(Value name, int how) {
    if (name.tag != OMG_STR) omg_panic("TypeError", "signal_action() expects (signal: str, how: str)");
    int sig = omg_signal_number(name.v.s, "signal_action");
    if (sig == 0 || sig > 31) omg_panic("ValueError", "signal_action: only signals with a name can be treated");
#ifdef _WIN32
    if (how > OMG_SIG_USUAL) omg_panic("ProcessError.Unsupported", "signal_action: Windows has no signals");
    return omg_str(omg_sig_hows[OMG_SIG_USUAL]);
#else
    /* KILL and STOP cannot be, and the others come from a fault in the
     * program itself, which cannot go on. */
    if (how >= 0 && (sig == SIGKILL || sig == SIGSTOP || sig == SIGILL || sig == SIGTRAP || sig == SIGBUS ||
                     sig == SIGFPE || sig == SIGSEGV)) {
        omg_panicf("ValueError", "signal_action: nothing else can happen at %s", name.v.s->data);
    }
    int former = omg_sig_change(sig, how);
    if (former < 0) omg_fail("ProcessError", errno, "signal_action");
    return omg_str(omg_sig_hows[former]);
#endif
}

static Value omg_builtin_signal_action(Value name) { return omg_signal_action(name, -1); }

static Value omg_builtin_signal_action2(Value name, Value how) {
    if (how.tag != OMG_STR) omg_panic("TypeError", "signal_action() expects (signal: str, how: str)");
    for (int i = 0; i < 3; i++) {
        if (strcmp(how.v.s->data, omg_sig_hows[i]) == 0) return omg_signal_action(name, i);
    }
    omg_panic("ValueError", "signal_action: how is \"default\", \"ignore\" or \"count\"");
    return omg_none();
}

/* signals_seen(): the names of the counted signals that came since the
 * last call, each of them once, however often it came. */
static Value omg_builtin_signals_seen(void) {
    Value out = omg_list_new();
#ifdef _WIN32
    static LONG keys_told = 0, ends_told = 0;           /* Ctrl-C, and the end of the console */
    LONG keys = omg_interrupt_count, ends = omg_end_count;
    keys -= ends;                       /* for a moment there may seem to be one less */
    if (keys > keys_told) { keys_told = keys; omg_list_push(out.v.l, omg_str("INT")); }
    if (ends > ends_told) { ends_told = ends; omg_list_push(out.v.l, omg_str("TERM")); }
#else
    omg_sig_collect();
    for (int sig = 1; sig < OMG_SIGNALS; sig++) {
        if (!omg_sig_came[sig]) continue;
        omg_sig_came[sig] = 0;          /* first: one that comes now is told next time */
        omg_list_push(out.v.l, omg_signal_name(sig));
    }
#endif
    return out;
}

/* terminal_group(): the process group that the terminal belongs to, or none
 * when no stream of this program is one: it can read, and Ctrl-C and Ctrl-Z
 * go to it. terminal_group(g) gives the terminal to the group g, 0 for the
 * one that this program is in, and returns the one before. */
#ifndef _WIN32
static int omg_terminal_give(pid_t group) {
    int fd = 0;
    while (fd < 3 && tcgetpgrp(fd) < 0) fd++;
    if (fd == 3) return 0;
    /* Who does not have the terminal is stopped for this, unless it holds
     * the signal back. */
    sigset_t held, before;
    sigemptyset(&held);
    sigaddset(&held, SIGTTOU);
    sigprocmask(SIG_BLOCK, &held, &before);
    int r = tcsetpgrp(fd, group > 0 ? group : getpgrp()), e = errno;
    sigprocmask(SIG_SETMASK, &before, NULL);
    errno = e;
    return r;
}
#endif

static Value omg_builtin_terminal_group(void) {
#ifndef _WIN32
    for (int fd = 0; fd < 3; fd++) {
        pid_t g = tcgetpgrp(fd);
        if (g > 0) return omg_int((int64_t)g);
    }
#endif
    return omg_none();
}

static Value omg_builtin_terminal_group1(Value group) {
    if (group.tag != OMG_INT) omg_panic("TypeError", "terminal_group() expects a process group");
    if (group.v.i < 0 || group.v.i > INT32_MAX) omg_panic("ValueError", "terminal_group: there is no such process group");
    Value former = omg_builtin_terminal_group();
#ifndef _WIN32
    if (omg_terminal_give((pid_t)group.v.i) != 0) {
        omg_fail("SystemError", errno, "terminal_group");
    }
#endif
    return former;
}

/* subprocess(argv): run a program and wait for it. argv is a list of
 * strings; argv[0] is the program (looked up on PATH), the rest are its
 * arguments. stdin/stdout/stderr are inherited. Returns the child's
 * exit code.
 *
 * Mirrors std::process::Command::status() in the Rust runtime so the
 * OMG-native `omg` driver can start `cc` the same way. POSIX: fork +
 * execvp + waitpid. Windows: CreateProcess. */
#ifdef _WIN32
/* Growable byte buffer for building the command line. */
typedef struct { char *p; size_t len, cap; } OmgCmdBuf;

static void omg_cmd_put(OmgCmdBuf *b, char c) {
    if (b->len + 1 >= b->cap) {
        b->cap = b->cap ? b->cap * 2 : 256;
        char *np = (char *)realloc(b->p, b->cap);
        if (!np) omg_no_memory();
        b->p = np;
    }
    b->p[b->len++] = c;
    b->p[b->len] = 0;
}

/* Append one argument, quoted so that the child's C runtime (and
 * CommandLineToArgvW) parse it back to exactly `arg`: backslashes are
 * literal unless they precede a double quote. */
static void omg_cmd_arg(OmgCmdBuf *b, const char *arg) {
    if (b->len > 0) omg_cmd_put(b, ' ');
    if (arg[0] != 0 && strpbrk(arg, " \t\n\v\"") == NULL) {
        for (const char *q = arg; *q; q++) omg_cmd_put(b, *q);
        return;
    }
    omg_cmd_put(b, '"');
    for (const char *q = arg;; q++) {
        size_t slashes = 0;
        while (*q == '\\') { q++; slashes++; }
        if (*q == 0) {
            for (size_t i = 0; i < slashes * 2; i++) omg_cmd_put(b, '\\');
            break;
        }
        if (*q == '"') {
            for (size_t i = 0; i < slashes * 2 + 1; i++) omg_cmd_put(b, '\\');
        } else {
            for (size_t i = 0; i < slashes; i++) omg_cmd_put(b, '\\');
        }
        omg_cmd_put(b, *q);
    }
    omg_cmd_put(b, '"');
}

static Value omg_builtin_subprocess(Value v) {
    free(omg_argv_of(v, "subprocess"));
    OmgList *l = v.v.l;
    OmgCmdBuf cmd = {NULL, 0, 0};
    for (int i = 0; i < l->len; i++) omg_cmd_arg(&cmd, l->items[i].v.s->data);
    wchar_t *wcmd = omg_os_wide(cmd.p);
    free(cmd.p);
    if (!wcmd) omg_panicf("ProcessError.NotFound", "subprocess: cannot exec '%s': invalid UTF-8", l->items[0].v.s->data);

    fflush(stdout);
    fflush(stderr);

    STARTUPINFOW si;
    PROCESS_INFORMATION pi;
    memset(&si, 0, sizeof(si));
    si.cb = sizeof(si);
    memset(&pi, 0, sizeof(pi));
    /* A NULL application name makes CreateProcess take the program from
     * the command line, search PATH for it, and add ".exe" if needed. */
    if (!CreateProcessW(NULL, wcmd, NULL, NULL, TRUE, 0, NULL, NULL, &si, &pi)) {
        DWORD err = GetLastError();
        free(wcmd);
        omg_fail_win("ProcessError", err, "subprocess: cannot exec '%s'", l->items[0].v.s->data);
    }
    free(wcmd);
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD code = 0;
    if (!GetExitCodeProcess(pi.hProcess, &code)) code = (DWORD)-1;
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return omg_int((int64_t)(int32_t)code);
}
#else
static Value omg_builtin_subprocess(Value v) {
    char **argv = omg_argv_of(v, "subprocess");

    /* Flush stdio so output ordering matches Rust's behaviour around
     * the fork. */
    fflush(stdout);
    fflush(stderr);

    /* A program that cannot be started is an error the caller can
     * catch, as on every other backend, not an exit code from a child
     * that never ran. The child reports a failed exec through a pipe
     * that a successful exec closes by itself (close-on-exec). */
    int report[2];
    if (pipe(report) != 0) {
        free(argv);
        omg_fail("ProcessError", errno, "subprocess: pipe failed");
    }
    fcntl(report[0], F_SETFD, FD_CLOEXEC);
    fcntl(report[1], F_SETFD, FD_CLOEXEC);

    omg_quick_begin();
    pid_t pid = OMG_VFORK();
    if (pid != 0) omg_quick_over();
    if (pid < 0) {
        int e = errno;
        close(report[0]);
        close(report[1]);
        free(argv);
        omg_fail("ProcessError", e, "subprocess: fork failed");
    }
    if (pid == 0) {
        /* Child: exec replaces this process. */
        omg_sig_release(0, 0);
        omg_quick_over();
        omg_exec(argv);
        int e = errno;
        ssize_t w = write(report[1], &e, sizeof(e));
        (void)w;
        _exit(127);
    }

    /* Parent: learn whether the exec happened, then wait for the child. */
    close(report[1]);
    int exec_errno = 0;
    ssize_t got;
    do {
        got = read(report[0], &exec_errno, sizeof(exec_errno));
    } while (got < 0 && errno == EINTR);
    close(report[0]);
    if (got != (ssize_t)sizeof(exec_errno)) exec_errno = 0;

    int status = 0;
    pid_t waited;
    do {
        waited = waitpid(pid, &status, 0);
    } while (waited < 0 && errno == EINTR);
    if (waited < 0) {
        free(argv);
        omg_fail("ProcessError", errno, "subprocess: waitpid failed");
    }
    if (exec_errno != 0) {
        /* argv[0] belongs to the caller's list, which outlives this. */
        const char *prog = argv[0];
        free(argv);
        omg_fail("ProcessError", exec_errno, "subprocess: cannot exec '%s'", prog);
    }
    free(argv);

    int code;
    if (WIFEXITED(status))        code = WEXITSTATUS(status);
    else if (WIFSIGNALED(status)) code = 128 + WTERMSIG(status);
    else                          code = -1;
    return omg_int((int64_t)code);
}
#endif /* _WIN32 */

/* === File I/O ============================================================ */

/* Path-resolution base. main() initialises this from getcwd(); file
 * builtins join relative paths against it the same way the OMG VM's
 * resolve_path() does. Mutating v_current_dir from inside a program
 * does NOT update this — that's a documented divergence from the VM,
 * which honours mid-program changes; we don't because the runtime
 * header has no dynamic link to user globals. */
static const char *omg_cwd_str = ".";

/* Slash-or-drive-letter detection — keep cheap and ASCII. Either
 * separator counts, so the same test serves Windows paths. */
static const char *omg_resolve_path(const char *p) {
    if (p == NULL) return p;
    int absolute = (p[0] == '/') || (p[0] == '\\') || (p[0] && p[1] == ':');
    if (absolute) return p;
    size_t lb = strlen(omg_cwd_str), lp = strlen(p);
#ifndef _WIN32
    if (lb + 1 + lp > 4095) {
        /* Too long for the system that way, but not the way it was given, if
         * both mean the same directory. */
        const char *real = omg_os_getcwd();
        int same = strcmp(real, omg_cwd_str) == 0;
        if (strcmp(real, ".") != 0) free((char *)real);
        if (same) return p;
    }
#endif
    /* The last few answers are kept, so that nobody has to free one.
     * process_start uses four at a time, and nothing uses more. */
    static char *kept[8];
    static int next = 0;
    free(kept[next]);
    char *buf = kept[next] = (char *)malloc(lb + 2 + lp);
    if (!buf) omg_no_memory();
    next = (next + 1) % 8;
    memcpy(buf, omg_cwd_str, lb);
    if (lb > 0 && omg_cwd_str[lb - 1] != '/' && omg_cwd_str[lb - 1] != '\\') {
        buf[lb] = '/';
        memcpy(buf + lb + 1, p, lp + 1);
    } else {
        memcpy(buf + lb, p, lp + 1);
    }
    return buf;
}

/* The same for a path that a program gives. An empty one names nothing, and
 * neither does one with a zero byte in it, where the system would stop to
 * read: for both it is empty. */
static const char *omg_path_of(const OmgStr *s) {
    return s->len == 0 || omg_has_nul(s) ? "" : omg_resolve_path(s->data);
}

typedef struct {
    FILE *fp;       /* NULL for a folder */
#ifdef _WIN32
    HANDLE folder;
#else
    int folder;
#endif
    int binary;
    int valid;
    int own;    /* a stream of the program itself */
    int reads, writes;      /* what it was opened for */
} OmgFileEntry;

#define OMG_MAX_FILES 256
static OmgFileEntry omg_file_table[OMG_MAX_FILES];

static int omg_file_alloc(FILE *fp, int binary) {
    for (int i = 0; i < OMG_MAX_FILES; i++) {
        if (!omg_file_table[i].valid) {
            omg_file_table[i].fp = fp;
            omg_file_table[i].binary = binary;
            omg_file_table[i].valid = 1;
            omg_file_table[i].own = 0;
            return i + 1;  /* 1-based so a 0 handle is always invalid */
        }
    }
    omg_panic("FileError.Limit", "too many open files");
    return -1;
}

static OmgFileEntry *omg_file_entry(int64_t handle) {
    if (handle < 1 || handle > OMG_MAX_FILES || !omg_file_table[handle - 1].valid) return NULL;
    return &omg_file_table[handle - 1];
}

/* The same without folders, which cannot be read or written. */
static OmgFileEntry *omg_file_get(int64_t handle) {
    OmgFileEntry *e = omg_file_entry(handle);
    return e && e->fp ? e : NULL;
}

/* The same for what only a file does that was opened for it. The systems
 * would refuse it too, each with an error of its own. */
static OmgFileEntry *omg_file_opened_to(int64_t handle, const char *what, int write) {
    OmgFileEntry *e = omg_file_get(handle);
    if (!e) omg_panic("ValueError", "invalid file handle");
    if (!(write ? e->writes : e->reads)) {
        omg_panicf("ValueError", "%s(): the file is open to %s", what, write ? "read" : "write");
    }
    return e;
}

/* Why something about a path failed, `why` being what the system says. For a
 * name below a file ("notes.txt/one") that is ENOTDIR on Linux and macOS, as for
 * a file where a folder has to be: but nothing has such a name. Nor is there
 * "/dev/fd/7" when nobody gave this program a descriptor with that number
 * (EBADF). Then the answer is -why: the kind of the error is NotFound, its words
 * are the system's. */
static int omg_path_why(int at, const char *path, int why) {
#ifdef _WIN32
    (void)at; (void)path;
#else
    struct stat st;
    if (why == EBADF || (why == ENOTDIR && fstatat(at, path, &st, AT_SYMLINK_NOFOLLOW) != 0)) return -why;
#endif
    return why;
}

/* Does this byte stand between the names in a path? */
static int omg_is_mark(char c) {
#ifdef _WIN32
    if (c == '\\') return 1;
#endif
    return c == '/';
}

/* Is it one name, or "." for the folder itself, and no way to elsewhere? */
static int omg_is_name(const OmgStr *s) {
    if (s->len == 0 || omg_has_nul(s) || strcmp(s->data, "..") == 0) return 0;
    for (size_t i = 0; i < (size_t)s->len; i++) if (omg_is_mark(s->data[i])) return 0;
    return 1;
}

#ifdef _WIN32
/* The path of a name in an open folder. The handle does not let anybody
 * rename or remove the folder or one that it is in, so what Windows says of
 * its place holds until it is closed. The answer is good until this is
 * called twice more. */
static const char *omg_os_in_folder(HANDLE folder, const char *name) {
    static char *kept[2];
    static int next = 0;
    DWORD n = GetFinalPathNameByHandleW(folder, NULL, 0, 0);
    wchar_t *w = (wchar_t *)malloc(((size_t)n + 1) * sizeof(wchar_t));
    char *dir = w && n > 0 && GetFinalPathNameByHandleW(folder, w, n + 1, 0) > 0 ? omg_os_utf8(w) : NULL;
    free(w);
    if (!dir) omg_panic("FileError.NotFound", "[folder, name]: the system does not know the place of the folder");
    size_t len = strlen(dir);
    char *all = (char *)realloc(dir, len + strlen(name) + 2);
    if (!all) omg_no_memory();
    /* A path of this sort, which begins with \\?\, is taken as it stands:
     * "." would be a name like any other. */
    if (strcmp(name, ".") != 0) {
        if (len > 0 && all[len - 1] != '\\') all[len++] = '\\';
        strcpy(all + len, name);
    }
    free(kept[next]);
    kept[next] = all;
    next = 1 - next;
    return all;
}
#endif

/* What a program gives for a path, for the calls of the system: a text, or
 * [folder, name] for a name in a folder that is open. `at` gets the folder.
 * Anything else is a TypeError with the words of `expects`. */
static const char *omg_path_arg(Value path, int *at, const char *expects) {
    if (path.tag == OMG_STR) {
        *at = OMG_HERE;
        return omg_path_of(path.v.s);
    }
    if (path.tag != OMG_LIST || path.v.l->len != 2 ||
        path.v.l->items[0].tag != OMG_INT || path.v.l->items[1].tag != OMG_STR) {
        omg_panic("TypeError", expects);
    }
    OmgFileEntry *e = omg_file_entry(path.v.l->items[0].v.i);
    const OmgStr *name = path.v.l->items[1].v.s;
    if (!e || e->fp) omg_panic("ValueError", "[folder, name]: the first is no open folder");
    if (!omg_is_name(name)) omg_panic("ValueError", "[folder, name]: the second is not the name of something in a folder");
#ifdef _WIN32
    *at = 1;
    return omg_os_in_folder(e->folder, name->data);
#else
    *at = e->folder;
    return name->data;
#endif
}

/* file_open(path, mode, permissions): the third says who may do what with
 * the file if this makes one, less what umask holds back. */
static Value omg_builtin_file_open3(Value path, Value mode, Value allowed) {
    int at;
    const char *full = omg_path_arg(path, &at, "file_open() expects (path: str, mode: str, permissions: int)");
    if (mode.tag != OMG_STR || allowed.tag != OMG_INT) {
        omg_panic("TypeError", "file_open() expects (path: str, mode: str, permissions: int)");
    }
    if (allowed.v.i < 0 || allowed.v.i > 07777) {
        omg_panic("ValueError", "file_open: permissions are 0 to 0o7777");
    }
    const char *m = mode.v.s->data;
    if (memchr(m, '\0', mode.v.s->len) != NULL) {
        omg_panic("ValueError", "invalid file mode");
    }
    int binary = strchr(m, 'b') != NULL;
    const char *fm = NULL;
    if (strcmp(m, "r") == 0 || strcmp(m, "rb") == 0) fm = binary ? "rb" : "r";
    else if (strcmp(m, "w") == 0 || strcmp(m, "wb") == 0) fm = binary ? "wb" : "w";
    else if (strcmp(m, "a") == 0 || strcmp(m, "ab") == 0) fm = binary ? "ab" : "a";
    /* Random-access binary modes (used by tools/db for paged I/O):
     *   rb+ — open existing for read+write; preserves contents.
     *   wb+ — create/truncate for read+write. */
    else if (strcmp(m, "rb+") == 0) fm = "rb+";
    else if (strcmp(m, "wb+") == 0) fm = "wb+";
    /* A file that must not be there yet. */
    else if (strcmp(m, "x") == 0 || strcmp(m, "xb") == 0) fm = "xb";
    else if (strcmp(m, "xb+") == 0) fm = "xb+";
    else omg_panic("ValueError", "invalid file mode");
    int own = omg_own_stream(full);
    if (own >= 0) fflush(stdout);
    FILE *fp = NULL;
    if (own < 0) fp = omg_os_fopen(at, full, fm, (int)allowed.v.i);
    else if (fm[0] == 'x') errno = EEXIST;
    else fp = omg_os_own_stream(own, fm[0] != 'r');
#ifdef _WIN32
    if (!fp && errno == EACCES && omg_os_is_dir(at, full)) errno = fm[0] == 'x' ? EEXIST : EISDIR;
#endif
#ifndef _WIN32
    /* Unix opens a directory to read, and then cannot read from it. */
    struct stat st;
    if (fp && fm[0] == 'r' && fstat(fileno(fp), &st) == 0 && S_ISDIR(st.st_mode)) {
        fclose(fp);
        fp = NULL;
        errno = EISDIR;
    }
#endif
    if (!fp) {
        omg_fail("FileError", omg_path_why(at, full, errno), "cannot open '%s'", full);
    }
#ifndef _WIN32
    /* A program that this one starts does not get the file. */
    fcntl(fileno(fp), F_SETFD, FD_CLOEXEC);
#endif
    int h = omg_file_alloc(fp, binary);
    omg_file_table[h - 1].own = own >= 0;
    omg_file_table[h - 1].reads = fm[0] == 'r' || strchr(fm, '+') != NULL;
    omg_file_table[h - 1].writes = fm[0] != 'r' || strchr(fm, '+') != NULL;
    return omg_int((int64_t)h);
}

/* open_dir(path): a handle for [folder, name], closed with file_close. */
static Value omg_builtin_open_dir(Value path) {
    int at;
    const char *full = omg_path_arg(path, &at, "open_dir() expects a path");
    int failed;
#ifdef _WIN32
    /* It is opened to be listed, which others may do as well, but not to
     * rename or remove it. */
    HANDLE folder = INVALID_HANDLE_VALUE;
    errno = omg_os_exists(at, full) ? ENOTDIR : ENOENT;
    if (omg_os_is_dir(at, full)) {
        wchar_t *w = omg_os_wide_path(full);
        if (w) folder = CreateFileW(w, FILE_LIST_DIRECTORY, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_EXISTING,
                                    FILE_FLAG_BACKUP_SEMANTICS | (at == OMG_HERE ? 0 : FILE_FLAG_OPEN_REPARSE_POINT), NULL);
        free(w);
        errno = EACCES;
    }
    failed = folder == INVALID_HANDLE_VALUE;
#else
    /* Whoever may use the names in a folder need not be allowed to list
     * them. */
#if defined(O_PATH)
    int how = O_PATH;
#elif defined(__linux__)
    int how = 010000000;    /* O_PATH, for those that do not define _GNU_SOURCE */
#elif defined(O_SEARCH)
    int how = O_SEARCH;
#else
    int how = O_RDONLY;
#endif
    int folder = omg_os_openat(at, full, how | O_DIRECTORY, 0);
    failed = folder < 0;
#endif
    if (failed) {
        omg_fail("FileError", omg_path_why(at, full, errno), "cannot open the folder '%s'", full);
    }
    int h = omg_file_alloc(NULL, 0);
    omg_file_table[h - 1].folder = folder;
    return omg_int((int64_t)h);
}

static Value omg_builtin_file_open(Value path, Value mode) {
    return omg_builtin_file_open3(path, mode, omg_int(0666));
}

/* Slurp the rest of `fp` into a freshly-malloc'd buffer; returns the
 * pointer in *out_buf and the byte count in *out_len. The result is 0,
 * or the reason why there is not all of it, and then no buffer. */
static int omg_slurp_file(FILE *fp, char **out_buf, size_t *out_len) {
    size_t cap = 65536, len = 0;
    /* What is left of the file and one more, so that the end shows without
     * another block. */
    int64_t left = omg_os_left(fp);
    if (left >= 65536 && (uint64_t)left < SIZE_MAX) cap = (size_t)left + 1;
    char *buf = (char *)malloc(cap);
    if (!buf && cap > 65536) { cap = 65536; buf = (char *)malloc(cap); }
    if (!buf) omg_no_memory();
    for (;;) {
        if (len == cap) {
            cap *= 2;
            char *nb = (char *)realloc(buf, cap);
            if (!nb) omg_no_memory();
            buf = nb;
        }
        int64_t got = omg_os_read(fp, buf + len, cap - len);
        if (got < 0) {
            int e = errno;
            free(buf);
            return e ? e : EIO;
        }
        if (got == 0) break;
        len += (size_t)got;
    }
    /* Trim and terminate; some callers want a NUL-terminated string. */
    char *nb = (char *)realloc(buf, len + 1);
    if (!nb) omg_no_memory();
    nb[len] = 0;
    *out_buf = nb;
    *out_len = len;
    return 0;
}

static Value omg_builtin_file_read(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "file_read() expects a handle");
    OmgFileEntry *e = omg_file_opened_to(h.v.i, "file_read", 0);
    char *buf;
    size_t len;
    int why = omg_slurp_file(e->fp, &buf, &len);
    if (why) omg_fail("FileError", why, "file_read");
    return e->binary ? omg_bytes_take(buf, len, len + 1) : omg_str_take(buf, len);
}

/* file_read(h, max): at most max bytes from where the handle stands;
 * fewer only when the file ends first. */
static Value omg_builtin_file_read2(Value h, Value maxbytes) {
    if (h.tag != OMG_INT || maxbytes.tag != OMG_INT) {
        omg_panic("TypeError", "file_read() expects (handle: int, max_bytes: int)");
    }
    if (maxbytes.v.i < 0) omg_panic("ValueError", "file_read: max_bytes must be non-negative");
    OmgFileEntry *e = omg_file_opened_to(h.v.i, "file_read", 0);
    size_t want = (size_t)maxbytes.v.i, cap = 0, len = 0;
    char *buf = NULL;
    while (len < want) {
        size_t step = want - len;
        if (step > 65536) step = 65536;
        if (len + step + 1 > cap) {
            /* As much as is wanted, but not before it is there. */
            cap = (len + step) * 2 < want ? (len + step) * 2 + 1 : want + 1;
            if (len == 0) cap = step + 1;
            char *nb = (char *)realloc(buf, cap);
            if (!nb) omg_no_memory();
            buf = nb;
        }
        int64_t got = omg_os_read(e->fp, buf + len, step);
        if (got < 0 && len == 0) {
            int why = errno;
            free(buf);
            omg_fail("FileError", why, "file_read");
        }
        if (got <= 0) break;        /* after an error the next call tells of it */
        len += (size_t)got;
    }
    if (len + 1 < cap / 2 || !buf) {
        cap = len + 1;
        char *nb = (char *)realloc(buf, cap);
        if (!nb) omg_no_memory();
        buf = nb;
    }
    if (e->binary) return omg_bytes_take(buf, len, cap);
    buf[len] = 0;
    return omg_str_take(buf, len);
}

static Value omg_builtin_file_size(Value path) {
    int at;
    const char *full = omg_path_arg(path, &at, "file_size() expects a path");
    int64_t size = 0, mtime = 0;
    if (omg_os_stat(at, full, &size, &mtime) != 0) {
        omg_fail("FileError", omg_path_why(at, full, errno), "cannot stat '%s'", full);
    }
    return omg_int(size);
}

static Value omg_builtin_file_mtime(Value path) {
    int at;
    const char *full = omg_path_arg(path, &at, "file_mtime() expects a path");
    int64_t size = 0, mtime = 0;
    if (omg_os_stat(at, full, &size, &mtime) != 0) {
        omg_fail("FileError", omg_path_why(at, full, errno), "cannot stat '%s'", full);
    }
    return omg_int(mtime);
}

/* file_info(path): what is at a path, a dict with its kind, its size,
 * the time of the last write in ms since 1970 and its permission bits.
 * None when there is nothing. A link is a link; with a true `follow` it
 * is what it leads to. */
static Value omg_builtin_file_info2(Value path, Value follow) {
    if (follow.tag != OMG_BOOL) omg_panic("TypeError", "file_info() expects (path: str, follow: bool)");
    int from;
    const char *full = omg_path_arg(path, &from, "file_info() expects (path: str, follow: bool)");
    OmgFileInfo at;
    if (omg_os_info(from, full, omg_truthy(follow), &at) != 0) {
        if (errno == ENOENT || errno == ENOTDIR) return omg_none();
        omg_fail("FileError", omg_path_why(from, full, errno), "cannot stat '%s'", full);
    }
    Value out;
    out.tag = OMG_DICT;
    out.v.d = omg_dict_alloc();
    omg_dict_set(out.v.d, "kind", omg_str(at.kind));
    omg_dict_set(out.v.d, "size", omg_int(at.size));
    omg_dict_set(out.v.d, "mtime", omg_int(at.mtime));
    omg_dict_set(out.v.d, "mode", omg_int(at.mode));
    omg_dict_set(out.v.d, "uid", omg_int(at.uid));
    omg_dict_set(out.v.d, "gid", omg_int(at.gid));
    omg_dict_set(out.v.d, "links", omg_int(at.links));
    omg_dict_set(out.v.d, "dev", omg_int(at.dev));
    omg_dict_set(out.v.d, "inode", omg_int(at.inode));
    omg_dict_set(out.v.d, "blocks", omg_int(at.blocks));
    omg_dict_set(out.v.d, "atime", omg_int(at.atime));
    omg_dict_set(out.v.d, "ctime", omg_int(at.ctime));
    omg_dict_set(out.v.d, "special", omg_str(at.special));
    omg_dict_set(out.v.d, "rdev", omg_int(at.rdev));
    omg_dict_set(out.v.d, "block_size", omg_int(at.block_size));
    return out;
}

static Value omg_builtin_file_info(Value path) {
    return omg_builtin_file_info2(path, omg_bool(0));
}

/* An error about a path, in the system's words. */
OMG_NORETURN static void omg_path_panic(const char *what, int at, const char *path) {
#ifdef _WIN32
    (void)at;
    omg_fail_win("FileError", GetLastError(), "%s '%s'", what, path);
#else
    omg_fail("FileError", omg_path_why(at, path, errno), "%s '%s'", what, path);
#endif
}

/* link_target(path): where a symbolic link leads, as it is written there. */
static Value omg_builtin_link_target(Value path) {
    int from;
    const char *full = omg_path_arg(path, &from, "link_target() expects a path string");
#ifdef _WIN32
    wchar_t *w = omg_os_wide_path(full);
    HANDLE h = !w ? INVALID_HANDLE_VALUE
             : CreateFileW(w, 0, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING,
                           FILE_FLAG_BACKUP_SEMANTICS | FILE_FLAG_OPEN_REPARSE_POINT, NULL);
    DWORD e = GetLastError(), got = 0;
    free(w);
    char *text = NULL;
    if (h != INVALID_HANDLE_VALUE) {
        /* The kind, two lengths, then where the name for the system and the
         * one for people are in the text behind; a symbolic link has flags
         * in front of that. The control code is FSCTL_GET_REPARSE_POINT. */
        static unsigned char data[16384 + 2];
        e = 0;
        if (!DeviceIoControl(h, 0x000900A8, NULL, 0, data, 16384, &got, NULL)) {
            e = GetLastError();
        } else {
            DWORD tag;
            WORD at[4];
            memcpy(&tag, data, 4);
            memcpy(at, data + 8, 8);
            if (tag == 0xA000000C || tag == 0xA0000003) {
                int k = at[3] ? 2 : 0;
                unsigned char *name = data + (tag == 0xA000000C ? 20 : 16) + at[k];
                memset(name + at[k + 1], 0, 2);
                text = omg_os_utf8((const wchar_t *)(void *)name);
            } else {
                e = 4390;       /* ERROR_NOT_A_REPARSE_POINT */
            }
        }
        CloseHandle(h);
    }
    if (!text && e == 4390) omg_panicf("FileError.WrongKind", "cannot read the link '%s': it is no link", full);
    if (!text) { SetLastError(e); omg_path_panic("cannot read the link", from, full); }
    Value out = omg_str(text);
    free(text);
    return out;
#else
    char buf[4096];
    ssize_t n = readlinkat(from, full, buf, sizeof(buf));
    if (n < 0 && errno == EINVAL) omg_panicf("FileError.WrongKind", "cannot read the link '%s': it is no link", full);
    if (n < 0) omg_path_panic("cannot read the link", from, full);
    return omg_str_n(buf, (size_t)n);
#endif
}

/* make_link(target, path): a symbolic link at `path` that leads to
 * `target`, which need not exist and is taken from the link's place. */
static Value omg_builtin_make_link(Value target, Value path) {
    if (target.tag != OMG_STR) omg_panic("TypeError", "make_link() expects (target: str, path: str)");
    if (target.v.s->len == 0 || omg_has_nul(target.v.s)) {
        omg_panic("ValueError", "make_link: a link has to lead somewhere");
    }
    int at;
    const char *full = omg_path_arg(path, &at, "make_link() expects (target: str, path: str)"), *to = target.v.s->data;
    if (!full[0]) omg_fail("FileError", ENOENT, "cannot make the link");
#ifdef _WIN32
    /* Windows wants to know whether a link will lead to a directory.
     * Making one takes a permission, or the developer mode of Windows 10
     * and later. */
    size_t dir = 0;
    if (!(to[0] == '/' || to[0] == '\\' || (to[0] && to[1] == ':'))) {
        for (size_t i = 0; full[i]; i++) if (full[i] == '/' || full[i] == '\\') dir = i + 1;
    }
    char *whole = (char *)malloc(dir + strlen(to) + 1);
    if (!whole) omg_no_memory();
    memcpy(whole, full, dir);
    strcpy(whole + dir, to);
    DWORD flags = 2 | (omg_os_is_dir(OMG_HERE, whole) ? 1 : 0);   /* ..._ALLOW_UNPRIVILEGED_CREATE */
    free(whole);
    wchar_t *wt = omg_os_wide(to), *w = omg_os_wide_path(full);
    for (wchar_t *p = wt; p && *p; p++) if (*p == L'/') *p = L'\\';     /* a link knows only that */
    int ok = wt && w && CreateSymbolicLinkW(w, wt, flags);
    DWORD e = GetLastError();
    free(wt);
    free(w);
    if (!ok) { SetLastError(e); omg_path_panic("cannot make the link", at, full); }
#else
    if (symlinkat(to, at, full) != 0) omg_path_panic("cannot make the link", at, full);
#endif
    return omg_none();
}

/* A time for a file, in ms since 1970, or none where `expects` has a text
 * for what is neither of the two. */
static void omg_file_time(Value ms, const char *who, const char *expects) {
    if (ms.tag == OMG_NONE) return;
    if (ms.tag != OMG_INT) omg_panic("TypeError", expects);
    /* From 1601, where Windows begins to count, to the end of 9999. */
    if (ms.v.i < -11644473600000LL || ms.v.i > 253402300799999LL) {
        omg_panicf("ValueError", "%s: that is no time for a file", who);
    }
}

/* Set when a file was read and written last; none leaves one of them. With
 * `follow` what a link leads to, but not in a folder. */
static int omg_os_set_times(int at, const char *full, Value read, Value written, int follow) {
#ifdef _WIN32
    wchar_t *w = omg_os_wide_path(full);
    HANDLE h = !w ? INVALID_HANDLE_VALUE
             : CreateFileW(w, FILE_WRITE_ATTRIBUTES, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL,
                           OPEN_EXISTING,
                           FILE_FLAG_BACKUP_SEMANTICS | (follow && at == OMG_HERE ? 0 : FILE_FLAG_OPEN_REPARSE_POINT), NULL);
    DWORD e = GetLastError();
    free(w);
    int ok = 0;
    if (h != INVALID_HANDLE_VALUE) {
        Value ms[2] = { read, written };
        FILETIME ft[2];
        for (int i = 0; i < 2; i++) {
            uint64_t t = ms[i].tag == OMG_INT ? (uint64_t)(ms[i].v.i * 10000 + 116444736000000000LL) : 0;
            ft[i].dwLowDateTime = (DWORD)t;
            ft[i].dwHighDateTime = (DWORD)(t >> 32);
        }
        ok = SetFileTime(h, NULL, read.tag == OMG_INT ? &ft[0] : NULL, written.tag == OMG_INT ? &ft[1] : NULL);
        e = GetLastError();
        CloseHandle(h);
    }
    if (!ok) SetLastError(e);
    return ok;
#else
    Value ms[2] = { read, written };
    struct timespec t[2];
    for (int i = 0; i < 2; i++) {
        t[i].tv_sec = 0;
        t[i].tv_nsec = UTIME_OMIT;
        if (ms[i].tag != OMG_INT) continue;
        int64_t sec = ms[i].v.i / 1000, rest = ms[i].v.i % 1000;
        if (rest < 0) { sec--; rest += 1000; }
        t[i].tv_sec = (time_t)sec;
        t[i].tv_nsec = (long)(rest * 1000000);
    }
    return utimensat(at, full, t, follow ? OMG_NO_FOLLOW(at) : AT_SYMLINK_NOFOLLOW) == 0;
#endif
}

/* file_set_mtime(path, ms): when a file was written last, in ms since
 * 1970, as file_mtime gives it. */
static Value omg_builtin_file_set_mtime(Value path, Value ms_v) {
    if (ms_v.tag != OMG_INT) omg_panic("TypeError", "file_set_mtime() expects (path: str, ms: int)");
    omg_file_time(ms_v, "file_set_mtime", "");
    int at;
    const char *full = omg_path_arg(path, &at, "file_set_mtime() expects (path: str, ms: int)");
    if (!omg_os_set_times(at, full, omg_none(), ms_v, 1)) omg_path_panic("cannot set the time of", at, full);
    return omg_none();
}

/* file_set_times(path, read, written): the same with the time of the last
 * read; none leaves one as it is. With false as a fourth argument those of a
 * link itself, and not of what it leads to. */
static Value omg_builtin_file_set_times4(Value path, Value read, Value written, Value follow) {
    static const char *const expects = "file_set_times() expects (path: str, read: int or none, written: int or none, follow: bool)";
    if (follow.tag != OMG_BOOL) omg_panic("TypeError", expects);
    omg_file_time(read, "file_set_times", expects);
    omg_file_time(written, "file_set_times", expects);
    int at;
    const char *full = omg_path_arg(path, &at, expects);
    if (!omg_os_set_times(at, full, read, written, omg_truthy(follow))) omg_path_panic("cannot set the times of", at, full);
    return omg_none();
}

static Value omg_builtin_file_set_times(Value path, Value read, Value written) {
    return omg_builtin_file_set_times4(path, read, written, omg_bool(1));
}

#ifdef _WIN32
/* Is there a folder with this name? A link to one is none. */
static int omg_real_dir(const char *path) {
    DWORD a = omg_os_attrs(path);
    return a != INVALID_FILE_ATTRIBUTES && (a & (FILE_ATTRIBUTE_DIRECTORY | FILE_ATTRIBUTE_REPARSE_POINT)) == FILE_ATTRIBUTE_DIRECTORY;
}

/* Why nothing could be made at `path`. Some calls say no more than that
 * something is wrong when it is a place below a file: that is not there. */
static DWORD omg_place_why(const char *path, DWORD why) {
    size_t n = strlen(path);
    if (why != ERROR_INVALID_PARAMETER) return why;
    while (n > 0 && path[n - 1] != '/' && path[n - 1] != '\\') n--;
    if (n < 2) return why;
    char *folder = (char *)malloc(n);
    if (!folder) return why;
    memcpy(folder, path, n - 1);
    folder[n - 1] = 0;
    DWORD a = omg_os_attrs(folder);
    free(folder);
    return a == INVALID_FILE_ATTRIBUTES || !(a & FILE_ATTRIBUTE_DIRECTORY) ? ERROR_PATH_NOT_FOUND : why;
}
#endif

/* make_hard_link(old, new): one more name for a file, which is as much its
 * name as the first. For a link: for the link itself. */
static Value omg_builtin_make_hard_link(Value old, Value path) {
    int from, at;
    const char *was = omg_path_arg(old, &from, "make_hard_link() expects (old: str, new: str)");
    const char *full = omg_path_arg(path, &at, "make_hard_link() expects (old: str, new: str)");
#ifdef _WIN32
    wchar_t *w = omg_os_wide_path(was), *wn = omg_os_wide_path(full);
    int ok = w && wn && CreateHardLinkW(wn, w, NULL);
    DWORD e = ok ? 0 : omg_place_why(full, GetLastError());
    free(w);
    free(wn);
    if (!ok) { SetLastError(e); omg_path_panic("make_hard_link: cannot make", at, full); }
#else
    if (linkat(from, was, at, full, 0) != 0) omg_path_panic("make_hard_link: cannot make", at, full);
#endif
    return omg_none();
}

/* make_fifo(path, permissions): a pipe with a name. */
static Value omg_builtin_make_fifo(Value path, Value allowed) {
    if (allowed.tag != OMG_INT) omg_panic("TypeError", "make_fifo() expects (path: str, permissions: int)");
    if (allowed.v.i < 0 || allowed.v.i > 07777) omg_panic("ValueError", "make_fifo: permissions are 0 to 0o7777");
    int at;
    const char *full = omg_path_arg(path, &at, "make_fifo() expects (path: str, permissions: int)");
#if defined(_WIN32)
    SetLastError(ERROR_NOT_SUPPORTED);
    int failed = 1;
#elif defined(__APPLE__)
    /* Only macOS 13 and later can do it in a folder. */
    int failed = at == OMG_HERE ? mkfifo(full, (mode_t)allowed.v.i) : (errno = ENOTSUP, -1);
#else
    int failed = mkfifoat(at, full, (mode_t)allowed.v.i);
#endif
    if (failed) omg_path_panic("cannot make the pipe", at, full);
    return omg_none();
}

/* disk_space(path): how large the disk is that a path is on, how much of
 * it is in use, and how much this user can still write, in bytes; then
 * how many files it can hold and can still take (0 on Windows, which has
 * no such limit), and the size of its blocks. */
static Value omg_builtin_disk_space(Value path) {
    int from;
    const char *full = omg_path_arg(path, &from, "disk_space() expects a path string");
    int64_t total, used, left, files = 0, files_left = 0, unit = 0;
#ifdef _WIN32
    wchar_t *w = omg_os_wide_path(full);
    ULARGE_INTEGER mine, all, all_left;
    int ok = w != NULL;
    if (ok) {
        DWORD a = GetFileAttributesW(w);
        ok = a != INVALID_FILE_ATTRIBUTES;
        if (ok && !(a & FILE_ATTRIBUTE_DIRECTORY)) {
            /* Only a directory can be asked: take the one the file is in. */
            wchar_t *end = w;
            for (wchar_t *p = w; *p; p++) if (*p == L'\\' || *p == L'/') end = p + 1;
            *end = 0;
        }
        ok = ok && GetDiskFreeSpaceExW(w, &mine, &all, &all_left);
    }
    DWORD e = GetLastError();
    DWORD sectors, bytes, unused, clusters;
    if (ok && GetDiskFreeSpaceW(w, &sectors, &bytes, &unused, &clusters)) {
        unit = (int64_t)sectors * (int64_t)bytes;
    }
    free(w);
    if (!ok) omg_fail_win("FileError", e, "cannot tell the space at '%s'", full);
    total = (int64_t)all.QuadPart;
    used = (int64_t)(all.QuadPart - all_left.QuadPart);
    left = (int64_t)mine.QuadPart;
#else
    /* No call for this takes a folder and a name. */
    int fd = from == OMG_HERE ? -1 : omg_os_openat(from, full, O_RDONLY | O_NONBLOCK | O_NOCTTY, 0);
#ifdef __APPLE__
    /* Its statvfs counts blocks with 32 bits. */
    struct statfs at;
    int failed = from == OMG_HERE ? statfs(full, &at) : fd < 0 ? -1 : fstatfs(fd, &at);
    unit = (int64_t)at.f_bsize;
#else
    struct statvfs at;
    int failed = from == OMG_HERE ? statvfs(full, &at) : fd < 0 ? -1 : fstatvfs(fd, &at);
    unit = (int64_t)(at.f_frsize ? at.f_frsize : at.f_bsize);
#endif
    if (fd >= 0) { int e = errno; close(fd); errno = e; }
    if (failed) {
        omg_fail("FileError", omg_path_why(from, full, errno), "cannot tell the space at '%s'", full);
    }
    total = (int64_t)at.f_blocks * unit;
    used = (int64_t)(at.f_blocks - at.f_bfree) * unit;
    left = (int64_t)at.f_bavail * unit;
    files = (int64_t)at.f_files;
    files_left = (int64_t)at.f_ffree;
#endif
    Value out;
    out.tag = OMG_DICT;
    out.v.d = omg_dict_alloc();
    omg_dict_set(out.v.d, "total", omg_int(total));
    omg_dict_set(out.v.d, "used", omg_int(used));
    omg_dict_set(out.v.d, "free", omg_int(left));
    omg_dict_set(out.v.d, "files", omg_int(files));
    omg_dict_set(out.v.d, "files_free", omg_int(files_left));
    omg_dict_set(out.v.d, "block_size", omg_int(unit));
    return out;
}

/* user_ids(): the numbers of the user this program runs as and of the
 * groups it is in, as the system looks at them when it opens something. */
static Value omg_builtin_user_ids(void) {
#ifdef _WIN32
    omg_panic("SystemError.Unsupported", "user_ids: users have no numbers on Windows");
    return omg_none();
#else
    int n = getgroups(0, NULL);
    if (n < 0) n = 0;
    gid_t *groups = (gid_t *)malloc(((size_t)n + 1) * sizeof(gid_t));
    if (!groups) omg_no_memory();
    n = getgroups(n, groups);
    Value list = omg_list_new();
    for (int i = 0; i < n; i++) omg_list_push(list.v.l, omg_int((int64_t)groups[i]));
    free(groups);
    Value d;
    d.tag = OMG_DICT;
    d.v.d = omg_dict_alloc();
    omg_dict_set(d.v.d, "uid", omg_int((int64_t)geteuid()));
    omg_dict_set(d.v.d, "gid", omg_int((int64_t)getegid()));
    omg_dict_set(d.v.d, "groups", list);
    return d;
#endif
}

/* file_set_owner(path, uid, gid): whom a file belongs to. -1 leaves the
 * user or the group as it is. A link is given away itself, not what it
 * points to. */
static Value omg_builtin_file_set_owner(Value path, Value uid, Value gid) {
    if (uid.tag != OMG_INT || gid.tag != OMG_INT) {
        omg_panic("TypeError", "file_set_owner() expects (path: str, uid: int, gid: int)");
    }
    if (uid.v.i < -1 || gid.v.i < -1 || uid.v.i >= 0xFFFFFFFFLL || gid.v.i >= 0xFFFFFFFFLL) {
        omg_panic("ValueError", "file_set_owner: there is no such user or group");
    }
    int at;
    const char *full = omg_path_arg(path, &at, "file_set_owner() expects (path: str, uid: int, gid: int)");
#ifdef _WIN32
    SetLastError(ERROR_NOT_SUPPORTED);
    omg_path_panic("cannot set the owner of", at, full);
#else
    if (fchownat(at, full, (uid_t)uid.v.i, (gid_t)gid.v.i, AT_SYMLINK_NOFOLLOW) != 0) {
        omg_path_panic("cannot set the owner of", at, full);
    }
#endif
    return omg_none();
}

/* umask(): the permissions that a new file does not get, and
 * umask(mask), which sets them and returns the ones before. Windows has
 * no such thing: always 0. */
static Value omg_builtin_umask1(Value mask) {
    if (mask.tag != OMG_INT) omg_panic("TypeError", "umask() expects an integer");
    if (mask.v.i < 0 || mask.v.i > 0777) omg_panic("ValueError", "umask: the mask is a number from 0 to 0o777");
#ifdef _WIN32
    return omg_int(0);
#else
    return omg_int((int64_t)umask((mode_t)mask.v.i));
#endif
}

static Value omg_builtin_umask(void) {
    Value mask = omg_builtin_umask1(omg_int(0));
    omg_builtin_umask1(mask);
    return mask;
}

/* The answer of file_write: how much was written, all of it unless `why`
 * says what was in the way. */
static Value omg_file_wrote(int why, size_t n) {
    if (why) omg_fail("FileError", why, "file_write");
    return omg_int((int64_t)n);
}

static Value omg_builtin_file_write(Value h, Value data) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "file_write() expects a handle");
    OmgFileEntry *e = omg_file_opened_to(h.v.i, "file_write", 1);
    if (e->own) fflush(stdout);     /* what `emit` wrote before comes first */
    if (e->binary) {
        if (data.tag == OMG_BYTES) {
            size_t n = (size_t)data.v.y->len;
            return omg_file_wrote(omg_os_write_all(e->fp, data.v.y->data, n), n);
        }
        if (data.tag != OMG_LIST) omg_panic("TypeError", "file_write() binary handle expects list");
        OmgList *l = data.v.l;
        unsigned char *buf = NULL;
        if (l->len > 0) {
            buf = (unsigned char *)malloc(l->len);
            if (!buf) omg_no_memory();
            for (int i = 0; i < l->len; i++) {
                if (l->items[i].tag != OMG_INT || l->items[i].v.i < 0 || l->items[i].v.i > 255) {
                    free(buf);
                    omg_panic("TypeError", "file_write() expects bytes 0-255");
                }
                buf[i] = (unsigned char)l->items[i].v.i;
            }
        }
        int why = omg_os_write_all(e->fp, buf, l->len);
        free(buf);
        return omg_file_wrote(why, l->len);
    }
    if (data.tag != OMG_STR) omg_panic("TypeError", "file_write() text handle expects string");
    size_t n = data.v.s->len;
    return omg_file_wrote(omg_os_write_all(e->fp, data.v.s->data, n), n);
}

static Value omg_builtin_file_close(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "file_close() expects handle");
    OmgFileEntry *e = omg_file_entry(h.v.i);
    if (!e) omg_panic("ValueError", "invalid file handle");
    if (!e->fp) {
        e->valid = 0;
#ifdef _WIN32
        CloseHandle(e->folder);
#else
        close(e->folder);
#endif
        return omg_none();
    }
    /* Some disks say only now that something did not reach them. */
    int writes = e->writes;
    int why = fclose(e->fp) != 0 ? errno : 0;
    e->fp = NULL;
    e->valid = 0;
    if (why && writes && why != EINTR && why != EBADF) {
        omg_fail("FileError", why, "file_close");
    }
    return omg_none();
}

/* file_seek(handle, offset): seek the handle to `offset` bytes from
 * the start of the file. Negative offsets rejected. Returns the new
 * absolute position (always equals `offset` on success). */
static Value omg_builtin_file_seek(Value h, Value off) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "file_seek() expects a handle");
    if (off.tag != OMG_INT) omg_panic("TypeError", "file_seek() expects an integer offset");
    if (off.v.i < 0) omg_panic("ValueError", "file_seek() expects a non-negative offset");
    OmgFileEntry *e = omg_file_get(h.v.i);
    if (!e) omg_panic("ValueError", "invalid file handle");
    if (omg_os_seek(e->fp, off.v.i) != 0) {
        omg_fail("FileError", errno, "file_seek");
    }
    return omg_int(off.v.i);
}

/* file_tell(handle): current absolute byte position of the handle. */
/* file_sync(h): wait until the disk has what was written to a file; for a
 * folder from open_dir, the names in it. */
static Value omg_builtin_file_sync(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "file_sync() expects a handle");
    OmgFileEntry *e = omg_file_entry(h.v.i);
    if (!e) omg_panic("ValueError", "invalid file handle");
    if (e->own) fflush(stdout);
#ifdef _WIN32
    /* The names in a folder are in the journal of NTFS, and there is nothing
     * that a program could wait for. */
    if (e->fp && !FlushFileBuffers((HANDLE)_get_osfhandle(_fileno(e->fp)))) {
        omg_fail_win("FileError", GetLastError(), "file_sync");
    }
#else
    int fd = e->fp ? fileno(e->fp) : omg_os_openat(e->folder, ".", O_RDONLY | O_DIRECTORY, 0);
    int failed = fd < 0;
#ifdef F_FULLFSYNC
    /* On macOS fsync leaves it in the memory of the disk. */
    if (!failed) failed = fcntl(fd, F_FULLFSYNC) != 0 && fsync(fd) != 0;
#else
    if (!failed) failed = fsync(fd) != 0;
#endif
    int why = errno;
    if (!e->fp && fd >= 0) close(fd);
    if (failed) omg_fail("FileError", why, "file_sync");
#endif
    return omg_none();
}

/* disk_sync(): wait until all disks have everything that was written. */
static Value omg_builtin_disk_sync(void) {
    fflush(stdout);
#ifdef _WIN32
    omg_panic("FileError.Unsupported", "disk_sync: Windows does not let a program do that");
#else
    sync();
#endif
    return omg_none();
}

/* file_truncate(h, size): cut a file to that length, or make it that long
 * with zeros. Where the handle stands stays the same. */
static Value omg_builtin_file_truncate(Value h, Value size) {
    if (h.tag != OMG_INT || size.tag != OMG_INT) {
        omg_panic("TypeError", "file_truncate() expects (handle: int, size: int)");
    }
    if (size.v.i < 0) omg_panic("ValueError", "file_truncate: a file has no negative length");
    OmgFileEntry *e = omg_file_opened_to(h.v.i, "file_truncate", 1);
#ifdef _WIN32
    HANDLE file = (HANDLE)_get_osfhandle(_fileno(e->fp));
    LARGE_INTEGER none, was, end;
    none.QuadPart = 0;
    end.QuadPart = size.v.i;
    int ok = SetFilePointerEx(file, none, &was, FILE_CURRENT) &&
             SetFilePointerEx(file, end, NULL, FILE_BEGIN);
    if (ok) {
        ok = SetEndOfFile(file);
        DWORD why = GetLastError();
        if (!ok && why == ERROR_ACCESS_DENIED) {
            /* A file that was opened to append has the right to do that and no
             * other, so the same file is opened once more to write. */
            HANDLE again = ReOpenFile(file, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0);
            ok = again != INVALID_HANDLE_VALUE && SetFilePointerEx(again, end, NULL, FILE_BEGIN) && SetEndOfFile(again);
            why = GetLastError();
            if (again != INVALID_HANDLE_VALUE) CloseHandle(again);
        }
        SetFilePointerEx(file, was, NULL, FILE_BEGIN);
        SetLastError(why);
    }
    if (!ok) omg_fail_win("FileError", GetLastError(), "file_truncate");
#else
    if (ftruncate(fileno(e->fp), (off_t)size.v.i) != 0) {
        omg_fail("FileError", errno, "file_truncate");
    }
#endif
    return omg_none();
}

static Value omg_builtin_file_tell(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "file_tell() expects a handle");
    OmgFileEntry *e = omg_file_get(h.v.i);
    if (!e) omg_panic("ValueError", "invalid file handle");
    int64_t pos = omg_os_tell(e->fp);
    if (pos < 0) {
        omg_fail("FileError", errno, "file_tell");
    }
    return omg_int(pos);
}

static Value omg_builtin_read_file(Value path) {
    int at;
    const char *full = omg_path_arg(path, &at, "read_file() expects a file path");
    FILE *fp = omg_os_fopen(at, full, "r", 0);
    if (!fp) {
#ifdef _WIN32
        if (errno == EACCES && omg_os_is_dir(at, full)) errno = EISDIR;
#endif
        omg_fail("FileError", omg_path_why(at, full, errno), "failed to read '%s'", full);
    }
    char *buf;
    size_t len;
    int why = omg_slurp_file(fp, &buf, &len);
    fclose(fp);
    if (why) {
        omg_fail("FileError", omg_path_why(at, full, why), "failed to read '%s'", full);
    }
    return omg_str_take(buf, len);
}

static Value omg_builtin_file_exists(Value path) {
    int at;
    const char *full = omg_path_arg(path, &at, "file_exists() expects a path");
    return omg_bool(omg_os_exists(at, full));
}

static Value omg_builtin_is_dir(Value path) {
    int at;
    const char *full = omg_path_arg(path, &at, "is_dir() expects a path");
    return omg_bool(omg_os_is_dir(at, full));
}

static int omg_order_texts(const void *a, const void *b) {
    const OmgStr *x = ((const Value *)a)->v.s, *y = ((const Value *)b)->v.s;
    return omg_str_cmp_raw(x->data, x->len, y->data, y->len);
}

static Value omg_builtin_read_dir(Value path) {
    int at;
    const char *full = omg_path_arg(path, &at, "read_dir() expects a directory path");
    if (!full[0]) omg_fail("FileError", ENOENT, "cannot read directory");
    Value out;
#ifdef _WIN32
    if (omg_os_link_there(at, full)) omg_panicf("FileError.WrongKind", "cannot read directory '%s': a link", full);
    /* FindFirstFile wants a pattern: "<dir>\*". */
    size_t flen = strlen(full);
    char *pattern = (char *)malloc(flen + 3);
    if (!pattern) omg_no_memory();
    memcpy(pattern, full, flen);
    if (flen > 0 && full[flen - 1] != '/' && full[flen - 1] != '\\') pattern[flen++] = '\\';
    pattern[flen++] = '*';
    pattern[flen] = 0;
    wchar_t *wpattern = omg_os_wide_path(pattern);
    free(pattern);
    WIN32_FIND_DATAW fd;
    HANDLE find = wpattern ? FindFirstFileW(wpattern, &fd) : INVALID_HANDLE_VALUE;
    free(wpattern);
    if (find == INVALID_HANDLE_VALUE) {
        DWORD err = GetLastError();
        if (omg_os_exists(at, full) && !omg_os_is_dir(at, full)) err = 267;     /* ERROR_DIRECTORY */
        omg_fail_win("FileError", err, "cannot read directory '%s'", full);
    }
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc(8);
    do {
        if (wcscmp(fd.cFileName, L".") == 0 || wcscmp(fd.cFileName, L"..") == 0) continue;
        char *copy = omg_os_utf8(fd.cFileName);
        if (!copy) omg_no_memory();
        omg_list_push(out.v.l, omg_str_take(copy, strlen(copy)));
    } while (FindNextFileW(find, &fd));
    FindClose(find);
#else
    int from = omg_os_openat(at, full, O_RDONLY | O_DIRECTORY, 0);
    DIR *dir = from < 0 ? NULL : fdopendir(from);
    if (!dir) {
        omg_fail("FileError", omg_path_why(at, full, errno), "cannot read directory '%s'", full);
    }
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc(8);
    struct dirent *de;
    while ((de = readdir(dir)) != NULL) {
        if (strcmp(de->d_name, ".") == 0 || strcmp(de->d_name, "..") == 0) continue;
        omg_list_push(out.v.l, omg_str_n(de->d_name, strlen(de->d_name)));
    }
    closedir(dir);
#endif
    if (out.v.l->len > 1) qsort(out.v.l->items, (size_t)out.v.l->len, sizeof(Value), omg_order_texts);
    return out;
}

/* Forward declaration so omg_call_builtin can recurse into itself. */
static Value omg_call_builtin(Value name, Value args);

static Value omg_builtin_make_dir(Value path) {
    int at;
    const char *full = omg_path_arg(path, &at, "make_dir() expects a path");
    size_t len = strlen(full);
    if (len == 0) omg_fail("FileError", ENOENT, "cannot create directory");
    char *buf = (char *)malloc(len + 1);
    if (!buf) omg_no_memory();
    memcpy(buf, full, len + 1);
    while (len > 0 && omg_is_mark(buf[len - 1])) {
        buf[--len] = 0;
    }
    /* mkdir each prefix; ignore EEXIST. A name in a folder has none. */
    for (size_t i = at == OMG_HERE ? 1 : len; i <= len; i++) {
        if (i == len || omg_is_mark(buf[i])) {
            char saved = buf[i];
            buf[i] = 0;
            if (omg_os_mkdir(at, buf) != 0) {
                int why = errno;
                free(buf);
                omg_fail("FileError", omg_path_why(at, full, why), "cannot create directory '%s'", full);
            }
            buf[i] = saved;
        }
    }
    free(buf);
    return omg_bool(1);
}

/* chmod(path, mode) — set a file's permission bits (0o755 is 493). The
 * native back end writes executables itself and has to mark them
 * runnable. Windows has one of these bits: may the file be written? A folder
 * that is read-only means something else there, so it stays as it is. */
static Value omg_builtin_chmod(Value path, Value mode) {
    if (mode.tag != OMG_INT) omg_panic("TypeError", "chmod() expects (path, int)");
    int at;
    const char *full = omg_path_arg(path, &at, "chmod() expects (path, int)");
#ifdef _WIN32
    DWORD a = omg_os_attrs(full);
    if (a == INVALID_FILE_ATTRIBUTES) {
        omg_panicf("FileError.NotFound", "cannot chmod '%s': no such file", full);
    }
    DWORD wanted = mode.v.i & 0200 ? a & ~(DWORD)FILE_ATTRIBUTE_READONLY : a | FILE_ATTRIBUTE_READONLY;
    if (wanted != a && !(a & FILE_ATTRIBUTE_DIRECTORY)) {
        wchar_t *w = omg_os_wide_path(full);
        BOOL ok = w && SetFileAttributesW(w, wanted);
        DWORD err = GetLastError();
        free(w);
        if (!ok) omg_fail_win("FileError", err, "cannot chmod '%s'", full);
    }
#else
#ifndef __linux__
    /* A name in a folder that is a link: Linux refuses, macOS changes the
     * mode of the link itself, which nothing ever looks at. */
    struct stat st;
    if (at != OMG_HERE && fstatat(at, full, &st, AT_SYMLINK_NOFOLLOW) == 0 && S_ISLNK(st.st_mode)) {
        omg_fail("FileError", ENOTSUP, "cannot chmod '%s'", full);
    }
#endif
    if (fchmodat(at, full, (mode_t)mode.v.i, OMG_NO_FOLLOW(at)) != 0) {
        omg_fail("FileError", omg_path_why(at, full, errno), "cannot chmod '%s'", full);
    }
#endif
    return omg_bool(1);
}

#ifdef _WIN32
/* Change a file through a handle that may delete it, whoever has it open and
 * also when it is read-only: Windows can do that from version 1809 of Windows 10
 * on, and on its own disks (NTFS). */
static int omg_change_open(const wchar_t *w, int what, void *data, DWORD size) {
    HANDLE h = CreateFileW(w, DELETE, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING,
                           FILE_FLAG_BACKUP_SEMANTICS | FILE_FLAG_OPEN_REPARSE_POINT, NULL);
    if (h == INVALID_HANDLE_VALUE) return 0;
    BOOL ok = SetFileInformationByHandle(h, (FILE_INFO_BY_HANDLE_CLASS)what, data, size);
    CloseHandle(h);
    return ok != 0;
}

/* DeleteFileW, or RemoveDirectoryW for a folder and a link to one. A file that
 * is read-only goes too, as elsewhere. Returns 0 or the error. */
static DWORD omg_delete(const wchar_t *w, int folder) {
    if (folder ? RemoveDirectoryW(w) : DeleteFileW(w)) return 0;
    DWORD err = GetLastError(), a = GetFileAttributesW(w);
    if (err != ERROR_ACCESS_DENIED || a == INVALID_FILE_ATTRIBUTES ||
        (a & (FILE_ATTRIBUTE_READONLY | FILE_ATTRIBUTE_DIRECTORY)) != FILE_ATTRIBUTE_READONLY) return err;
    ULONG how = 19;                 /* delete it, also when open, also when read-only */
    if (omg_change_open(w, 21 /* FileDispositionInfoEx */, &how, sizeof how)) return 0;
    if (!SetFileAttributesW(w, a & ~(DWORD)FILE_ATTRIBUTE_READONLY)) return err;
    if (DeleteFileW(w)) return 0;
    SetFileAttributesW(w, a);
    return err;
}

/* MoveFileExW, which replaces a file by a file. That is refused when somebody
 * has the old file open, or when it may not be written; elsewhere neither
 * matters. Returns 0 or the error. */
static DWORD omg_move(const wchar_t *wold, const wchar_t *wnew) {
    if (MoveFileExW(wold, wnew, MOVEFILE_REPLACE_EXISTING)) return 0;
    DWORD err = GetLastError(), there = GetFileAttributesW(wnew);
    if (err != ERROR_ACCESS_DENIED || there == INVALID_FILE_ATTRIBUTES || (there & FILE_ATTRIBUTE_DIRECTORY)) return err;
    typedef struct { DWORD how; HANDLE folder; DWORD bytes; wchar_t name[1]; } Rename;     /* FILE_RENAME_INFO */
    size_t n = wcslen(wnew) * sizeof(wchar_t), size = sizeof(Rename) + n;
    Rename *r = (Rename *)calloc(1, size);
    if (!r) return err;
    r->how = 67;                    /* replace it, also when open, also when read-only */
    r->bytes = (DWORD)n;
    memcpy(r->name, wnew, n);
    int done = omg_change_open(wold, 22 /* FileRenameInfoEx */, r, (DWORD)size);
    free(r);
    if (done) return 0;
    if (!(there & FILE_ATTRIBUTE_READONLY) || !SetFileAttributesW(wnew, there & ~(DWORD)FILE_ATTRIBUTE_READONLY)) return err;
    if (MoveFileExW(wold, wnew, MOVEFILE_REPLACE_EXISTING)) return 0;
    SetFileAttributesW(wnew, there);
    return err;
}
#endif

/* file_remove(path) takes away a file or a link, whatever that leads
 * to, and remove_dir(path) a directory with nothing in it. */
static Value omg_remove(Value path, int dir) {
    int at;
    const char *full = omg_path_arg(path, &at, dir ? "remove_dir() expects a path" : "file_remove() expects a path");
    if (!full[0]) omg_fail("FileError", ENOENT, "cannot remove");
#ifdef _WIN32
    wchar_t *w = omg_os_wide_path(full);
    if (!w) {
        omg_panicf("FileError.NotFound", "cannot remove '%s': invalid path", full);
    }
    /* A link to a directory is a directory of its own kind here, which
     * DeleteFileW does not take. */
    DWORD a = GetFileAttributesW(w), linked = FILE_ATTRIBUTE_DIRECTORY | FILE_ATTRIBUTE_REPARSE_POINT;
    int dir_link = a != INVALID_FILE_ATTRIBUTES && (a & linked) == linked;
    int is_dir = a == INVALID_FILE_ATTRIBUTES || (a & linked) == FILE_ATTRIBUTE_DIRECTORY;
    if (dir && !is_dir) {
        free(w);
        omg_panicf("FileError.WrongKind", "cannot remove '%s': not a directory", full);
    }
    DWORD err = omg_delete(w, dir || dir_link);
    free(w);
    if (err) {
        /* For a folder it says no more than that access is denied. */
        if (err == ERROR_ACCESS_DENIED && !dir && omg_os_is_dir(at, full)) err = 336;
        omg_fail_win("FileError", err, "cannot remove '%s'", full);
    }
#else
    if (unlinkat(at, full, dir ? AT_REMOVEDIR : 0) != 0) {
        /* Linux says that it is a folder, the others only that it may not be. */
        int why = errno;
        if (why == EPERM && !dir && omg_os_is_dir(at, full)) why = EISDIR;
        omg_fail("FileError", omg_path_why(at, full, why), "cannot remove '%s'", full);
    }
#endif
    return omg_none();
}

static Value omg_builtin_file_remove(Value path) { return omg_remove(path, 0); }
static Value omg_builtin_remove_dir(Value path) { return omg_remove(path, 1); }

static Value omg_builtin_file_rename(Value old_path, Value new_path) {
    int old_at, new_at;
    const char *full_old = omg_path_arg(old_path, &old_at, "file_rename() expects (old_path, new_path)");
    const char *full_new = omg_path_arg(new_path, &new_at, "file_rename() expects (old_path, new_path)");
    if (!full_old[0] || !full_new[0]) omg_fail("FileError", ENOENT, "cannot rename");
#ifdef _WIN32
    wchar_t *wold = omg_os_wide_path(full_old);
    wchar_t *wnew = omg_os_wide_path(full_new);
    if (!wold || !wnew) {
        free(wold);
        free(wnew);
        omg_panicf("FileError.NotFound", "cannot rename '%s': invalid path", full_old);
    }
    /* What has the new name already is replaced, as on other systems: a file by a
     * file and an empty folder by a folder. Windows would also put a folder where
     * a file is, and no folder where another is. */
    int folder = omg_real_dir(full_old);
    DWORD there = folder ? omg_os_attrs(full_new) : INVALID_FILE_ATTRIBUTES;
    DWORD err = 0;
    if (there != INVALID_FILE_ATTRIBUTES && !(there & FILE_ATTRIBUTE_DIRECTORY)) err = ERROR_DIRECTORY;
    else if ((err = omg_move(wold, wnew)) != 0) err = omg_place_why(full_new, err);
    if ((err == ERROR_ACCESS_DENIED || err == ERROR_FILE_EXISTS || err == ERROR_ALREADY_EXISTS) && omg_real_dir(full_new)) {
        if (!folder) {
            if (omg_os_attrs(full_old) != INVALID_FILE_ATTRIBUTES) err = 336;       /* ERROR_DIRECTORY_NOT_SUPPORTED */
        } else if (!RemoveDirectoryW(wnew)) {
            if (GetLastError() == ERROR_DIR_NOT_EMPTY) err = ERROR_DIR_NOT_EMPTY;
        } else {
            err = MoveFileExW(wold, wnew, MOVEFILE_REPLACE_EXISTING) ? 0 : GetLastError();
        }
    }
    free(wnew);
    free(wold);
    if (err) {
        omg_fail_win("FileError", err, "cannot rename '%s' to '%s'", full_old, full_new);
    }
#else
    if (renameat(old_at, full_old, new_at, full_new) != 0) {
        omg_fail("FileError", omg_path_why(old_at, full_old, omg_path_why(new_at, full_new, errno)),
                 "cannot rename '%s' to '%s'", full_old, full_new);
    }
#endif
    return omg_none();
}

static Value omg_builtin_env_get(Value name) {
    if (name.tag != OMG_STR) {
        omg_panic("TypeError", "env_get() expects a string");
    }
    const char *s = name.v.s->data;
    size_t len = name.v.s->len;
    if (len == 0 || memchr(s, '\0', len) != NULL || memchr(s, '=', len) != NULL) {
        return omg_none();
    }
#ifdef _WIN32
    wchar_t *wname = omg_os_wide(s);
    if (!wname) return omg_none();
    SetLastError(0);
    DWORD n = GetEnvironmentVariableW(wname, NULL, 0);
    if (n == 0) {
        DWORD err = GetLastError();
        free(wname);
        if (err == 0) return omg_str("");
        return omg_none();
    }
    for (;;) {
        wchar_t *wval = (wchar_t *)malloc(((size_t)n + 1) * sizeof(wchar_t));
        if (!wval) { free(wname); omg_no_memory(); }
        wval[0] = 0;
        SetLastError(0);
        DWORD got = GetEnvironmentVariableW(wname, wval, n);
        if (got == 0) {
            DWORD err = GetLastError();
            free(wval);
            free(wname);
            if (err == 0) return omg_str("");
            return omg_none();
        }
        if (got < n) {
            wval[got] = 0;
            char *utf8 = omg_os_utf8(wval);
            free(wval);
            free(wname);
            if (!utf8) return omg_str("");
            return omg_str_take(utf8, strlen(utf8));
        }
        free(wval);
        n = got;
    }
#else
    const char *val = getenv(s);
    if (!val) return omg_none();
    return omg_str(val);
#endif
}

/* === Sockets and pipes =================================================== */

/* Behind one table: a passive listener (the result of tcp_listen), a
 * connected stream (the result of accept/connect), and our ends of the
 * pipes to a program that process_start started. The kind decides which
 * calls are valid on the handle. The handles of files start at 1 and
 * these at OMG_SOCK_BASE + 1, so that a handle says which it is, and
 * tcp_poll, tcp_read and tcp_write take both.
 *
 * A socket starts out blocking. tcp_nonblocking(h, true) changes that
 * for one socket: tcp_accept and tcp_read then return false when there
 * is nothing to take yet, and tcp_write sends what there is room for.
 * tcp_poll waits for many sockets at once. */
#ifdef _WIN32
typedef SOCKET omg_sock_t;
#define OMG_SOCK_BAD(fd)            ((fd) == INVALID_SOCKET)
#define OMG_SOCK_NONE               INVALID_SOCKET
#define omg_sock_close(fd)          closesocket(fd)
#define omg_sock_read(fd, buf, n)   recv((fd), (char *)(buf), (int)((n) > 0x40000000 ? 0x40000000 : (n)), 0)
#define omg_sock_write(fd, buf, n)  send((fd), (const char *)(buf), (int)((n) > 0x40000000 ? 0x40000000 : (n)), 0)
#define OMG_SOCK_EINTR()            (WSAGetLastError() == WSAEINTR)
#define OMG_SOCK_WOULD_BLOCK()      (WSAGetLastError() == WSAEWOULDBLOCK)

/* Winsock keeps its own error code, one of the numbers of Windows. Why bind
 * did not work: nobody needs a right for a port here. What the system calls
 * "forbidden" is a port that another program has for itself, or that the
 * system keeps. */
#define OMG_SOCK_ERROR() WSAGetLastError()
#define OMG_BIND_ERROR() (WSAGetLastError() == WSAEACCES ? WSAEADDRINUSE : WSAGetLastError())
#define OMG_ADDRESS_FAMILY WSAEAFNOSUPPORT
#define omg_fail_sock omg_fail_win

/* Winsock must be started once per process before the first call. */
static void omg_sock_init(void) {
    static int started = 0;
    if (started) return;
    WSADATA wsa;
    if (WSAStartup(MAKEWORD(2, 2), &wsa) != 0) {
        omg_panic("NetError", "tcp: cannot start Winsock");
    }
    started = 1;
}
#else
typedef int omg_sock_t;
#define OMG_SOCK_BAD(fd)            ((fd) < 0)
#define OMG_SOCK_NONE               (-1)
#define omg_sock_close(fd)          close(fd)
#define omg_sock_read(fd, buf, n)   read((fd), (buf), (n))
/* send, not write: a connection the other side has closed must be an
 * error to report, not a SIGPIPE that ends the program. Where the flag
 * does not exist (macOS) the socket is marked instead, in
 * omg_sock_prepare. */
#ifdef MSG_NOSIGNAL
#define omg_sock_write(fd, buf, n)  send((fd), (buf), (n), MSG_NOSIGNAL)
#else
#define omg_sock_write(fd, buf, n)  send((fd), (buf), (n), 0)
#endif
#define OMG_SOCK_EINTR()            (errno == EINTR)
#define OMG_SOCK_WOULD_BLOCK()      (errno == EAGAIN || errno == EWOULDBLOCK)
#define OMG_SOCK_ERROR() errno
#define OMG_BIND_ERROR() errno
#define OMG_ADDRESS_FAMILY EAFNOSUPPORT
#define omg_fail_sock omg_fail
static void omg_sock_init(void) {}
#endif

enum { OMG_H_CONN, OMG_H_LISTENER, OMG_H_READ, OMG_H_WRITE, OMG_H_FILE, OMG_H_UDP,
       OMG_H_PTY /* our end of a terminal that this program made */ };
#define OMG_IS_SOCK(kind) ((kind) <= OMG_H_LISTENER || (kind) == OMG_H_UDP)

typedef struct {
    omg_sock_t fd;  /* OS socket; the HANDLE of a pipe on Windows */
    int used;
    int kind;       /* OMG_H_... */
    int nowait;     /* a pipe or local socket that must not wait (Windows) */
    int local;      /* a socket that is a file on this machine */
    int finished;   /* tcp_finish was called */
    int hops;       /* udp_recv tells the hops as well, and */
    int errors;     /* errors of what was sent are kept (udp_set) */
    int tasks;      /* its descriptor never waits, though the handle does: omg_no_waiting() */
    int64_t times;  /* so often was this entry given away before */
} OmgTcpEntry;

/* The lower 20 bits of a handle say which entry it is, and above them stands how often that was given
 * away before. So one that was closed is never another that is open. */
#define OMG_MAX_TCP 65536
#define OMG_TCP_PLACES 1048576
#define OMG_SOCK_BASE 65536
static OmgTcpEntry omg_tcp_table[OMG_MAX_TCP];
static int omg_tcp_low = 0, omg_tcp_high = 0;    /* none is free below the first, and none was used from the second on */

static int64_t omg_tcp_handle(int i) { return OMG_SOCK_BASE + 1 + i + omg_tcp_table[i].times * OMG_TCP_PLACES; }

static int64_t omg_tcp_alloc(omg_sock_t fd, int kind) {
    for (int i = omg_tcp_low; i < OMG_MAX_TCP; i++) {
        if (!omg_tcp_table[i].used) {
            int64_t times = omg_tcp_table[i].times;
            memset(&omg_tcp_table[i], 0, sizeof(omg_tcp_table[i]));
            omg_tcp_table[i].fd = fd;
            omg_tcp_table[i].used = 1;
            omg_tcp_table[i].kind = kind;
            omg_tcp_table[i].times = times;
            omg_tcp_table[i].nowait = kind == OMG_H_PTY;    /* until somebody says otherwise */
            omg_tcp_low = i + 1;
            if (i >= omg_tcp_high) omg_tcp_high = i + 1;
            return omg_tcp_handle(i);
        }
    }
    omg_panic("NetError.Limit", "too many open sockets");
    return -1;
}

/* This entry of the table is free. */
static void omg_tcp_give(OmgTcpEntry *e) {
    int i = (int)(e - omg_tcp_table);
    e->used = 0;
    e->times++;
    if (i < omg_tcp_low) omg_tcp_low = i;
}

static OmgTcpEntry *omg_tcp_get(int64_t handle) {
    int64_t idx = handle - OMG_SOCK_BASE - 1;
    int64_t times = idx / OMG_TCP_PLACES;
    if (idx < 0 || (idx %= OMG_TCP_PLACES) >= OMG_MAX_TCP || !omg_tcp_table[idx].used || omg_tcp_table[idx].times != times) return NULL;
    return &omg_tcp_table[idx];
}

/* --- waiting, in a task and elsewhere ---
 *
 * A task (std/tasks) that would have to wait stands still, and others go on. An error that is to
 * be raised where it waits is not raised in here, where somebody has memory of his own, but by
 * omg_co_look(), which every builtin calls that got OMG_STOPPED. */
#define OMG_STOPPED (-4000)
static int omg_poll_many(const omg_sock_t *socks, const char *other, const char *want, char *ready, int n, int64_t ms, int signals);
#ifdef OMG_COROUTINES
static int omg_in_task(void);
static void omg_co_look(void);
static void omg_co_owns(void *memory);
static int omg_co_awaits(omg_sock_t *socks, const char *other, const char *want, char *ready, int n, int64_t ms);
static void omg_co_closed(omg_sock_t fd, int other);
#else
static int omg_in_task(void) { return 0; }
static void omg_co_look(void) { }
static void omg_co_owns(void *memory) { (void)memory; }
static void omg_co_closed(omg_sock_t fd, int other) { (void)fd; (void)other; }
#endif

/* Wait up to `ms` milliseconds (below 0: for ever) until one of n descriptors can be read (want 1) or
 * written (2); `other` are those that are no sockets. Sets their `ready`. 1 when there are some, 0
 * when the time is up, -1 for an error, or OMG_STOPPED. */
static int omg_wait_many(omg_sock_t *socks, const char *other, const char *want, char *ready, int n, int64_t ms) {
#ifdef OMG_COROUTINES
    if (omg_in_task()) return omg_co_awaits(socks, other, want, ready, n, ms);
#endif
    return omg_poll_many(socks, other, want, ready, n, ms, 1);
}

/* The system said that there is nothing to read from fd, or no room to write: wait until there is, or
 * raise an error. */
static void omg_stand_by(omg_sock_t fd, int other, int want) {
    char o = (char)other, w = (char)want, ready = 0;
    if (omg_wait_many(&fd, &o, &w, &ready, 1, -1) == OMG_STOPPED) omg_co_look();
}

/* A nap. OMG_STOPPED when the task is to end. */
static int omg_nap(int64_t ms) {
    if (omg_in_task()) return omg_wait_many(NULL, NULL, NULL, NULL, 0, ms) == OMG_STOPPED ? OMG_STOPPED : 0;
    omg_os_sleep_ms(ms);
    return 0;
}

static int omg_sock_set_nonblocking(omg_sock_t fd, int on);
#ifdef _WIN32
static HANDLE omg_pipe_in(omg_sock_t fd);
#endif

/* The handle of this entry waits, but its descriptor must not from now on, as this is a task. For
 * others omg_stand_by() makes up for that. (Windows looks at a pipe before it reads.) */
static void omg_no_waiting(OmgTcpEntry *e) {
    if (!omg_in_task() || e->nowait || e->tasks) return;
    e->tasks = 1;
#ifdef _WIN32
    if (!OMG_IS_SOCK(e->kind)) {
        DWORD mode = PIPE_NOWAIT;
        if (e->kind == OMG_H_WRITE || e->kind == OMG_H_PTY) SetNamedPipeHandleState(omg_pipe_in(e->fd), &mode, NULL, NULL);
        return;
    }
#endif
    omg_sock_set_nonblocking(e->fd, 1);
}

#ifdef OMG_COROUTINES
static void omg_in_wait(void) {
#ifdef _WIN32
    /* A console tells of every key, and not of lines. */
    if (omg_in_task() && GetFileType(GetStdHandle(STD_INPUT_HANDLE)) != FILE_TYPE_CHAR) omg_stand_by((omg_sock_t)GetStdHandle(STD_INPUT_HANDLE), 1, 1);
#else
    if (omg_in_task()) omg_stand_by(0, 1, 1);
#endif
}
#endif

/* A handle for a socket that is a file on this machine. */
static Value omg_local_socket(omg_sock_t fd, int kind) {
    int64_t h = omg_tcp_alloc(fd, kind);
    omg_tcp_get(h)->local = 1;
    return omg_int((int64_t)h);
}

/* Windows does not always tell a recv that waits already that the other end
 * of a local socket has closed, when that comes right after its last bytes:
 * then it waits for ever. WSAPoll knows, and so does a recv that is called
 * afterwards. So the waiting is done by WSAPoll, in steps in case that
 * misses it too. */
static void omg_local_wait(const OmgTcpEntry *e) {
#ifdef _WIN32
    WSAPOLLFD one;
    if (!e->local || e->nowait || e->tasks) return;
    do {
        one.fd = e->fd;
        one.events = POLLRDNORM;
        one.revents = 0;
    } while (WSAPoll(&one, 1, 200) == 0);
#else
    (void)e;
#endif
}

/* The entry of a socket, for what works on nothing else. */
static OmgTcpEntry *omg_sock_get(int64_t handle, int kind, const char *what) {
    OmgTcpEntry *e = omg_tcp_get(handle);
    if (!e) omg_panicf("ValueError", "%s: invalid tcp handle", what);
    if (!OMG_IS_SOCK(e->kind)) omg_panicf("ValueError", "%s: handle is a pipe, not a socket", what);
    if (e->kind == OMG_H_UDP && kind != OMG_H_UDP) {
        omg_panicf("ValueError", "%s: handle is for single packets, not a stream", what);
    }
    if (e->kind != kind) {
        omg_panicf("ValueError", kind == OMG_H_LISTENER ? "%s: handle is a stream, not a listener"
                                                        : "%s: handle is a listener, not a stream", what);
    }
    return e;
}

/* A handle that bytes can go through: a connection, a pipe or an open
 * file, as an entry of its own. `wrong` is the kind of pipe that cannot
 * do it. */
static OmgTcpEntry omg_stream_get(int64_t handle, int wrong, const char *what) {
    OmgTcpEntry *e = omg_tcp_get(handle);
    if (e) {
        if (e->kind == OMG_H_LISTENER) omg_panicf("ValueError", "%s: handle is a listener, not a stream", what);
        if (e->kind == OMG_H_UDP) omg_panicf("ValueError", "%s: handle is for single packets, not a stream", what);
        if (e->kind == wrong) omg_panicf("ValueError", "%s: the pipe goes the other way", what);
        return *e;
    }
    OmgFileEntry *f = omg_file_get(handle);
    if (!f) omg_panicf("ValueError", "%s: invalid tcp handle", what);
    OmgTcpEntry out;
    memset(&out, 0, sizeof(out));
    if (f->own) fflush(stdout);
#ifdef _WIN32
    out.fd = (omg_sock_t)_get_osfhandle(_fileno(f->fp));
#else
    out.fd = fileno(f->fp);
#endif
    out.kind = OMG_H_FILE;
    return out;
}

/* Programs that this one starts do not get this socket or pipe. They
 * would keep it open when this program has closed it. */
static void omg_no_inherit(omg_sock_t fd) {
#ifdef _WIN32
    SetHandleInformation((HANDLE)fd, HANDLE_FLAG_INHERIT, 0);
#else
    fcntl(fd, F_SETFD, FD_CLOEXEC);
#endif
}

/* Switch a socket between waiting and not waiting. 0 on success. */
static int omg_sock_set_nonblocking(omg_sock_t fd, int on) {
#ifdef _WIN32
    u_long mode = on ? 1 : 0;
    return ioctlsocket(fd, FIONBIO, &mode) == 0 ? 0 : -1;
#else
    int fl = fcntl(fd, F_GETFL, 0);
    if (fl < 0) return -1;
    fl = on ? (fl | O_NONBLOCK) : (fl & ~O_NONBLOCK);
    return fcntl(fd, F_SETFL, fl) == 0 ? 0 : -1;
#endif
}

/* A connection fresh from accept or connect: send what is written at
 * once (TCP_NODELAY). A program that writes a reply in two pieces would
 * otherwise have the second held back until the first is acknowledged,
 * which the other side may put off for 40 ms. */
static void omg_sock_prepare(omg_sock_t fd) {
    int one = 1;
    omg_no_inherit(fd);
    setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, (const char *)&one, sizeof(one));
#if !defined(_WIN32) && !defined(MSG_NOSIGNAL) && defined(SO_NOSIGPIPE)
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof(one));
#endif
}

static int omg_no_answer = 0;      /* The last name was not found because no server said anything about it. */
static int omg_no_lookup = 0;      /* ... or because this program has no file, no memory left to ask, or no right to: errno. */
static int omg_confined = 0;       /* After process_confine(). */

/* Resolve "host:port" via getaddrinfo, suitable for either AI_PASSIVE
 * (listen/bind) or active (connect). Caller owns the returned addrinfo
 * and must freeaddrinfo it. Returns NULL on lookup failure (callers
 * panic with the gai_strerror string). */
typedef struct { const char *host, *port; struct addrinfo hints, *res; int rc, err; } OmgAsk;
static void omg_ask_name(void *with) {
    OmgAsk *ask = (OmgAsk *)with;
    errno = 0;
    ask->rc = getaddrinfo(ask->host, ask->port, &ask->hints, &ask->res);
    ask->err = errno;
}

static struct addrinfo *omg_resolve_addr(const char *host, int port, int passive) {
    omg_sock_init();
    OmgAsk ask;
    memset(&ask, 0, sizeof(ask));
    ask.hints.ai_family = AF_UNSPEC;
    ask.hints.ai_socktype = SOCK_STREAM;
    ask.hints.ai_flags = passive ? AI_PASSIVE : 0;
    char port_str[8];
    snprintf(port_str, sizeof(port_str), "%d", port);
    /* No name is every address of this machine for a listener, and nobody
     * to connect to. */
    if (!*host) host = passive ? "0.0.0.0" : NULL;
    ask.host = host;
    ask.port = port_str;
    ask.rc = EAI_NONAME;
    if (host) omg_on_first(omg_ask_name, &ask);
    omg_no_answer = ask.rc == EAI_AGAIN;
    /* glibc says "no such name" when it cannot open its files. */
    int err = ask.err;
    omg_no_lookup = ask.rc != 0 && (err == EMFILE || err == ENFILE || err == ENOMEM) ? err : 0;
    /* A C library says of a program that may not ask what comes to its mind. */
    if (ask.rc != 0 && omg_confined) omg_no_lookup = EPERM;
    return ask.rc == 0 ? ask.res : NULL;
}

OMG_NORETURN static void omg_no_host(const char *what, const char *host) {
    if (omg_no_lookup) omg_fail("NetError", omg_no_lookup, "%s: cannot resolve '%s'", what, host);
    omg_panicf(omg_no_answer ? "NetError.Timeout" : "NetError.NotFound", "%s: cannot resolve '%s'%s", what, host,
               omg_no_answer ? ", no name server has an answer" : "");
}

/* The next address in such a list from p on, IPv4 or any other. The IPv4
 * ones are taken first, in every back end; systems have other orders. */
static struct addrinfo *omg_resolved(struct addrinfo *p, int v4) {
    while (p && (p->ai_family == AF_INET) != v4) p = p->ai_next;
    return p;
}

/* A host of the form "unix:<path>" is a socket that is a file on this
 * machine. The address for it in *sa; 0 for any other host. */
typedef struct { unsigned short family; char path[110]; } OmgUnixAddr;

static int omg_unix_addr(Value host, OmgUnixAddr *sa, const char *what) {
    OmgStr *h = host.v.s;
    if (h->len < 5 || memcmp(h->data, "unix:", 5) != 0) return 0;
    const char *path = omg_resolve_path(h->data + 5);
    if (h->len == 5 || strlen(h->data) != h->len || strlen(path) > 107) {
        omg_panicf("ValueError", "%s: the path of a socket has 1 to 107 bytes", what);
    }
    omg_sock_init();
    memset(sa, 0, sizeof(*sa));
#ifdef _WIN32
    sa->family = AF_UNIX;
    strcpy(sa->path, path);
#else
    struct sockaddr_un un;
    memset(&un, 0, sizeof(un));
    un.sun_family = AF_UNIX;
    if (strlen(path) >= sizeof(un.sun_path)) {
        omg_panicf("ValueError", "%s: the path of a socket is too long", what);
    }
    strcpy(un.sun_path, path);
    memcpy(sa, &un, sizeof(un));
#endif
    return 1;
}

#ifdef _WIN32
#define OMG_UNIX_LEN 110
#define OMG_ADDR_IN_USE() (WSAGetLastError() == WSAEADDRINUSE)
#define OMG_REFUSED()     (WSAGetLastError() == WSAECONNREFUSED)
#else
#define OMG_UNIX_LEN ((socklen_t)sizeof(struct sockaddr_un))
#define OMG_ADDR_IN_USE() (errno == EADDRINUSE)
#define OMG_REFUSED()     (errno == ECONNREFUSED)
#endif

#ifdef _WIN32
static int omg_win_there(const char *path) {
    wchar_t *w = omg_os_wide(path);
    int there = w && GetFileAttributesW(w) != INVALID_FILE_ATTRIBUTES;
    free(w);
    return there;
}
#endif

/* A socket's file stays when its server ends. When nobody answers there,
 * it is one of those and makes way; any other file is not ours. */
static int omg_unix_left_over(const OmgUnixAddr *sa) {
#ifdef _WIN32
    const char *path = sa->path;
    wchar_t *w = omg_os_wide(path);
    DWORD attrs = w ? GetFileAttributesW(w) : INVALID_FILE_ATTRIBUTES;
    free(w);
    if (attrs == INVALID_FILE_ATTRIBUTES || !(attrs & FILE_ATTRIBUTE_REPARSE_POINT)) return 0;
#else
    const char *path = ((const struct sockaddr_un *)sa)->sun_path;
    struct stat st;
    if (stat(path, &st) != 0 || !S_ISSOCK(st.st_mode)) return 0;
#endif
    omg_sock_t s = socket(AF_UNIX, SOCK_STREAM, 0);
    if (OMG_SOCK_BAD(s)) return 0;
#ifndef _WIN32
    /* Nor is this the place to wait for a server whose queue is full. */
    fcntl(s, F_SETFL, O_NONBLOCK);
#endif
    int refused = connect(s, (const struct sockaddr *)sa, OMG_UNIX_LEN) != 0 && OMG_REFUSED();
    omg_sock_close(s);
    if (!refused) return 0;
#ifdef _WIN32
    w = omg_os_wide(path);
    int gone = w && DeleteFileW(w);
    free(w);
    return gone;
#else
    return unlink(path) == 0;
#endif
}

/* bind makes the file, for its owner only: 0600 from the start, so that
 * there is no moment at which another user can connect. */
static int omg_unix_bind(omg_sock_t fd, const OmgUnixAddr *sa) {
#ifdef _WIN32
    return bind(fd, (const struct sockaddr *)sa, OMG_UNIX_LEN);
#else
    mode_t old = umask(0177);
    int r = bind(fd, (const struct sockaddr *)sa, OMG_UNIX_LEN);
    int e = errno;
    umask(old);
    errno = e;
    return r;
#endif
}

#ifndef _WIN32
/* Whoever listens at a file name holds a lock on its directory for that
 * moment. Without it, a server that has the name and does not listen yet
 * looks to the next one like one that is over. Returns what to close to
 * let go, or -1 if there is no lock to be had: then it goes without, and
 * also after a second, since anybody can hold a lock on /tmp. */
static int omg_lock_dir_of(const char *path) {
    char dir[sizeof(((struct sockaddr_un *)0)->sun_path) + 1];
    snprintf(dir, sizeof(dir), "%s", path);
    char *slash = strrchr(dir, '/');
    if (slash) slash[1] = 0;
    else strcpy(dir, ".");
    int fd = open(dir, O_RDONLY);
    if (fd < 0) return -1;
    omg_no_inherit(fd);
    for (int tries = 0; tries < 200; tries++) {
        if (flock(fd, LOCK_EX | LOCK_NB) == 0) return fd;
        if (errno != EWOULDBLOCK && errno != EINTR) break;
        struct timespec nap = { 0, 5000000 };
        nanosleep(&nap, NULL);
    }
    close(fd);
    return -1;
}
#endif

static Value omg_unix_listen(const OmgUnixAddr *sa, const char *host) {
#ifndef _WIN32
    int lock = omg_lock_dir_of(((const struct sockaddr_un *)sa)->sun_path);
#endif
    omg_sock_t fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (OMG_SOCK_BAD(fd)) omg_fail_sock("NetError", OMG_SOCK_ERROR(), "tcp_listen: socket");
    omg_no_inherit(fd);
    int r = omg_unix_bind(fd, sa);
    if (r != 0 && OMG_ADDR_IN_USE()) {
        if (omg_unix_left_over(sa)) r = omg_unix_bind(fd, sa);
#ifdef _WIN32
        else WSASetLastError(WSAEADDRINUSE);
#else
        else errno = EADDRINUSE;
#endif
    }
#ifdef _WIN32
    if (r != 0) {
        /* Without the folder it is a "network that is down". */
        char folder[sizeof(sa->path) + 4];
        int e = WSAGetLastError();
        snprintf(folder, sizeof(folder), "%s/..", sa->path);
        WSASetLastError(omg_win_there(folder) ? e : ERROR_PATH_NOT_FOUND);
    }
#endif
    if (r == 0) r = listen(fd, 511);
#ifndef _WIN32
    int e = errno;
    if (lock >= 0) close(lock);
    errno = e;
#endif
    if (r != 0) {
        int why = OMG_SOCK_ERROR();
        omg_sock_close(fd);
        omg_fail_sock("NetError", why, "tcp_listen: cannot bind '%s'", host);
    }
    return omg_local_socket(fd, OMG_H_LISTENER);
}

static Value omg_unix_connect(const OmgUnixAddr *sa, const char *host) {
    omg_sock_t fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (OMG_SOCK_BAD(fd)) omg_fail_sock("NetError", OMG_SOCK_ERROR(), "tcp_connect: socket");
    if (connect(fd, (const struct sockaddr *)sa, OMG_UNIX_LEN) != 0) {
        int why = OMG_SOCK_ERROR();
        omg_sock_close(fd);
#ifdef _WIN32
        /* It says "refused" when there is no such file. */
        if (!omg_win_there(sa->path)) why = ERROR_FILE_NOT_FOUND;
#elif defined(__APPLE__)
        /* That is a file that is no socket, which is refused elsewhere. */
        if (why == ENOTSOCK) why = ECONNREFUSED;
#endif
        omg_fail_sock("NetError", why, "tcp_connect: cannot connect to '%s'", host);
    }
    omg_sock_prepare(fd);
    return omg_local_socket(fd, OMG_H_CONN);
}

/* The number in a host of the form "fd:<number>", or -1 for any other host: "fd:3::1" is an address. */
static int omg_given_number(const OmgStr *host) {
    size_t n = strlen(host->data);
    if (n < 4 || n > 8 || n != (size_t)host->len || strncmp(host->data, "fd:", 3) != 0) return -1;
    return strspn(host->data + 3, "0123456789") == n - 3 ? atoi(host->data + 3) : -1;
}

/* Take over the socket that whoever started us has left open for us, one that listens or a connection. What
 * we opened ourselves is closed when we become another program, and is none. */
static Value omg_given_socket(int fd, int kind, const char *none_there) {
#ifdef _WIN32
    (void)fd;
    (void)kind;
    omg_panic("NetError.Unsupported", none_there);
#else
    union { struct sockaddr any; struct sockaddr_storage room; } sa;
    socklen_t size = sizeof(sa);
    int how = fcntl(fd, F_GETFD), found = 0;
    if (how >= 0 && !(how & FD_CLOEXEC)) {
        int connected = getpeername(fd, &sa.any, &size) == 0;
        size = sizeof(sa);
        if (getsockname(fd, &sa.any, &size) == 0) {
            int listens = 0;
            socklen_t len = sizeof(listens);
            /* macOS does not say it: there it is one without a peer. */
            if (getsockopt(fd, SOL_SOCKET, SO_ACCEPTCONN, &listens, &len) != 0) listens = errno == ENOPROTOOPT;
            found = kind == OMG_H_LISTENER ? listens && !connected : connected;
        }
    }
    if (!found) omg_panic("NetError.NotFound", none_there);
    omg_no_inherit(fd);
    if (kind == OMG_H_CONN) omg_sock_prepare(fd);
    if (sa.any.sa_family == AF_UNIX) return omg_local_socket(fd, kind);
    return omg_int((int64_t)omg_tcp_alloc(fd, kind));
#endif
}

static Value omg_builtin_tcp_listen(Value host, Value port) {
    if (host.tag != OMG_STR || port.tag != OMG_INT) {
        omg_panic("TypeError", "tcp_listen() expects (host: str, port: int)");
    }
    if (port.v.i < 0 || port.v.i > 65535) {
        omg_panicf("ValueError", "tcp_listen: port %lld out of range 0..65535",
                   (long long)port.v.i);
    }
    int given = omg_given_number(host.v.s);
    if (given >= 0) return omg_given_socket(given, OMG_H_LISTENER, "tcp_listen: this program was started without a listening socket of that number");
    OmgUnixAddr un;
    if (omg_unix_addr(host, &un, "tcp_listen")) return omg_unix_listen(&un, host.v.s->data);
    struct addrinfo *res = omg_has_nul(host.v.s) ? NULL : omg_resolve_addr(host.v.s->data, (int)port.v.i, 1);
    if (!res) {
        omg_no_host("tcp_listen", host.v.s->data);
    }
    struct addrinfo *own = omg_resolved(res, 1);
    if (!own) own = res;
    omg_sock_t fd = socket(own->ai_family, own->ai_socktype, own->ai_protocol);
    if (OMG_SOCK_BAD(fd)) {
        freeaddrinfo(res);
        omg_fail_sock("NetError", OMG_SOCK_ERROR(), "tcp_listen: socket");
    }
#ifndef _WIN32
    /* Let a restarted server rebind its port at once. Not on Windows,
     * where SO_REUSEADDR means something else (two live listeners on
     * one port); the Rust runtime leaves it off there too. */
    int one = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
#endif
    if (own->ai_family == AF_INET6) {
        /* "::" takes IPv4 connections as well, whatever the system does
         * when it is not told. */
        int only = 0;
        setsockopt(fd, IPPROTO_IPV6, IPV6_V6ONLY, (const char *)&only, sizeof(only));
    }
    if (bind(fd, own->ai_addr, (int)own->ai_addrlen) != 0) {
        int why = OMG_BIND_ERROR();
        omg_sock_close(fd);
        freeaddrinfo(res);
        omg_fail_sock("NetError", why, "tcp_listen: cannot bind '%s'", host.v.s->data);
    }
    freeaddrinfo(res);
    if (listen(fd, 511) != 0) {
        int why = OMG_BIND_ERROR();
        omg_sock_close(fd);
        omg_fail_sock("NetError", why, "tcp_listen: cannot bind '%s'", host.v.s->data);
    }
    omg_no_inherit(fd);
    return omg_int((int64_t)omg_tcp_alloc(fd, OMG_H_LISTENER));
}

static Value omg_builtin_tcp_accept(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_accept() expects a handle");
    OmgTcpEntry *e = omg_sock_get(h.v.i, OMG_H_LISTENER, "tcp_accept");
    struct sockaddr_storage peer;
    socklen_t peer_len = sizeof(peer);
    fflush(stdout);
    omg_sock_t client_fd;
    omg_no_waiting(e);
    for (;;) {
        client_fd = accept(e->fd, (struct sockaddr *)&peer, &peer_len);
        if (!OMG_SOCK_BAD(client_fd)) break;
        if (OMG_SOCK_WOULD_BLOCK() && !e->nowait) {
            omg_stand_by(e->fd, 0, 1);
            e = omg_sock_get(h.v.i, OMG_H_LISTENER, "tcp_accept");
        } else if (!OMG_SOCK_EINTR()) break;
    }
    if (OMG_SOCK_BAD(client_fd)) {
        /* A non-blocking listener with nobody waiting. */
        if (OMG_SOCK_WOULD_BLOCK()) return omg_bool(0);
        omg_fail_sock("NetError", OMG_SOCK_ERROR(), "tcp_accept");
    }
    /* Some systems hand a connection the listener's mode. Every socket
     * starts out blocking, whatever it came from. */
    omg_sock_set_nonblocking(client_fd, 0);
    omg_sock_prepare(client_fd);
    if (e->local) return omg_local_socket(client_fd, OMG_H_CONN);
    return omg_int((int64_t)omg_tcp_alloc(client_fd, OMG_H_CONN));
}

/* tcp_pair(): two sockets that are connected with each other, for a
 * program that forks. */
static Value omg_builtin_tcp_pair(void) {
#ifdef _WIN32
    omg_fail_win("NetError", ERROR_NOT_SUPPORTED, "tcp_pair");
    return omg_none();
#else
    int both[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, both) != 0) {
        omg_fail("NetError", errno, "tcp_pair");
    }
    Value out;
    out.tag = OMG_LIST;
    out.v.l = omg_list_alloc(2);
    for (int i = 0; i < 2; i++) {
        omg_no_inherit(both[i]);
        omg_list_push(out.v.l, omg_int((int64_t)omg_tcp_alloc(both[i], OMG_H_CONN)));
    }
    return out;
#endif
}

static int omg_sock_block(omg_sock_t fd, int wait) {
#ifdef _WIN32
    u_long on = !wait;
    return ioctlsocket(fd, FIONBIO, &on);
#else
    int fl = fcntl(fd, F_GETFL, 0);
    return fcntl(fd, F_SETFL, wait ? fl & ~O_NONBLOCK : fl | O_NONBLOCK);
#endif
}

/* connect(), but only until the clock says `end` (below 0: without a limit), and others go on
 * meanwhile. 0, or -1 with the reason where OMG_SOCK_ERROR finds it, or OMG_STOPPED. */
static int omg_connect_until(omg_sock_t fd, const struct sockaddr *addr, int len, int64_t end) {
    if (omg_sock_block(fd, 0) != 0) return -1;
    int r = connect(fd, addr, (socklen_t)len);
#ifdef _WIN32
    if (r != 0 && WSAGetLastError() == WSAEWOULDBLOCK) {
        /* WSAPoll of older systems does not tell about a connection that
         * failed; select does. */
        fd_set done, failed;
        int n, why = 0, size = sizeof(why);
        for (int nap = 1;;) {
            int64_t left = end < 0 ? 1000 : end - omg_ticks();
            if (left < 0) left = 0;
            int64_t step = omg_in_task() ? 0 : left;
            FD_ZERO(&done);
            FD_ZERO(&failed);
            FD_SET(fd, &done);
            FD_SET(fd, &failed);
            struct timeval tv = { (long)(step / 1000), (long)(step % 1000 * 1000) };
            n = select(0, NULL, &done, &failed, &tv);
            if (n != 0 || left == 0 || (step > 0 && end >= 0)) break;
            /* In a task: a look now and then. */
            if (step == 0 && omg_nap(nap) == OMG_STOPPED) return OMG_STOPPED;
            if (nap < 10) nap++;
        }
        if (n > 0 && !FD_ISSET(fd, &failed)) r = 0;
        else {
            if (n == 0) why = WSAETIMEDOUT;
            else getsockopt(fd, SOL_SOCKET, SO_ERROR, (char *)&why, &size);
            WSASetLastError(why ? why : WSAECONNREFUSED);
        }
    }
#else
    if (r != 0 && (errno == EINPROGRESS || errno == EINTR)) {
        char other = 0, want = 2, ready = 0;
        int n;
        do {
            int64_t left = end < 0 ? -1 : end - omg_ticks();
            n = omg_wait_many(&fd, &other, &want, &ready, 1, end >= 0 && left < 0 ? 0 : left);
            if (n == OMG_STOPPED) return n;
        } while ((n < 0 && errno == EINTR) || (n == 0 && end < 0));
        int why = 0;
        socklen_t size = sizeof(why);
        if (n == 0) why = ETIMEDOUT;
        else if (n < 0 || getsockopt(fd, SOL_SOCKET, SO_ERROR, &why, &size) != 0) why = errno;
        errno = why;
        r = why ? -1 : 0;
    }
#endif
    if (r == 0) r = omg_sock_block(fd, 1);
    return r;
}

/* tcp_connect(host, port, ms): an error when there is no connection
 * after that many milliseconds. Below 0 there is no limit. */
static Value omg_builtin_tcp_connect3(Value host, Value port, Value ms) {
    if (host.tag != OMG_STR || port.tag != OMG_INT || ms.tag != OMG_INT) {
        omg_panic("TypeError", "tcp_connect() expects (host: str, port: int, ms: int)");
    }
    int64_t limit = ms.v.i > INT32_MAX ? -1 : ms.v.i;
    if (port.v.i < 0 || port.v.i > 65535) {
        omg_panicf("ValueError", "tcp_connect: port %lld out of range 0..65535",
                   (long long)port.v.i);
    }
    int given = omg_given_number(host.v.s);
    if (given >= 0) return omg_given_socket(given, OMG_H_CONN, "tcp_connect: this program was started without a connection of that number");
    OmgUnixAddr un;
    if (omg_unix_addr(host, &un, "tcp_connect")) return omg_unix_connect(&un, host.v.s->data);
    struct addrinfo *res = omg_has_nul(host.v.s) ? NULL : omg_resolve_addr(host.v.s->data, (int)port.v.i, 0);
    if (!res) {
        omg_no_host("tcp_connect", host.v.s->data);
    }
    omg_sock_t fd = 0;
    int connected = 0;
    int why = OMG_ADDRESS_FAMILY;       /* only addresses that this system knows nothing of */
    int64_t end = omg_ticks() + limit;
    int v4 = 1;
    for (struct addrinfo *p = omg_resolved(res, 1); p != NULL || v4; p = omg_resolved(p->ai_next, v4)) {
        if (!p) {
            v4 = 0;
            p = omg_resolved(res, 0);
            if (!p) break;
        }
        fd = socket(p->ai_family, p->ai_socktype, p->ai_protocol);
        if (OMG_SOCK_BAD(fd)) { why = OMG_SOCK_ERROR(); continue; }
        int got = limit < 0 && !omg_in_task() ? connect(fd, p->ai_addr, (int)p->ai_addrlen)
                                              : omg_connect_until(fd, p->ai_addr, (int)p->ai_addrlen, limit < 0 ? -1 : end);
        if (got == 0) {
            connected = 1;
            break;
        }
        why = OMG_SOCK_ERROR();
        omg_sock_close(fd);
        if (got == OMG_STOPPED) {
            freeaddrinfo(res);
            omg_co_look();
        }
    }
    freeaddrinfo(res);
    if (!connected) {
        omg_fail_sock("NetError", why, "tcp_connect: cannot connect to '%s'", host.v.s->data);
    }
    omg_sock_prepare(fd);
    return omg_int((int64_t)omg_tcp_alloc(fd, OMG_H_CONN));
}

static Value omg_builtin_tcp_connect(Value host, Value port) {
    return omg_builtin_tcp_connect3(host, port, omg_int(-1));
}

/* What went wrong with a pipe or a file. */
#ifdef _WIN32
#define OMG_OS_ERROR() GetLastError()
#define omg_fail_os omg_fail_win
#else
#define OMG_OS_ERROR() errno
#define omg_fail_os omg_fail
#endif

#ifdef _WIN32
/* === Terminals of our own on Windows ===
 *
 * What Windows calls a pseudo console, since version 1809 of Windows 10: a
 * console without a window. What programs show in it comes out of a pipe as
 * text with escape sequences, and what is written to another pipe is typed.
 *
 * The descriptor of a terminal is our end of the first pipe, so everything
 * that waits for pipes and reads them knows it. The rest is in this table. */
typedef struct {
    HANDLE out;         /* the descriptor, NULL when the entry is free */
    HANDLE in;          /* our end of the pipe for what is typed */
    void *console;      /* the pseudo console, NULL once it is being closed */
    HANDLE process;     /* the program in it, or NULL */
    int rows, cols;
} OmgPty;

#define OMG_PTYS 64
static OmgPty omg_ptys[OMG_PTYS];

static OmgPty *omg_pty_find(omg_sock_t fd) {
    if ((HANDLE)fd == NULL) return NULL;
    for (int i = 0; i < OMG_PTYS; i++) {
        if (omg_ptys[i].out == (HANDLE)fd) return &omg_ptys[i];
    }
    return NULL;
}

/* A function that older versions of Windows do not have, or NULL. */
static FARPROC omg_kernel(const char *name) {
    return GetProcAddress(GetModuleHandleW(L"kernel32.dll"), name);
}

/* Close the console of an entry. Until Windows 11 24H2 that waits until all
 * that it still shows has been read, and we are the ones to read it. So a
 * thread does it: one whose only function is that one itself. */
static void omg_pty_hang_up(OmgPty *e) {
    void *console = e->console;
    if (!console) return;
    e->console = NULL;
    HANDLE t = CreateThread(NULL, 0, (LPTHREAD_START_ROUTINE)(void *)omg_kernel("ClosePseudoConsole"), console, 0, NULL);
    if (t) CloseHandle(t);
}

/* Windows keeps a console open when the program in it has ended. Elsewhere
 * the terminal has come to its end then, once all is read. */
static void omg_pty_look(omg_sock_t fd) {
    OmgPty *e = omg_pty_find(fd);
    if (e && e->console && e->process && WaitForSingleObject(e->process, 0) == WAIT_OBJECT_0) omg_pty_hang_up(e);
}

/* The programs in it are told that their console closes, which ends them. */
static void omg_pty_drop(OmgPty *e) {
    /* Nobody reads what it still shows: without this end it does not wait. */
    if (e->in) CloseHandle(e->in);
    CloseHandle(e->out);
    omg_pty_hang_up(e);
    if (e->process) CloseHandle(e->process);
    memset(e, 0, sizeof(*e));
}

/* How many bytes wait in a pipe that we read: -1 when the other end has
 * closed and all is read. */
static int64_t omg_pipe_waiting(omg_sock_t fd) {
    omg_pty_look(fd);
    DWORD n = 0;
    if (!PeekNamedPipe((HANDLE)fd, NULL, 0, NULL, &n, NULL)) return -1;
    return (int64_t)n;
}
#endif

/* Read from a pipe or a file what there is, up to n bytes: the count,
 * 0 at the end, -1 for an error, -2 when it would have to wait. */
static int64_t omg_pipe_read(const OmgTcpEntry *e, void *buf, size_t n) {
#ifdef _WIN32
    if ((e->nowait || e->tasks) && omg_pipe_waiting(e->fd) == 0) return -2;
    /* In short steps: nothing but a look tells that the program has ended. */
    while (e->kind == OMG_H_PTY && omg_pipe_waiting(e->fd) == 0) Sleep(5);
    DWORD got = 0;
    if (!ReadFile((HANDLE)e->fd, buf, (DWORD)(n > 0x40000000 ? 0x40000000 : n), &got, NULL)) {
        return GetLastError() == ERROR_BROKEN_PIPE ? 0 : -1;
    }
    return (int64_t)got;
#else
    for (;;) {
        ssize_t got = read(e->fd, buf, n);
        if (got >= 0) return (int64_t)got;
        if (errno == EIO && e->kind == OMG_H_PTY) return 0;     /* how Linux says that all is closed */
        if (errno == EAGAIN || errno == EWOULDBLOCK) return -2;
        if (errno != EINTR) return -1;
    }
#endif
}

/* Write to a pipe or a file: how many bytes it took, or -1. Writing to
 * a pipe that nobody reads any more is an error to report, not a signal
 * that ends the program, so SIGPIPE is held back meanwhile and taken
 * away when it came. */
static int64_t omg_pipe_write(const OmgTcpEntry *e, const unsigned char *buf, size_t n) {
    size_t sent = 0;
#ifdef _WIN32
    HANDLE to = omg_pipe_in(e->fd);
    while (sent < n) {
        size_t step = n - sent > 0x40000000 ? 0x40000000 : n - sent;
        DWORD wrote = 0;
        if (!WriteFile(to, buf + sent, (DWORD)step, &wrote, NULL)) return -1;
        sent += wrote;
        if ((e->nowait || e->tasks) && wrote < step) break;
    }
#else
    sigset_t only, before;
    sigemptyset(&only);
    sigaddset(&only, SIGPIPE);
    sigprocmask(SIG_BLOCK, &only, &before);
    int bad = 0;
    while (sent < n) {
        ssize_t w = write(e->fd, buf + sent, n - sent);
        if (w >= 0) { sent += (size_t)w; continue; }
        if (errno == EINTR) continue;
        if (errno != EAGAIN && errno != EWOULDBLOCK) bad = errno;
        break;
    }
    if (bad == EPIPE) {
        sigset_t have;
        int sig;
        if (sigpending(&have) == 0 && sigismember(&have, SIGPIPE)) sigwait(&only, &sig);
    }
    sigprocmask(SIG_SETMASK, &before, NULL);
    if (bad) { errno = bad; return -1; }
#endif
    return (int64_t)sent;
}

#ifdef _WIN32
/* Where to write what goes in there. */
static HANDLE omg_pipe_in(omg_sock_t fd) {
    OmgPty *own = omg_pty_find(fd);
    return own ? own->in : (HANDLE)fd;
}
#endif

static void omg_pipe_close(omg_sock_t fd) {
#ifdef _WIN32
    OmgPty *own = omg_pty_find(fd);
    if (own) omg_pty_drop(own);
    else CloseHandle((HANDLE)fd);
#else
    close(fd);
#endif
}

/* === Pseudo-terminal primitives ========================================
 *
 * Five tiny shims around forkpty / read / write / close / TIOCSWINSZ
 * so OMG programs can embed an interactive child (a shell, less,
 * vim, etc.). The master fd is set non-blocking — pty_read
 * polls cheaply and returns "" when no data is available, so the
 * caller can multiplex with stdin in a single loop.
 *
 * The handle of a terminal is from the table of the sockets and pipes, so
 * that tcp_poll, tcp_read, tcp_write and tcp_close know it too.
 */

#ifdef _WIN32
/* A new terminal, 24 lines of 80 letters, or NULL; then the error is
 * Windows's last one. */
static OmgPty *omg_pty_make(void) {
    typedef HRESULT (WINAPI *Create)(COORD, HANDLE, HANDLE, DWORD, void **);
    Create create = (Create)(void *)omg_kernel("CreatePseudoConsole");
    if (!create) { SetLastError(ERROR_NOT_SUPPORTED); return NULL; }
    OmgPty *e = omg_ptys;
    while (e < omg_ptys + OMG_PTYS && e->out) e++;
    if (e == omg_ptys + OMG_PTYS) { SetLastError(ERROR_TOO_MANY_OPEN_FILES); return NULL; }
    HANDLE typed = NULL, in = NULL, out = NULL, shown = NULL;
    void *console = NULL;
    COORD size = { 80, 24 };
    DWORD why = 0, mode = PIPE_NOWAIT;
    if (!CreatePipe(&typed, &in, NULL, 65536) || !CreatePipe(&out, &shown, NULL, 65536)) {
        why = GetLastError();
    } else {
        HRESULT r = create(size, typed, shown, 0, &console);
        if (FAILED(r)) why = (DWORD)r & 0xFFFF;     /* the error is its lower half */
    }
    /* The console has its own handles for its ends. */
    if (typed) CloseHandle(typed);
    if (shown) CloseHandle(shown);
    if (why) {
        if (in) CloseHandle(in);
        if (out) CloseHandle(out);
        SetLastError(why);
        return NULL;
    }
    SetNamedPipeHandleState(in, &mode, NULL, NULL);
    memset(e, 0, sizeof(*e));
    e->out = out;
    e->in = in;
    e->console = console;
    e->rows = 24;
    e->cols = 80;
    return e;
}

/* Start a program in it, as CreateProcess does. It gets no streams from us:
 * then it takes those of its console. Without STARTF_USESTDHANDLES it would
 * get ours if those are files or pipes. */
static int omg_pty_start(OmgPty *e, wchar_t *cmd, const wchar_t *dir, PROCESS_INFORMATION *pi) {
    /* That we do not hear Ctrl-C, because whoever started us said so, would go
     * on to the program. In a terminal of its own it is to hear it. Windows keeps
     * this in the parameters of a process: PEB.ProcessParameters->ConsoleFlags. */
    typedef char *(NTAPI *Peb)(void);
    Peb peb = (Peb)(void *)GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "RtlGetCurrentPeb");
    int deaf = peb && (*(DWORD *)(*(char **)(peb() + 32) + 24) & 1);
    STARTUPINFOEXW si;
    SIZE_T size = 0;
    memset(&si, 0, sizeof(si));
    si.StartupInfo.cb = sizeof(si);
    si.StartupInfo.dwFlags = STARTF_USESTDHANDLES;
    InitializeProcThreadAttributeList(NULL, 1, 0, &size);
    si.lpAttributeList = (LPPROC_THREAD_ATTRIBUTE_LIST)malloc(size + 16);
    if (!si.lpAttributeList) omg_no_memory();
    int ok = 0;
    DWORD why = 0;
    if (!InitializeProcThreadAttributeList(si.lpAttributeList, 1, 0, &size)) {
        why = GetLastError();
    } else {
        /* 0x20016 is PROC_THREAD_ATTRIBUTE_PSEUDOCONSOLE. */
        if (deaf) SetConsoleCtrlHandler(NULL, FALSE);
        ok = UpdateProcThreadAttribute(si.lpAttributeList, 0, 0x20016, e->console, sizeof(void *), NULL, NULL) &&
             CreateProcessW(NULL, cmd, NULL, NULL, FALSE, EXTENDED_STARTUPINFO_PRESENT, NULL, dir, &si.StartupInfo, pi);
        if (!ok) why = GetLastError();
        if (deaf) SetConsoleCtrlHandler(NULL, TRUE);
        DeleteProcThreadAttributeList(si.lpAttributeList);
    }
    free(si.lpAttributeList);
    if (ok) {
        HANDLE us = GetCurrentProcess();
        if (!DuplicateHandle(us, pi->hProcess, us, &e->process, 0, FALSE, DUPLICATE_SAME_ACCESS)) e->process = NULL;
    }
    SetLastError(why);
    return ok;
}

static Value omg_pty_handle(OmgPty *e) {
    return omg_int(omg_tcp_alloc((omg_sock_t)e->out, OMG_H_PTY));
}

/* Another size: 0, or the error. */
static DWORD omg_pty_size(OmgPty *e, int64_t rows, int64_t cols) {
    typedef HRESULT (WINAPI *Resize)(void *, COORD);
    if (rows < 1 || rows > 32767 || cols < 1 || cols > 32767) return ERROR_INVALID_PARAMETER;
    if (e->console) {
        COORD size = { (SHORT)cols, (SHORT)rows };
        HRESULT r = ((Resize)(void *)omg_kernel("ResizePseudoConsole"))(e->console, size);
        if (FAILED(r)) return (DWORD)r & 0xFFFF;
    }
    e->rows = (int)rows;
    e->cols = (int)cols;
    return 0;
}

static Value omg_builtin_pty_spawn(Value v) {
    free(omg_argv_of(v, "pty_spawn"));
    fflush(stdout);
    fflush(stderr);
    OmgPty *e = omg_pty_make();
    if (!e) omg_fail_win("ProcessError", GetLastError(), "pty_spawn()");
    OmgCmdBuf cmd = {NULL, 0, 0};
    for (int i = 0; i < v.v.l->len; i++) omg_cmd_arg(&cmd, v.v.l->items[i].v.s->data);
    wchar_t *wcmd = omg_os_wide(cmd.p);
    free(cmd.p);
    PROCESS_INFORMATION pi;
    int ok = wcmd && omg_pty_start(e, wcmd, NULL, &pi);
    DWORD why = GetLastError();
    free(wcmd);
    if (!ok) {
        omg_pty_drop(e);
        omg_fail_win("ProcessError", why, "pty_spawn()");
    }
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return omg_pty_handle(e);
}

/* The entry of a terminal that this program made, or NULL. */
static OmgTcpEntry *omg_pty_entry(Value h) {
    OmgTcpEntry *e = omg_tcp_get(h.v.i);
    return e && e->kind == OMG_H_PTY ? e : NULL;
}

static Value omg_builtin_pty_read(Value fd_v) {
    if (fd_v.tag != OMG_INT) omg_panic("TypeError", "pty_read() expects the handle of a terminal");
    OmgTcpEntry *e = omg_pty_entry(fd_v);
    char buf[4096];
    int64_t n = e ? omg_pipe_read(e, buf, sizeof(buf)) : -1;
    if (n == -2) return omg_str_n("", 0);
    if (n <= 0) return omg_bool(0);
    return omg_str_n(buf, (size_t)n);
}

static Value omg_builtin_pty_write(Value fd_v, Value s_v) {
    if (fd_v.tag != OMG_INT) omg_panic("TypeError", "pty_write() terminal must be int");
    if (s_v.tag != OMG_STR)  omg_panic("TypeError", "pty_write() data must be string");
    OmgTcpEntry *e = omg_pty_entry(fd_v);
    SetLastError(ERROR_INVALID_HANDLE);
    int64_t n = e ? omg_pipe_write(e, (const unsigned char *)s_v.v.s->data, (size_t)s_v.v.s->len) : -1;
    if (n < 0) omg_fail_win("SystemError", GetLastError(), "pty_write");
    return omg_int(n);
}

static Value omg_builtin_pty_close(Value fd_v) {
    if (fd_v.tag != OMG_INT) omg_panic("TypeError", "pty_close() expects the handle of a terminal");
    OmgTcpEntry *e = omg_pty_entry(fd_v);
    if (e) {
        omg_co_closed(e->fd, 1);
        omg_pipe_close(e->fd);
        omg_tcp_give(e);
    }
    return omg_none();
}
#else
/* In a program that is about to start in a terminal of its own. macOS
 * throws away what such a program wrote last when it ends before that was
 * read, unless it has opened its terminal by this name once: then it ends
 * when all is read, or when nobody has the other side any more. */
static void omg_pty_keep(void) {
#ifdef __APPLE__
    int fd = open("/dev/tty", O_WRONLY);
    if (fd >= 0) close(fd);
#endif
}

/* The descriptor of a terminal that this program made, or -1, which the
 * system takes for one that is closed. */
static int omg_pty_of(Value h) {
    OmgTcpEntry *e = omg_tcp_get(h.v.i);
    return e && e->kind == OMG_H_PTY ? e->fd : -1;
}

static Value omg_builtin_pty_spawn(Value v) {
    char **argv = omg_argv_of(v, "pty_spawn");

    int master;
    pid_t pid = forkpty(&master, NULL, NULL, NULL);
    if (pid < 0) {
        int why = errno;
        free(argv);
        omg_fail("ProcessError", why, "pty_spawn()");
    }
    if (pid == 0) {
        /* Child. Set TERM, exec, and _exit on failure so we don't
         * unwind back into the OMG runtime. */
        omg_pty_keep();
        omg_sig_release(0, 1);
        setenv("TERM", "xterm-256color", 1);
        omg_exec(argv);
        _exit(127);
    }
    /* Parent: master fd non-blocking so pty_read() can poll. */
    int flags = fcntl(master, F_GETFL, 0);
    fcntl(master, F_SETFL, flags | O_NONBLOCK);
    fcntl(master, F_SETFD, FD_CLOEXEC);
    free(argv);
    return omg_int((int64_t)omg_tcp_alloc(master, OMG_H_PTY));
}

/* Non-blocking read from the master fd. Three return shapes:
 *   - OMG_STR with bytes: data delivered
 *   - OMG_STR empty:      no data right now, try again later
 *   - OMG_BOOL false:     EOF / error (child closed) */
static Value omg_builtin_pty_read(Value fd_v) {
    if (fd_v.tag != OMG_INT) omg_panic("TypeError", "pty_read() expects the handle of a terminal");
    char buf[4096];
    ssize_t n;
    do { n = read(omg_pty_of(fd_v), buf, sizeof(buf)); } while (n < 0 && errno == EINTR);
    if (n > 0) {
        return omg_str_n(buf, (size_t)n);
    }
    if (n == 0) {
        return omg_bool(0);
    }
    if (errno == EAGAIN || errno == EWOULDBLOCK) {
        return omg_str_n_chars("", 0, 0);
    }
    return omg_bool(0);
}

/* Write bytes to the master fd. Returns the number of bytes written
 * (may be short if the pty buffer is full). */
static Value omg_builtin_pty_write(Value fd_v, Value s_v) {
    if (fd_v.tag != OMG_INT) omg_panic("TypeError", "pty_write() terminal must be int");
    if (s_v.tag != OMG_STR)  omg_panic("TypeError", "pty_write() data must be string");
    int fd = omg_pty_of(fd_v);
    if (fd < 0) omg_panic("ValueError", "pty_write(): no such terminal");
    ssize_t n;
    do { n = write(fd, s_v.v.s->data, s_v.v.s->len); } while (n < 0 && errno == EINTR);
    if (n < 0) {
        /* The program takes no more for now. */
        if (errno == EAGAIN || errno == EWOULDBLOCK) return omg_int(0);
        omg_fail("SystemError", errno, "pty_write");
    }
    return omg_int((int64_t)n);
}

static Value omg_builtin_pty_close(Value fd_v) {
    if (fd_v.tag != OMG_INT) omg_panic("TypeError", "pty_close() expects the handle of a terminal");
    if (omg_pty_of(fd_v) >= 0) {
        OmgTcpEntry *e = omg_tcp_get(fd_v.v.i);
        omg_co_closed(e->fd, 1);
        close(e->fd);
        omg_tcp_give(e);
    }
    return omg_none();
}

/* TIOCSWINSZ + SIGWINCH: the child re-reads dimensions and reflows. */
static int omg_pty_size(int fd, int64_t rows, int64_t cols) {
    struct winsize ws;
    ws.ws_row = (unsigned short)rows;
    ws.ws_col = (unsigned short)cols;
    ws.ws_xpixel = 0;
    ws.ws_ypixel = 0;
    return ioctl(fd, TIOCSWINSZ, &ws);
}
#endif /* _WIN32 */

/* === Terminals ============================================================ */

/* The descriptor of the terminal that a program means: stream 0, 1 or 2 of
 * the program, the handle of a terminal that it made, or the path of one.
 * What had to be opened for that goes to *opened, or -1. */
static int omg_terminal_of(Value v, int *opened, const char *expects) {
    *opened = -1;
    if (v.tag == OMG_INT) {
        if (v.v.i >= 0 && v.v.i <= 2) return (int)v.v.i;
        OmgTcpEntry *e = omg_tcp_get(v.v.i);
        if (!e || OMG_IS_SOCK(e->kind)) omg_panic("ValueError", expects);
        return (int)e->fd;
    }
    int at;
    const char *full = omg_path_arg(v, &at, expects);
    int own = omg_own_stream(full);
    if (own >= 0) return own;
#ifdef _WIN32
    omg_fail_win("FileError", ERROR_NOT_SUPPORTED, "cannot open '%s'", full);
#else
    /* It does not become the terminal of this program, and nobody waits
     * for a modem. */
    *opened = omg_os_openat(at, full, O_RDONLY | O_NOCTTY | O_NONBLOCK, 0);
    if (*opened < 0) {
        omg_fail("FileError", omg_path_why(at, full, errno), "cannot open '%s'", full);
    }
#endif
    return *opened;
}

#ifndef _WIN32
/* Its settings: four numbers and the characters with a meaning. On Linux as
 * the kernel has them, whatever the C library makes of them. */
#ifdef __linux__
#define OMG_TERMIOS_CHARS 19
typedef struct {
    unsigned int c_iflag, c_oflag, c_cflag, c_lflag;
    unsigned char c_line, c_cc[OMG_TERMIOS_CHARS];
    unsigned char room[64];
} OmgTermios;
#define OMG_TERMIOS_GET(fd, t) ioctl(fd, TCGETS, t)
#define OMG_TERMIOS_SET(fd, t) ioctl(fd, TCSETSW, t)
#else
#define OMG_TERMIOS_CHARS NCCS
typedef struct termios OmgTermios;
#define OMG_TERMIOS_GET(fd, t) tcgetattr(fd, t)
#define OMG_TERMIOS_SET(fd, t) tcsetattr(fd, TCSADRAIN, t)
#endif
#endif

/* terminal_settings(which): how a terminal treats what is typed and written,
 * as a dict of the numbers that the system has for it: `input`, `output`,
 * `control` and `local` with a bit for each setting, and `chars`, the keys
 * with a meaning. none for what is no terminal. */
#define OMG_TERMINAL_SETTINGS "terminal_settings() expects 0, 1, 2, a terminal or the path of one"
static Value omg_builtin_terminal_settings(Value which) {
    int opened, fd = omg_terminal_of(which, &opened, OMG_TERMINAL_SETTINGS);
#ifdef _WIN32
    (void)fd;
    omg_fail_win("SystemError", ERROR_NOT_SUPPORTED, "terminal_settings");
    return omg_none();
#else
    OmgTermios t;
    memset(&t, 0, sizeof(t));
    int r = OMG_TERMIOS_GET(fd, &t);
    if (opened >= 0) close(opened);
    if (r != 0) return omg_none();
    Value out;
    out.tag = OMG_DICT;
    out.v.d = omg_dict_alloc();
    omg_dict_set(out.v.d, "input", omg_int((int64_t)t.c_iflag));
    omg_dict_set(out.v.d, "output", omg_int((int64_t)t.c_oflag));
    omg_dict_set(out.v.d, "control", omg_int((int64_t)t.c_cflag));
#ifdef __APPLE__
    /* Not a setting: that something typed is still to be looked at again. The
     * kernel sets it when a terminal becomes an ordinary one once more. */
    t.c_lflag &= ~(tcflag_t)PENDIN;
#endif
    omg_dict_set(out.v.d, "local", omg_int((int64_t)t.c_lflag));
    omg_dict_set(out.v.d, "chars", omg_bytes_from(t.c_cc, OMG_TERMIOS_CHARS));
    return out;
#endif
}

/* terminal_settings(which, changes): change some of them, once all that was
 * written before is out. They stay when the program ends. */
static Value omg_builtin_terminal_settings2(Value which, Value changes) {
    if (changes.tag != OMG_DICT) omg_panic("TypeError", "terminal_settings() expects (which, changes: dict)");
    static const char *const names[5] = { "input", "output", "control", "local", "chars" };
    int changed[5] = { 0, 0, 0, 0, 0 };
    int64_t to[4] = { 0, 0, 0, 0 };
#ifdef _WIN32
    enum { OMG_TERMIOS_CHARS = 19 };
#endif
    unsigned char chars[OMG_TERMIOS_CHARS];
    for (int i = 0; i < changes.v.d->used; i++) {
        const OmgDictEntry *entry = &changes.v.d->entries[i];
        Value v = entry->val;
        int what = 0;
        if (!entry->key) continue;
        while (what < 5 && strcmp(entry->key, names[what]) != 0) what++;
        if (what == 5) omg_panic("ValueError", "terminal_settings: it changes input, output, control, local and chars");
        changed[what] = 1;
        if (what < 4) {
            if (v.tag != OMG_INT) omg_panic("TypeError", "terminal_settings: input, output, control and local are ints");
            if (v.v.i < 0 || v.v.i > 0xFFFFFFFFLL) {
                omg_panic("ValueError", "terminal_settings: input, output, control and local have 32 bits");
            }
            to[what] = v.v.i;
            continue;
        }
        if (v.tag != OMG_LIST && v.tag != OMG_BYTES) {
            omg_panic("TypeError", "terminal_settings: chars is a list of bytes (0-255)");
        }
        if ((v.tag == OMG_BYTES ? (int64_t)v.v.y->len : (int64_t)v.v.l->len) != OMG_TERMIOS_CHARS) {
            omg_panic("ValueError", "terminal_settings: chars has as many bytes as the system gives");
        }
        for (int k = 0; k < OMG_TERMIOS_CHARS; k++) {
            Value b = v.tag == OMG_BYTES ? omg_int(v.v.y->data[k]) : v.v.l->items[k];
            if (b.tag != OMG_INT || b.v.i < 0 || b.v.i > 255) {
                omg_panic("TypeError", "terminal_settings: chars is a list of bytes (0-255)");
            }
            chars[k] = (unsigned char)b.v.i;
        }
    }
    int opened, fd = omg_terminal_of(which, &opened, OMG_TERMINAL_SETTINGS);
#ifdef _WIN32
    (void)fd; (void)to; (void)chars; (void)changed;
    omg_fail_win("SystemError", ERROR_NOT_SUPPORTED, "terminal_settings");
#else
    fflush(stdout);
    OmgTermios t;
    memset(&t, 0, sizeof(t));
    int r = OMG_TERMIOS_GET(fd, &t);
    if (r == 0) {
        if (changed[0]) t.c_iflag = to[0];
        if (changed[1]) t.c_oflag = to[1];
        if (changed[2]) t.c_cflag = to[2];
        if (changed[3]) t.c_lflag = to[3];
        if (changed[4]) memcpy(t.c_cc, chars, OMG_TERMIOS_CHARS);
        do { r = OMG_TERMIOS_SET(fd, &t); } while (r != 0 && errno == EINTR);
    }
    int e = errno;
    if (opened >= 0) close(opened);
    if (r != 0) omg_fail("SystemError", e, "terminal_settings");
#endif
    return omg_none();
}

/* pty_resize(terminal, rows, columns): one that this program made, or
 * another as terminal_size takes them. Nothing happens to one that is closed
 * already. */
static Value omg_builtin_pty_resize(Value which, Value rows, Value cols) {
    if (rows.tag != OMG_INT) omg_panic("TypeError", "pty_resize() rows must be int");
    if (cols.tag != OMG_INT) omg_panic("TypeError", "pty_resize() cols must be int");
#ifndef _WIN32
    if (which.tag == OMG_INT && (which.v.i < 0 || which.v.i > 2)) {
        omg_pty_size(omg_pty_of(which), rows.v.i, cols.v.i);
        return omg_none();
    }
#else
    if (which.tag == OMG_INT && (which.v.i < 0 || which.v.i > 2)) {
        OmgTcpEntry *e = omg_pty_entry(which);
        OmgPty *own = e ? omg_pty_find(e->fd) : NULL;
        if (own) omg_pty_size(own, rows.v.i, cols.v.i);
        return omg_none();
    }
#endif
    int opened, fd = omg_terminal_of(which, &opened, "pty_resize() expects 0, 1, 2, a terminal or the path of one");
#ifdef _WIN32
    (void)fd;
    omg_fail_win("SystemError", ERROR_NOT_SUPPORTED, "pty_resize");
#else
    int r = omg_pty_size(fd, rows.v.i, cols.v.i), e = errno;
    if (opened >= 0) close(opened);
    if (r != 0) omg_fail("SystemError", e, "pty_resize");
#endif
    return omg_none();
}

/* terminal_size(which): [rows, columns] of a terminal: the one that stream
 * 0, 1 or 2 of the program is, one that it made, or the one of that path.
 * none when it is something else. */
static Value omg_builtin_terminal_size(Value which) {
    int opened, fd = omg_terminal_of(which, &opened, "terminal_size() expects 0, 1, 2, a terminal or the path of one");
    int64_t rows, cols;
#ifdef _WIN32
    if (fd > 2) {
        OmgTcpEntry *e = which.tag == OMG_INT ? omg_pty_entry(which) : NULL;
        OmgPty *own = e ? omg_pty_find(e->fd) : NULL;
        if (!own) return omg_none();
        Value shape[2] = { omg_int(own->rows), omg_int(own->cols) };
        return omg_list_build(shape, 2);
    }
    HANDLE h = GetStdHandle(fd == 0 ? STD_INPUT_HANDLE : fd == 1 ? STD_OUTPUT_HANDLE : STD_ERROR_HANDLE);
    if (fd == 0) {
        /* The one for input does not know: the one on the screen is asked. */
        DWORD mode;
        if (!GetConsoleMode(h, &mode)) return omg_none();
        h = CreateFileW(L"CONOUT$", GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE,
                        NULL, OPEN_EXISTING, 0, NULL);
    }
    CONSOLE_SCREEN_BUFFER_INFO info;
    int ok = GetConsoleScreenBufferInfo(h, &info);
    if (fd == 0 && h != INVALID_HANDLE_VALUE) CloseHandle(h);
    if (!ok) return omg_none();
    rows = info.srWindow.Bottom - info.srWindow.Top + 1;
    cols = info.srWindow.Right - info.srWindow.Left + 1;
#else
    struct winsize ws;
    int r = ioctl(fd, TIOCGWINSZ, &ws);
    if (opened >= 0) close(opened);
    if (r != 0) return omg_none();
    rows = ws.ws_row;
    cols = ws.ws_col;
#endif
    Value two[2] = { omg_int(rows), omg_int(cols) };
    return omg_list_build(two, 2);
}

/* tcp_read(h, max): up to max bytes, as soon as there are any; an empty
 * list once the other side has closed; false when the handle is
 * non-blocking and nothing has arrived yet. */
static Value omg_builtin_tcp_read(Value h, Value maxbytes) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_read() expects a handle");
    if (maxbytes.tag != OMG_INT) omg_panic("TypeError", "tcp_read() expects an integer max_bytes");
    if (maxbytes.v.i < 0) omg_panic("ValueError", "tcp_read: max_bytes must be non-negative");
    /* No system hands out more than this in one go, whatever a program says it would take. */
    size_t cap = maxbytes.v.i > 16777216 ? 16777216 : (size_t)maxbytes.v.i;
again:;
    OmgTcpEntry e = omg_stream_get(h.v.i, OMG_H_WRITE, "tcp_read");
    if (cap == 0) return omg_bytes_from("", 0);
    if (e.kind != OMG_H_FILE && omg_in_task()) {
        omg_no_waiting(omg_tcp_get(h.v.i));
        e = *omg_tcp_get(h.v.i);
    }
    unsigned char *buf = (unsigned char *)malloc(cap);
    if (!buf) omg_no_memory();
    int64_t n;
    if (e.kind != OMG_H_CONN) {
        n = omg_pipe_read(&e, buf, cap);
        if (n < 0) {
            free(buf);
            if (n == -2 && !e.nowait) {
                omg_stand_by(e.fd, 1, 1);
                goto again;
            }
            if (n == -2) return omg_bool(0);
            omg_fail_os("NetError", OMG_OS_ERROR(), "tcp_read");
        }
    } else for (;;) {
        omg_local_wait(&e);
        n = (int64_t)omg_sock_read(e.fd, buf, cap);
        if (n >= 0 || !OMG_SOCK_EINTR()) break;
    }
    if (n < 0) {
        int none_yet = OMG_SOCK_WOULD_BLOCK();
        int why = OMG_SOCK_ERROR();
        free(buf);
        if (none_yet && !e.nowait) {
            omg_stand_by(e.fd, 0, 1);
            goto again;
        }
        /* A non-blocking socket with nothing to read yet. */
        if (none_yet) return omg_bool(0);
        omg_fail_sock("NetError", why, "tcp_read");
    }
    Value out = omg_bytes_from(buf, (size_t)n);
    free(buf);
    return out;
}

/* tcp_write(h, data, offset): send the bytes of data (a string or a
 * list of bytes) from byte `offset` on. Returns how many were sent:
 * all of them on a blocking socket, as many as there was room for
 * (possibly none) on a non-blocking one. */
static int64_t omg_tcp_length(Value data) {
    return data.tag == OMG_STR ? (int64_t)data.v.s->len : data.tag == OMG_BYTES ? (int64_t)data.v.y->len : (int64_t)data.v.l->len;
}

static Value omg_tcp_send(Value h, Value data, Value offset, OmgTcpEntry *how) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_write() expects a handle");
    if (offset.tag != OMG_INT) {
        omg_panic("TypeError", "tcp_write() expects (handle: int, data: str | [int], offset: int)");
    }
    OmgTcpEntry e = omg_stream_get(h.v.i, OMG_H_READ, "tcp_write");
    if (e.kind != OMG_H_FILE && omg_in_task()) {
        omg_no_waiting(omg_tcp_get(h.v.i));
        e = *omg_tcp_get(h.v.i);
    }
    *how = e;

    const unsigned char *buf = NULL;
    size_t len = 0;
    unsigned char *owned = NULL;
    int64_t off = offset.v.i;
    if (data.tag == OMG_STR) {
        size_t all = data.v.s->len;
        if (off < 0 || (size_t)off > all) omg_panic("ValueError", "tcp_write: offset is outside the data");
        buf = (const unsigned char *)data.v.s->data + off;
        len = all - (size_t)off;
    } else if (data.tag == OMG_BYTES) {
        size_t all = (size_t)data.v.y->len;
        if (off < 0 || (size_t)off > all) omg_panic("ValueError", "tcp_write: offset is outside the data");
        buf = data.v.y->data + off;
        len = all - (size_t)off;
    } else if (data.tag == OMG_LIST) {
        OmgList *l = data.v.l;
        if (off < 0 || off > (int64_t)l->len) omg_panic("ValueError", "tcp_write: offset is outside the data");
        len = (size_t)l->len - (size_t)off;
        if (len > 0) {
            owned = (unsigned char *)malloc(len);
            if (!owned) omg_no_memory();
            for (int64_t i = off; i < (int64_t)l->len; i++) {
                if (l->items[i].tag != OMG_INT || l->items[i].v.i < 0 || l->items[i].v.i > 255) {
                    free(owned);
                    omg_panic("TypeError", "tcp_write() expects bytes 0-255");
                }
                owned[i - off] = (unsigned char)l->items[i].v.i;
            }
            buf = owned;
        }
    } else {
        omg_panic("TypeError", "tcp_write() expects (handle: int, data: str | [int])");
    }
    /* Loop on partial writes: a stream socket can accept fewer bytes
     * than requested under load. A non-blocking one stops when it is
     * full, and the caller is told how far it got. */
    size_t total = 0;
    if (e.kind != OMG_H_CONN) {
        int64_t w = omg_pipe_write(&e, buf, len);
        if (owned) free(owned);
        if (w < 0) omg_fail_os("NetError", OMG_OS_ERROR(), "tcp_write");
        return omg_int(w);
    }
    while (total < len) {
        int64_t w = (int64_t)omg_sock_write(e.fd, buf + total, len - total);
        if (w < 0) {
            if (OMG_SOCK_EINTR()) continue;
            if (OMG_SOCK_WOULD_BLOCK()) break;
            if (owned) free(owned);
            omg_fail_sock("NetError", OMG_SOCK_ERROR(), "tcp_write");
        }
        total += (size_t)w;
    }
    if (owned) free(owned);
    return omg_int((int64_t)total);
}

static Value omg_builtin_tcp_write3(Value h, Value data, Value offset) {
    OmgTcpEntry e;
    Value sent = omg_tcp_send(h, data, offset, &e);
    if (e.kind == OMG_H_FILE || e.nowait) return sent;
    /* (Who else has the list can make it shorter meanwhile.) */
    while (sent.v.i < omg_tcp_length(data) - offset.v.i) {
        omg_stand_by(e.fd, !OMG_IS_SOCK(e.kind), 2);
        if (offset.v.i + sent.v.i > omg_tcp_length(data)) break;
        sent.v.i += omg_tcp_send(h, data, omg_int(offset.v.i + sent.v.i), &e).v.i;
    }
    return sent;
}

static Value omg_builtin_tcp_write(Value h, Value data) {
    return omg_builtin_tcp_write3(h, data, omg_int(0));
}

static Value omg_builtin_tcp_close(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_close() expects a handle");
    OmgTcpEntry *e = omg_tcp_get(h.v.i);
    if (!e) omg_panic("ValueError", "invalid tcp handle");
    omg_co_closed(e->fd, !OMG_IS_SOCK(e->kind));
    if (!OMG_IS_SOCK(e->kind)) omg_pipe_close(e->fd);
    else omg_sock_close(e->fd);
    omg_tcp_give(e);
    return omg_none();
}

/* tcp_finish(h): nothing more will be written. The other side reads the
 * end, and what it still has to say can be read here. */
static Value omg_builtin_tcp_finish(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_finish() expects a handle");
    OmgTcpEntry *e = omg_sock_get(h.v.i, OMG_H_CONN, "tcp_finish");
    if (!e->finished) {
#ifdef _WIN32
        int r = shutdown(e->fd, SD_SEND);
#else
        int r = shutdown(e->fd, SHUT_WR);
#endif
        if (r != 0) omg_fail_sock("NetError", OMG_SOCK_ERROR(), "tcp_finish");
        e->finished = 1;
    }
    return omg_none();
}

/* tcp_nonblocking(h, on): choose whether calls on this socket or pipe
 * wait. */
static Value omg_builtin_tcp_nonblocking(Value h, Value on) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_nonblocking() expects (handle: int, on: bool)");
    OmgTcpEntry *e = omg_tcp_get(h.v.i);
    if (!e) omg_panic("ValueError", "tcp_nonblocking: invalid tcp handle");
#ifdef _WIN32
    if (!OMG_IS_SOCK(e->kind)) {
        /* For the end we read, omg_pipe_read looks first; the other end
         * has a mode for it. */
        DWORD mode = omg_truthy(on) ? PIPE_NOWAIT : PIPE_WAIT;
        OmgPty *own = omg_pty_find(e->fd);
        if ((own || e->kind == OMG_H_WRITE) && !SetNamedPipeHandleState(own ? own->in : (HANDLE)e->fd, &mode, NULL, NULL)) {
            omg_fail_os("NetError", OMG_OS_ERROR(), "tcp_nonblocking");
        }
        e->nowait = omg_truthy(on);
        e->tasks = 0;
        return omg_none();
    }
#endif
    if (omg_sock_set_nonblocking(e->fd, omg_truthy(on)) != 0) {
        omg_fail_sock("NetError", OMG_SOCK_ERROR(), "tcp_nonblocking");
    }
    e->nowait = omg_truthy(on);
    e->tasks = 0;
    return omg_none();
}

/* tcp_peer_user(h): who is at the other end of a local socket, {pid, uid,
 * gid} as they were when it connected or began to listen. The system says
 * so, not the other program. none for a connection over a network. */
static Value omg_builtin_tcp_peer_user(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_peer_user() expects a handle");
    OmgTcpEntry *e = omg_sock_get(h.v.i, OMG_H_CONN, "tcp_peer_user");
#ifdef _WIN32
    (void)e;
    omg_fail_win("NetError", ERROR_NOT_SUPPORTED, "tcp_peer_user");
    return omg_none();
#else
    struct sockaddr_storage ss;
    socklen_t len = sizeof(ss);
    memset(&ss, 0, sizeof(ss));
    if (getpeername(e->fd, (struct sockaddr *)&ss, &len) != 0 || ss.ss_family != AF_UNIX) return omg_none();
    int64_t pid = 0, uid, gid;
#ifdef __linux__
    struct { int32_t pid; uint32_t uid, gid; } who;     /* struct ucred */
    len = sizeof(who);
    if (getsockopt(e->fd, SOL_SOCKET, 17 /* SO_PEERCRED */, &who, &len) != 0) {
        omg_fail("NetError", errno, "tcp_peer_user");
    }
    pid = who.pid; uid = who.uid; gid = who.gid;
#else
    uid_t u;
    gid_t g;
    if (getpeereid(e->fd, &u, &g) != 0) {
        omg_fail("NetError", errno, "tcp_peer_user");
    }
    uid = u; gid = g;
#ifdef LOCAL_PEERPID
    pid_t p = 0;
    len = sizeof(p);
    if (getsockopt(e->fd, 0 /* SOL_LOCAL */, LOCAL_PEERPID, &p, &len) == 0) pid = p;
#endif
#endif
    Value d;
    d.tag = OMG_DICT;
    d.v.d = omg_dict_alloc();
    omg_dict_set(d.v.d, "pid", omg_int(pid));
    omg_dict_set(d.v.d, "uid", omg_int(uid));
    omg_dict_set(d.v.d, "gid", omg_int(gid));
    return d;
#endif
}

/* The address of a socket, as "address:port", or NULL. An IPv6 address is
 * written "[x:x:x:x:x:x:x:x]:port", every group in hex without leading
 * zeros, as the x86-64 runtime writes it. */
static char *omg_sock_name(const struct sockaddr_storage *ss) {
    char *out = (char *)malloc(64);
    if (!out) omg_no_memory();
    if (ss->ss_family == AF_UNIX) return strcpy(out, "unix");
    const unsigned char *v4 = NULL;
    int port = 0;
    if (ss->ss_family == AF_INET) {
        const struct sockaddr_in *a = (const struct sockaddr_in *)ss;
        v4 = (const unsigned char *)&a->sin_addr;
        port = ntohs(a->sin_port);
    } else if (ss->ss_family == AF_INET6) {
        const struct sockaddr_in6 *a = (const struct sockaddr_in6 *)ss;
        const unsigned char *b = (const unsigned char *)&a->sin6_addr;
        port = ntohs(a->sin6_port);
        int mapped = b[10] == 255 && b[11] == 255;
        for (int i = 0; i < 10; i++) if (b[i] != 0) mapped = 0;
        if (mapped) {
            v4 = b + 12;
        } else {
            int at = snprintf(out, 64, "[");
            for (int i = 0; i < 8; i++) {
                at += snprintf(out + at, 64 - (size_t)at, "%s%x", i > 0 ? ":" : "",
                               (unsigned)(b[i * 2] * 256 + b[i * 2 + 1]));
            }
            snprintf(out + at, 64 - (size_t)at, "]:%d", port);
            return out;
        }
    } else {
        free(out);
        return NULL;
    }
    snprintf(out, 64, "%d.%d.%d.%d:%d", v4[0], v4[1], v4[2], v4[3], port);
    return out;
}

/* tcp_peer(h): who is at the other end of a connection. */
static Value omg_builtin_tcp_peer(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_peer() expects a handle");
    OmgTcpEntry *e = omg_sock_get(h.v.i, OMG_H_CONN, "tcp_peer");
    struct sockaddr_storage ss;
    socklen_t len = sizeof(ss);
    memset(&ss, 0, sizeof(ss));
    char *name = getpeername(e->fd, (struct sockaddr *)&ss, &len) == 0 ? omg_sock_name(&ss) : NULL;
    if (!name) omg_panic("NetError.Closed", "tcp_peer: the connection has no peer");
    return omg_str_take(name, strlen(name));
}

/* tcp_local(h): the address and the port of this end, also of a listener:
 * with the port 0 the system chose one. */
static Value omg_builtin_tcp_local(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "tcp_local() expects a handle");
    OmgTcpEntry *e = omg_tcp_get(h.v.i);
    if (!e) omg_panic("ValueError", "tcp_local: invalid tcp handle");
    if (!OMG_IS_SOCK(e->kind)) omg_panic("ValueError", "tcp_local: handle is a pipe, not a socket");
    struct sockaddr_storage ss;
    socklen_t len = sizeof(ss);
    memset(&ss, 0, sizeof(ss));
    char *name = getsockname(e->fd, (struct sockaddr *)&ss, &len) == 0 ? omg_sock_name(&ss) : NULL;
    if (!name) omg_panic("NetError", "tcp_local: the socket has no address");
    return omg_str_take(name, strlen(name));
}

/* window_open / window_draw / window_poll / window_close: a window is
 * opened by OMG's own runtime, which speaks to the display server
 * itself. Doing the same here would mean a second copy of that, or a
 * dependency on a windowing library, so a program built through C has
 * no windows: the calls raise, and the program can catch that. */
#ifndef OMG_SDL2_HAL
static Value omg_builtin_window_unavailable(const char *name) {
    char msg[160];
    snprintf(msg, sizeof msg, "%s is not available in a program built through C; build it with omg --build (target linux-x64 or windows-x64)", name);
    omg_panic("SystemError.Unsupported", msg);
    return omg_none();
}
static Value omg_builtin_window_open(Value t, Value w, Value h) {
    (void)t; (void)w; (void)h;
    return omg_builtin_window_unavailable("window_open");
}
static Value omg_builtin_window_draw(Value win, Value pixels, Value w) {
    (void)win; (void)pixels; (void)w;
    return omg_builtin_window_unavailable("window_draw");
}
static Value omg_builtin_window_poll(Value win) {
    (void)win;
    return omg_builtin_window_unavailable("window_poll");
}
static Value omg_builtin_window_close(Value win) {
    (void)win;
    return omg_builtin_window_unavailable("window_close");
}
static Value omg_builtin_window_title(Value win, Value title) {
    (void)win; (void)title;
    return omg_builtin_window_unavailable("window_title");
}
static Value omg_builtin_window_cursor(Value win, Value shape) {
    (void)win; (void)shape;
    return omg_builtin_window_unavailable("window_cursor");
}
static Value omg_builtin_clipboard_get(Value win) {
    (void)win;
    return omg_builtin_window_unavailable("clipboard_get");
}
static Value omg_builtin_clipboard_set(Value win, Value text) {
    (void)win; (void)text;
    return omg_builtin_window_unavailable("clipboard_set");
}
#endif

/* type_of(v): what kind of value v is: 0 none, 1 bool, 2 int,
 * 3 float, 4 string, 5 list (a byte list too), 6 dict, 7 proc. */
static Value omg_builtin_type_of(Value v) {
    switch (v.tag) {
        case OMG_BOOL:    return omg_int(1);
        case OMG_INT:     return omg_int(2);
        case OMG_FLOAT:   return omg_int(3);
        case OMG_STR:     return omg_int(4);
        case OMG_LIST:
        case OMG_BYTES:   return omg_int(5);
        case OMG_DICT:    return omg_int(6);
        case OMG_CLOSURE: return omg_int(7);
        default:          return omg_int(0);
    }
}

/* Are a and b one and the same list, dict or proc, and not only equal? What
 * nobody can change is the same when it is of the same kind and equal. */
static Value omg_builtin_same(Value a, Value b) {
    if (a.tag != b.tag) return omg_bool(0);
    if (a.tag == OMG_LIST) return omg_bool(a.v.l == b.v.l);
    if (a.tag == OMG_DICT) return omg_bool(a.v.d == b.v.d);
    if (a.tag == OMG_BYTES) return omg_bool(a.v.y == b.v.y);
    if (a.tag == OMG_CLOSURE) {
        /* A method of an object is a new value each time that it is read. */
        OmgClosure *x = a.v.c, *y = b.v.c;
        return omg_bool(x == y || (x->fn == omg_bound_call && y->fn == omg_bound_call &&
                                   x->captured[1].v.c == y->captured[1].v.c && x->captured[0].v.d == y->captured[0].v.d));
    }
    return omg_bool(omg_values_equal(a, b));
}

/* Is there an object among the operands? A program asks before an operator when
 * it has a class with a method for that. For the bits see CC_OBJECT in
 * compiler.omg; `how` is a number in the program, so little of this is left. */
static inline int omg_is_holder(Value v) { return v.tag == OMG_LIST || v.tag == OMG_DICT; }
static inline int omg_is_asked(int how, Value v) {
    if (how & 16) return omg_is_holder(v);
    return v.tag == OMG_DICT && v.v.d->has_class;
}
static inline int omg_has_object(int how, Value top, Value second, Value third) {
    if ((how & 1) && omg_is_asked(how, top)) return 1;
    if ((how & 2) && omg_is_asked(how, second)) return 1;
    if ((how & 4) && omg_is_asked(how, third)) return 1;
    if ((how & 32) && omg_is_holder(top) && second.tag == OMG_STR) return 1;
    return (how & 64) && omg_is_holder(second) && top.tag == OMG_STR;
}

/* A type that is written in the program: v has to be of one of the kinds,
 * which are bits with the numbers of type_of. 256 is a byte list. */
static const unsigned char omg_kind_of_tag[] = {
    [OMG_NONE] = 0, [OMG_BOOL] = 1, [OMG_INT] = 2, [OMG_FLOAT] = 3, [OMG_STR] = 4,
    [OMG_LIST] = 5, [OMG_BYTES] = 5, [OMG_DICT] = 6, [OMG_CLOSURE] = 7
};
static void __attribute__((noinline, cold)) omg_expect_failed(int kind, const char *what) {
    static const char *names[] = {"None", "Bool", "Int", "Float", "String", "List", "Dict", "Proc"};
    char msg[512];
    snprintf(msg, sizeof msg, "%s, not %s", what, names[kind]);
    omg_panic("TypeError", msg);
}
static inline void omg_expect(Value v, int kinds, const char *what) {
    int kind = omg_kind_of_tag[v.tag];
    if (__builtin_expect(!((kinds >> kind) & 1), 0) && !(v.tag == OMG_BYTES && (kinds & 256)))
        omg_expect_failed(kind, what);
}

/* random_bytes(n): n bytes nobody can guess, from the system, as a
 * byte list. Linux and macOS have a call for it, which a program that has
 * confined itself may still make; else /dev/urandom. On Windows it is the
 * function advapi32 has under the name SystemFunction036 (RtlGenRandom). */
#ifdef _WIN32
BOOLEAN NTAPI SystemFunction036(PVOID buffer, ULONG length);
#endif
static Value omg_builtin_random_bytes(Value n) {
    if (n.tag != OMG_INT) omg_panic("TypeError", "random_bytes() expects (count: int)");
    if (n.v.i < 0 || n.v.i > 1048576) omg_panic("ValueError", "random_bytes: the count must be between 0 and 1048576");
    size_t want = (size_t)n.v.i;
    unsigned char *buf = (unsigned char *)malloc(want + 1);
    if (!buf) omg_panic("RuntimeError", "random_bytes: out of memory");
    int ok = 1;
#ifdef _WIN32
    if (want > 0 && !SystemFunction036(buf, (ULONG)want)) ok = 0;
#else
    size_t got = 0;
#if defined(__linux__) && defined(__NR_getrandom)
    while (got < want) {
        long r = syscall(__NR_getrandom, buf + got, want - got, 0);
        if (r < 0 && errno != EINTR) break;
        if (r > 0) got += (size_t)r;
    }
#elif defined(__APPLE__)
    while (got < want) {
        size_t piece = want - got > 256 ? 256 : want - got;
        if (getentropy(buf + got, piece) != 0) break;
        got += piece;
    }
#endif
    if (got < want) {
        FILE *f = fopen("/dev/urandom", "rb");
        if (!f || fread(buf, 1, want, f) != want) ok = 0;
        if (f) fclose(f);
    }
#endif
    if (!ok) {
        free(buf);
        omg_panic("SystemError", "random_bytes: the system gave no random bytes");
    }
    Value out = omg_bytes_from(buf, want);
    free(buf);
    return out;
}

/* system_authorities(): the certificates that the system trusts for servers of
 * TLS, and those that it refuses, as {trusted, refused}. std/tls asks. The
 * libraries are loaded when somebody does, and their headers are not needed. */
#ifdef _WIN32
typedef struct { DWORD encoding; BYTE *data; DWORD size; void *info; void *store; } OmgWinCert;
typedef struct { DWORD count; char **uses; } OmgWinUses;
typedef const OmgWinCert *(WINAPI *OmgCertNext)(void *, const OmgWinCert *);
typedef void *(WINAPI *OmgCertOpen)(const char *, DWORD, void *, DWORD, const void *);
typedef BOOL (WINAPI *OmgCertClose)(void *, DWORD);
typedef BOOL (WINAPI *OmgCertProperty)(const OmgWinCert *, DWORD, void *, DWORD *);
typedef BOOL (WINAPI *OmgCertUsage)(const OmgWinCert *, DWORD, OmgWinUses *, DWORD *);

/* Whether the certificate may be what servers of TLS are believed for, without
 * a condition. An error is a no. */
static int omg_win_for_servers(HMODULE lib, const OmgWinCert *cert) {
    OmgCertProperty property = (OmgCertProperty)(void *)GetProcAddress(lib, "CertGetCertificateContextProperty");
    OmgCertUsage usage = (OmgCertUsage)(void *)GetProcAddress(lib, "CertGetEnhancedKeyUsage");
    /* Microsoft believes in it only for certificates from before some day:
     * CERT_DISALLOWED_FILETIME_PROP_ID and CERT_NOT_BEFORE_FILETIME_PROP_ID. */
    DWORD size = 0;
    if (property(cert, 104, NULL, &size)) return 0;
    size = 0;
    if (property(cert, 126, NULL, &size)) return 0;
    /* What it may be used for, by itself and by what the administrator has set. */
    size = 0;
    if (!usage(cert, 0, NULL, &size)) return 0;
    size += sizeof(OmgWinUses);
    OmgWinUses *uses = (OmgWinUses *)calloc(1, size);
    if (!uses) { fprintf(stderr, "out of memory\n"); exit(1); }
    int yes = 0;
    if (usage(cert, 0, uses, &size)) {
        /* None is written down: for everything (CRYPT_E_NOT_FOUND) or for nothing (0). */
        if (uses->count == 0) yes = GetLastError() == 0x80092004;
        for (DWORD i = 0; i < uses->count; i++) {
            if (strcmp(uses->uses[i], "1.3.6.1.5.5.7.3.1") == 0 || strcmp(uses->uses[i], "2.5.29.37.0") == 0) yes = 1;
        }
    }
    free(uses);
    return yes;
}

/* Put the certificates of one store into `list`. What the user sees in a store of
 * theirs has those of the computer, of its group policy and of the company in it. */
static void omg_win_certificates(HMODULE lib, const wchar_t *name, OmgList *list, int for_servers) {
    /* CERT_STORE_PROV_SYSTEM_W; the store of the user, to read. One of a user who has none yet
     * shows those of the computer, so CERT_STORE_OPEN_EXISTING_FLAG would be wrong. */
    OmgCertOpen open = (OmgCertOpen)(void *)GetProcAddress(lib, "CertOpenStore");
    OmgCertNext next = (OmgCertNext)(void *)GetProcAddress(lib, "CertEnumCertificatesInStore");
    OmgCertClose shut = (OmgCertClose)(void *)GetProcAddress(lib, "CertCloseStore");
    void *store = open((const char *)10, 0, NULL, 0x10000 | 0x8000, name);
    if (!store) omg_fail_win("SystemError", GetLastError(), "system_authorities");
    const OmgWinCert *cert = NULL;
    while ((cert = next(store, cert)) != NULL) {        /* which frees the one before */
        if (!for_servers || omg_win_for_servers(lib, cert)) omg_list_push(list, omg_bytes_from(cert->data, cert->size));
    }
    shut(store, 0);
}

static void omg_authorities(OmgList *trusted, OmgList *refused) {
    HMODULE lib = LoadLibraryExW(L"crypt32.dll", NULL, 0x800);        /* from the folder of the system */
    if (!lib) omg_fail_win("SystemError", GetLastError(), "system_authorities");
    omg_win_certificates(lib, L"ROOT", trusted, 1);
    omg_win_certificates(lib, L"Disallowed", refused, 0);
    FreeLibrary(lib);
}
#elif defined(__APPLE__)
/* What the person and the administrator have set for certificates. A setting is a
 * dict of the system (CFDictionary). */
typedef const void *OmgCF;
#define OMG_CF(result, name, takes) ((result (*) takes)dlsym(RTLD_DEFAULT, #name))
enum { OMG_CERT_SAYS_NOTHING, OMG_CERT_TRUSTED, OMG_CERT_REFUSED };

static void omg_cf_release(OmgCF what) { if (what) OMG_CF(void, CFRelease, (OmgCF))(what); }
static int omg_cf_equal(OmgCF a, OmgCF b) { return OMG_CF(unsigned char, CFEqual, (OmgCF, OmgCF))(a, b) != 0; }

/* What a CFDictionary has for a key, or NULL. */
static OmgCF omg_cf_field(OmgCF dict, const char *name) {
    OmgCF key = OMG_CF(OmgCF, CFStringCreateWithCString, (OmgCF, const char *, uint32_t))(NULL, name, 0x08000100);     /* UTF-8 */
    OmgCF value = OMG_CF(OmgCF, CFDictionaryGetValue, (OmgCF, OmgCF))(dict, key);
    omg_cf_release(key);
    return value;
}

static int omg_mac_setting_says(OmgCF setting, int own) {
    /* For one program or one name of a server only: that is no answer for all. */
    if (omg_cf_field(setting, "kSecTrustSettingsApplication")) return OMG_CERT_SAYS_NOTHING;
    if (omg_cf_field(setting, "kSecTrustSettingsPolicyString")) return OMG_CERT_SAYS_NOTHING;
    OmgCF policy = omg_cf_field(setting, "kSecTrustSettingsPolicy");
    if (policy) {
        OmgCF about = OMG_CF(OmgCF, SecPolicyCopyProperties, (OmgCF))(policy);
        if (!about) return OMG_CERT_SAYS_NOTHING;
        OmgCF oid = OMG_CF(OmgCF, CFDictionaryGetValue, (OmgCF, OmgCF))(about, *(OmgCF *)dlsym(RTLD_DEFAULT, "kSecPolicyOid"));
        int same = oid && omg_cf_equal(oid, *(OmgCF *)dlsym(RTLD_DEFAULT, "kSecPolicyAppleSSL"));
        omg_cf_release(about);
        if (!same) return OMG_CERT_SAYS_NOTHING;
    }
    int32_t result = 1;                                 /* what it means when it is not there */
    OmgCF number = omg_cf_field(setting, "kSecTrustSettingsResult");
    if (number) {
        result = 0;
        OMG_CF(unsigned char, CFNumberGetValue, (OmgCF, long, void *))(number, 3, &result);      /* kCFNumberSInt32Type */
    }
    if (result == 3) return OMG_CERT_REFUSED;
    if (result == 2 || (result == 1 && own)) return OMG_CERT_TRUSTED;      /* as a root; a root */
    return OMG_CERT_SAYS_NOTHING;
}

/* Whether who signed the certificate has the same name as whom it is for. */
static int omg_mac_signs_itself(OmgCF cert) {
    OmgCF by = OMG_CF(OmgCF, SecCertificateCopyNormalizedIssuerSequence, (OmgCF))(cert);
    OmgCF whom = OMG_CF(OmgCF, SecCertificateCopyNormalizedSubjectSequence, (OmgCF))(cert);
    int same = by && whom && omg_cf_equal(by, whom);
    omg_cf_release(by);
    omg_cf_release(whom);
    return same;
}

/* What the settings of a domain say about a certificate, for servers of TLS: the
 * first of them that says anything. */
static int omg_mac_cert_says(OmgCF cert, int32_t domain) {
    OmgCF settings = NULL;
    int32_t r = OMG_CF(int32_t, SecTrustSettingsCopyTrustSettings, (OmgCF, int32_t, OmgCF *))(cert, domain, &settings);
    if (r != 0 || !settings) return OMG_CERT_SAYS_NOTHING;
    int own = omg_mac_signs_itself(cert);
    long n = OMG_CF(long, CFArrayGetCount, (OmgCF))(settings);
    /* No setting at all is "always trust this certificate". */
    int says = n == 0 && own ? OMG_CERT_TRUSTED : OMG_CERT_SAYS_NOTHING;
    for (long i = 0; i < n && says == OMG_CERT_SAYS_NOTHING; i++) {
        says = omg_mac_setting_says(OMG_CF(OmgCF, CFArrayGetValueAtIndex, (OmgCF, long))(settings, i), own);
    }
    omg_cf_release(settings);
    return says;
}

static void omg_authorities(OmgList *trusted, OmgList *refused) {
    if (!dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_NOW | RTLD_GLOBAL)) {
        omg_fail("SystemError", ENOENT, "system_authorities");
    }
    void *pool = OMG_CF(void *, objc_autoreleasePoolPush, (void))();
    int32_t failed = 0;
    for (int32_t domain = 0; domain < 2; domain++) {     /* of the person, then of the administrator */
        OmgCF certs = NULL;
        int32_t r = OMG_CF(int32_t, SecTrustSettingsCopyCertificates, (int32_t, OmgCF *))(domain, &certs);
        if (r != 0 && r != -25263) failed = r;           /* errSecNoTrustSettings: nobody has set anything */
        long n = r == 0 && certs ? OMG_CF(long, CFArrayGetCount, (OmgCF))(certs) : 0;
        for (long i = 0; i < n; i++) {
            OmgCF cert = OMG_CF(OmgCF, CFArrayGetValueAtIndex, (OmgCF, long))(certs, i);
            int says = omg_mac_cert_says(cert, 0);
            /* The person's word goes first, and has been counted. */
            if (domain == 1) says = says != OMG_CERT_SAYS_NOTHING ? OMG_CERT_SAYS_NOTHING : omg_mac_cert_says(cert, 1);
            if (says == OMG_CERT_SAYS_NOTHING) continue;
            OmgCF data = OMG_CF(OmgCF, SecCertificateCopyData, (OmgCF))(cert);
            if (!data) continue;
            omg_list_push(says == OMG_CERT_TRUSTED ? trusted : refused,
                          omg_bytes_from(OMG_CF(const void *, CFDataGetBytePtr, (OmgCF))(data), (size_t)OMG_CF(long, CFDataGetLength, (OmgCF))(data)));
            omg_cf_release(data);
        }
        omg_cf_release(certs);
    }
    OMG_CF(void, objc_autoreleasePoolPop, (void *))(pool);
    if (failed) omg_fail("SystemError", EIO, "system_authorities");
}
#else
static void omg_authorities(OmgList *trusted, OmgList *refused) {
    (void)trusted; (void)refused;
    omg_panic("SystemError.Unsupported", "system_authorities: this system has its list in a file");
}
#endif

static Value omg_builtin_system_authorities(void) {
    Value trusted = omg_list_new(), refused = omg_list_new();
    omg_authorities(trusted.v.l, refused.v.l);
    Value d;
    d.tag = OMG_DICT;
    d.v.d = omg_dict_alloc();
    omg_dict_set(d.v.d, "trusted", trusted);
    omg_dict_set(d.v.d, "refused", refused);
    return d;
}

/* audio_open / audio_write / audio_played / audio_pause / audio_close:
 * sound, like the window, comes from OMG's own runtime, which speaks
 * to the sound server itself. A program built through C has none. */
#ifndef OMG_SDL2_HAL
static Value omg_builtin_audio_open(Value rate, Value channels) {
    (void)rate; (void)channels;
    return omg_builtin_window_unavailable("audio_open");
}
static Value omg_builtin_audio_write(Value a, Value samples, Value from) {
    (void)a; (void)samples; (void)from;
    return omg_builtin_window_unavailable("audio_write");
}
static Value omg_builtin_audio_played(Value a) {
    (void)a;
    return omg_builtin_window_unavailable("audio_played");
}
static Value omg_builtin_audio_pause(Value a, Value on) {
    (void)a; (void)on;
    return omg_builtin_window_unavailable("audio_pause");
}
static Value omg_builtin_audio_close(Value a) {
    (void)a;
    return omg_builtin_window_unavailable("audio_close");
}
#else
#include OMG_SDL2_HAL
#endif

/* omg_wait_many(), but the whole program waits. One that was closed meanwhile (OMG_SOCK_BAD) is
 * ready: whoever uses it finds out. */
static int omg_poll_many(const omg_sock_t *socks, const char *other, const char *want, char *ready, int n, int64_t ms, int signals) {
    int lost = 0, some_ready = 0;
    for (int i = 0; i < n; i++) lost += ready[i] = OMG_SOCK_BAD(socks[i]);
    if (lost) return lost;
    if (ms > 2147483647) ms = 2147483647;
#ifdef _WIN32
    (void)signals;
    WSAPOLLFD *fds = (WSAPOLLFD *)calloc((size_t)n + 1, sizeof(WSAPOLLFD));
    if (!fds) omg_no_memory();
    LONG seen = omg_interrupt_count;
    int others = 0, nap = 1;
    for (int i = 0; i < n; i++) {
        others += other[i];
        fds[i].fd = other[i] ? INVALID_SOCKET : socks[i];   /* which it passes over */
        fds[i].events = want[i] == 1 ? POLLRDNORM : POLLWRNORM;
    }
    int64_t until = ms > 0 ? omg_ticks() + ms : 0;
    for (;;) {
        /* Nothing wakes WSAPoll when the user presses Ctrl-C, so once
         * the program listens for that the wait goes in short steps. */
        int64_t step = ms;
        if (omg_interrupt_armed && (step < 0 || step > 100)) step = 100;
        int got = 0, found = 0;
        if (others > 0) {
            /* WSAPoll takes sockets only, and nothing tells when a pipe
             * has something to read, so the wait goes in short steps. */
            for (int i = 0; i < n; i++) {
                if (!other[i]) continue;
                HANDLE h = (HANDLE)socks[i];
                DWORD kind = want[i] == 1 ? GetFileType(h) : 0;
                if (kind == FILE_TYPE_PIPE) ready[i] = omg_pipe_waiting(socks[i]) != 0;
                else if (kind == FILE_TYPE_CHAR) ready[i] = WaitForSingleObject(h, 0) == WAIT_OBJECT_0;
                else ready[i] = 1;
                found += ready[i];
            }
            if (found > 0) step = 0;
            else if (step < 0 || step > nap) step = nap;
            if (nap < 10) nap++;
        }
        if (n == others) {
            omg_short_sleep((DWORD)(step < 0 ? 3600000 : step));
        } else {
            omg_short_ticks(step);
            got = WSAPoll(fds, (ULONG)n, step < 0 ? -1 : (int)step);
            if (got < 0) {
                int why = WSAGetLastError();
                free(fds);
                WSASetLastError(why);
                return -1;
            }
            if (got > 0) {
                for (int i = 0; i < n; i++) if (!other[i] && fds[i].revents) ready[i] = 1;
                break;
            }
        }
        if (found > 0) break;
        if (omg_interrupt_count != seen) break;
        if (ms >= 0) {
            ms = until - omg_ticks();         /* a nap can take longer than it should */
            if (ms <= 0) break;
        }
    }
    free(fds);
#else
    (void)other;
    struct pollfd some[8], *fds = some;
    if (n > 7) fds = (struct pollfd *)malloc(((size_t)n + 1) * sizeof(struct pollfd));
    if (!fds) omg_no_memory();
    for (int i = 0; i < n; i++) {
        fds[i].fd = socks[i];
        fds[i].events = want[i] == 1 ? POLLIN : POLLOUT;
        fds[i].revents = 0;
    }
    /* A signal that the program counts ends the wait, but in a program with tasks one task
     * looks for that, and the others wait on. */
    fds[n].fd = signals ? omg_sig_pipe[0] : -1;     /* below zero, it is left out */
    fds[n].events = POLLIN;
    fds[n].revents = 0;
    int got = poll(fds, (nfds_t)n + 1, ms < 0 ? -1 : (int)ms), why = errno;
    for (int i = 0; got > 0 && i < n; i++) {
        if (fds[i].revents & (fds[i].events | POLLERR | POLLHUP | POLLNVAL)) ready[i] = 1;
    }
    if (fds != some) free(fds);
    errno = why;
    if (got < 0 && why != EINTR) return -1;
#endif
    for (int i = 0; i < n; i++) some_ready += ready[i];
    return some_ready;
}

/* tcp_poll(reads, writes, timeout_ms): wait until a handle in `reads`
 * has something to take (data, the end of the stream, or for a
 * listener a connection), or one in `writes` has room to send, or the
 * time is up. They can be sockets, pipes, open files and terminals that
 * the program made. A negative timeout waits without limit; 0 only looks.
 * Returns [readable, writable], the handles that are ready in the
 * order given. A socket in trouble counts as ready, so that the read
 * or write that follows finds out. Ends early when the program is
 * interrupted (see interrupted()). */
static Value omg_builtin_tcp_poll(Value reads, Value writes, Value timeout) {
    if (reads.tag != OMG_LIST || writes.tag != OMG_LIST || timeout.tag != OMG_INT) {
        omg_panic("TypeError", "tcp_poll() expects (reads: [int], writes: [int], timeout_ms: int)");
    }
    int nr = (int)reads.v.l->len, nw = (int)writes.v.l->len, n = nr + nw;
    size_t room = (size_t)n + 1;
    /* With the handles themselves: another task can change the lists meanwhile. */
    int64_t *handles = (int64_t *)calloc(room, sizeof(int64_t) + sizeof(omg_sock_t) + 3);
    if (!handles) omg_no_memory();
    omg_sock_t *socks = (omg_sock_t *)(handles + room);
    char *other = (char *)(socks + room);               /* not a socket */
    char *want = other + room, *ready = want + room;
    for (int i = 0; i < n; i++) {
        Value v = i < nr ? reads.v.l->items[i] : writes.v.l->items[i - nr];
        OmgTcpEntry *e = v.tag == OMG_INT ? omg_tcp_get(v.v.i) : NULL;
        want[i] = i < nr ? 1 : 2;
        if (!e && v.tag == OMG_INT && omg_file_get(v.v.i)) {
            handles[i] = v.v.i;
            socks[i] = omg_stream_get(v.v.i, -1, "tcp_poll").fd;
            other[i] = 1;
            continue;
        }
        if (!e) {
            free(handles);
            omg_panic("ValueError", "tcp_poll: invalid tcp handle");
        }
        handles[i] = v.v.i;
        socks[i] = e->fd;
        other[i] = !OMG_IS_SOCK(e->kind);
    }
    fflush(stdout);
    omg_co_owns(handles);
    int got = omg_wait_many(socks, other, want, ready, n, timeout.v.i);
    omg_co_owns(NULL);
    if (got < 0) {
        int why = OMG_SOCK_ERROR();
        free(handles);
        if (got == OMG_STOPPED) omg_co_look();
        omg_fail_sock("NetError", why, "tcp_poll");
    }
    Value readable, writable, out;
    readable.tag = OMG_LIST; readable.v.l = omg_list_alloc(4);
    writable.tag = OMG_LIST; writable.v.l = omg_list_alloc(4);
    for (int i = 0; i < n; i++) if (ready[i]) omg_list_push(i < nr ? readable.v.l : writable.v.l, omg_int(handles[i]));
    free(handles);
    out.tag = OMG_LIST; out.v.l = omg_list_alloc(2);
    omg_list_push(out.v.l, readable);
    omg_list_push(out.v.l, writable);
    return out;
}

/* === Single packets (UDP) ================================================== */

/* The address in a socket address, IPv4 or IPv6, without its port: as
 * tcp_connect takes it. A local one of IPv6 has the number of its network
 * card behind a %. */
static Value omg_address_text(const struct sockaddr *sa) {
    char out[80];
    const struct sockaddr_in6 *six = (const struct sockaddr_in6 *)sa;
    const unsigned char *v4 = (const unsigned char *)&((const struct sockaddr_in *)sa)->sin_addr;
    if (sa->sa_family == AF_INET6) {
        static const unsigned char mapped[12] = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 255, 255 };
        const unsigned char *b = (const unsigned char *)&six->sin6_addr;
        v4 = b + 12;
        if (memcmp(b, mapped, 12) != 0) {
            int at = 0;
            for (int i = 0; i < 8; i++) {
                at += snprintf(out + at, sizeof(out) - (size_t)at, "%s%x", i > 0 ? ":" : "",
                               (unsigned)(b[i * 2] * 256 + b[i * 2 + 1]));
            }
            if (six->sin6_scope_id) snprintf(out + at, sizeof(out) - (size_t)at, "%%%u", (unsigned)six->sin6_scope_id);
            return omg_str(out);
        }
    }
    snprintf(out, sizeof(out), "%d.%d.%d.%d", v4[0], v4[1], v4[2], v4[3]);
    return omg_str(out);
}

/* The address of a group of machines (multicast): 224.0.0.0 to
 * 239.255.255.255, and what begins with ff. */
static int omg_is_group(const struct sockaddr *sa) {
    if (sa->sa_family == AF_INET6) {
        return ((const unsigned char *)&((const struct sockaddr_in6 *)sa)->sin6_addr)[0] == 0xff;
    }
    return sa->sa_family == AF_INET && (*(const unsigned char *)&((const struct sockaddr_in *)sa)->sin_addr & 0xf0) == 0xe0;
}

/* Bind the socket to every address of this machine and enter the group *sa,
 * at the network card that it names (ff02::fb%2) or the usual one. Other
 * programs can be at the same port. With a group that ends at the next
 * router, all packets go out with the largest number of steps, which tells
 * who gets them that they came from no further away; to other groups they go
 * with one step, as the system has it. 0 when that did not work. */
static int omg_join_group(omg_sock_t fd, struct sockaddr *sa, int len) {
    int one = 1, none = 0, most = 255;
    (void)none;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, (const char *)&one, sizeof(one));
#ifdef SO_REUSEPORT
    setsockopt(fd, SOL_SOCKET, SO_REUSEPORT, (const char *)&one, sizeof(one));
#endif
    if (sa->sa_family == AF_INET6) {
        struct sockaddr_in6 *six = (struct sockaddr_in6 *)sa;
        struct ipv6_mreq group;
        group.ipv6mr_multiaddr = six->sin6_addr;
        group.ipv6mr_interface = six->sin6_scope_id;
        memset(&six->sin6_addr, 0, sizeof(six->sin6_addr));
        six->sin6_scope_id = 0;
        setsockopt(fd, IPPROTO_IPV6, IPV6_V6ONLY, (const char *)&one, sizeof(one));
#if defined(__linux__) && defined(IPV6_MULTICAST_ALL)
        setsockopt(fd, IPPROTO_IPV6, IPV6_MULTICAST_ALL, &none, sizeof(none));
#endif
        if ((((const unsigned char *)&group.ipv6mr_multiaddr)[1] & 15) <= 2) {
            setsockopt(fd, IPPROTO_IPV6, IPV6_MULTICAST_HOPS, (const char *)&most, sizeof(most));
            setsockopt(fd, IPPROTO_IPV6, IPV6_UNICAST_HOPS, (const char *)&most, sizeof(most));
        }
        if (group.ipv6mr_interface) {
            setsockopt(fd, IPPROTO_IPV6, IPV6_MULTICAST_IF, (const char *)&group.ipv6mr_interface, sizeof(group.ipv6mr_interface));
        }
        return bind(fd, sa, len) == 0
            && setsockopt(fd, IPPROTO_IPV6, IPV6_JOIN_GROUP, (const char *)&group, sizeof(group)) == 0;
    }
    struct sockaddr_in *four = (struct sockaddr_in *)sa;
    struct ip_mreq group;
    group.imr_multiaddr = four->sin_addr;
    memset(&group.imr_interface, 0, sizeof(group.imr_interface));
    memset(&four->sin_addr, 0, sizeof(four->sin_addr));
#if defined(__linux__) && defined(IP_MULTICAST_ALL)
    setsockopt(fd, IPPROTO_IP, IP_MULTICAST_ALL, &none, sizeof(none));
#endif
    if (memcmp(&group.imr_multiaddr, "\340\0\0", 3) == 0) {
        setsockopt(fd, IPPROTO_IP, IP_MULTICAST_TTL, (const char *)&most, sizeof(most));
        setsockopt(fd, IPPROTO_IP, IP_TTL, (const char *)&most, sizeof(most));
    }
    return bind(fd, sa, len) == 0
        && setsockopt(fd, IPPROTO_IP, IP_ADD_MEMBERSHIP, (const char *)&group, sizeof(group)) == 0;
}

/* udp_open(host, port): a handle that sends and takes packets at a port of
 * this machine, with the port 0 at one that the system chooses. With the
 * address of a group it gets what is sent to that group as well. tcp_local,
 * tcp_poll and tcp_close know it too. With "icmp:" before the address it is
 * for the messages of ping, which have no port. Only Linux has that. */
static Value omg_builtin_udp_open(Value host, Value port) {
    if (host.tag != OMG_STR || port.tag != OMG_INT) {
        omg_panic("TypeError", "udp_open() expects (host: str, port: int)");
    }
    if (port.v.i < 0 || port.v.i > 65535) {
        omg_panicf("ValueError", "udp_open: port %lld out of range 0..65535", (long long)port.v.i);
    }
    int icmp = strncmp(host.v.s->data, "icmp:", 5) == 0;
#ifndef __linux__
    if (icmp) omg_panic("NetError.Unsupported", "udp_open: only Linux has sockets for icmp:");
#endif
    struct addrinfo *res = omg_has_nul(host.v.s) ? NULL
        : omg_resolve_addr(host.v.s->data + (icmp ? 5 : 0), (int)port.v.i, 1);
    if (!res) omg_no_host("udp_open", host.v.s->data);
    struct addrinfo *own = omg_resolved(res, 1);
    if (!own) own = res;
    int protocol = 0;
#ifdef __linux__
    if (icmp) protocol = own->ai_family == AF_INET6 ? IPPROTO_ICMPV6 : IPPROTO_ICMP;
#endif
    omg_sock_t fd = socket(own->ai_family, SOCK_DGRAM, protocol);
    int ok = !OMG_SOCK_BAD(fd);
    if (ok) {
        int only = 0, all = 1;
        omg_no_inherit(fd);
        if (own->ai_family == AF_INET6) {
            setsockopt(fd, IPPROTO_IPV6, IPV6_V6ONLY, (const char *)&only, sizeof(only));
        }
        setsockopt(fd, SOL_SOCKET, SO_BROADCAST, (const char *)&all, sizeof(all));
        /* The largest packet has 65507 bytes. macOS lets nobody send one that
         * is larger than this room, which is 9216 bytes there. */
        int room = 0;
        socklen_t room_len = sizeof(room);
        if (getsockopt(fd, SOL_SOCKET, SO_SNDBUF, (char *)&room, &room_len) == 0 && room < 65536) {
            room = 65536;
            setsockopt(fd, SOL_SOCKET, SO_SNDBUF, (const char *)&room, sizeof(room));
        }
        if (!icmp && omg_is_group(own->ai_addr)) ok = omg_join_group(fd, own->ai_addr, (int)own->ai_addrlen);
        else ok = bind(fd, own->ai_addr, (int)own->ai_addrlen) == 0;
    }
    if (!ok) {
        int why = OMG_BIND_ERROR();
        if (!OMG_SOCK_BAD(fd)) omg_sock_close(fd);
        freeaddrinfo(res);
        omg_fail_sock("NetError", why, "udp_open: cannot bind '%s'", host.v.s->data);
    }
    freeaddrinfo(res);
    return omg_int((int64_t)omg_tcp_alloc(fd, OMG_H_UDP));
}

static OmgTcpEntry *omg_udp_get(Value h, const char *what) {
    OmgTcpEntry *e = omg_tcp_get(h.v.i);
    if (!e) omg_panicf("ValueError", "%s: invalid udp handle", what);
    if (e->kind != OMG_H_UDP) omg_panicf("ValueError", "%s: handle is not from udp_open", what);
    return e;
}

/* udp_send(h, data, host, port): send the bytes of data, a string or a list
 * of bytes, as one packet. How many they were; false when the handle does
 * not wait (tcp_nonblocking) and the system has no room. */
static Value omg_builtin_udp_send(Value h, Value data, Value host, Value port) {
    if (h.tag != OMG_INT || (data.tag != OMG_STR && data.tag != OMG_LIST && data.tag != OMG_BYTES)
        || host.tag != OMG_STR || port.tag != OMG_INT) {
        omg_panic("TypeError", "udp_send() expects (handle: int, data: str | [int], host: str, port: int)");
    }
    if (port.v.i < 0 || port.v.i > 65535) {
        omg_panicf("ValueError", "udp_send: port %lld out of range 0..65535", (long long)port.v.i);
    }
    OmgTcpEntry *e = omg_udp_get(h, "udp_send");
    const char *buf = NULL;
    size_t len = 0;
    char *owned = NULL;
    if (data.tag == OMG_STR) {
        buf = data.v.s->data;
        len = data.v.s->len;
    } else if (data.tag == OMG_BYTES) {
        buf = (const char *)data.v.y->data;
        len = (size_t)data.v.y->len;
    } else {
        len = (size_t)data.v.l->len;
        buf = owned = (char *)malloc(len + 1);
        if (!owned) omg_no_memory();
        for (size_t i = 0; i < len; i++) {
            Value b = data.v.l->items[i];
            if (b.tag != OMG_INT || b.v.i < 0 || b.v.i > 255) {
                free(owned);
                omg_panic("TypeError", "udp_send() expects a list of bytes (0-255)");
            }
            owned[i] = (char)b.v.i;
        }
    }
    struct addrinfo *res = omg_has_nul(host.v.s) ? NULL : omg_resolve_addr(host.v.s->data, (int)port.v.i, 0);
    if (!res) {
        free(owned);
        omg_no_host("udp_send", host.v.s->data);
    }
    struct sockaddr_storage own;
    socklen_t own_len = sizeof(own);
    memset(&own, 0, sizeof(own));
    int why = OMG_ADDRESS_FAMILY;       /* an address of another kind than the handle's */
    if (getsockname(e->fd, (struct sockaddr *)&own, &own_len) != 0) why = OMG_SOCK_ERROR();
    struct sockaddr_in6 six;
    const struct sockaddr *to = NULL;
    socklen_t to_len = 0;
    struct addrinfo *ai = omg_resolved(res, own.ss_family == AF_INET);
    if (ai) {
        to = ai->ai_addr;
        to_len = (socklen_t)ai->ai_addrlen;
    } else if (own.ss_family == AF_INET6) {
        /* An IPv4 address, as a socket for IPv6 writes it: ::ffff:a.b.c.d */
        const struct sockaddr_in *a = (const struct sockaddr_in *)res->ai_addr;
        unsigned char *b = (unsigned char *)&six.sin6_addr;
        memset(&six, 0, sizeof(six));
        six.sin6_family = AF_INET6;
        six.sin6_port = a->sin_port;
        b[10] = b[11] = 255;
        memcpy(b + 12, &a->sin_addr, 4);
        to = (const struct sockaddr *)&six;
        to_len = sizeof(six);
    }
    int64_t sent = -1;
    int full = 0;
    if (to) {
        do {
#ifdef _WIN32
            sent = sendto(e->fd, buf, (int)len, 0, to, to_len);
#else
            sent = (int64_t)sendto(e->fd, buf, len, 0, to, to_len);
#endif
        } while (sent < 0 && OMG_SOCK_EINTR());
        if (sent < 0) {
            full = OMG_SOCK_WOULD_BLOCK();
            why = OMG_SOCK_ERROR();
        }
    }
    freeaddrinfo(res);
    free(owned);
    if (full) return omg_bool(0);
    if (sent < 0) omg_fail_sock("NetError", why, "udp_send: cannot send to '%s'", host.v.s->data);
    return omg_int((int64_t)len);
}

/* udp_set(h, changes): how packets are sent and what is told about them.
 * hops: after so many routers a packet is thrown away; whole: no router may
 * take it apart; errors: what became of packets is kept for udp_error;
 * tell_hops: udp_recv says how many hops a packet had left. A socket for
 * IPv6 has the options of IPv4 as well, for what it sends there. Only Linux
 * has all of them. */
static Value omg_builtin_udp_set(Value h, Value changes) {
    if (h.tag != OMG_INT || changes.tag != OMG_DICT) {
        omg_panic("TypeError", "udp_set() expects (handle: int, changes: dict)");
    }
    OmgTcpEntry *e = omg_udp_get(h, "udp_set");
    static const char *const names[4] = { "hops", "whole", "errors", "tell_hops" };
    int to[4] = { -1, -1, -1, -1 };
    for (int i = 0; i < changes.v.d->used; i++) {
        const OmgDictEntry *entry = &changes.v.d->entries[i];
        int what = 0;
        if (!entry->key) continue;
        while (what < 4 && strcmp(entry->key, names[what]) != 0) what++;
        if (what == 4) omg_panic("ValueError", "udp_set: it changes hops, whole, errors and tell_hops");
        if (entry->val.tag != (what == 0 ? OMG_INT : OMG_BOOL)) {
            omg_panic("TypeError", "udp_set: hops is an int, and the others are true or false");
        }
        if (what == 0 && (entry->val.v.i < 1 || entry->val.v.i > 255)) {
            omg_panic("ValueError", "udp_set: hops is a number from 1 to 255");
        }
        to[what] = what == 0 ? (int)entry->val.v.i : omg_truthy(entry->val);
    }
    struct sockaddr_storage own;
    socklen_t own_len = sizeof(own);
    memset(&own, 0, sizeof(own));
    getsockname(e->fd, (struct sockaddr *)&own, &own_len);
    for (int what = 0; what < 4; what++) {
        int four = -1, six = -1, v = to[what];
        if (v < 0) continue;
        if (what == 0) { four = IP_TTL; six = IPV6_UNICAST_HOPS; }
#if defined(__linux__)
        if (what == 1) { four = IP_MTU_DISCOVER; six = IPV6_MTU_DISCOVER; v = v ? IP_PMTUDISC_DO : IP_PMTUDISC_DONT; }
        if (what == 2) { four = IP_RECVERR; six = IPV6_RECVERR; }
        if (what == 3) { four = IP_RECVTTL; six = IPV6_RECVHOPLIMIT; }
#elif defined(_WIN32)
        if (what == 1) { four = 14; six = 14; }         /* IP_DONTFRAGMENT, IPV6_DONTFRAG */
#elif defined(__APPLE__)
        if (what == 1) { four = 28; six = 62; }         /* IP_DONTFRAG, IPV6_DONTFRAG, which the headers hide */
#elif defined(IP_DONTFRAG) && defined(IPV6_DONTFRAG)
        if (what == 1) { four = IP_DONTFRAG; six = IPV6_DONTFRAG; }
#endif
        if (four < 0) omg_panicf("NetError.Unsupported", "udp_set: cannot change %s on this system", names[what]);
        int r = setsockopt(e->fd, IPPROTO_IP, four, (const char *)&v, sizeof(v));
        if (own.ss_family == AF_INET6) r = setsockopt(e->fd, IPPROTO_IPV6, six, (const char *)&v, sizeof(v));
        if (r != 0) omg_fail_sock("NetError", OMG_SOCK_ERROR(), "udp_set: cannot change %s", names[what]);
        if (what == 2) e->errors = v;
        if (what == 3) e->hops = v;
    }
    return omg_none();
}

#ifdef __linux__
/* struct sock_extended_err of linux/errqueue.h, and behind it the address of
 * who said it. */
typedef struct {
    uint32_t number;
    uint8_t origin, kind, code, pad;
    uint32_t info, data;
    struct sockaddr_in6 from;
} OmgPacketError;

/* Take a packet or an error, and what the system tells about it: up to `size`
 * bytes of the control message of kind `four` for IPv4 or `six` for IPv6 go
 * to `told`. */
static int64_t omg_udp_take(int fd, unsigned char *buf, size_t most, struct sockaddr_storage *from,
                            int flags, int four, int six, void *told, size_t size) {
    union { struct cmsghdr align; char room[304]; } control;
    struct iovec part = { buf, most };
    struct msghdr m;
    int64_t n;
    do {
        memset(&m, 0, sizeof(m));
        memset(&control, 0, sizeof(control));
        m.msg_name = from;
        m.msg_namelen = sizeof(*from);
        m.msg_iov = &part;
        m.msg_iovlen = 1;
        m.msg_control = &control;
        m.msg_controllen = sizeof(control);
        n = (int64_t)recvmsg(fd, &m, flags);
    } while (n < 0 && errno == EINTR);
    memset(told, 0, size);
    if (n < 0) return n;
    for (struct cmsghdr *c = CMSG_FIRSTHDR(&m); c; c = CMSG_NXTHDR(&m, c)) {
        if ((c->cmsg_level == IPPROTO_IP && c->cmsg_type == four) || (c->cmsg_level == IPPROTO_IPV6 && c->cmsg_type == six)) {
            size_t len = c->cmsg_len - CMSG_LEN(0);
            memcpy(told, CMSG_DATA(c), len < size ? len : size);
            break;
        }
    }
    return n;
}
#endif

/* Room for a packet. */
#define OMG_PACKET_MAX 65536                    /* none is larger */
static unsigned char *omg_packet_room(void) {
    static unsigned char *buf = NULL;
    if (!buf) buf = (unsigned char *)malloc(OMG_PACKET_MAX);
    if (!buf) omg_no_memory();
    return buf;
}

/* udp_error(h): what became of a packet that was sent, once `errors` is set
 * with udp_set: the next one as a dict, or none. Only Linux has this. */
static Value omg_builtin_udp_error(Value h) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "udp_error() expects a handle");
    OmgTcpEntry *e = omg_udp_get(h, "udp_error");
#ifdef __linux__
    unsigned char *buf = omg_packet_room();
    struct sockaddr_storage to;
    OmgPacketError told;
    memset(&to, 0, sizeof(to));
    int64_t n = omg_udp_take(e->fd, buf, OMG_PACKET_MAX, &to, MSG_ERRQUEUE | MSG_DONTWAIT, IP_RECVERR, IPV6_RECVERR,
                             &told, sizeof(told));
    if (n < 0) {
        if (errno == EAGAIN || errno == EWOULDBLOCK) return omg_none();
        omg_fail("NetError", errno, "udp_error");
    }
    Value out;
    out.tag = OMG_DICT;
    out.v.d = omg_dict_alloc();
    omg_dict_set(out.v.d, "error", omg_int(told.number));
    omg_dict_set(out.v.d, "kind", omg_int(told.kind));
    omg_dict_set(out.v.d, "code", omg_int(told.code));
    omg_dict_set(out.v.d, "info", omg_int(told.info));
    omg_dict_set(out.v.d, "from", told.origin == 1 || told.from.sin6_family == 0 ? omg_str("")
                                                : omg_address_text((const struct sockaddr *)&told.from));
    omg_dict_set(out.v.d, "host", to.ss_family == 0 ? omg_str("") : omg_address_text((const struct sockaddr *)&to));
    omg_dict_set(out.v.d, "port", omg_int(ntohs(((const struct sockaddr_in *)&to)->sin_port)));
    omg_dict_set(out.v.d, "data", omg_bytes_from(buf, (size_t)n));
    return out;
#else
    (void)e;
    omg_panic("NetError.Unsupported", "udp_error: only Linux has this");
    return omg_none();
#endif
}

/* udp_recv(h, ms): the next packet as [bytes, host, port]; none when none
 * has come after ms milliseconds, or a signal that the program counts has.
 * A negative time waits without limit. Once udp_set has asked for them the
 * hops that the packet had left come fourth, and an error that udp_error has
 * to tell ends the wait. */
static Value omg_builtin_udp_recv(Value h, Value timeout) {
    if (h.tag != OMG_INT || timeout.tag != OMG_INT) {
        omg_panic("TypeError", "udp_recv() expects (handle: int, timeout_ms: int)");
    }
    const size_t most = OMG_PACKET_MAX;
    OmgTcpEntry *e = omg_udp_get(h, "udp_recv");
    unsigned char *buf = omg_packet_room();
    int hops = 0;
    fflush(stdout);
    int64_t ms = timeout.v.i, start = omg_builtin_clock_ms().v.i;
    int64_t left = ms;
    int woken = 0;                              /* by the socket, not by the time */
#ifdef _WIN32
    LONG seen = omg_interrupt_count;
#endif
    for (;;) {
        struct sockaddr_storage from;
        socklen_t from_len = sizeof(from);
        memset(&from, 0, sizeof(from));
        int64_t n;
#ifdef _WIN32
        /* The wait goes in short steps once the program listens for Ctrl-C,
         * which does not wake WSAPoll. */
        int64_t step = left;
        if (omg_interrupt_armed && (step < 0 || step > 100)) step = 100;
        if (step > 2147483647) step = 2147483647;
        int got;
        if (omg_in_task()) {
            char other = 0, want = 1, ready = 0;
            omg_sock_t fd = e->fd;
            omg_no_waiting(e);
            got = omg_wait_many(&fd, &other, &want, &ready, 1, left);
            if (got == OMG_STOPPED) omg_co_look();
            e = omg_udp_get(h, "udp_recv");
        } else {
            WSAPOLLFD one;
            one.fd = e->fd;
            one.events = POLLRDNORM;
            one.revents = 0;
            omg_short_ticks(step);
            got = WSAPoll(&one, 1, step < 0 ? -1 : (int)step);
        }
        if (got != 0) {
            n = recvfrom(e->fd, (char *)buf, (int)most, 0, (struct sockaddr *)&from, &from_len);
            /* Nobody wanted what this socket sent before, or another task has it. */
            if (n < 0 && (WSAGetLastError() == WSAECONNRESET || WSAGetLastError() == WSAEWOULDBLOCK)) got = 0;
        }
        if (got == 0) n = -2;
        else if (n < 0) n = -1;
        if (n == -2 && omg_interrupt_count != seen) return omg_none();
#else
#ifdef __linux__
        if (e->hops) n = omg_udp_take(e->fd, buf, most, &from, MSG_DONTWAIT, IP_TTL, IPV6_HOPLIMIT, &hops, sizeof(hops));
        else
#endif
        do n = (int64_t)recvfrom(e->fd, buf, most, MSG_DONTWAIT, (struct sockaddr *)&from, &from_len);
        while (n < 0 && errno == EINTR);
        if (n < 0 && (errno == EAGAIN || errno == EWOULDBLOCK)) n = -2;
        if (n < 0 && e->errors && (n == -1 || woken)) return omg_none();
        if (n == -2 && left != 0 && omg_in_task()) {
            char other = 0, want = 1, ready = 0;
            omg_sock_t fd = e->fd;
            int got = omg_wait_many(&fd, &other, &want, &ready, 1, left);
            if (got == OMG_STOPPED) omg_co_look();
            e = omg_udp_get(h, "udp_recv");
            if (got < 0) omg_fail("NetError", errno, "udp_recv");
            woken = got > 0;
            if (woken) continue;
        } else if (n == -2 && left != 0) {
            struct pollfd fds[2];
            fds[0].fd = e->fd;
            fds[0].events = POLLIN;
            fds[0].revents = 0;
            fds[1].fd = omg_sig_pipe[0];        /* below zero, it is left out */
            fds[1].events = POLLIN;
            fds[1].revents = 0;
            int got = poll(fds, 2, left < 0 ? -1 : left > 2147483647 ? 2147483647 : (int)left);
            if (got < 0 && errno != EINTR) omg_fail("NetError", errno, "udp_recv");
            woken = got > 0 && fds[0].revents;
            if (woken) continue;
            if (got > 0) return omg_none();
        }
#endif
        if (n == -1) omg_fail_sock("NetError", OMG_SOCK_ERROR(), "udp_recv");
        if (n >= 0) {
            Value out = omg_list_new();
            omg_list_push(out.v.l, omg_bytes_from(buf, (size_t)n));
            omg_list_push(out.v.l, omg_address_text((const struct sockaddr *)&from));
            omg_list_push(out.v.l, omg_int(ntohs(((const struct sockaddr_in *)&from)->sin_port)));
            if (e->hops) omg_list_push(out.v.l, omg_int(hops));
            return out;
        }
        if (ms >= 0) {
            if (left == 0) return omg_none();
            left = ms - (omg_builtin_clock_ms().v.i - start);
            if (left < 0) left = 0;
        }
    }
}

/* dns_lookup(name): the addresses of a machine as strings, the ones of IPv4
 * first, and at most 8 of each kind. */
static Value omg_builtin_dns_lookup(Value name) {
    if (name.tag != OMG_STR) omg_panic("TypeError", "dns_lookup() expects a name");
    fflush(stdout);
    struct addrinfo *res = omg_has_nul(name.v.s) ? NULL : omg_resolve_addr(name.v.s->data, 0, 0);
    if (!res) omg_no_host("dns_lookup", name.v.s->data);
    Value out = omg_list_new();
    for (int v4 = 1; v4 >= 0; v4--) {
        int from = (int)out.v.l->len;
        for (struct addrinfo *p = omg_resolved(res, v4); p && (int)out.v.l->len < from + 8; p = omg_resolved(p->ai_next, v4)) {
            if (p->ai_family != AF_INET && p->ai_family != AF_INET6) continue;
            Value text = omg_address_text(p->ai_addr);
            int there = 0;
            for (int i = 0; i < (int)out.v.l->len; i++) {
                if (strcmp(out.v.l->items[i].v.s->data, text.v.s->data) == 0) there = 1;
            }
            if (there) omg_dec(text);
            else omg_list_push(out.v.l, text);
        }
    }
    freeaddrinfo(res);
    return out;
}

/* === Process control: fork() ============================================= */

/* What happened to a process, with the number that comes with it: its exit
 * code, or a signal. */
typedef enum { OMG_HAS_ENDED, OMG_WAS_KILLED, OMG_HAS_STOPPED, OMG_HAS_CONTINUED } OmgHappened;

#ifndef _WIN32
static OmgHappened omg_happened(int status, int64_t *number) {
    if (WIFCONTINUED(status)) { *number = SIGCONT; return OMG_HAS_CONTINUED; }
    if (WIFSTOPPED(status))   { *number = WSTOPSIG(status); return OMG_HAS_STOPPED; }
    if (WIFSIGNALED(status))  { *number = WTERMSIG(status); return OMG_WAS_KILLED; }
    *number = WEXITSTATUS(status);
    return OMG_HAS_ENDED;
}

/* The copies that fork() made, the oldest first. Nobody has to wait for them, so each time the
 * program makes another one, those that have ended are cleared away, and how the last ones of
 * them ended is kept for process_wait and process_event. (Ignoring SIGCHLD would also lose the
 * exit codes of processes that are waited for.) */
#define OMG_KIDS_KEPT 256
typedef struct { pid_t pid; int over; OmgHappened what; int64_t number; } OmgKid;
static OmgKid *omg_kids = NULL;
static size_t omg_kids_n = 0, omg_kids_cap = 0;

static OmgKid *omg_kid(int64_t pid) {
    for (size_t i = omg_kids_n; i-- > 0;) if (omg_kids[i].pid == pid) return &omg_kids[i];
    return NULL;
}

static void omg_kid_forget(OmgKid *k) {
    if (k) memmove(k, k + 1, (size_t)(omg_kids + --omg_kids_n - k) * sizeof(OmgKid));
}

static void omg_kids_clear(void) {
    int over = 0;
    for (size_t i = omg_kids_n; i-- > 0;) {
        OmgKid *k = &omg_kids[i];
        int status = 255 << 8;              /* when somebody else has seen it */
        if (!k->over && waitpid(k->pid, &status, WNOHANG) != 0) {
            k->over = 1;
            k->what = omg_happened(status, &k->number);
        }
        if (k->over && ++over > OMG_KIDS_KEPT) omg_kid_forget(k);
    }
}
#endif

#ifdef OMG_COROUTINES
static void omg_co_forked(void);
#endif

/* fork() — POSIX fork. Returns 0 in the child and the child's PID in
 * the parent (or panics on failure). */
static Value omg_builtin_fork(void) {
#ifdef _WIN32
    /* Same message as the Rust runtime on Windows. */
    omg_panic("ProcessError.Unsupported", "fork(): not supported on Windows (there is no fork; use subprocess())");
    return omg_none();
#else
    omg_kids_clear();
    if (omg_kids_n == omg_kids_cap) {
        omg_kids_cap = omg_kids_cap * 2 + 16;
        OmgKid *more = (OmgKid *)realloc(omg_kids, omg_kids_cap * sizeof(OmgKid));
        if (!more) omg_no_memory();
        omg_kids = more;
    }
    pid_t pid = fork();
    if (pid < 0) {
        omg_fail("ProcessError", errno, "fork");
    }
    if (pid > 0) {
        OmgKid *k = &omg_kids[omg_kids_n++];
        memset(k, 0, sizeof *k);
        k->pid = pid;
    } else {
        omg_kids_n = 0;
        if (omg_sig_pipe[0] >= 0) {     /* that one tells the parent */
            close(omg_sig_pipe[0]);
            close(omg_sig_pipe[1]);
            omg_sig_pipe[0] = omg_sig_pipe[1] = -1;
            omg_sig_pipe_make();
        }
#ifdef OMG_COROUTINES
        omg_co_forked();
#endif
    }
    return omg_int((int64_t)pid);
#endif
}

/* fork(keep): of its sockets and pipes the copy has only those of the list
 * `keep`; the others are closed there. */
static Value omg_builtin_fork1(Value keep) {
    if (keep.tag != OMG_LIST) omg_panic("TypeError", "fork() expects a list of handles");
    for (size_t i = 0; i < keep.v.l->len; i++) {
        Value h = keep.v.l->items[i];
        if (h.tag != OMG_INT) omg_panic("TypeError", "fork() expects a list of handles");
        if (!omg_tcp_get(h.v.i)) omg_panic("ValueError", "fork: invalid tcp handle");
    }
    Value pid = omg_builtin_fork();
    if (pid.v.i != 0) return pid;
    for (int k = 0; k < omg_tcp_high; k++) {
        if (!omg_tcp_table[k].used) continue;
        int kept = 0;
        for (size_t i = 0; i < keep.v.l->len && !kept; i++) kept = keep.v.l->items[i].v.i == omg_tcp_handle(k);
        if (!kept) omg_builtin_tcp_close(omg_int(omg_tcp_handle(k)));
    }
    return pid;
}

/* === Programs with streams of their own ================================== */

/* Which of the two builtins with these options it is about, in an error. */
static const char *omg_start_name = "process_start";

/* What process_start is told about one stream of the child. */
typedef enum {
    OMG_IO_SHARE,       /* the stream this program has itself */
    OMG_IO_PIPE,
    OMG_IO_NULL,
    OMG_IO_READ, OMG_IO_WRITE, OMG_IO_APPEND,   /* these open a path */
    OMG_IO_HANDLE,      /* another handle of this program */
    OMG_IO_STDOUT       /* for errors: where the output goes */
} OmgIoKind;

#define OMG_NO_FD ((omg_sock_t)-1)

typedef struct {
    OmgIoKind kind;
    const char *path;   /* resolved */
    omg_sock_t fd;      /* OMG_IO_HANDLE */
    omg_sock_t child;   /* the end that the child gets */
    omg_sock_t ours;    /* the end of a pipe that this program keeps */
} OmgIo;

/* Handle OMG_PROC_BASE + 1 + i is entry i: the process on Windows, its
 * id elsewhere. No system has an id that large: the copies of fork() go by theirs. */
#define OMG_MAX_PROCS 1024
#define OMG_PROC_BASE 1099511627776LL
#ifdef _WIN32
typedef HANDLE omg_proc_t;
#else
typedef pid_t omg_proc_t;
#endif
static struct { omg_proc_t p; int used; } omg_proc_table[OMG_MAX_PROCS];

static void omg_io_option(OmgIo *io, int i, const char *name, Value v) {
    if (v.tag == OMG_NONE) return;
    if (v.tag == OMG_INT) {
        io->fd = omg_stream_get(v.v.i, i == 0 ? OMG_H_WRITE : OMG_H_READ, omg_start_name).fd;
        io->kind = OMG_IO_HANDLE;
        return;
    }
    if (v.tag != OMG_STR) omg_panicf("TypeError", "%s: a stream is a string, a handle or none", omg_start_name);
    int whole = !omg_has_nul(v.v.s);
    const char *t = v.v.s->data;
    if (whole && strcmp(t, "pipe") == 0) { io->kind = OMG_IO_PIPE; return; }
    if (whole && strcmp(t, "null") == 0) { io->kind = OMG_IO_NULL; return; }
    if (whole && i == 2 && strcmp(t, "stdout") == 0) { io->kind = OMG_IO_STDOUT; return; }
    /* A sign and a path: "<path", ">path" and ">>path", as in a shell. */
    OmgIoKind kind = OMG_IO_SHARE;
    if (i == 0 && t[0] == '<') { kind = OMG_IO_READ; t++; }
    else if (i > 0 && t[0] == '>' && t[1] == '>') { kind = OMG_IO_APPEND; t += 2; }
    else if (i > 0 && t[0] == '>') { kind = OMG_IO_WRITE; t++; }
    while (*t == ' ') t++;
    if (kind == OMG_IO_SHARE || *t == 0) {
        omg_panicf("ValueError", "%s: %s can be \"pipe\", \"null\", a path after < or >, a handle or none", omg_start_name, name);
    }
    if (!whole) omg_fail("FileError", ENOENT, "%s: cannot open", omg_start_name);
    io->kind = kind;
    io->path = omg_resolve_path(t);
}

/* The option `fds` of process_start: the numbers above 2 and the
 * descriptors that the child gets under them, -1 for one that it is not
 * to have. */
typedef struct { int number, fd; } OmgGiven;

/* What the options of a program made that is about to start. An error in
 * them, or after them, leaves it here for the next one to free. */
static OmgGiven *omg_left_fds = NULL;
static uint32_t *omg_left_groups = NULL;

static void omg_free_options(void) {
    free(omg_left_fds);
    free(omg_left_groups);
    omg_left_fds = NULL;
    omg_left_groups = NULL;
}

static OmgGiven *omg_fds_option(Value v, int *count) {
    OmgDict *d = v.v.d;
    OmgGiven *out = (OmgGiven *)malloc(((size_t)d->used + 1) * sizeof(OmgGiven));
    omg_left_fds = out;
    if (!out) omg_no_memory();
    int n = 0;
    for (int i = 0; i < d->used; i++) {
        OmgDictEntry *e = &d->entries[i];
        if (!e->key) continue;
        int number = e->klen > 0 && e->klen < 5 && strspn(e->key, "0123456789") == e->klen ? atoi(e->key) : 0;
        if (number < 3 || number > 1023) {
            omg_panicf("ValueError", "%s: the names in fds are numbers from 3 to 1023, not %s", omg_start_name, e->key);
        }
        if (e->val.tag != OMG_INT && e->val.tag != OMG_NONE) {
            omg_panicf("TypeError", "%s: the values of fds are handles or none", omg_start_name);
        }
        out[n].number = number;
        OmgTcpEntry *any = e->val.tag == OMG_INT ? omg_tcp_get(e->val.v.i) : NULL;     /* a listener too */
        if (any) out[n].fd = (int)any->fd;
        else out[n].fd = e->val.tag == OMG_INT ? (int)omg_stream_get(e->val.v.i, -1, omg_start_name).fd : -1;
        n++;
    }
    *count = n;
    return out;
}

static void omg_env_check(OmgDict *env) {
    for (int i = 0; i < env->used; i++) {
        OmgDictEntry *e = &env->entries[i];
        if (!e->key) continue;
        if (e->val.tag != OMG_STR && e->val.tag != OMG_NONE) {
            omg_panicf("TypeError", "%s: the values of env are strings or none", omg_start_name);
        }
        if (e->klen == 0 || strlen(e->key) != e->klen || strchr(e->key, '=') ||
            (e->val.tag == OMG_STR && strlen(e->val.v.s->data) != e->val.v.s->len)) {
            omg_panicf("ValueError", "%s: env has a name or a value that cannot be", omg_start_name);
        }
    }
}

/* What went wrong, and with what: the program, the directory or the
 * file of a stream. */
typedef struct { const char *what; const char *name; long code; } OmgStartError;

/* The option `user` of process_start: who the program runs as. */
typedef struct { int set; uint32_t uid, gid; int n; uint32_t *groups; } OmgUser;

/* One of the numbers of a user or a group. The largest that 32 bits hold
 * means "leave it" to the system. */
static uint32_t omg_id_number(Value v) {
    if (v.tag != OMG_INT) omg_panicf("TypeError", "%s: the numbers in user are integers", omg_start_name);
    if (v.v.i < 0 || v.v.i >= 0xFFFFFFFFLL) {
        omg_panicf("ValueError", "%s: there is no user or group %lld", omg_start_name, (long long)v.v.i);
    }
    return (uint32_t)v.v.i;
}

/* Without `groups` the program is in none but gid. */
static void omg_user_option(OmgUser *u, OmgDict *d) {
    int uid = 0, gid = 0;
    OmgList *groups = NULL;
    for (int i = 0; i < d->used; i++) {
        OmgDictEntry *e = &d->entries[i];
        if (!e->key) continue;
        if (strcmp(e->key, "uid") == 0) { u->uid = omg_id_number(e->val); uid = 1; }
        else if (strcmp(e->key, "gid") == 0) { u->gid = omg_id_number(e->val); gid = 1; }
        else if (strcmp(e->key, "groups") == 0) {
            if (e->val.tag != OMG_LIST) omg_panicf("TypeError", "%s: groups in user is a list of integers", omg_start_name);
            groups = e->val.v.l;
        } else {
            omg_panicf("ValueError", "%s: there is nothing like this in user: %s", omg_start_name, e->key);
        }
    }
    if (!uid || !gid) omg_panicf("ValueError", "%s: user needs uid and gid", omg_start_name);
    int n = groups ? groups->len : 0;
    for (int i = 0; i < n; i++) omg_id_number(groups->items[i]);
    omg_left_groups = u->groups = (uint32_t *)malloc(((size_t)n + 1) * sizeof(uint32_t));
    if (!u->groups) omg_no_memory();
    for (int i = 0; i < n; i++) u->groups[i] = omg_id_number(groups->items[i]);
    u->n = n;
    u->set = 1;
}

/* The options that are not about a stream. */
/* `group`: 1 for a process group of its own, 2 for a session of its own
 * with the terminal that its streams are, 3 for one without a terminal. */
typedef struct { const char *dir; OmgDict *env; int group; OmgGiven *fds; int nfds; OmgUser user;
                 int64_t join; int front; uint64_t ignore;
                 int here;      /* this process becomes the program */
                 void *pty;     /* Windows: the OmgPty it starts in, or NULL */ } OmgStartOptions;
#ifdef _WIN32
static HANDLE omg_dup_for_child(HANDLE h) {
    HANDLE out = NULL;
    HANDLE us = GetCurrentProcess();
    if (!DuplicateHandle(us, h, us, &out, 0, TRUE, DUPLICATE_SAME_ACCESS)) return NULL;
    return out;
}

static HANDLE omg_open_for_child(const char *path, OmgIoKind kind) {
    wchar_t *w = omg_os_wide(path);
    DWORD access = kind == OMG_IO_READ ? GENERIC_READ : kind == OMG_IO_APPEND ? FILE_APPEND_DATA : GENERIC_WRITE;
    DWORD how = kind == OMG_IO_READ ? OPEN_EXISTING : kind == OMG_IO_APPEND ? OPEN_ALWAYS : CREATE_ALWAYS;
    HANDLE h = w ? CreateFileW(w, access, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                               NULL, how, FILE_ATTRIBUTE_NORMAL, NULL) : INVALID_HANDLE_VALUE;
    free(w);
    return h;
}

/* Set the variables in `env`; what they were goes to old[i], NULL for
 * one that was not set. With `back` the other way around. */
static void omg_env_swap(OmgDict *env, wchar_t **old, int back) {
    for (int i = 0; i < env->used; i++) {
        OmgDictEntry *e = &env->entries[i];
        if (!e->key) continue;
        wchar_t *name = omg_os_wide(e->key);
        if (!name) continue;
        if (back) {
            SetEnvironmentVariableW(name, old[i]);
            free(old[i]);
        } else {
            DWORD n = GetEnvironmentVariableW(name, NULL, 0);
            if (n > 0) {
                old[i] = (wchar_t *)malloc(sizeof(wchar_t) * (n + 1));
                if (!old[i]) omg_no_memory();
                GetEnvironmentVariableW(name, old[i], n + 1);
            }
            wchar_t *val = e->val.tag == OMG_STR ? omg_os_wide(e->val.v.s->data) : NULL;
            SetEnvironmentVariableW(name, val);
            free(val);
        }
        free(name);
    }
}

static int omg_process_launch(OmgList *l, OmgIo *io, const OmgStartOptions *opt,
                              omg_proc_t *out, int64_t *pid, OmgStartError *err) {
    const char *dir = opt->dir;
    OmgDict *env = opt->env;
    STARTUPINFOW si;
    PROCESS_INFORMATION pi;
    memset(&si, 0, sizeof(si));
    memset(&pi, 0, sizeof(pi));
    if (opt->user.set) {
        err->what = "cannot become the user"; err->name = "of that number"; err->code = ERROR_NOT_SUPPORTED;
        return 0;
    }
    if (opt->join || opt->group == 3 || opt->ignore) {
        err->what = "cannot start in a session or the group of another program, or with signals to ignore:"; err->name = "Windows";
        err->code = ERROR_NOT_SUPPORTED;
        return 0;
    }
    /* Windows starts a program with three streams and no more. */
    for (int i = 0; i < opt->nfds; i++) {
        if (opt->fds[i].fd < 0) continue;
        err->what = "cannot hand on what is in fds"; err->name = NULL; err->code = ERROR_NOT_SUPPORTED;
        return 0;
    }
    si.cb = sizeof(si);
    si.dwFlags = STARTF_USESTDHANDLES;
    int ok = 1;
    for (int i = 0; i < 3 && ok && !opt->pty; i++) {
        static const DWORD std[3] = { STD_INPUT_HANDLE, STD_OUTPUT_HANDLE, STD_ERROR_HANDLE };
        HANDLE h = NULL, rd, wr;
        switch (io[i].kind) {
            case OMG_IO_PIPE:
                if (!CreatePipe(&rd, &wr, NULL, 65536)) break;
                h = i == 0 ? rd : wr;
                io[i].ours = (omg_sock_t)(i == 0 ? wr : rd);
                break;
            case OMG_IO_NULL: h = omg_open_for_child("NUL", i == 0 ? OMG_IO_READ : OMG_IO_WRITE); break;
            case OMG_IO_READ: case OMG_IO_WRITE: case OMG_IO_APPEND:
                h = omg_open_for_child(io[i].path, io[i].kind);
                break;
            case OMG_IO_HANDLE: h = omg_dup_for_child((HANDLE)io[i].fd); break;
            case OMG_IO_STDOUT: h = omg_dup_for_child((HANDLE)io[1].child); break;
            case OMG_IO_SHARE:
                /* A program with no console may have none to share. */
                h = omg_dup_for_child(GetStdHandle(std[i]));
                if (!h) continue;
                break;
        }
        if (!h || h == INVALID_HANDLE_VALUE) {
            err->what = "cannot open"; err->name = io[i].path; err->code = (long)GetLastError();
            ok = 0;
            break;
        }
        SetHandleInformation(h, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT);
        io[i].child = (omg_sock_t)h;
    }
    if (ok) {
        if (io[0].child != OMG_NO_FD) si.hStdInput = (HANDLE)io[0].child;
        if (io[1].child != OMG_NO_FD) si.hStdOutput = (HANDLE)io[1].child;
        if (io[2].child != OMG_NO_FD) si.hStdError = (HANDLE)io[2].child;
        OmgCmdBuf cmd = {NULL, 0, 0};
        for (int i = 0; i < l->len; i++) omg_cmd_arg(&cmd, l->items[i].v.s->data);
        wchar_t *wcmd = omg_os_wide(cmd.p);
        wchar_t *wdir = dir ? omg_os_wide(dir) : NULL;
        free(cmd.p);
        wchar_t **old = env ? (wchar_t **)calloc((size_t)env->used + 1, sizeof(wchar_t *)) : NULL;
        if (env) omg_env_swap(env, old, 0);
        int started = 0;
        if (wcmd && opt->pty) started = omg_pty_start((OmgPty *)opt->pty, wcmd, wdir, &pi);
        else if (wcmd) started = CreateProcessW(NULL, wcmd, NULL, NULL, TRUE,
                                                opt->group ? CREATE_NEW_PROCESS_GROUP : 0, NULL, wdir, &si, &pi);
        if (!started) {
            err->code = (long)GetLastError();
            /* ERROR_DIRECTORY, or what a name gives that cannot be one */
            int there = !wdir || (err->code != ERROR_DIRECTORY && GetFileAttributesW(wdir) != INVALID_FILE_ATTRIBUTES);
            err->what = there ? "cannot start" : "cannot enter";
            err->name = there ? l->items[0].v.s->data : dir;
            ok = 0;
        } else {
            CloseHandle(pi.hThread);
            *out = pi.hProcess;
            *pid = (int64_t)pi.dwProcessId;
        }
        if (env) omg_env_swap(env, old, 1);
        free(old);
        free(wdir);
        free(wcmd);
    }
    if (ok && opt->here) {
        /* Windows cannot put a program in the place of this one. So this one
         * stays, does nothing but wait, and ends as the other does. Ctrl-C is
         * for the other one alone. */
        DWORD code = 1;
        SetConsoleCtrlHandler(NULL, TRUE);
        WaitForSingleObject(pi.hProcess, INFINITE);
        GetExitCodeProcess(pi.hProcess, &code);
        exit((int)code);
    }
    return ok;
}
#else
/* A descriptor that is not one of the first three, which a child gets
 * replaced, and that closes by itself when a program starts. */
static int omg_above(int fd, int top) {
    if (fd < 0) return fd;
    if (fd <= top) {
        int up = fcntl(fd, F_DUPFD, top + 1), e = errno;
        close(fd);
        errno = e;
        fd = up;
    }
    if (fd >= 0) fcntl(fd, F_SETFD, FD_CLOEXEC);
    return fd;
}

static int omg_io_open(const OmgIo *io) {
    int flags = io->kind == OMG_IO_READ ? O_RDONLY
              : O_WRONLY | O_CREAT | (io->kind == OMG_IO_WRITE ? O_TRUNC : O_APPEND);
    return omg_above(open(io->path, flags, 0666), 2);
}

#ifdef __linux__
/* The system's header has them for those that define _GNU_SOURCE. */
extern int setresuid(uid_t, uid_t, uid_t);
extern int setresgid(gid_t, gid_t, gid_t);
#endif

/* From now on this process is another user and cannot go back. The groups
 * come first: afterwards it is not allowed to change them any more. */
static int omg_become(const OmgUser *u) {
    if (setgroups((size_t)u->n, (const gid_t *)u->groups) != 0) return -1;
#ifdef __linux__
    if (setresgid(u->gid, u->gid, u->gid) != 0) return -1;
    return setresuid(u->uid, u->uid, u->uid);
#else
    if (setgid(u->gid) != 0) return -1;
    return setuid(u->uid);
#endif
}

/* Our environment with the changes in `env`, in one piece of memory. setenv() would change it for
 * ourselves. */
static char **omg_env_with(const OmgDict *env) {
    extern char **environ;
    size_t names = 1, bytes = 0, n = 0;
    for (char **e = environ; e && *e; e++) names++;
    for (int i = 0; i < env->used; i++) {
        const OmgDictEntry *e = &env->entries[i];
        if (!e->key || e->val.tag != OMG_STR) continue;
        names++;
        bytes += strlen(e->key) + strlen(e->val.v.s->data) + 2;
    }
    char **out = (char **)malloc(names * sizeof(char *) + bytes);
    if (!out) omg_no_memory();
    char *text = (char *)(out + names);
    for (char **e = environ; e && *e; e++) {
        size_t len = strcspn(*e, "=");
        int changed = 0;
        for (int i = 0; i < env->used && !changed; i++) {
            const char *key = env->entries[i].key;
            changed = key && strncmp(key, *e, len) == 0 && key[len] == 0;
        }
        if (!changed) out[n++] = *e;
    }
    for (int i = 0; i < env->used; i++) {
        const OmgDictEntry *e = &env->entries[i];
        if (!e->key || e->val.tag != OMG_STR) continue;
        out[n++] = text;
        text += sprintf(text, "%s=%s", e->key, e->val.v.s->data) + 1;
    }
    out[n] = NULL;
    return out;
}

/* Wait until the child has become its program, which closes the pipe rd: 0.
 * Or until it has written there why it cannot: 1. Ctrl-Z halts a child that
 * has the terminal but is not the program yet: then nothing would ever
 * come. It has to go on, and the signal is for the program. */
static int omg_start_wait(int rd, void *report, size_t size, pid_t child) {
    int halted = 0, ready;
    for (;;) {
        struct pollfd one = {rd, POLLIN, 0};
        siginfo_t info;
        ready = poll(&one, 1, 10);
        if (ready > 0 || (ready < 0 && errno != EINTR)) break;
        memset(&info, 0, sizeof(info));
        if (waitid(P_PID, (id_t)child, &info, WNOHANG | WSTOPPED | WNOWAIT) == 0 && info.si_pid == child) {
            halted = info.si_status;
            kill(child, SIGCONT);
        }
    }
    ssize_t got;
    do { got = read(rd, report, size); } while (got < 0 && errno == EINTR);
    if (got == (ssize_t)size) return 1;
    if (halted) {
        siginfo_t info;                 /* that it went on is nobody else's business */
        waitid(P_PID, (id_t)child, &info, WNOHANG | WCONTINUED);
        kill(child, halted);
    }
    return 0;
}

/* In the process that is to become the program: do what the options say, and
 * run it. Comes back only when something went wrong, with errno and what it
 * was about in `report`. A child that is `quick` borrows the memory of its parent. */
static void omg_start_program(char **argv, OmgIo *io, const OmgStartOptions *opt, int quick, int *report) {
    const char *dir = opt->dir;
    const OmgUser *user = opt->user.set ? &opt->user : NULL;
    OmgGiven *fds = opt->fds;
    int nfds = opt->nfds;
    report[0] = report[1] = 0;
    omg_sig_release(opt->ignore, opt->group == 2);
    if (quick) omg_quick_over();
    if (user) {
        /* The terminal belongs to who works at it. */
        if (opt->group == 2 && fchown(io[0].child, user->uid, (gid_t)-1) != 0) errno = 0;
        if (omg_become(user) != 0) {
            report[0] = errno;
            report[1] = 2;
            return;
        }
    }
    if (opt->group >= 2) {
        if (setsid() < 0) {
            report[0] = errno;
            report[1] = 7;
            return;
        }
    } else if (opt->group) {
        /* Ctrl-C goes to our group. */
        if (setpgid(0, (pid_t)opt->join) != 0) {
            report[0] = errno;
            report[1] = 6;
            return;
        }
        if (opt->front) (void)omg_terminal_give(0);
    }
    for (int i = 0; i < 3; i++) {
        if (user && io[i].kind >= OMG_IO_READ && io[i].kind <= OMG_IO_APPEND) {
            io[i].child = omg_io_open(&io[i]);
            if (io[i].child < 0) {
                report[0] = errno;
                report[1] = 3 + i;
                return;
            }
        }
        if (io[i].kind == OMG_IO_STDOUT) dup2(1, i);
        else if (io[i].kind != OMG_IO_SHARE) dup2(io[i].child, i);
    }
    if (opt->group == 2) {
        ioctl(0, TIOCSCTTY, 0);     /* its Ctrl-C comes from there */
        omg_pty_keep();
    }
    for (int i = 0; i < nfds; i++) {
        if (fds[i].fd < 0) close(fds[i].number);
        else dup2(fds[i].fd, fds[i].number);
    }
    if (dir && chdir(dir) != 0) {
        report[0] = errno;
        report[1] = 1;
    } else {
        omg_exec(argv);
        report[0] = errno;
    }
}

/* The same in this process, which then is the program and nothing else. If
 * that fails, everything is as it was, but for the user, the group and the
 * session: nobody can go back to those. */
static void omg_start_here(char **argv, OmgIo *io, const OmgStartOptions *opt, int top, int *report) {
    int n = 3 + opt->nfds, raw = omg_raw_on;
    int *kept = (int *)malloc((size_t)n * 2 * sizeof(int));
    static struct sigaction signals[OMG_SIGNALS];
    struct termios settings;
    if (!kept) omg_no_memory();
    for (int i = 0; i < n; i++) {
        int number = i < 3 ? i : opt->fds[i - 3].number;
        kept[2 * i + 1] = fcntl(number, F_GETFD);
        kept[2 * i] = fcntl(number, F_DUPFD_CLOEXEC, top + 1);
    }
    int place = open(".", O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    omg_sig_keep(signals);
    if (raw) {
        tcgetattr(0, &settings);
        omg_raw_leave();
    }
    omg_start_program(argv, io, opt, 0, report);
    if (place >= 0) {
        if (fchdir(place) != 0) errno = 0;
        close(place);
    }
    for (int i = 0; i < n; i++) {
        int number = i < 3 ? i : opt->fds[i - 3].number;
        if (kept[2 * i] < 0) {
            close(number);
        } else {
            dup2(kept[2 * i], number);
            fcntl(number, F_SETFD, kept[2 * i + 1]);
            close(kept[2 * i]);
        }
    }
    free(kept);
    omg_sig_again(signals, opt->ignore);
    if (raw) omg_raw_on = tcsetattr(0, TCSANOW, &settings) == 0;
}

static int omg_process_launch(OmgList *l, OmgIo *io, const OmgStartOptions *opt,
                              omg_proc_t *out, int64_t *pid, OmgStartError *err) {
    const char *dir = opt->dir;
    const OmgUser *user = opt->user.set ? &opt->user : NULL;
    OmgDict *env = opt->env;
    int ends[2];
    for (int i = 0; i < 3; i++) {
        int fd = -1;
        switch (io[i].kind) {
            case OMG_IO_PIPE:
                if (pipe(ends) != 0) break;
                fd = ends[i == 0 ? 0 : 1];
                io[i].ours = ends[i == 0 ? 1 : 0];
                fcntl(io[i].ours, F_SETFD, FD_CLOEXEC);
                break;
            case OMG_IO_NULL:   fd = open("/dev/null", i == 0 ? O_RDONLY : O_WRONLY); break;
            case OMG_IO_READ: case OMG_IO_WRITE: case OMG_IO_APPEND:
                if (user) continue;     /* with the rights of that user, later */
                fd = omg_io_open(&io[i]);
                break;
            case OMG_IO_HANDLE: fd = dup(io[i].fd); break;
            default: continue;
        }
        io[i].child = omg_above(fd, 2);
        if (io[i].child < 0) {
            err->what = "cannot open"; err->name = io[i].path; err->code = errno;
            return 0;
        }
    }
    /* What goes to a number above 2 is moved above all of those numbers
     * first: one handle's own number may be another one's. */
    int top = 2, nfds = opt->nfds;
    OmgGiven *fds = opt->fds;
    for (int i = 0; i < nfds; i++) if (fds[i].number > top) top = fds[i].number;
    for (int i = 0; i < nfds; i++) {
        if (fds[i].fd < 0) continue;
        fds[i].fd = fcntl(fds[i].fd, F_DUPFD_CLOEXEC, top + 1);
        if (fds[i].fd < 0) {
            err->what = "cannot hand on what is in fds"; err->name = NULL; err->code = errno;
            for (int k = 0; k < i; k++) if (fds[k].fd >= 0) close(fds[k].fd);
            return 0;
        }
    }
    char **argv = (char **)malloc(((size_t)l->len + 1) * sizeof(char *));
    if (!argv) omg_no_memory();
    for (int i = 0; i < l->len; i++) argv[i] = (char *)l->items[i].v.s->data;
    argv[l->len] = NULL;
    err->what = "cannot start"; err->name = argv[0];
    /* The child reports what goes wrong through a pipe that closes by
     * itself when the program starts. */
    if (pipe(ends) != 0) { err->code = errno; free(argv); return 0; }
    int rd = omg_above(ends[0], 2), wr = omg_above(ends[1], top);
    int here[2] = {0, 0};
    pid_t child = -1;
    /* One that gets the terminal can be halted before it is the program, and one that becomes
     * another user opens files first: these have a copy of our memory. */
    int quick = !user && opt->group != 2 && !opt->front;
    extern char **environ;
    char **usual = environ, **changed = env ? omg_env_with(env) : NULL;
    if (changed) environ = changed;
    if (opt->here) {
        omg_start_here(argv, io, opt, top, here);
    } else if (quick) {
        omg_quick_begin();
        child = OMG_VFORK();
        if (child != 0) omg_quick_over();
    } else {
        child = fork();
    }
    if (child == 0) {
        int report[2];
        omg_start_program(argv, io, opt, quick, report);
        ssize_t w = write(wr, report, sizeof(report));
        (void)w;
        _exit(127);
    }
    int e = errno;
    environ = usual;
    free(changed);
    close(wr);
    free(argv);
    for (int i = 0; i < nfds; i++) if (fds[i].fd >= 0) close(fds[i].fd);
    int report[2] = {0, 0};
    if (opt->here) {
        report[0] = here[0];
        report[1] = here[1];
    } else if (child < 0) {
        report[0] = e;
    } else {
        if (omg_start_wait(rd, report, sizeof(report), child)) {
            while (waitpid(child, NULL, 0) < 0 && errno == EINTR) {}
            if (opt->front) (void)omg_terminal_give(0);     /* nobody has it now */
        } else {
            report[0] = 0;
        }
    }
    close(rd);
    if (report[0] != 0) {
        err->code = report[0];
        if (report[1] == 1) { err->what = "cannot enter"; err->name = dir; }
        if (report[1] == 2) {
            static char who[16];
            snprintf(who, sizeof(who), "%lu", (unsigned long)user->uid);
            err->what = "cannot become the user"; err->name = who;
        }
        if (report[1] >= 3 && report[1] < 6) { err->what = "cannot open"; err->name = io[report[1] - 3].path; }
        if (report[1] == 6) { err->what = "cannot join the process group of"; }
        if (report[1] == 7) { err->what = "cannot give a session to"; }
        return 0;
    }
    *out = child;
    *pid = (int64_t)child;
    return 1;
}
#endif

#ifndef _WIN32
/* A new terminal: our end of it, which does not make us wait, and the
 * program's. Returns whether there is one; otherwise errno says why. */
static int omg_pty_open(int *master, int *slave) {
    int m, s;
    if (openpty(&m, &s, NULL, NULL, NULL) != 0) return 0;
    fcntl(m, F_SETFL, fcntl(m, F_GETFL, 0) | O_NONBLOCK);
    fcntl(m, F_SETFD, FD_CLOEXEC);
    fcntl(s, F_SETFD, FD_CLOEXEC);
    *master = m;
    *slave = s;
    return 1;
}
#endif

/* The signals in a list of names: bit n - 1 for signal n. */
static uint64_t omg_signal_set(const OmgList *l) {
    uint64_t set = 0;
    for (int i = 0; i < l->len; i++) {
        if (l->items[i].tag != OMG_STR) omg_panicf("TypeError", "%s: ignore is a list of signals or none", omg_start_name);
        int sig = omg_signal_number(l->items[i].v.s, omg_start_name);
#ifdef _WIN32
        if (sig == 9 || sig == 19) sig = 0;
#else
        if (sig == SIGKILL || sig == SIGSTOP) sig = 0;
#endif
        if (sig == 0 || sig > 31) omg_panicf("ValueError", "%s: a signal in ignore cannot be ignored", omg_start_name);
        set |= (uint64_t)1 << (sig - 1);
    }
    return set;
}

/* process_start(argv, options): start a program and go on. Returns a
 * dict: `process` for process_wait and process_stop, `pid`, and under
 * `stdin`, `stdout` and `stderr` our ends of the pipes, or none; for a
 * program in a terminal of its own also `pty`, for the pty_ builtins. */
static Value omg_process_begin(Value v, Value options, int here) {
    if (options.tag != OMG_DICT) omg_panicf("TypeError", "%s() expects (argv: [str], options: dict)", omg_start_name);
    free(omg_argv_of(v, omg_start_name));
    omg_free_options();
    OmgList *l = v.v.l;
    static const char *const names[3] = { "stdin", "stdout", "stderr" };
    OmgIo io[3];
    memset(io, 0, sizeof(io));
    for (int i = 0; i < 3; i++) io[i].child = io[i].ours = OMG_NO_FD;
    OmgStartOptions opt = { NULL, NULL, 0, NULL, 0, { 0, 0, 0, 0, NULL }, 0, 0, 0, 0, NULL };
    int pty = 0, session = 0;
#ifndef _WIN32
    int master = -1, slave = -1;
#endif
    Value rows = omg_int(0), cols = omg_int(0), own_env = omg_none();
    OmgDict *o = options.v.d;
    for (int k = 0; k < o->used; k++) {
        OmgDictEntry *e = &o->entries[k];
        if (!e->key) continue;
        int i = 0;
        while (i < 3 && strcmp(e->key, names[i]) != 0) i++;
        if (i < 3) {
            omg_io_option(&io[i], i, names[i], e->val);
        } else if (strcmp(e->key, "dir") == 0) {
            if (e->val.tag != OMG_STR && e->val.tag != OMG_NONE) omg_panicf("TypeError", "%s: dir is a string or none", omg_start_name);
            if (e->val.tag == OMG_STR) opt.dir = omg_path_of(e->val.v.s);
        } else if (strcmp(e->key, "env") == 0) {
            if (e->val.tag != OMG_DICT && e->val.tag != OMG_NONE) omg_panicf("TypeError", "%s: env is a dict or none", omg_start_name);
            if (e->val.tag == OMG_DICT) { opt.env = e->val.v.d; omg_env_check(opt.env); }
        } else if (strcmp(e->key, "group") == 0) {
            if (e->val.tag != OMG_BOOL && e->val.tag != OMG_INT && e->val.tag != OMG_NONE) {
                omg_panicf("TypeError", "%s: group is a bool, a process group or none", omg_start_name);
            }
            if (e->val.tag == OMG_INT && (e->val.v.i < 1 || e->val.v.i > INT32_MAX)) {
                omg_panicf("ValueError", "%s: there is no such process group", omg_start_name);
            }
            opt.group = e->val.tag != OMG_NONE && omg_truthy(e->val);
            opt.join = e->val.tag == OMG_INT ? e->val.v.i : 0;
        } else if (strcmp(e->key, "foreground") == 0) {
            if (e->val.tag != OMG_BOOL && e->val.tag != OMG_NONE) omg_panicf("TypeError", "%s: foreground is a bool or none", omg_start_name);
            opt.front = e->val.tag == OMG_BOOL && omg_truthy(e->val);
        } else if (strcmp(e->key, "session") == 0) {
            if (e->val.tag != OMG_BOOL && e->val.tag != OMG_NONE) omg_panicf("TypeError", "%s: session is a bool or none", omg_start_name);
            session = e->val.tag == OMG_BOOL && omg_truthy(e->val);
        } else if (strcmp(e->key, "ignore") == 0) {
            if (e->val.tag != OMG_LIST && e->val.tag != OMG_NONE) omg_panicf("TypeError", "%s: ignore is a list of signals or none", omg_start_name);
            opt.ignore = e->val.tag == OMG_LIST ? omg_signal_set(e->val.v.l) : 0;
        } else if (strcmp(e->key, "user") == 0) {
            if (e->val.tag != OMG_DICT && e->val.tag != OMG_NONE) omg_panicf("TypeError", "%s: user is a dict or none", omg_start_name);
            if (e->val.tag == OMG_DICT) omg_user_option(&opt.user, e->val.v.d);
        } else if (strcmp(e->key, "fds") == 0) {
            if (e->val.tag != OMG_DICT && e->val.tag != OMG_NONE) omg_panicf("TypeError", "%s: fds is a dict or none", omg_start_name);
            if (e->val.tag == OMG_DICT) opt.fds = omg_fds_option(e->val, &opt.nfds);
        } else if (strcmp(e->key, "pty") == 0) {
            if (e->val.tag == OMG_LIST && e->val.v.l->len == 2 && e->val.v.l->items[0].tag == OMG_INT &&
                e->val.v.l->items[1].tag == OMG_INT) {
                rows = e->val.v.l->items[0];
                cols = e->val.v.l->items[1];
                pty = 1;
            } else if (e->val.tag == OMG_BOOL || e->val.tag == OMG_NONE) {
                pty = e->val.tag == OMG_BOOL && omg_truthy(e->val);
            } else {
                omg_panicf("TypeError", "%s: pty is a bool, [rows, columns] or none", omg_start_name);
            }
        } else {
            omg_panicf("ValueError", "%s: there is no option %s", omg_start_name, e->key);
        }
    }
    if (session) {
        if (opt.front || opt.join) omg_panicf("ValueError", "%s: with session there is no foreground and no other group", omg_start_name);
        opt.group = 3;
    }
    if (here && (pty || io[0].kind == OMG_IO_PIPE || io[1].kind == OMG_IO_PIPE || io[2].kind == OMG_IO_PIPE)) {
        /* Nobody would be there for our ends of them. */
        omg_panicf("ValueError", "%s: a program that takes the place of this one has no pipes and no terminal of its own", omg_start_name);
    }
    int h = 0;
    while (h < OMG_MAX_PROCS && omg_proc_table[h].used) h++;
    if (h == OMG_MAX_PROCS) omg_panicf("ProcessError.Limit", "%s: too many processes that nobody waited for", omg_start_name);
    opt.here = here;
    if (pty) {
        if (io[0].kind != OMG_IO_SHARE || io[1].kind != OMG_IO_SHARE || io[2].kind != OMG_IO_SHARE) {
            omg_panicf("ValueError", "%s: with pty all three streams are the terminal", omg_start_name);
        }
#ifdef _WIN32
        opt.pty = omg_pty_make();
        if (!opt.pty) {
            omg_fail_win("ProcessError", GetLastError(), "%s: cannot make a terminal", omg_start_name);
        }
        if (rows.v.i > 0 || cols.v.i > 0) omg_pty_size((OmgPty *)opt.pty, rows.v.i, cols.v.i);
#else
        if (!omg_pty_open(&master, &slave)) {
            omg_fail("ProcessError", errno, "%s: cannot make a terminal", omg_start_name);
        }
        if (rows.v.i > 0 || cols.v.i > 0) omg_pty_size(master, rows.v.i, cols.v.i);
        for (int i = 0; i < 3; i++) {
            io[i].kind = OMG_IO_HANDLE;
            io[i].fd = slave;
        }
#endif
        opt.group = 2;
        /* What kind of terminal it is, unless the program that asks for it
         * says so itself. */
        own_env.tag = OMG_DICT;
        own_env.v.d = omg_dict_alloc();
        omg_dict_set(own_env.v.d, "TERM", omg_str("xterm-256color"));
        for (int i = 0; opt.env && i < opt.env->used; i++) {
            OmgDictEntry *e = &opt.env->entries[i];
            if (!e->key) continue;
            omg_inc(e->val);
            omg_dict_set(own_env.v.d, e->key, e->val);
        }
        opt.env = own_env.v.d;
    }
    if (opt.front && !opt.group) opt.group = 1;
    fflush(stdout);
    fflush(stderr);
    omg_proc_t p = 0;
    int64_t pid = 0;
    OmgStartError err = { "", "", 0 };
    int ok = omg_process_launch(l, io, &opt, &p, &pid, &err);
    omg_free_options();
#ifdef _WIN32
    if (pty && !ok) omg_pty_drop((OmgPty *)opt.pty);
#else
    if (pty) {
        close(slave);
        if (!ok) close(master);
    }
#endif
    omg_dec(own_env);
    for (int i = 0; i < 3; i++) {
        if (io[i].child != OMG_NO_FD) omg_pipe_close(io[i].child);
        if (!ok && io[i].ours != OMG_NO_FD) omg_pipe_close(io[i].ours);
    }
    if (!ok) {
        /* What is wrong with a folder or a file that the options name is a FileError,
         * so that it is not taken for the program itself. */
        const char *group = strcmp(err.what, "cannot enter") == 0 || (strcmp(err.what, "cannot open") == 0 && err.name)
                                ? "FileError" : "ProcessError";
#ifdef _WIN32
        /* For a folder that is not there it says that it is none. */
        if (group[0] == 'F' && err.code == 267 && !omg_os_exists(OMG_HERE, err.name)) err.code = 3;
        omg_fail_win(group, (unsigned long)err.code, "%s: %s '%s'", omg_start_name, err.what, err.name ? err.name : "a pipe");
#else
        if (group[0] == 'F') err.code = omg_path_why(OMG_HERE, err.name, (int)err.code);
        omg_fail(group, (int)err.code, "%s: %s '%s'", omg_start_name, err.what, err.name ? err.name : "a pipe");
#endif
    }
    omg_proc_table[h].p = p;
    omg_proc_table[h].used = 1;
    Value out;
    out.tag = OMG_DICT;
    out.v.d = omg_dict_alloc();
    omg_dict_set(out.v.d, "process", omg_int(OMG_PROC_BASE + h + 1));
    omg_dict_set(out.v.d, "pid", omg_int(pid));
#ifdef _WIN32
    if (pty) omg_dict_set(out.v.d, "pty", omg_pty_handle((OmgPty *)opt.pty));
#else
    if (pty) omg_dict_set(out.v.d, "pty", omg_int((int64_t)omg_tcp_alloc(master, OMG_H_PTY)));
#endif
    for (int i = 0; i < 3; i++) {
        omg_dict_set(out.v.d, names[i], io[i].ours == OMG_NO_FD ? omg_none()
                     : omg_int((int64_t)omg_tcp_alloc(io[i].ours, i == 0 ? OMG_H_WRITE : OMG_H_READ)));
    }
    return out;
}

static Value omg_builtin_process_start(Value argv, Value options) {
    omg_start_name = "process_start";
    return omg_process_begin(argv, options, 0);
}

/* process_exec(argv, options): this program becomes another one, in the same
 * process. Returns only by an error, and then nothing has changed. */
static Value omg_builtin_process_exec(Value argv, Value options) {
    omg_start_name = "process_exec";
    return omg_process_begin(argv, options, 1);
}

/* process_confine(): from now on this program can only use what it has open.
 * Nothing takes that back, and it holds for all threads. src/runtime/x64/linux.omg
 * has the same list. */
#if defined(__linux__) && defined(__NR_seccomp) && defined(PR_SET_NO_NEW_PRIVS) && defined(SECCOMP_FILTER_FLAG_TSYNC)
#if defined(__x86_64__) && !defined(__ILP32__)
#define OMG_CONFINE_ARCH 0xC000003Eu
#elif defined(__aarch64__) && defined(__LP64__) && !defined(__AARCH64EB__)
#define OMG_CONFINE_ARCH 0xC00000B7u
#elif defined(__riscv) && __riscv_xlen == 64
#define OMG_CONFINE_ARCH 0xC00000F3u
#endif
#endif

#ifdef OMG_CONFINE_ARCH
#define OMG_YES BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW)
#define OMG_NO BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EPERM)
#define OMG_IS(N, YES, NO) BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, (N), (YES), (NO))
#define OMG_LOAD(AT) BPF_STMT(BPF_LD | BPF_W | BPF_ABS, (AT))
#define OMG_CALL(N) OMG_IS(N, 0, 1), OMG_YES
/* The lower half of an argument, and the upper one. */
#define OMG_ARG(I) (offsetof(struct seccomp_data, args) + 8 * (I))
static int omg_confine(void) {
    static struct sock_filter code[] = {
        /* Numbers mean other calls for another kind of processor (int 0x80). */
        OMG_LOAD(offsetof(struct seccomp_data, arch)), OMG_IS(OMG_CONFINE_ARCH, 1, 0), OMG_NO,
        OMG_LOAD(offsetof(struct seccomp_data, nr)),
        /* What is open */
        OMG_CALL(__NR_read), OMG_CALL(__NR_write), OMG_CALL(__NR_pread64), OMG_CALL(__NR_pwrite64),
        OMG_CALL(__NR_readv), OMG_CALL(__NR_writev), OMG_CALL(__NR_close), OMG_CALL(__NR_fstat),
        OMG_CALL(__NR_lseek), OMG_CALL(__NR_fsync), OMG_CALL(__NR_ftruncate), OMG_CALL(__NR_ppoll),
        OMG_CALL(__NR_recvfrom), OMG_CALL(__NR_shutdown),
#ifdef __NR_poll
        OMG_CALL(__NR_poll),
#endif
        /* Memory: mmap and mprotect are below */
        OMG_CALL(__NR_munmap), OMG_CALL(__NR_brk), OMG_CALL(__NR_mremap), OMG_CALL(__NR_madvise),
        /* Time and chance */
        OMG_CALL(__NR_nanosleep), OMG_CALL(__NR_gettimeofday), OMG_CALL(__NR_clock_gettime),
        OMG_CALL(__NR_clock_getres), OMG_CALL(__NR_clock_nanosleep), OMG_CALL(__NR_restart_syscall),
        OMG_CALL(__NR_getrandom),
        /* This program, and those that it started before */
        OMG_CALL(__NR_rt_sigaction), OMG_CALL(__NR_rt_sigprocmask), OMG_CALL(__NR_rt_sigreturn),
        OMG_CALL(__NR_rt_sigtimedwait), OMG_CALL(__NR_sigaltstack), OMG_CALL(__NR_sched_yield),
        OMG_CALL(__NR_futex), OMG_CALL(__NR_getpid), OMG_CALL(__NR_gettid), OMG_CALL(__NR_umask),
        OMG_CALL(__NR_getuid), OMG_CALL(__NR_getgid), OMG_CALL(__NR_geteuid), OMG_CALL(__NR_getegid),
        OMG_CALL(__NR_getgroups), OMG_CALL(__NR_wait4), OMG_CALL(__NR_waitid), OMG_CALL(__NR_exit),
        OMG_CALL(__NR_exit_group),
        /* Memory, but none that can be run */
        OMG_IS(__NR_mmap, 1, 0), OMG_IS(__NR_mprotect, 0, 4), OMG_LOAD(OMG_ARG(2)),
        BPF_JUMP(BPF_JMP | BPF_JSET | BPF_K, PROT_EXEC, 1, 0), OMG_YES, OMG_NO,
        /* fcntl only to wait or not to wait */
        OMG_IS(__NR_fcntl, 0, 5), OMG_LOAD(OMG_ARG(1)), OMG_IS(F_GETFL, 1, 0), OMG_IS(F_SETFL, 0, 1), OMG_YES, OMG_NO,
        /* sendto to whom the socket is connected with, not to an address */
        OMG_IS(__NR_sendto, 0, 5), OMG_LOAD(OMG_ARG(4)), OMG_IS(0, 0, 3), OMG_LOAD(OMG_ARG(4) + 4), OMG_IS(0, 0, 1),
        OMG_YES, OMG_NO
    };
    struct sock_fprog whole = { (unsigned short)(sizeof(code) / sizeof(code[0])), code };
    if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) != 0) return errno;
    /* Nobody but root looks into it with a debugger, and it leaves no core file. */
    int before = prctl(PR_GET_DUMPABLE, 0, 0, 0, 0);
    prctl(PR_SET_DUMPABLE, 0, 0, 0, 0);
    long r = syscall(__NR_seccomp, SECCOMP_SET_MODE_FILTER, SECCOMP_FILTER_FLAG_TSYNC, &whole);
    if (r == 0) return 0;
    int why = r < 0 ? errno : EINVAL;    /* or the number of a thread that cannot have it */
    prctl(PR_SET_DUMPABLE, before, 0, 0, 0);
    return why;
}
#elif defined(__APPLE__)
/* From sandbox.h, which calls them old. It does not keep the program from making
 * memory that can be run. */
int sandbox_init(const char *profile, uint64_t flags, char **errorbuf);
void sandbox_free_error(char *errorbuf);
static int omg_confine(void) {
    char *why = NULL;
    if (sandbox_init("pure-computation", 1, &why) == 0) return 0;
    if (why) sandbox_free_error(why);
    return EPERM;
}
#elif defined(_WIN32)
static int omg_confine(void) { return ERROR_NOT_SUPPORTED; }
#else
static int omg_confine(void) { return ENOSYS; }
#endif

static Value omg_builtin_process_confine(void) {
    fflush(stdout);
#ifndef _WIN32
    /* It could not put the terminal back at its end. */
    if (omg_raw_on) omg_panic("ValueError", "process_confine: the terminal is in raw mode");
#endif
    int why = omg_confine();
#ifdef _WIN32
    if (why) omg_fail_win("ProcessError", why, "process_confine");
#else
    if (why) omg_fail("ProcessError", why, "process_confine");
#endif
    omg_confined = 1;
    return omg_none();
}

/* process_nice(pid): how much a process gives way to others, from -20 (not at
 * all) to 19; 0 is this one, and -g a process group. process_nice(pid, nice)
 * changes it. Gives what it was. */
static Value omg_nice(Value pid, int change, int64_t nice) {
    if (pid.tag != OMG_INT) omg_panic("TypeError", "process_nice() expects (pid: int, nice: int)");
    if (pid.v.i > INT32_MAX || pid.v.i < -INT32_MAX || pid.v.i == -1) {
        omg_panic("ProcessError.NotFound", "process_nice: there is no such process");
    }
#ifdef _WIN32
    (void)change; (void)nice;
    omg_panic("ProcessError.Unsupported", "process_nice: Windows has no such thing");
    return omg_none();
#else
    int which = pid.v.i < 0 ? PRIO_PGRP : PRIO_PROCESS;
    id_t who = (id_t)(pid.v.i < 0 ? -pid.v.i : pid.v.i);
    errno = 0;
    int before = getpriority(which, who);
    if (errno == 0 && change) (void)setpriority(which, who, nice > 19 ? 19 : nice < -20 ? -20 : (int)nice);
    if (errno != 0) omg_fail("ProcessError", errno, "process_nice");
    return omg_int(before);
#endif
}

static Value omg_builtin_process_nice(Value pid) {
    return omg_nice(pid, 0, 0);
}

static Value omg_builtin_process_nice2(Value pid, Value nice) {
    if (nice.tag != OMG_INT) omg_panic("TypeError", "process_nice() expects (pid: int, nice: int)");
    return omg_nice(pid, 1, nice.v.i);
}

/* process_limit(name): how much of something this program and those that it
 * starts may have, [now, most], none where there is no limit.
 * process_limit(name, now, most) changes that. Gives what it was. */
static int omg_limit_number(Value name) {
    static const struct { const char *name; int which; } known[] = {
#ifndef _WIN32
        { "cpu_time", RLIMIT_CPU }, { "file_size", RLIMIT_FSIZE }, { "data", RLIMIT_DATA }, { "stack", RLIMIT_STACK },
        { "core", RLIMIT_CORE }, { "open_files", RLIMIT_NOFILE },
#ifdef RLIMIT_RSS
        { "resident", RLIMIT_RSS },
#endif
#ifdef RLIMIT_NPROC
        { "processes", RLIMIT_NPROC },
#endif
#ifdef RLIMIT_MEMLOCK
        { "locked_memory", RLIMIT_MEMLOCK },
#endif
#ifdef RLIMIT_AS
        { "memory", RLIMIT_AS },
#endif
#ifdef __linux__
        { "locks", 10 }, { "signals", 11 }, { "messages", 12 }, { "nice", 13 }, { "realtime", 14 }, { "realtime_time", 15 },
#endif
#endif
        { NULL, 0 }
    };
    for (int i = 0; known[i].name; i++) if (strcmp(name.v.s->data, known[i].name) == 0) return known[i].which;
    omg_panicf("ValueError", "process_limit: there is no limit called %s", name.v.s->data);
    return -1;
}

static void omg_limit_check(Value v) {
    if (v.tag == OMG_NONE) return;
    if (v.tag != OMG_INT) omg_panic("TypeError", "process_limit() expects (name: str, now: int or none, most: int or none)");
    if (v.v.i < 0) omg_panic("ValueError", "process_limit: a limit is not negative");
}

static Value omg_limit(Value name, const Value *now, const Value *most) {
    if (name.tag != OMG_STR) omg_panic("TypeError", "process_limit() expects (name: str, now: int or none, most: int or none)");
    int which = omg_limit_number(name);
#ifdef _WIN32
    (void)which; (void)now; (void)most;
    return omg_none();
#else
    struct rlimit was, will;
    int failed = getrlimit(which, &was) != 0;
    if (!failed && now) {
        will.rlim_cur = now->tag == OMG_INT ? (rlim_t)now->v.i : RLIM_INFINITY;
        will.rlim_max = most->tag == OMG_INT ? (rlim_t)most->v.i : RLIM_INFINITY;
        failed = setrlimit(which, &will) != 0;
    }
    if (failed) omg_fail("ProcessError", errno, "process_limit");
    Value out = omg_list_new();
    omg_list_push(out.v.l, was.rlim_cur == RLIM_INFINITY || was.rlim_cur > INT64_MAX ? omg_none() : omg_int((int64_t)was.rlim_cur));
    omg_list_push(out.v.l, was.rlim_max == RLIM_INFINITY || was.rlim_max > INT64_MAX ? omg_none() : omg_int((int64_t)was.rlim_max));
    return out;
#endif
}

static Value omg_builtin_process_limit(Value name) {
    return omg_limit(name, NULL, NULL);
}

static Value omg_builtin_process_limit3(Value name, Value now, Value most) {
    omg_limit_check(now);
    omg_limit_check(most);
    if (most.tag == OMG_INT && (now.tag == OMG_NONE || now.v.i > most.v.i)) {
        omg_panic("ValueError", "process_limit: the limit now is above the most");
    }
    return omg_limit(name, &now, &most);
}

static void omg_no_proc(const char *what) {
    omg_panicf("ValueError", "%s: no such process, or its exit code was already given", what);
}

/* The process that such a number stands for: a handle, or what fork() returned. */
static omg_proc_t omg_proc_get(int64_t h, const char *what) {
    int64_t i = h - OMG_PROC_BASE - 1;
    if (i >= 0 && i < OMG_MAX_PROCS && omg_proc_table[i].used) return omg_proc_table[i].p;
#ifndef _WIN32
    if (h > 0 && omg_kid(h)) return (pid_t)h;
#endif
    omg_no_proc(what);
    return 0;
}

static int omg_proc_is(int64_t h, omg_proc_t p) {
#ifndef _WIN32
    if (h <= OMG_PROC_BASE) return omg_kid(h) != NULL;
#endif
    return omg_proc_table[h - OMG_PROC_BASE - 1].used && omg_proc_table[h - OMG_PROC_BASE - 1].p == p;
}

static void omg_proc_over(int64_t h) {
#ifndef _WIN32
    if (h <= OMG_PROC_BASE) { omg_kid_forget(omg_kid(h)); return; }
#endif
    omg_proc_table[h - OMG_PROC_BASE - 1].used = 0;
}

/* Wait until something happened to it, up to so many milliseconds (negative: without limit; 0
 * only looks). With `all` also for a stop and what follows it. 0 when the
 * time is up. A process that is gone also leaves the table. */
static int omg_proc_wait(int64_t h, int64_t left, int all, OmgHappened *what, int64_t *number, const char *who) {
    omg_proc_t p = omg_proc_get(h, who);
    fflush(stdout);
#ifdef _WIN32
    (void)all;
    if (omg_in_task()) {                /* a look now and then, and others go on */
        int64_t end = left > 0 ? omg_ticks() + left : 0;
        for (int nap = 1; WaitForSingleObject(p, 0) == WAIT_TIMEOUT;) {
            if (left == 0) return 0;
            if (left > 0 && nap > left) nap = (int)left;
            if (omg_nap(nap) == OMG_STOPPED) omg_co_look();
            if (!omg_proc_is(h, p)) omg_no_proc(who);
            if (left > 0) left = end - omg_ticks();
            if (left < 0 && end > 0) left = 0;
            if (nap < 8) nap *= 2;
        }
    }
    DWORD r = WaitForSingleObject(p, left < 0 ? INFINITE : left > 0xFFFFFFFE ? 0xFFFFFFFE : (DWORD)left);
    if (r == WAIT_TIMEOUT) return 0;
    DWORD got = 0;
    if (r != WAIT_OBJECT_0 || !GetExitCodeProcess(p, &got)) got = (DWORD)-1;
    *what = OMG_HAS_ENDED;
    *number = (int64_t)(int32_t)got;
    CloseHandle(p);
#else
    int status = 0;
    /* By the clock: a nap can take much longer than it should. */
    int64_t until = left > 0 ? omg_ticks() + left : 0;
    int task = omg_in_task();
    for (int nap = 1;;) {
        OmgKid *k = h <= OMG_PROC_BASE ? omg_kid(h) : NULL;
        if (k && k->over) {             /* it was cleared away, also while this waited */
            *what = k->what;
            *number = k->number;
            omg_kid_forget(k);
            return 1;
        }
        pid_t r = waitpid(p, &status, (left >= 0 || task ? WNOHANG : 0) | (all ? WUNTRACED | WCONTINUED : 0));
        if (r == p) break;
        if (r < 0 && errno != EINTR) {
            int e = errno;
            omg_proc_over(h);
            omg_fail("ProcessError", e, "%s", who);
        }
        if (left < 0 && !task) continue;
        if (left == 0) return 0;
        if (left > 0 && nap > left) nap = (int)left;
        if (omg_nap(nap) == OMG_STOPPED) omg_co_look();
        if (!omg_proc_is(h, p)) omg_no_proc(who);      /* another task was told */
        if (left > 0) {
            left = until - omg_ticks();
            if (left < 0) left = 0;
        }
        if (nap < 8) nap *= 2;
    }
    *what = omg_happened(status, number);
#endif
    if (*what <= OMG_WAS_KILLED) omg_proc_over(h);
    return 1;
}

/* process_wait(p, timeout_ms): the exit code of a process once it has
 * ended, as subprocess gives it, or none when it is still running after
 * that time. A negative timeout waits without limit; 0 only looks. */
static Value omg_builtin_process_wait(Value h, Value timeout) {
    if (h.tag != OMG_INT || timeout.tag != OMG_INT) {
        omg_panic("TypeError", "process_wait() expects (process: int, timeout_ms: int)");
    }
    OmgHappened what;
    int64_t number;
    if (!omg_proc_wait(h.v.i, timeout.v.i, 0, &what, &number, "process_wait")) return omg_none();
    return omg_int(what == OMG_WAS_KILLED ? 128 + number : number);
}

/* process_event(p, timeout_ms): what happened to a process, or none when
 * the time is up. A dict: `what` is "ended", "killed" by a signal, "stopped"
 * by one, or "continued"; `signal` is its name, else none; `code` is what
 * process_wait gives, or none while the process is still there. */
static Value omg_builtin_process_event(Value h, Value timeout) {
    if (h.tag != OMG_INT || timeout.tag != OMG_INT) {
        omg_panic("TypeError", "process_event() expects (process: int, timeout_ms: int)");
    }
    static const char *const names[4] = { "ended", "killed", "stopped", "continued" };
    OmgHappened what;
    int64_t number;
    if (!omg_proc_wait(h.v.i, timeout.v.i, 1, &what, &number, "process_event")) return omg_none();
    Value out;
    out.tag = OMG_DICT;
    out.v.d = omg_dict_alloc();
    omg_dict_set(out.v.d, "what", omg_str(names[what]));
    omg_dict_set(out.v.d, "code", what == OMG_HAS_ENDED ? omg_int(number) : what == OMG_WAS_KILLED ? omg_int(128 + number) : omg_none());
    omg_dict_set(out.v.d, "signal", what == OMG_HAS_ENDED ? omg_none() : omg_signal_name((int)number));
    return out;
}

/* process_stop(p, force): ask a process to end, or with a true `force`
 * end it. It still has to be waited for. On Windows there is no polite
 * way that every program hears, so `force` only chooses the exit code,
 * the one it would have on Linux. */
static Value omg_builtin_process_stop(Value h, Value force) {
    if (h.tag != OMG_INT) omg_panic("TypeError", "process_stop() expects (process: int, force: bool)");
    omg_proc_t p = omg_proc_get(h.v.i, "process_stop");
    int hard = omg_truthy(force);
#ifdef _WIN32
    if (!TerminateProcess(p, hard ? 137 : 143)) {
        /* A process that has ended, or is just ending, says that access is
         * denied. This program started it, so that is all it can mean. */
        DWORD e = GetLastError();
        if (e != ERROR_ACCESS_DENIED) {
            omg_fail_win("ProcessError", e, "process_stop");
        }
    }
#else
    OmgKid *k = h.v.i <= OMG_PROC_BASE ? omg_kid(h.v.i) : NULL;
    if (k && k->over) return omg_none();        /* its id may be another's by now */
    if (kill(p, hard ? SIGKILL : SIGTERM) != 0) {
        omg_fail("ProcessError", errno, "process_stop");
    }
#endif
    return omg_none();
}

/* Send a signal to any process, by its number; -g stands for every process
 * of the group g. The signal 0 only looks. Returns whether there was one. */
static Value omg_send_signal(int64_t n, int sig, const char *who) {
    /* To the system 0 is the caller's own group, and -1 everybody. */
    if (n == 0 || n == -1) omg_panicf("ValueError", "%s: 0 and -1 are no processes", who);
#ifdef _WIN32
    if (sig != 0 && sig != 9 && sig != 15) omg_panicf("ProcessError.Unsupported", "%s: Windows knows only TERM and KILL", who);
    if (n < 0) omg_panicf("ProcessError.Unsupported", "%s: Windows has no process groups that can be ended", who);
    if (n > 0xFFFFFFFFLL) return omg_bool(0);
    HANDLE p = OpenProcess(PROCESS_TERMINATE | SYNCHRONIZE, FALSE, (DWORD)n);
    DWORD e = p ? 0 : GetLastError();
    if (e == ERROR_INVALID_PARAMETER) return omg_bool(0);
    int there = 1;
    if (p) {
        /* One that has ended is still there while somebody holds a handle. */
        if (WaitForSingleObject(p, 0) == WAIT_OBJECT_0) there = 0;
        else if (sig != 0 && !TerminateProcess(p, 128 + (UINT)sig)) {
            /* It could be opened for this, so access denied means that it is just ending. */
            e = GetLastError();
            if (e == ERROR_ACCESS_DENIED) e = 0;
        }
        CloseHandle(p);
    }
    if (e) omg_fail_win("ProcessError", e, "%s", who);
    return omg_bool(there);
#else
    if (n > INT32_MAX || n < -INT32_MAX) return omg_bool(0);
    if (kill((pid_t)n, sig) != 0) {
        if (errno == ESRCH) return omg_bool(0);
        omg_fail("ProcessError", errno, "%s", who);
    }
    return omg_bool(1);
#endif
}

/* process_kill(pid, force): what process_stop does, to any process. */
static Value omg_builtin_process_kill(Value pid, Value force) {
    if (pid.tag != OMG_INT) omg_panic("TypeError", "process_kill() expects (pid: int, force: bool)");
    return omg_send_signal(pid.v.i, omg_truthy(force) ? 9 : 15, "process_kill");
}

/* process_signal(pid, name): any signal. */
static Value omg_builtin_process_signal(Value pid, Value name) {
    if (pid.tag != OMG_INT || name.tag != OMG_STR) {
        omg_panic("TypeError", "process_signal() expects (pid: int, signal: str)");
    }
    return omg_send_signal(pid.v.i, omg_signal_number(name.v.s, "process_signal"), "process_signal");
}

/* === Native C FFI ========================================================= */

typedef enum {
    OMG_FFI_VOID = 0,
    OMG_FFI_I8   = 1,
    OMG_FFI_U8   = 2,
    OMG_FFI_I16  = 3,
    OMG_FFI_U16  = 4,
    OMG_FFI_I32  = 5,
    OMG_FFI_U32  = 6,
    OMG_FFI_I64  = 7,
    OMG_FFI_U64  = 8,
    OMG_FFI_PTR  = 9,
    OMG_FFI_STR  = 10,
    OMG_FFI_F32  = 11,
    OMG_FFI_F64  = 12
} omg_ffi_type;

static int omg_ffi_is_space(char c) {
    return c == ' ' || c == '\t' || c == '\r' || c == '\n';
}

static int omg_ffi_parse_type(const char *p, size_t n) {
    while (n > 0 && omg_ffi_is_space(*p)) { p++; n--; }
    while (n > 0 && omg_ffi_is_space(p[n - 1])) { n--; }
    if (n == 2) {
        if (memcmp(p, "i8", 2) == 0) return OMG_FFI_I8;
        if (memcmp(p, "u8", 2) == 0) return OMG_FFI_U8;
        return -1;
    }
    if (n == 3) {
        if (memcmp(p, "i16", 3) == 0) return OMG_FFI_I16;
        if (memcmp(p, "u16", 3) == 0) return OMG_FFI_U16;
        if (memcmp(p, "i32", 3) == 0) return OMG_FFI_I32;
        if (memcmp(p, "u32", 3) == 0) return OMG_FFI_U32;
        if (memcmp(p, "i64", 3) == 0) return OMG_FFI_I64;
        if (memcmp(p, "u64", 3) == 0) return OMG_FFI_U64;
        if (memcmp(p, "f32", 3) == 0) return OMG_FFI_F32;
        if (memcmp(p, "f64", 3) == 0) return OMG_FFI_F64;
        if (memcmp(p, "ptr", 3) == 0) return OMG_FFI_PTR;
        if (memcmp(p, "str", 3) == 0) return OMG_FFI_STR;
        return -1;
    }
    if (n == 4 && memcmp(p, "void", 4) == 0) return OMG_FFI_VOID;
    return -1;
}

static void omg_ffi_free_tmps(char *tmps[6]) {
    for (int i = 0; i < 6; i++) {
        if (tmps[i]) {
            free(tmps[i]);
            tmps[i] = NULL;
        }
    }
}

static void omg_load(void *with) {
    void **name_and_lib = (void **)with;
#ifdef _WIN32
    name_and_lib[1] = (void *)LoadLibraryW((const wchar_t *)name_and_lib[0]);
#else
    name_and_lib[1] = dlopen((const char *)name_and_lib[0], RTLD_NOW | RTLD_LOCAL);
#endif
}

static Value omg_builtin_ffi_open(Value path) {
    if (path.tag != OMG_STR) {
        omg_panic("TypeError", "ffi_open() expects (path: str)");
    }
    if (path.v.s->len == 0 || omg_has_nul(path.v.s)) {
        omg_panic("ValueError", "ffi_open: path must be a non-empty string without NUL bytes");
    }
#ifdef _WIN32
    wchar_t *w = omg_os_wide(path.v.s->data);
    if (!w) omg_panic("SystemError", "ffi_open: invalid UTF-8 path");
    void *load[2] = {w, NULL};
    omg_on_first(omg_load, load);
    HMODULE h = (HMODULE)load[1];
    DWORD err = h ? 0 : GetLastError();
    free(w);
    if (!h) {
        /* Not NotFound: a library that this one needs may be what is missing. */
        char text[512];
        omg_win_text(err, text, (int)sizeof(text));
        omg_panicf("SystemError", "ffi_open: cannot load '%s': %s (os error %lu)", path.v.s->data, text, err);
    }
    return omg_int((int64_t)(uintptr_t)h);
#else
    void *load[2] = {(void *)path.v.s->data, NULL};
    omg_on_first(omg_load, load);
    void *h = load[1];
    if (!h) {
        const char *e = dlerror();
        omg_panicf("SystemError", "ffi_open: cannot load '%s': %s",
                   path.v.s->data, e ? e : "unknown error");
    }
    return omg_int((int64_t)(uintptr_t)h);
#endif
}

static Value omg_builtin_ffi_sym(Value lib, Value name) {
    if (lib.tag != OMG_INT || name.tag != OMG_STR) {
        omg_panic("TypeError", "ffi_sym() expects (lib: int, name: str)");
    }
    if (lib.v.i == 0) {
        omg_panic("ValueError", "ffi_sym: library handle is null");
    }
    if (name.v.s->len == 0 || omg_has_nul(name.v.s)) {
        omg_panic("ValueError", "ffi_sym: symbol name must be a non-empty string without NUL bytes");
    }
#ifdef _WIN32
    FARPROC fn = GetProcAddress((HMODULE)(uintptr_t)lib.v.i, name.v.s->data);
    if (!fn) {
        omg_panicf("SystemError.NotFound", "ffi_sym: symbol '%s' not found", name.v.s->data);
    }
    return omg_int((int64_t)(uintptr_t)fn);
#else
    dlerror();
    void *fn = dlsym((void *)(uintptr_t)lib.v.i, name.v.s->data);
    if (!fn) {
        const char *e = dlerror();
        omg_panicf("SystemError.NotFound", "ffi_sym: symbol '%s' not found: %s",
                   name.v.s->data, e ? e : "not found");
    }
    return omg_int((int64_t)(uintptr_t)fn);
#endif
}

static Value omg_builtin_ffi_close(Value lib) {
    if (lib.tag != OMG_INT) {
        omg_panic("TypeError", "ffi_close() expects (lib: int)");
    }
    if (lib.v.i != 0) {
#ifdef _WIN32
        FreeLibrary((HMODULE)(uintptr_t)lib.v.i);
#else
        dlclose((void *)(uintptr_t)lib.v.i);
#endif
    }
    return omg_none();
}

static Value omg_builtin_ffi_alloc(Value size) {
    if (size.tag != OMG_INT) {
        omg_panic("TypeError", "ffi_alloc() expects (size: int)");
    }
    if (size.v.i <= 0 || size.v.i > 268435456LL) {
        omg_panic("ValueError", "ffi_alloc: size must be between 1 and 268435456");
    }
    void *p = calloc(1, (size_t)size.v.i);
    if (!p) {
        omg_panic("SystemError.Limit", "ffi_alloc: allocation failed");
    }
    return omg_int((int64_t)(uintptr_t)p);
}

static Value omg_builtin_ffi_free(Value ptr) {
    if (ptr.tag != OMG_INT) {
        omg_panic("TypeError", "ffi_free() expects (ptr: int)");
    }
    if (ptr.v.i != 0) {
        free((void *)(uintptr_t)ptr.v.i);
    }
    return omg_none();
}

static Value omg_builtin_ffi_read(Value ptr, Value kind, Value offset) {
    if (ptr.tag != OMG_INT || offset.tag != OMG_INT || (kind.tag != OMG_STR && kind.tag != OMG_INT)) {
        omg_panic("TypeError", "ffi_read() expects (ptr: int, kind: str | int, offset: int)");
    }
    if (ptr.v.i == 0) {
        omg_panic("ValueError", "ffi_read: null pointer");
    }
    if (offset.v.i < 0) {
        omg_panic("ValueError", "ffi_read: offset must be non-negative");
    }
    const unsigned char *addr = (const unsigned char *)(uintptr_t)ptr.v.i + (size_t)offset.v.i;
    if (kind.tag == OMG_INT) {
        if (kind.v.i < 0 || kind.v.i > 67108864LL) {
            omg_panic("ValueError", "ffi_read: byte count must be between 0 and 67108864");
        }
        return omg_bytes_from(addr, (size_t)kind.v.i);
    }
    if (omg_has_nul(kind.v.s)) {
        omg_panic("ValueError", "ffi_read: invalid type name");
    }
    const char *k = kind.v.s->data;
    if (strcmp(k, "i8") == 0) { int8_t v; memcpy(&v, addr, 1); return omg_int((int64_t)v); }
    if (strcmp(k, "u8") == 0) { return omg_int((int64_t)addr[0]); }
    if (strcmp(k, "i16") == 0) { int16_t v; memcpy(&v, addr, 2); return omg_int((int64_t)v); }
    if (strcmp(k, "u16") == 0) { uint16_t v; memcpy(&v, addr, 2); return omg_int((int64_t)v); }
    if (strcmp(k, "i32") == 0) { int32_t v; memcpy(&v, addr, 4); return omg_int((int64_t)v); }
    if (strcmp(k, "u32") == 0) { uint32_t v; memcpy(&v, addr, 4); return omg_int((int64_t)v); }
    if (strcmp(k, "i64") == 0 || strcmp(k, "u64") == 0 || strcmp(k, "ptr") == 0) {
        int64_t v; memcpy(&v, addr, 8); return omg_int(v);
    }
    if (strcmp(k, "f32") == 0) { float v; memcpy(&v, addr, 4); return omg_float((double)v); }
    if (strcmp(k, "f64") == 0) { double v; memcpy(&v, addr, 8); return omg_float(v); }
    if (strcmp(k, "cstr") == 0) { return omg_str((const char *)addr); }
    omg_panicf("ValueError", "ffi_read: unknown type '%s'", k);
    return omg_none();
}

static Value omg_builtin_ffi_write(Value ptr, Value kind, Value offset, Value val) {
    if (ptr.tag != OMG_INT || kind.tag != OMG_STR || offset.tag != OMG_INT) {
        omg_panic("TypeError", "ffi_write() expects (ptr: int, kind: str, offset: int, value)");
    }
    if (ptr.v.i == 0) {
        omg_panic("ValueError", "ffi_write: null pointer");
    }
    if (offset.v.i < 0) {
        omg_panic("ValueError", "ffi_write: offset must be non-negative");
    }
    if (omg_has_nul(kind.v.s)) {
        omg_panic("ValueError", "ffi_write: invalid type name");
    }
    unsigned char *addr = (unsigned char *)(uintptr_t)ptr.v.i + (size_t)offset.v.i;
    const char *k = kind.v.s->data;
    if (strcmp(k, "i8") == 0 || strcmp(k, "u8") == 0) {
        if (val.tag != OMG_INT) omg_panic("TypeError", "ffi_write: expected int for i8/u8");
        uint8_t v = (uint8_t)val.v.i;
        memcpy(addr, &v, 1);
    } else if (strcmp(k, "i16") == 0 || strcmp(k, "u16") == 0) {
        if (val.tag != OMG_INT) omg_panic("TypeError", "ffi_write: expected int for i16/u16");
        uint16_t v = (uint16_t)val.v.i;
        memcpy(addr, &v, 2);
    } else if (strcmp(k, "i32") == 0 || strcmp(k, "u32") == 0) {
        if (val.tag != OMG_INT) omg_panic("TypeError", "ffi_write: expected int for i32/u32");
        uint32_t v = (uint32_t)val.v.i;
        memcpy(addr, &v, 4);
    } else if (strcmp(k, "i64") == 0 || strcmp(k, "u64") == 0) {
        if (val.tag != OMG_INT) omg_panic("TypeError", "ffi_write: expected int for i64/u64");
        int64_t v = val.v.i;
        memcpy(addr, &v, 8);
    } else if (strcmp(k, "ptr") == 0) {
        int64_t v = 0;
        if (val.tag == OMG_INT) v = val.v.i;
        else if (val.tag != OMG_NONE) omg_panic("TypeError", "ffi_write: expected int or none for ptr");
        memcpy(addr, &v, 8);
    } else if (strcmp(k, "f32") == 0) {
        float v = 0.0f;
        if (val.tag == OMG_FLOAT) v = (float)val.v.f;
        else if (val.tag == OMG_INT) v = (float)val.v.i;
        else omg_panic("TypeError", "ffi_write: expected float or int for f32");
        memcpy(addr, &v, 4);
    } else if (strcmp(k, "f64") == 0) {
        double v = 0.0;
        if (val.tag == OMG_FLOAT) v = val.v.f;
        else if (val.tag == OMG_INT) v = (double)val.v.i;
        else omg_panic("TypeError", "ffi_write: expected float or int for f64");
        memcpy(addr, &v, 8);
    } else if (strcmp(k, "cstr") == 0) {
        if (val.tag != OMG_STR) omg_panic("TypeError", "ffi_write: expected str for cstr");
        if (omg_has_nul(val.v.s)) omg_panic("ValueError", "ffi_write: cstr cannot contain NUL bytes");
        if (val.v.s->len > 0) memcpy(addr, val.v.s->data, val.v.s->len);
        addr[val.v.s->len] = '\0';
    } else if (strcmp(k, "bytes") == 0) {
        if (val.tag != OMG_BYTES) omg_panic("TypeError", "ffi_write: expected byte list for bytes");
        if (val.v.y->len > 0) memcpy(addr, val.v.y->data, (size_t)val.v.y->len);
    } else {
        omg_panicf("ValueError", "ffi_write: unknown type '%s'", k);
    }
    return omg_none();
}

#if defined(_WIN32) && defined(__x86_64__)
#define OMG_FFI_WIN_DISP(RET_TY, T0, T1, T2, T3, V0, V1, V2, V3) \
    ((RET_TY (*)(T0, T1, T2, T3, int64_t, int64_t))(uintptr_t)fn_addr)(V0, V1, V2, V3, a[4], a[5])
#define OMG_FFI_WIN_SWITCH(RET_TY, OUT_VAR) \
    switch (win_fmask) { \
        case  0: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, int64_t, int64_t, int64_t, int64_t, a[0], a[1], a[2], a[3]); break; \
        case  1: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, double,  int64_t, int64_t, int64_t, f[0], a[1], a[2], a[3]); break; \
        case  2: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, int64_t, double,  int64_t, int64_t, a[0], f[1], a[2], a[3]); break; \
        case  3: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, double,  double,  int64_t, int64_t, f[0], f[1], a[2], a[3]); break; \
        case  4: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, int64_t, int64_t, double,  int64_t, a[0], a[1], f[2], a[3]); break; \
        case  5: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, double,  int64_t, double,  int64_t, f[0], a[1], f[2], a[3]); break; \
        case  6: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, int64_t, double,  double,  int64_t, a[0], f[1], f[2], a[3]); break; \
        case  7: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, double,  double,  double,  int64_t, f[0], f[1], f[2], a[3]); break; \
        case  8: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, int64_t, int64_t, int64_t, double,  a[0], a[1], a[2], f[3]); break; \
        case  9: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, double,  int64_t, int64_t, double,  f[0], a[1], a[2], f[3]); break; \
        case 10: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, int64_t, double,  int64_t, double,  a[0], f[1], a[2], f[3]); break; \
        case 11: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, double,  double,  int64_t, double,  f[0], f[1], a[2], f[3]); break; \
        case 12: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, int64_t, int64_t, double,  double,  a[0], a[1], f[2], f[3]); break; \
        case 13: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, double,  int64_t, double,  double,  f[0], a[1], f[2], f[3]); break; \
        case 14: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, int64_t, double,  double,  double,  a[0], f[1], f[2], f[3]); break; \
        default: OUT_VAR = OMG_FFI_WIN_DISP(RET_TY, double,  double,  double,  double,  f[0], f[1], f[2], f[3]); break; \
    }
#elif defined(__x86_64__) || defined(__aarch64__)
typedef int64_t (*OmgFfiSysVIntFn)(int64_t, int64_t, int64_t, int64_t, int64_t, int64_t,
                                   double, double, double, double, double, double);
typedef double  (*OmgFfiSysVF64Fn)(int64_t, int64_t, int64_t, int64_t, int64_t, int64_t,
                                   double, double, double, double, double, double);
typedef float   (*OmgFfiSysVF32Fn)(int64_t, int64_t, int64_t, int64_t, int64_t, int64_t,
                                   double, double, double, double, double, double);
#endif

static int omg_ffi_call_depth = 0;
static int omg_ffi_cb_has_err = 0;
static Value omg_ffi_cb_err = OMG_UNSET_INIT;

/* The kind of the error is in front of its text already. */
OMG_NORETURN static void omg_ffi_rethrow_full(Value full) {
    if (full.tag == OMG_STR && full.v.s) omg_throw(full.v.s);
    omg_panic("RuntimeError", "callback error");
}

/* What a call of C takes and gives: the arguments in the order of the call, and those
 * for the two kinds of registers. */
typedef struct {
    uintptr_t fn;
    int ret_ty;
    int win_fmask;              /* Windows: which of the first four are floats */
    int64_t a[6], gp[6];
    double f[6], fp[6];
    int64_t raw;
    double f64;
    float f32;
} OmgFfiCall;

static void omg_ffi_go(void *with) {
    OmgFfiCall *c = (OmgFfiCall *)with;
    uintptr_t fn_addr = c->fn;
#if defined(_WIN32) && defined(__x86_64__)
    const int64_t *a = c->a;
    const double *f = c->f;
    int win_fmask = c->win_fmask;
    if (c->ret_ty == OMG_FFI_F64) {
        OMG_FFI_WIN_SWITCH(double, c->f64)
    } else if (c->ret_ty == OMG_FFI_F32) {
        OMG_FFI_WIN_SWITCH(float, c->f32)
    } else {
        OMG_FFI_WIN_SWITCH(int64_t, c->raw)
    }
#elif defined(__x86_64__) || defined(__aarch64__)
    const int64_t *gp = c->gp;
    const double *fp = c->fp;
    if (c->ret_ty == OMG_FFI_F64) {
        c->f64 = ((OmgFfiSysVF64Fn)fn_addr)(gp[0], gp[1], gp[2], gp[3], gp[4], gp[5],
                                            fp[0], fp[1], fp[2], fp[3], fp[4], fp[5]);
    } else if (c->ret_ty == OMG_FFI_F32) {
        c->f32 = ((OmgFfiSysVF32Fn)fn_addr)(gp[0], gp[1], gp[2], gp[3], gp[4], gp[5],
                                            fp[0], fp[1], fp[2], fp[3], fp[4], fp[5]);
    } else {
        c->raw = ((OmgFfiSysVIntFn)fn_addr)(gp[0], gp[1], gp[2], gp[3], gp[4], gp[5],
                                            fp[0], fp[1], fp[2], fp[3], fp[4], fp[5]);
    }
#else
    const int64_t *a = c->a;
    c->raw = ((int64_t (*)(int64_t, int64_t, int64_t, int64_t, int64_t, int64_t))fn_addr)(
        a[0], a[1], a[2], a[3], a[4], a[5]);
#endif
}

static Value omg_builtin_ffi_call(Value fn_ptr, Value sig, Value args) {
    if (fn_ptr.tag != OMG_INT || sig.tag != OMG_STR || args.tag != OMG_LIST) {
        omg_panic("TypeError", "ffi_call() expects (fn_ptr: int, sig: str, args: list)");
    }
    if (fn_ptr.v.i == 0) {
        omg_panic("ValueError", "ffi_call: null function pointer");
    }
    OmgList *al = args.v.l;
    if (al->len > 6) {
        omg_panic("ValueError", "ffi_call: at most 6 arguments are supported");
    }
    if (omg_has_nul(sig.v.s)) {
        omg_panic("ValueError", "ffi_call: signature cannot contain NUL bytes");
    }
    const char *sp = sig.v.s->data;
    size_t slen = sig.v.s->len;
    const char *colon = (const char *)memchr(sp, ':', slen);
    if (!colon) {
        omg_panic("ValueError", "ffi_call: signature must have '<ret>:<args>' format");
    }
    int ret_ty = omg_ffi_parse_type(sp, (size_t)(colon - sp));
    if (ret_ty < 0) {
        omg_panic("ValueError", "ffi_call: unknown return type in signature");
    }
    const char *ap = colon + 1;
    size_t alen = slen - (size_t)(colon - sp) - 1;
    while (alen > 0 && omg_ffi_is_space(*ap)) { ap++; alen--; }
    while (alen > 0 && omg_ffi_is_space(ap[alen - 1])) { alen--; }

    int arg_tys[6];
    int n_sig = 0;
    if (alen > 0) {
        size_t start = 0;
        for (size_t k = 0; k <= alen; k++) {
            if (k == alen || ap[k] == ',') {
                if (n_sig >= 6) {
                    omg_panic("ValueError", "ffi_call: at most 6 arguments are supported");
                }
                int aty = omg_ffi_parse_type(ap + start, k - start);
                if (aty <= 0) {
                    omg_panic("ValueError", "ffi_call: invalid argument type in signature");
                }
                arg_tys[n_sig++] = aty;
                start = k + 1;
            }
        }
    }
    if (al->len != n_sig) {
        omg_panicf("ValueError", "ffi_call: expected %d argument(s), got %d", n_sig, al->len);
    }

    OmgFfiCall c;
    memset(&c, 0, sizeof(c));
    c.fn = (uintptr_t)fn_ptr.v.i;
    c.ret_ty = ret_ty;
    int gp_n = 0, fp_n = 0;
    char *tmp_strs[6] = {NULL, NULL, NULL, NULL, NULL, NULL};

    for (int i = 0; i < n_sig; i++) {
        Value av = al->items[i];
        int aty = arg_tys[i];
        if (aty == OMG_FFI_F64) {
            double dv = 0.0;
            if (av.tag == OMG_FLOAT) dv = av.v.f;
            else if (av.tag == OMG_INT) dv = (double)av.v.i;
            else { omg_ffi_free_tmps(tmp_strs); omg_panic("TypeError", "ffi_call: expected float or int for f64 argument"); }
            int64_t bits = 0;
            memcpy(&bits, &dv, sizeof(bits));
            c.a[i] = bits;
            c.f[i] = dv;
            c.fp[fp_n++] = dv;
            if (i < 4) c.win_fmask |= (1 << i);
        } else if (aty == OMG_FFI_F32) {
            float fv = 0.0f;
            if (av.tag == OMG_FLOAT) fv = (float)av.v.f;
            else if (av.tag == OMG_INT) fv = (float)av.v.i;
            else { omg_ffi_free_tmps(tmp_strs); omg_panic("TypeError", "ffi_call: expected float or int for f32 argument"); }
            uint32_t fb = 0;
            memcpy(&fb, &fv, sizeof(fb));
            uint64_t u = (uint64_t)fb;
            double dslot = 0.0;
            memcpy(&dslot, &u, sizeof(dslot));
            c.a[i] = (int64_t)u;
            c.f[i] = dslot;
            c.fp[fp_n++] = dslot;
            if (i < 4) c.win_fmask |= (1 << i);
        } else if (aty == OMG_FFI_PTR) {
            int64_t pv = 0;
            if (av.tag == OMG_INT) pv = av.v.i;
            else if (av.tag == OMG_NONE) pv = 0;
            else if (av.tag == OMG_BYTES) pv = (int64_t)(uintptr_t)av.v.y->data;
            else { omg_ffi_free_tmps(tmp_strs); omg_panic("TypeError", "ffi_call: expected int, none, or byte list for ptr argument"); }
            c.a[i] = pv;
            c.gp[gp_n++] = pv;
        } else if (aty == OMG_FFI_STR) {
            int64_t sv = 0;
            if (av.tag == OMG_NONE) {
                sv = 0;
            } else if (av.tag == OMG_STR) {
                if (omg_has_nul(av.v.s)) {
                    omg_ffi_free_tmps(tmp_strs);
                    omg_panic("ValueError", "ffi_call: str argument cannot contain NUL bytes");
                }
                size_t sl = av.v.s->len;
                char *cp = (char *)malloc(sl + 1);
                if (!cp) {
                    omg_ffi_free_tmps(tmp_strs);
                    omg_panic("ValueError", "ffi_call: out of memory");
                }
                if (sl > 0) memcpy(cp, av.v.s->data, sl);
                cp[sl] = '\0';
                tmp_strs[i] = cp;
                sv = (int64_t)(uintptr_t)cp;
            } else {
                omg_ffi_free_tmps(tmp_strs);
                omg_panic("TypeError", "ffi_call: expected str or none for str argument");
            }
            c.a[i] = sv;
            c.gp[gp_n++] = sv;
        } else {
            if (av.tag != OMG_INT) {
                omg_ffi_free_tmps(tmp_strs);
                omg_panic("TypeError", "ffi_call: expected int for integer argument");
            }
            int64_t iv = av.v.i;
            if (aty == OMG_FFI_I8)       iv = (int64_t)(int8_t)(iv & 0xFF);
            else if (aty == OMG_FFI_U8)  iv = (int64_t)(uint8_t)(iv & 0xFF);
            else if (aty == OMG_FFI_I16) iv = (int64_t)(int16_t)(iv & 0xFFFF);
            else if (aty == OMG_FFI_U16) iv = (int64_t)(uint16_t)(iv & 0xFFFF);
            else if (aty == OMG_FFI_I32) iv = (int64_t)(int32_t)(iv & 0xFFFFFFFFULL);
            else if (aty == OMG_FFI_U32) iv = (int64_t)(uint32_t)(iv & 0xFFFFFFFFULL);
            c.a[i] = iv;
            c.gp[gp_n++] = iv;
        }
    }

#if !defined(__x86_64__) && !defined(__aarch64__)
    if (fp_n > 0 || ret_ty == OMG_FFI_F32 || ret_ty == OMG_FFI_F64) {
        omg_ffi_free_tmps(tmp_strs);
        omg_panic("SystemError.Unsupported", "ffi_call: floating-point FFI is not supported on this architecture");
    }
#endif

    int prev_cb_has_err = omg_ffi_cb_has_err;
    Value prev_cb_err = omg_ffi_cb_err;
    omg_ffi_cb_has_err = 0;
    omg_ffi_cb_err = omg_unset();
    omg_ffi_call_depth++;

    omg_on_first(omg_ffi_go, &c);

    omg_ffi_call_depth--;
    int cb_err_flag = omg_ffi_cb_has_err;
    Value cb_err_val = omg_ffi_cb_err;
    omg_ffi_cb_has_err = prev_cb_has_err;
    omg_ffi_cb_err = prev_cb_err;
    if (cb_err_flag) {
        omg_ffi_free_tmps(tmp_strs);
        omg_ffi_rethrow_full(cb_err_val);
    }

    if (ret_ty == OMG_FFI_STR) {
        Value out = (c.raw == 0) ? omg_none() : omg_str((const char *)(uintptr_t)c.raw);
        omg_ffi_free_tmps(tmp_strs);
        return out;
    }
    omg_ffi_free_tmps(tmp_strs);
    if (ret_ty == OMG_FFI_VOID) return omg_none();
    if (ret_ty == OMG_FFI_F64)  return omg_float(c.f64);
    if (ret_ty == OMG_FFI_F32)  return omg_float((double)c.f32);
    if (ret_ty == OMG_FFI_I8)   return omg_int((int64_t)(int8_t)(c.raw & 0xFF));
    if (ret_ty == OMG_FFI_U8)   return omg_int((int64_t)(uint8_t)(c.raw & 0xFF));
    if (ret_ty == OMG_FFI_I16)  return omg_int((int64_t)(int16_t)(c.raw & 0xFFFF));
    if (ret_ty == OMG_FFI_U16)  return omg_int((int64_t)(uint16_t)(c.raw & 0xFFFF));
    if (ret_ty == OMG_FFI_I32)  return omg_int((int64_t)(int32_t)(c.raw & 0xFFFFFFFFULL));
    if (ret_ty == OMG_FFI_U32)  return omg_int((int64_t)(uint32_t)(c.raw & 0xFFFFFFFFULL));
    return omg_int(c.raw);
}

/* === Native C FFI callbacks (pure ISO C static trampoline pools) ========== */

#define OMG_FFI_CB_MAX 64
#define OMG_FFI_FP_POOL_MAX 8

enum {
    OMG_CB_POOL_GP = 0,
#if !defined(_WIN32)
    OMG_CB_POOL_FP,          /* gives a number with a fraction */
#endif
    OMG_CB_POOL_F64_0,
    OMG_CB_POOL_F32_0,
    OMG_CB_POOL_F64_GP,
    OMG_CB_POOL_F32_GP,
    OMG_CB_POOL_F64_F64,
    OMG_CB_POOL_F64_F64_F64,
    OMG_CB_POOL_F64_F64_F64_F64,
    OMG_CB_POOL_F32_F32,
    OMG_CB_POOL_F32_F32_F32,
    OMG_CB_POOL_F32_F32_F32_F32,
    OMG_CB_POOL_GP_F64,
    OMG_CB_POOL_GP_F64_F64,
    OMG_CB_POOL_GP_F32,
    OMG_CB_POOL_GP_F32_F32,
    OMG_CB_POOL_F64_GP_F64,
    OMG_CB_POOL_F64_F64_GP,
    OMG_CB_POOL_VOID_F64,
    OMG_CB_POOL_VOID_F64_F64,
    OMG_CB_POOL_F64_GP_F64_F32,
    OMG_CB_POOL_COUNT
};

typedef struct {
    Value fn;
    uint8_t used;
    uint8_t ret_kind;
    uint8_t argc;
    uint8_t arg_kinds[6];
    uint8_t pool_kind;
    uint8_t pool_idx;
    uintptr_t tramp_addr;
    char *ret_str_buf;
} OmgFfiCbSlot;

typedef struct {
    int64_t gp[6];
    double f64[6];
    float f32[6];
} OmgFfiCbCallArgs;

static OmgFfiCbSlot omg_ffi_cb_table[OMG_FFI_CB_MAX];
#if defined(_WIN32)
/* Maps (pool_kind, pool_idx) -> (slot_idx + 1), 0 means unused. */
static uint8_t omg_ffi_fp_pool_slot[OMG_CB_POOL_COUNT][OMG_FFI_FP_POOL_MAX];
#endif

static OMG_NOINLINE void omg_ffi_cb_exec_inner(
    int slot_idx, Value fn_keep, uint8_t ret_kind, uint8_t argc,
    const uint8_t arg_kinds[6], const OmgFfiCbCallArgs *in_args,
    int64_t *out_gp, double *out_f64, float *out_f32
) {
    Value callee = fn_keep;
    if (callee.tag == OMG_DICT) callee = omg_unwrap_callable(callee);
    else omg_inc(callee);
    OmgFn omg_fn = NULL;
    Value *omg_cap = NULL;
    int omg_capn = 0;
    const char *omg_call_name = "<callback>";
    if (callee.tag == OMG_CLOSURE) {
        omg_fn = callee.v.c->fn;
        omg_cap = callee.v.c->captured;
        omg_capn = callee.v.c->cap_count;
        if (callee.v.c->name) omg_call_name = callee.v.c->name;
    } else {
        const char *kind = omg_a_kind(callee);
        omg_dec(callee);
        omg_panicf("TypeError", "%s is not a proc and cannot be called", kind);
    }

    Value ca[6];
    for (int i = 0; i < 6; i++) ca[i] = omg_none();
    for (int i = 0; i < (int)argc; i++) {
        uint8_t aty = arg_kinds[i];
        if (aty == OMG_FFI_F64) {
            ca[i] = omg_float(in_args->f64[i]);
        } else if (aty == OMG_FFI_F32) {
            ca[i] = omg_float((double)in_args->f32[i]);
        } else if (aty == OMG_FFI_STR) {
            int64_t raw = in_args->gp[i];
            ca[i] = (raw == 0) ? omg_none() : omg_str((const char *)(uintptr_t)raw);
        } else {
            int64_t raw = in_args->gp[i];
            if (aty == OMG_FFI_I8)       raw = (int64_t)(int8_t)(raw & 0xFF);
            else if (aty == OMG_FFI_U8)  raw = (int64_t)(uint8_t)(raw & 0xFF);
            else if (aty == OMG_FFI_I16) raw = (int64_t)(int16_t)(raw & 0xFFFF);
            else if (aty == OMG_FFI_U16) raw = (int64_t)(uint16_t)(raw & 0xFFFF);
            else if (aty == OMG_FFI_I32) raw = (int64_t)(int32_t)(raw & 0xFFFFFFFFULL);
            else if (aty == OMG_FFI_U32) raw = (int64_t)(uint32_t)(raw & 0xFFFFFFFFULL);
            ca[i] = omg_int(raw);
        }
    }

    Value *const omg_row = OMG_ROW_NEW();
    omg_row[0] = callee;
    OMG_ROW(1, 0, 0);
    omg_args = ca;
    omg_frame_push(omg_call_name, omg_current_file_idx, omg_current_line);
    Value res = omg_fn(omg_cap, omg_capn, (int)argc,
                       ca[0], ca[1], ca[2], ca[3], ca[4], ca[5] OMG_MORE_NONE);
    omg_frame_pop();
    OMG_ROW_END();
    omg_dec(callee);

    if (ret_kind == OMG_FFI_VOID) {
        omg_dec(res);
        return;
    }
    if (ret_kind == OMG_FFI_F64) {
        double dv = 0.0;
        if (res.tag == OMG_FLOAT) dv = res.v.f;
        else if (res.tag == OMG_INT) dv = (double)res.v.i;
        else { omg_dec(res); omg_panic("TypeError", "ffi_callback: expected float or int for f64 return"); }
        omg_dec(res);
        *out_f64 = dv;
        return;
    }
    if (ret_kind == OMG_FFI_F32) {
        float fv = 0.0f;
        if (res.tag == OMG_FLOAT) fv = (float)res.v.f;
        else if (res.tag == OMG_INT) fv = (float)res.v.i;
        else { omg_dec(res); omg_panic("TypeError", "ffi_callback: expected float or int for f32 return"); }
        omg_dec(res);
        *out_f32 = fv;
        return;
    }
    if (ret_kind == OMG_FFI_STR) {
        if (res.tag == OMG_NONE) {
            *out_gp = 0;
            return;
        }
        if (res.tag != OMG_STR) {
            omg_dec(res);
            omg_panic("TypeError", "ffi_callback: expected str or none for str return");
        }
        if (omg_has_nul(res.v.s)) {
            omg_dec(res);
            omg_panic("ValueError", "ffi_callback: str return cannot contain NUL bytes");
        }
        OmgFfiCbSlot *slot = &omg_ffi_cb_table[slot_idx];
        if (slot->used) {
            if (slot->ret_str_buf) {
                free(slot->ret_str_buf);
                slot->ret_str_buf = NULL;
            }
            size_t sl = res.v.s->len;
            char *cp = (char *)malloc(sl + 1);
            if (!cp) {
                omg_dec(res);
                omg_panic("ValueError", "ffi_callback: out of memory");
            }
            if (sl > 0) memcpy(cp, res.v.s->data, sl);
            cp[sl] = '\0';
            slot->ret_str_buf = cp;
            *out_gp = (int64_t)(uintptr_t)cp;
        }
        omg_dec(res);
        return;
    }
    if (ret_kind == OMG_FFI_PTR) {
        int64_t pv = 0;
        if (res.tag == OMG_NONE) pv = 0;
        else if (res.tag == OMG_INT) pv = res.v.i;
        else if (res.tag == OMG_BOOL) pv = res.v.b ? 1 : 0;
        else { omg_dec(res); omg_panic("TypeError", "ffi_callback: expected int, bool, or none for ptr return"); }
        omg_dec(res);
        *out_gp = pv;
        return;
    }
    int64_t iv = 0;
    if (res.tag == OMG_INT) iv = res.v.i;
    else if (res.tag == OMG_BOOL) iv = res.v.b ? 1 : 0;
    else { omg_dec(res); omg_panic("TypeError", "ffi_callback: expected int or bool for integer return"); }
    omg_dec(res);
    if (ret_kind == OMG_FFI_I8)       iv = (int64_t)(int8_t)(iv & 0xFF);
    else if (ret_kind == OMG_FFI_U8)  iv = (int64_t)(uint8_t)(iv & 0xFF);
    else if (ret_kind == OMG_FFI_I16) iv = (int64_t)(int16_t)(iv & 0xFFFF);
    else if (ret_kind == OMG_FFI_U16) iv = (int64_t)(uint16_t)(iv & 0xFFFF);
    else if (ret_kind == OMG_FFI_I32) iv = (int64_t)(int32_t)(iv & 0xFFFFFFFFULL);
    else if (ret_kind == OMG_FFI_U32) iv = (int64_t)(uint32_t)(iv & 0xFFFFFFFFULL);
    *out_gp = iv;
}

static void omg_ffi_cb_invoke(
    int slot_idx, const OmgFfiCbCallArgs *in_args,
    int64_t *out_gp, double *out_f64, float *out_f32
) {
    *out_gp = 0;
    *out_f64 = 0.0;
    *out_f32 = 0.0f;
    if (slot_idx < 0 || slot_idx >= OMG_FFI_CB_MAX) return;
    if (!omg_ffi_cb_table[slot_idx].used) return;
    if (omg_ffi_cb_has_err) return;

    OmgFfiCbSlot *slot = &omg_ffi_cb_table[slot_idx];
    Value fn_keep = slot->fn;
    uint8_t ret_kind = slot->ret_kind;
    uint8_t argc = slot->argc;
    uint8_t arg_kinds[6];
    memcpy(arg_kinds, slot->arg_kinds, 6);
    omg_inc(fn_keep);

    /* Nobody can stand still on top of a call of C. */
#ifdef OMG_COROUTINES
    int held = omg_co_held;
    omg_co_held = 1;
#define OMG_CO_LET() (omg_co_held = held)
#else
#define OMG_CO_LET() ((void)0)
#endif
    jmp_buf cb_jb;
    omg_block_open(&cb_jb, 0, 0, NULL);
    if (setjmp(cb_jb) != 0) {
        OMG_CO_LET();
        omg_dec(fn_keep);
        if (omg_ffi_call_depth > 0) {
            if (!omg_ffi_cb_has_err) {
                omg_ffi_cb_err = omg_pending_error;
                omg_ffi_cb_has_err = 1;
            }
        } else if (omg_pending_error.tag == OMG_STR && omg_pending_error.v.s) {
            omg_err_line(omg_pending_error.v.s->data, omg_pending_error.v.s->len);
        }
        return;
    }
    omg_ffi_cb_exec_inner(slot_idx, fn_keep, ret_kind, argc, arg_kinds,
                          in_args, out_gp, out_f64, out_f32);
    omg_block_close();
    OMG_CO_LET();
    omg_dec(fn_keep);
}

#if !defined(_WIN32)
/* On x86-64 and 64-bit ARM (and RISC-V) the first six arguments that are whole numbers or
 * addresses come in registers of their own, and so do the first six with a fraction,
 * whatever order they stand in. So two kinds of trampoline take every signature: one
 * that gives a whole number, and one that gives a fraction. */
static void omg_ffi_cb_from_registers(
    int slot_idx, const int64_t gp[6], const double fp[6], int64_t *out_gp, double *out_fp
) {
    const OmgFfiCbSlot *slot = &omg_ffi_cb_table[slot_idx];
    uint8_t ret_kind = slot->ret_kind;
    OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca));
    int g = 0, f = 0;
    for (int i = 0; i < (int)slot->argc; i++) {
        if (slot->arg_kinds[i] == OMG_FFI_F64) {
            ca.f64[i] = fp[f++];
        } else if (slot->arg_kinds[i] == OMG_FFI_F32) {
            uint64_t whole; uint32_t low;             /* the lower half of its register */
            memcpy(&whole, &fp[f++], 8);
            low = (uint32_t)whole;
            memcpy(&ca.f32[i], &low, 4);
        } else {
            ca.gp[i] = gp[g++];
        }
    }
    float rf = 0.0f;
    omg_ffi_cb_invoke(slot_idx, &ca, out_gp, out_fp, &rf);
    if (ret_kind == OMG_FFI_F32) {
        uint32_t low; uint64_t whole;
        memcpy(&low, &rf, 4);
        whole = 0xFFFFFFFF00000000ULL | low;          /* RISC-V wants the ones */
        memcpy(out_fp, &whole, 8);
    }
}

#define OMG_CB_TAKES \
    int64_t a0, int64_t a1, int64_t a2, int64_t a3, int64_t a4, int64_t a5, \
    double d0, double d1, double d2, double d3, double d4, double d5
#define OMG_DEF_CB_GP(N) \
    static int64_t omg_ffi_cb_gp_##N(OMG_CB_TAKES) { \
        int64_t gp[6] = {a0, a1, a2, a3, a4, a5}; double fp[6] = {d0, d1, d2, d3, d4, d5}; \
        int64_t rg = 0; double rd = 0.0; \
        omg_ffi_cb_from_registers((N), gp, fp, &rg, &rd); \
        return rg; \
    } \
    static double omg_ffi_cb_fp_##N(OMG_CB_TAKES) { \
        int64_t gp[6] = {a0, a1, a2, a3, a4, a5}; double fp[6] = {d0, d1, d2, d3, d4, d5}; \
        int64_t rg = 0; double rd = 0.0; \
        omg_ffi_cb_from_registers((N), gp, fp, &rg, &rd); \
        return rd; \
    }
#else
/* 64 universal GP/ptr/str/void C trampolines. */
#define OMG_DEF_CB_GP(N) \
    static int64_t omg_ffi_cb_gp_##N(int64_t a0, int64_t a1, int64_t a2, \
                                     int64_t a3, int64_t a4, int64_t a5) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); \
        ca.gp[0] = a0; ca.gp[1] = a1; ca.gp[2] = a2; \
        ca.gp[3] = a3; ca.gp[4] = a4; ca.gp[5] = a5; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        omg_ffi_cb_invoke((N), &ca, &rg, &rd, &rf); \
        return rg; \
    }
#endif

OMG_DEF_CB_GP(0)  OMG_DEF_CB_GP(1)  OMG_DEF_CB_GP(2)  OMG_DEF_CB_GP(3)
OMG_DEF_CB_GP(4)  OMG_DEF_CB_GP(5)  OMG_DEF_CB_GP(6)  OMG_DEF_CB_GP(7)
OMG_DEF_CB_GP(8)  OMG_DEF_CB_GP(9)  OMG_DEF_CB_GP(10) OMG_DEF_CB_GP(11)
OMG_DEF_CB_GP(12) OMG_DEF_CB_GP(13) OMG_DEF_CB_GP(14) OMG_DEF_CB_GP(15)
OMG_DEF_CB_GP(16) OMG_DEF_CB_GP(17) OMG_DEF_CB_GP(18) OMG_DEF_CB_GP(19)
OMG_DEF_CB_GP(20) OMG_DEF_CB_GP(21) OMG_DEF_CB_GP(22) OMG_DEF_CB_GP(23)
OMG_DEF_CB_GP(24) OMG_DEF_CB_GP(25) OMG_DEF_CB_GP(26) OMG_DEF_CB_GP(27)
OMG_DEF_CB_GP(28) OMG_DEF_CB_GP(29) OMG_DEF_CB_GP(30) OMG_DEF_CB_GP(31)
OMG_DEF_CB_GP(32) OMG_DEF_CB_GP(33) OMG_DEF_CB_GP(34) OMG_DEF_CB_GP(35)
OMG_DEF_CB_GP(36) OMG_DEF_CB_GP(37) OMG_DEF_CB_GP(38) OMG_DEF_CB_GP(39)
OMG_DEF_CB_GP(40) OMG_DEF_CB_GP(41) OMG_DEF_CB_GP(42) OMG_DEF_CB_GP(43)
OMG_DEF_CB_GP(44) OMG_DEF_CB_GP(45) OMG_DEF_CB_GP(46) OMG_DEF_CB_GP(47)
OMG_DEF_CB_GP(48) OMG_DEF_CB_GP(49) OMG_DEF_CB_GP(50) OMG_DEF_CB_GP(51)
OMG_DEF_CB_GP(52) OMG_DEF_CB_GP(53) OMG_DEF_CB_GP(54) OMG_DEF_CB_GP(55)
OMG_DEF_CB_GP(56) OMG_DEF_CB_GP(57) OMG_DEF_CB_GP(58) OMG_DEF_CB_GP(59)
OMG_DEF_CB_GP(60) OMG_DEF_CB_GP(61) OMG_DEF_CB_GP(62) OMG_DEF_CB_GP(63)
#undef OMG_DEF_CB_GP

#if defined(_WIN32)
/* Windows passes an argument in the register of its place, and which of the two that is
 * depends on its kind: so there is a trampoline for each signature that is wanted often.
 * Dedicated pure-ISO-C floating-point callback trampoline pools (8 slots each). */
#define OMG_CB_8(M) M(0) M(1) M(2) M(3) M(4) M(5) M(6) M(7)

#define OMG_DEF_F64_0(I) \
    static double omg_cb_f64_0_##I(void) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F64_0][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rd; \
    }
OMG_CB_8(OMG_DEF_F64_0)

#define OMG_DEF_F32_0(I) \
    static float omg_cb_f32_0_##I(void) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F32_0][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rf; \
    }
OMG_CB_8(OMG_DEF_F32_0)

#define OMG_DEF_F64_GP(I) \
    static double omg_cb_f64_gp_##I(int64_t a0) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.gp[0] = a0; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F64_GP][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rd; \
    }
OMG_CB_8(OMG_DEF_F64_GP)

#define OMG_DEF_F32_GP(I) \
    static float omg_cb_f32_gp_##I(int64_t a0) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.gp[0] = a0; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F32_GP][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rf; \
    }
OMG_CB_8(OMG_DEF_F32_GP)

#define OMG_DEF_F64_F64(I) \
    static double omg_cb_f64_f64_##I(double a0) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f64[0] = a0; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F64_F64][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rd; \
    }
OMG_CB_8(OMG_DEF_F64_F64)

#define OMG_DEF_F64_F64_F64(I) \
    static double omg_cb_f64_f64_f64_##I(double a0, double a1) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f64[0] = a0; ca.f64[1] = a1; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F64_F64_F64][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rd; \
    }
OMG_CB_8(OMG_DEF_F64_F64_F64)

#define OMG_DEF_F64_F64_F64_F64(I) \
    static double omg_cb_f64_f64_f64_f64_##I(double a0, double a1, double a2) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); \
        ca.f64[0] = a0; ca.f64[1] = a1; ca.f64[2] = a2; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F64_F64_F64_F64][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rd; \
    }
OMG_CB_8(OMG_DEF_F64_F64_F64_F64)

#define OMG_DEF_F32_F32(I) \
    static float omg_cb_f32_f32_##I(float a0) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f32[0] = a0; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F32_F32][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rf; \
    }
OMG_CB_8(OMG_DEF_F32_F32)

#define OMG_DEF_F32_F32_F32(I) \
    static float omg_cb_f32_f32_f32_##I(float a0, float a1) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f32[0] = a0; ca.f32[1] = a1; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F32_F32_F32][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rf; \
    }
OMG_CB_8(OMG_DEF_F32_F32_F32)

#define OMG_DEF_F32_F32_F32_F32(I) \
    static float omg_cb_f32_f32_f32_f32_##I(float a0, float a1, float a2) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); \
        ca.f32[0] = a0; ca.f32[1] = a1; ca.f32[2] = a2; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F32_F32_F32_F32][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rf; \
    }
OMG_CB_8(OMG_DEF_F32_F32_F32_F32)

#define OMG_DEF_GP_F64(I) \
    static int64_t omg_cb_gp_f64_##I(double a0) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f64[0] = a0; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_GP_F64][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rg; \
    }
OMG_CB_8(OMG_DEF_GP_F64)

#define OMG_DEF_GP_F64_F64(I) \
    static int64_t omg_cb_gp_f64_f64_##I(double a0, double a1) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f64[0] = a0; ca.f64[1] = a1; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_GP_F64_F64][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rg; \
    }
OMG_CB_8(OMG_DEF_GP_F64_F64)

#define OMG_DEF_GP_F32(I) \
    static int64_t omg_cb_gp_f32_##I(float a0) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f32[0] = a0; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_GP_F32][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rg; \
    }
OMG_CB_8(OMG_DEF_GP_F32)

#define OMG_DEF_GP_F32_F32(I) \
    static int64_t omg_cb_gp_f32_f32_##I(float a0, float a1) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f32[0] = a0; ca.f32[1] = a1; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_GP_F32_F32][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rg; \
    }
OMG_CB_8(OMG_DEF_GP_F32_F32)

#define OMG_DEF_F64_GP_F64(I) \
    static double omg_cb_f64_gp_f64_##I(int64_t a0, double a1) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.gp[0] = a0; ca.f64[1] = a1; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F64_GP_F64][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rd; \
    }
OMG_CB_8(OMG_DEF_F64_GP_F64)

#define OMG_DEF_F64_F64_GP(I) \
    static double omg_cb_f64_f64_gp_##I(double a0, int64_t a1) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f64[0] = a0; ca.gp[1] = a1; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F64_F64_GP][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rd; \
    }
OMG_CB_8(OMG_DEF_F64_F64_GP)

#define OMG_DEF_VOID_F64(I) \
    static void omg_cb_void_f64_##I(double a0) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f64[0] = a0; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_VOID_F64][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); \
    }
OMG_CB_8(OMG_DEF_VOID_F64)

#define OMG_DEF_VOID_F64_F64(I) \
    static void omg_cb_void_f64_f64_##I(double a0, double a1) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); ca.f64[0] = a0; ca.f64[1] = a1; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_VOID_F64_F64][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); \
    }
OMG_CB_8(OMG_DEF_VOID_F64_F64)

#define OMG_DEF_F64_GP_F64_F32(I) \
    static double omg_cb_f64_gp_f64_f32_##I(int64_t a0, double a1, float a2) { \
        OmgFfiCbCallArgs ca; memset(&ca, 0, sizeof(ca)); \
        ca.gp[0] = a0; ca.f64[1] = a1; ca.f32[2] = a2; \
        int64_t rg = 0; double rd = 0.0; float rf = 0.0f; \
        int s = (int)omg_ffi_fp_pool_slot[OMG_CB_POOL_F64_GP_F64_F32][(I)] - 1; \
        omg_ffi_cb_invoke(s, &ca, &rg, &rd, &rf); return rd; \
    }
OMG_CB_8(OMG_DEF_F64_GP_F64_F32)

#undef OMG_CB_8
#undef OMG_DEF_F64_0
#undef OMG_DEF_F32_0
#undef OMG_DEF_F64_GP
#undef OMG_DEF_F32_GP
#undef OMG_DEF_F64_F64
#undef OMG_DEF_F64_F64_F64
#undef OMG_DEF_F64_F64_F64_F64
#undef OMG_DEF_F32_F32
#undef OMG_DEF_F32_F32_F32
#undef OMG_DEF_F32_F32_F32_F32
#undef OMG_DEF_GP_F64
#undef OMG_DEF_GP_F64_F64
#undef OMG_DEF_GP_F32
#undef OMG_DEF_GP_F32_F32
#undef OMG_DEF_F64_GP_F64
#undef OMG_DEF_F64_F64_GP
#undef OMG_DEF_VOID_F64
#undef OMG_DEF_VOID_F64_F64
#undef OMG_DEF_F64_GP_F64_F32

#define OMG_CB_PICK8(P, IDX) \
    switch (IDX) { \
        case 0: return (uintptr_t)&P##0; case 1: return (uintptr_t)&P##1; \
        case 2: return (uintptr_t)&P##2; case 3: return (uintptr_t)&P##3; \
        case 4: return (uintptr_t)&P##4; case 5: return (uintptr_t)&P##5; \
        case 6: return (uintptr_t)&P##6; case 7: return (uintptr_t)&P##7; \
        default: return 0; \
    }

#endif

static uintptr_t omg_ffi_cb_get_tramp(int pool, int idx) {
    if (pool == OMG_CB_POOL_GP) {
        switch (idx) {
            case  0: return (uintptr_t)&omg_ffi_cb_gp_0;  case  1: return (uintptr_t)&omg_ffi_cb_gp_1;
            case  2: return (uintptr_t)&omg_ffi_cb_gp_2;  case  3: return (uintptr_t)&omg_ffi_cb_gp_3;
            case  4: return (uintptr_t)&omg_ffi_cb_gp_4;  case  5: return (uintptr_t)&omg_ffi_cb_gp_5;
            case  6: return (uintptr_t)&omg_ffi_cb_gp_6;  case  7: return (uintptr_t)&omg_ffi_cb_gp_7;
            case  8: return (uintptr_t)&omg_ffi_cb_gp_8;  case  9: return (uintptr_t)&omg_ffi_cb_gp_9;
            case 10: return (uintptr_t)&omg_ffi_cb_gp_10; case 11: return (uintptr_t)&omg_ffi_cb_gp_11;
            case 12: return (uintptr_t)&omg_ffi_cb_gp_12; case 13: return (uintptr_t)&omg_ffi_cb_gp_13;
            case 14: return (uintptr_t)&omg_ffi_cb_gp_14; case 15: return (uintptr_t)&omg_ffi_cb_gp_15;
            case 16: return (uintptr_t)&omg_ffi_cb_gp_16; case 17: return (uintptr_t)&omg_ffi_cb_gp_17;
            case 18: return (uintptr_t)&omg_ffi_cb_gp_18; case 19: return (uintptr_t)&omg_ffi_cb_gp_19;
            case 20: return (uintptr_t)&omg_ffi_cb_gp_20; case 21: return (uintptr_t)&omg_ffi_cb_gp_21;
            case 22: return (uintptr_t)&omg_ffi_cb_gp_22; case 23: return (uintptr_t)&omg_ffi_cb_gp_23;
            case 24: return (uintptr_t)&omg_ffi_cb_gp_24; case 25: return (uintptr_t)&omg_ffi_cb_gp_25;
            case 26: return (uintptr_t)&omg_ffi_cb_gp_26; case 27: return (uintptr_t)&omg_ffi_cb_gp_27;
            case 28: return (uintptr_t)&omg_ffi_cb_gp_28; case 29: return (uintptr_t)&omg_ffi_cb_gp_29;
            case 30: return (uintptr_t)&omg_ffi_cb_gp_30; case 31: return (uintptr_t)&omg_ffi_cb_gp_31;
            case 32: return (uintptr_t)&omg_ffi_cb_gp_32; case 33: return (uintptr_t)&omg_ffi_cb_gp_33;
            case 34: return (uintptr_t)&omg_ffi_cb_gp_34; case 35: return (uintptr_t)&omg_ffi_cb_gp_35;
            case 36: return (uintptr_t)&omg_ffi_cb_gp_36; case 37: return (uintptr_t)&omg_ffi_cb_gp_37;
            case 38: return (uintptr_t)&omg_ffi_cb_gp_38; case 39: return (uintptr_t)&omg_ffi_cb_gp_39;
            case 40: return (uintptr_t)&omg_ffi_cb_gp_40; case 41: return (uintptr_t)&omg_ffi_cb_gp_41;
            case 42: return (uintptr_t)&omg_ffi_cb_gp_42; case 43: return (uintptr_t)&omg_ffi_cb_gp_43;
            case 44: return (uintptr_t)&omg_ffi_cb_gp_44; case 45: return (uintptr_t)&omg_ffi_cb_gp_45;
            case 46: return (uintptr_t)&omg_ffi_cb_gp_46; case 47: return (uintptr_t)&omg_ffi_cb_gp_47;
            case 48: return (uintptr_t)&omg_ffi_cb_gp_48; case 49: return (uintptr_t)&omg_ffi_cb_gp_49;
            case 50: return (uintptr_t)&omg_ffi_cb_gp_50; case 51: return (uintptr_t)&omg_ffi_cb_gp_51;
            case 52: return (uintptr_t)&omg_ffi_cb_gp_52; case 53: return (uintptr_t)&omg_ffi_cb_gp_53;
            case 54: return (uintptr_t)&omg_ffi_cb_gp_54; case 55: return (uintptr_t)&omg_ffi_cb_gp_55;
            case 56: return (uintptr_t)&omg_ffi_cb_gp_56; case 57: return (uintptr_t)&omg_ffi_cb_gp_57;
            case 58: return (uintptr_t)&omg_ffi_cb_gp_58; case 59: return (uintptr_t)&omg_ffi_cb_gp_59;
            case 60: return (uintptr_t)&omg_ffi_cb_gp_60; case 61: return (uintptr_t)&omg_ffi_cb_gp_61;
            case 62: return (uintptr_t)&omg_ffi_cb_gp_62; case 63: return (uintptr_t)&omg_ffi_cb_gp_63;
            default: return 0;
        }
    }
#if !defined(_WIN32)
#define OMG_CB_FP_8(A, B, C, D, E, F, G, H) \
        (uintptr_t)&omg_ffi_cb_fp_##A, (uintptr_t)&omg_ffi_cb_fp_##B, (uintptr_t)&omg_ffi_cb_fp_##C, \
        (uintptr_t)&omg_ffi_cb_fp_##D, (uintptr_t)&omg_ffi_cb_fp_##E, (uintptr_t)&omg_ffi_cb_fp_##F, \
        (uintptr_t)&omg_ffi_cb_fp_##G, (uintptr_t)&omg_ffi_cb_fp_##H
    static const uintptr_t fractions[OMG_FFI_CB_MAX] = {
        OMG_CB_FP_8(0, 1, 2, 3, 4, 5, 6, 7), OMG_CB_FP_8(8, 9, 10, 11, 12, 13, 14, 15),
        OMG_CB_FP_8(16, 17, 18, 19, 20, 21, 22, 23), OMG_CB_FP_8(24, 25, 26, 27, 28, 29, 30, 31),
        OMG_CB_FP_8(32, 33, 34, 35, 36, 37, 38, 39), OMG_CB_FP_8(40, 41, 42, 43, 44, 45, 46, 47),
        OMG_CB_FP_8(48, 49, 50, 51, 52, 53, 54, 55), OMG_CB_FP_8(56, 57, 58, 59, 60, 61, 62, 63)
    };
#undef OMG_CB_FP_8
    return fractions[idx];
}
#else
    switch (pool) {
        case OMG_CB_POOL_F64_0:           OMG_CB_PICK8(omg_cb_f64_0_, idx)
        case OMG_CB_POOL_F32_0:           OMG_CB_PICK8(omg_cb_f32_0_, idx)
        case OMG_CB_POOL_F64_GP:          OMG_CB_PICK8(omg_cb_f64_gp_, idx)
        case OMG_CB_POOL_F32_GP:          OMG_CB_PICK8(omg_cb_f32_gp_, idx)
        case OMG_CB_POOL_F64_F64:         OMG_CB_PICK8(omg_cb_f64_f64_, idx)
        case OMG_CB_POOL_F64_F64_F64:     OMG_CB_PICK8(omg_cb_f64_f64_f64_, idx)
        case OMG_CB_POOL_F64_F64_F64_F64: OMG_CB_PICK8(omg_cb_f64_f64_f64_f64_, idx)
        case OMG_CB_POOL_F32_F32:         OMG_CB_PICK8(omg_cb_f32_f32_, idx)
        case OMG_CB_POOL_F32_F32_F32:     OMG_CB_PICK8(omg_cb_f32_f32_f32_, idx)
        case OMG_CB_POOL_F32_F32_F32_F32: OMG_CB_PICK8(omg_cb_f32_f32_f32_f32_, idx)
        case OMG_CB_POOL_GP_F64:          OMG_CB_PICK8(omg_cb_gp_f64_, idx)
        case OMG_CB_POOL_GP_F64_F64:      OMG_CB_PICK8(omg_cb_gp_f64_f64_, idx)
        case OMG_CB_POOL_GP_F32:          OMG_CB_PICK8(omg_cb_gp_f32_, idx)
        case OMG_CB_POOL_GP_F32_F32:      OMG_CB_PICK8(omg_cb_gp_f32_f32_, idx)
        case OMG_CB_POOL_F64_GP_F64:      OMG_CB_PICK8(omg_cb_f64_gp_f64_, idx)
        case OMG_CB_POOL_F64_F64_GP:      OMG_CB_PICK8(omg_cb_f64_f64_gp_, idx)
        case OMG_CB_POOL_VOID_F64:        OMG_CB_PICK8(omg_cb_void_f64_, idx)
        case OMG_CB_POOL_VOID_F64_F64:    OMG_CB_PICK8(omg_cb_void_f64_f64_, idx)
        case OMG_CB_POOL_F64_GP_F64_F32:  OMG_CB_PICK8(omg_cb_f64_gp_f64_f32_, idx)
        default: return 0;
    }
}
#undef OMG_CB_PICK8
#endif

static int omg_ffi_is_fp_ty(int t) {
    return t == OMG_FFI_F32 || t == OMG_FFI_F64;
}

static int omg_ffi_cb_select_pool(int ret_ty, int argc, const int arg_tys[6]) {
#if !defined(_WIN32)
    (void)argc; (void)arg_tys;
    return omg_ffi_is_fp_ty(ret_ty) ? OMG_CB_POOL_FP : OMG_CB_POOL_GP;
#else
    int any_fp = omg_ffi_is_fp_ty(ret_ty);
    for (int i = 0; i < argc; i++) {
        if (omg_ffi_is_fp_ty(arg_tys[i])) any_fp = 1;
    }
    if (!any_fp) return OMG_CB_POOL_GP;
    if (ret_ty == OMG_FFI_F64) {
        if (argc == 0) return OMG_CB_POOL_F64_0;
        if (argc == 1) return (arg_tys[0] == OMG_FFI_F64) ? OMG_CB_POOL_F64_F64 : (!omg_ffi_is_fp_ty(arg_tys[0]) ? OMG_CB_POOL_F64_GP : -1);
        if (argc == 2) {
            if (arg_tys[0] == OMG_FFI_F64 && arg_tys[1] == OMG_FFI_F64) return OMG_CB_POOL_F64_F64_F64;
            if (!omg_ffi_is_fp_ty(arg_tys[0]) && arg_tys[1] == OMG_FFI_F64) return OMG_CB_POOL_F64_GP_F64;
            if (arg_tys[0] == OMG_FFI_F64 && !omg_ffi_is_fp_ty(arg_tys[1])) return OMG_CB_POOL_F64_F64_GP;
            return -1;
        }
        if (argc == 3) {
            if (arg_tys[0] == OMG_FFI_F64 && arg_tys[1] == OMG_FFI_F64 && arg_tys[2] == OMG_FFI_F64) return OMG_CB_POOL_F64_F64_F64_F64;
            if (!omg_ffi_is_fp_ty(arg_tys[0]) && arg_tys[1] == OMG_FFI_F64 && arg_tys[2] == OMG_FFI_F32) return OMG_CB_POOL_F64_GP_F64_F32;
            return -1;
        }
        return -1;
    }
    if (ret_ty == OMG_FFI_F32) {
        if (argc == 0) return OMG_CB_POOL_F32_0;
        if (argc == 1) return (arg_tys[0] == OMG_FFI_F32) ? OMG_CB_POOL_F32_F32 : (!omg_ffi_is_fp_ty(arg_tys[0]) ? OMG_CB_POOL_F32_GP : -1);
        if (argc == 2 && arg_tys[0] == OMG_FFI_F32 && arg_tys[1] == OMG_FFI_F32) return OMG_CB_POOL_F32_F32_F32;
        if (argc == 3 && arg_tys[0] == OMG_FFI_F32 && arg_tys[1] == OMG_FFI_F32 && arg_tys[2] == OMG_FFI_F32) return OMG_CB_POOL_F32_F32_F32_F32;
        return -1;
    }
    if (ret_ty == OMG_FFI_VOID) {
        if (argc == 1 && arg_tys[0] == OMG_FFI_F64) return OMG_CB_POOL_VOID_F64;
        if (argc == 2 && arg_tys[0] == OMG_FFI_F64 && arg_tys[1] == OMG_FFI_F64) return OMG_CB_POOL_VOID_F64_F64;
        if (argc == 1 && arg_tys[0] == OMG_FFI_F32) return OMG_CB_POOL_GP_F32;
        if (argc == 2 && arg_tys[0] == OMG_FFI_F32 && arg_tys[1] == OMG_FFI_F32) return OMG_CB_POOL_GP_F32_F32;
        return -1;
    }
    /* Integer / ptr / str return with FP arguments. */
    if (argc == 1 && arg_tys[0] == OMG_FFI_F64) return OMG_CB_POOL_GP_F64;
    if (argc == 2 && arg_tys[0] == OMG_FFI_F64 && arg_tys[1] == OMG_FFI_F64) return OMG_CB_POOL_GP_F64_F64;
    if (argc == 1 && arg_tys[0] == OMG_FFI_F32) return OMG_CB_POOL_GP_F32;
    if (argc == 2 && arg_tys[0] == OMG_FFI_F32 && arg_tys[1] == OMG_FFI_F32) return OMG_CB_POOL_GP_F32_F32;
    return -1;
#endif
}

static Value omg_builtin_ffi_callback(Value sig, Value fn) {
    if (sig.tag != OMG_STR) {
        omg_panic("TypeError", "ffi_callback() expects (sig: str, fn: callable)");
    }
    if (omg_has_nul(sig.v.s)) {
        omg_panic("ValueError", "ffi_callback: signature cannot contain NUL bytes");
    }
    const char *sp = sig.v.s->data;
    size_t slen = sig.v.s->len;
    const char *colon = (const char *)memchr(sp, ':', slen);
    if (!colon) {
        omg_panic("ValueError", "ffi_callback: signature must have '<ret>:<args>' format");
    }
    int ret_ty = omg_ffi_parse_type(sp, (size_t)(colon - sp));
    if (ret_ty < 0) {
        omg_panic("ValueError", "ffi_callback: unknown return type in signature");
    }
    const char *ap = colon + 1;
    size_t alen = slen - (size_t)(colon - sp) - 1;
    while (alen > 0 && omg_ffi_is_space(*ap)) { ap++; alen--; }
    while (alen > 0 && omg_ffi_is_space(ap[alen - 1])) { alen--; }

    int arg_tys[6] = {0, 0, 0, 0, 0, 0};
    int n_sig = 0;
    if (alen > 0) {
        size_t start = 0;
        for (size_t k = 0; k <= alen; k++) {
            if (k == alen || ap[k] == ',') {
                if (n_sig >= 6) {
                    omg_panic("ValueError", "ffi_callback: at most 6 arguments are supported");
                }
                int aty = omg_ffi_parse_type(ap + start, k - start);
                if (aty <= 0) {
                    omg_panic("ValueError", "ffi_callback: invalid argument type in signature");
                }
                arg_tys[n_sig++] = aty;
                start = k + 1;
            }
        }
    }

    /* Validate callability and static arity upfront. */
    if (!omg_rows) omg_rows_start(0);
    Value unwrapped = fn;
    if (unwrapped.tag == OMG_DICT) unwrapped = omg_unwrap_callable(unwrapped);
    else omg_inc(unwrapped);
    if (unwrapped.tag == OMG_CLOSURE) {
        int exp = unwrapped.v.c->nparams, least = exp - unwrapped.v.c->optional;
        const char *cname = unwrapped.v.c->name ? unwrapped.v.c->name : "<closure>";
        omg_dec(unwrapped);
        if (exp >= 0 && (n_sig < least || n_sig > exp)) {
            omg_arity_error(cname, least, exp, n_sig);
        }
    } else {
        omg_dec(unwrapped);
        omg_panic("TypeError", "ffi_callback() expects a callable function");
    }

    int pool = omg_ffi_cb_select_pool(ret_ty, n_sig, arg_tys);
    if (pool < 0) {
        omg_panic("SystemError.Unsupported", "ffi_callback: unsupported floating-point callback signature in C backend");
    }

    int slot_idx = -1;
    for (int i = 0; i < OMG_FFI_CB_MAX; i++) {
        if (!omg_ffi_cb_table[i].used) {
            slot_idx = i;
            break;
        }
    }
    if (slot_idx < 0) {
        omg_panic("SystemError.Limit", "ffi_callback: all 64 callback slots are in use");
    }

    int pool_idx = slot_idx;
#if defined(_WIN32)
    if (pool != OMG_CB_POOL_GP) {
        pool_idx = -1;
        for (int i = 0; i < OMG_FFI_FP_POOL_MAX; i++) {
            if (omg_ffi_fp_pool_slot[pool][i] == 0) {
                pool_idx = i;
                break;
            }
        }
        if (pool_idx < 0) {
            omg_panic("SystemError.Limit", "ffi_callback: floating-point callback pool is full");
        }
    }
#endif

    uintptr_t tramp = omg_ffi_cb_get_tramp(pool, pool_idx);
    if (tramp == 0) {
        omg_panic("SystemError.Limit", "ffi_callback: failed to allocate trampoline");
    }

    OmgFfiCbSlot *slot = &omg_ffi_cb_table[slot_idx];
    omg_inc(fn);
    slot->fn = fn;
    slot->used = 1;
    slot->ret_kind = (uint8_t)ret_ty;
    slot->argc = (uint8_t)n_sig;
    for (int i = 0; i < 6; i++) slot->arg_kinds[i] = (uint8_t)arg_tys[i];
    slot->pool_kind = (uint8_t)pool;
    slot->pool_idx = (uint8_t)pool_idx;
    slot->tramp_addr = tramp;
    slot->ret_str_buf = NULL;
#if defined(_WIN32)
    if (pool != OMG_CB_POOL_GP) {
        omg_ffi_fp_pool_slot[pool][pool_idx] = (uint8_t)(slot_idx + 1);
    }
#endif
    return omg_int((int64_t)tramp);
}

static Value omg_builtin_ffi_callback_free(Value ptr) {
    if (ptr.tag != OMG_INT) {
        omg_panic("TypeError", "ffi_callback_free() expects (cb_ptr: int)");
    }
    if (ptr.v.i == 0) {
        return omg_none();
    }
    uintptr_t target = (uintptr_t)ptr.v.i;
    for (int i = 0; i < OMG_FFI_CB_MAX; i++) {
        OmgFfiCbSlot *slot = &omg_ffi_cb_table[i];
        if (slot->used && slot->tramp_addr == target) {
            Value saved_fn = slot->fn;
            char *saved_str = slot->ret_str_buf;
#if defined(_WIN32)
            if (slot->pool_kind != OMG_CB_POOL_GP) {
                omg_ffi_fp_pool_slot[slot->pool_kind][slot->pool_idx] = 0;
            }
#endif
            slot->used = 0;
            slot->fn = omg_none();
            slot->tramp_addr = 0;
            slot->ret_str_buf = NULL;
            if (saved_str) free(saved_str);
            omg_dec(saved_fn);
            return omg_none();
        }
    }
    omg_panic("ValueError", "ffi_callback_free: invalid or already freed callback pointer");
    return omg_none();
}

/* === Coroutines ===========================================================
 * As in runtime/x64/coroutines.omg, where they are explained. As a value a coroutine
 * is a closure whose code is omg_co_called(), and what it has captured are the first
 * three values of its OmgCo. */
#ifdef OMG_COROUTINES
enum { OMG_CO_NEW, OMG_CO_RESTS, OMG_CO_RUNS, OMG_CO_ENDED, OMG_CO_FAILED };
enum { OMG_CO_WORK, OMG_CO_OWNER, OMG_CO_VALUE, OMG_CO_HOLDS };

typedef struct OmgCo {
    Value holds[OMG_CO_HOLDS];  /* its proc, its owner, and the value that goes in or out */
    OmgSpot spot;
    struct OmgCo *back;         /* who ran it */
    uint32_t ran_file, ran_line;    /* and where */
    struct OmgCo *inner;        /* of a task that waits: the coroutine in it that does */
    struct OmgCo *outer;        /* of a task that runs: the one around it */
    struct OmgCo *next;         /* of those to give back */
    OmgClosure *shell;          /* the closure, which counts nothing here */
    OmgStr *fail;               /* an error to be raised where it stands */
    Value trail;                /* where the error came from that ended it, a byte list */
    char *low;                  /* its rows and its stack */
    int state;
    int left;                   /* it stood still, and will never go on */
    int is_task;
    /* What it waits for: the arrays of whoever waits, who stands still as long. */
    omg_sock_t *socks;
    const char *other, *want;
    int waits;                  /* so many; 0 when it is not in the list of those that wait */
    struct OmgCo *wait_next, *wait_before;
    void *owns;                 /* memory of the builtin that waits, for when it never goes on */
    /* The variables of the runtime that belong to a stack, while another one runs. */
    Value *rows, *rows_end;
    OmgBlock *blocks;
    int block_top, block_max;
    OmgFrame *frames;
    int frame_top, frame_max, frame_dropped;
    int held;
    int ffi_depth, ffi_has_err;
    Value ffi_err;
    uintptr_t limit;
} OmgCo;

static OmgCo omg_co_main;               /* the program itself */
static OmgCo *omg_co_now = NULL;        /* the one that runs; NULL before the first co_make() */
static OmgCo *omg_co_task = NULL;       /* the task that runs */

/* The traceback of an error that ends the program while the coroutine c runs: who ran it,
 * on the stack of its own where that one stands. */
static void omg_trace_who_ran(const OmgCo *c) {
    const OmgCo *back = c->back;
    if (back->back) omg_trace_who_ran(back);
    else if (back->frame_top > 0) omg_trace_line(back->frames[0].call_file_idx, back->frames[0].call_line, "<top-level>");
    omg_trace_calls(back->frames, back->frame_top, back->frame_dropped, 1);
    omg_trace_line(c->ran_file, c->ran_line, back->frame_top > 0 ? back->frames[back->frame_top - 1].name : "<top-level>");
}

static int omg_trace_outer(void) {
    if (!omg_co_now || !omg_co_now->back) return 0;
    omg_trace_who_ran(omg_co_now);
    return 1;
}

/* --- stacks ---
 * Each is a piece of addresses that has memory where it was used: the rows, which grow
 * upwards, and behind them the stack, which grows down. Free ones are kept; the first word
 * has the next. On Windows the stack is that of a fiber, which goes on with the next
 * coroutine when it has ended one. Without -O a proc takes several times the stack:
 * CFLAGS="-O0 -DOMG_CO_STACK=4194304" gives each more. */
#ifndef OMG_CO_STACK
#define OMG_CO_STACK ((size_t)1 << (sizeof(void *) == 8 ? 21 : 20))
#endif
#define OMG_CO_STACK_KEPT ((size_t)1 << 18)     /* at its end, for functions that do not look */
#define OMG_CO_COUNTED 12288                    /* what each counts for in omg_big_bytes: three pages at least */
#define OMG_CO_WARM ((size_t)1 << 15)
static char *omg_stacks = NULL;

static size_t omg_co_rows(void) {
    return (OMG_CO_STACK / 2 + omg_rows_spare * sizeof(Value) + 65535) & ~(size_t)65535;
}

#ifdef _WIN32
#define OMG_CO_ROWS_READY ((size_t)1 << 15)     /* besides what lies behind omg_rows_end */
#define OMG_CO_HEAD 32

static void omg_co_begin(void);
static VOID WINAPI omg_co_fiber(LPVOID of) {
    (void)of;
    MEMORY_BASIC_INFORMATION mbi;
    if (VirtualQuery((LPCVOID)&mbi, &mbi, sizeof(mbi))) {
        omg_co_now->limit = omg_stack_limit = (uintptr_t)mbi.AllocationBase + OMG_CO_STACK_KEPT;
    }
    for (;;) omg_co_begin();
}

/* More memory for the rows of the coroutine that runs. */
static int omg_rows_more(void) {
    if (!omg_co_now || omg_co_now == &omg_co_main) return 0;
    char *from = (char *)(omg_rows_end + omg_rows_spare);
    if (from >= omg_co_now->low + omg_co_rows()) return 0;
    if (!VirtualAlloc(from, OMG_CO_ROWS_READY, MEM_COMMIT, PAGE_READWRITE)) return 0;
    omg_rows_end += OMG_CO_ROWS_READY / sizeof(Value);
    return 1;
}

/* The block has a word for the next free one, one for its fiber and one for where its
 * rows end so far, and then the rows. */
static void omg_stack_new(OmgCo *c) {
    char *low = omg_stacks;
    if (low) {
        omg_stacks = ((char **)low)[0];
    } else {
        size_t ready = (omg_rows_spare * sizeof(Value) + 4095) / 4096 * 4096 + OMG_CO_ROWS_READY;
        low = (char *)VirtualAlloc(NULL, omg_co_rows(), MEM_RESERVE, PAGE_READWRITE);
        LPVOID fiber = CreateFiberEx(0, OMG_CO_STACK, FIBER_FLAG_FLOAT_SWITCH, omg_co_fiber, NULL);
        if (!low || !fiber || !VirtualAlloc(low, ready, MEM_COMMIT, PAGE_READWRITE)) {
            omg_no_memory();
        }
        ((LPVOID *)low)[1] = fiber;
        ((Value **)low)[2] = (Value *)(low + ready) - omg_rows_spare;
        ((uintptr_t *)low)[3] = 0;
    }
    omg_block(0, OMG_CO_COUNTED);
    c->low = low;
    c->rows = (Value *)(low + OMG_CO_HEAD);
    c->rows_end = ((Value **)low)[2];
    c->spot.fiber = ((LPVOID *)low)[1];
    c->limit = ((uintptr_t *)low)[3];
}

static void omg_stack_free(OmgCo *c) {
    char *low = c->low;
    omg_block(OMG_CO_COUNTED, 0);
    if (c->left) {
        DeleteFiber(((LPVOID *)low)[1]);
        VirtualFree(low, 0, MEM_RELEASE);
        return;
    }
    ((Value **)low)[2] = c->rows_end;
    ((uintptr_t *)low)[3] = c->limit;
    ((char **)low)[0] = omg_stacks;
    omg_stacks = low;
}
#else
#define OMG_CO_HEAD 16

static void omg_co_begin(void);

static void omg_stack_new(OmgCo *c) {
    size_t rows = omg_co_rows(), size = rows + OMG_CO_STACK;
    if (!omg_stacks) {
        size_t n = 8;
        int flags = MAP_PRIVATE | MAP_ANON;
#ifdef MAP_NORESERVE
        flags |= MAP_NORESERVE;
#endif
        char *p = (char *)mmap(NULL, size * n, PROT_READ | PROT_WRITE, flags, -1, 0);
        if (p == (char *)MAP_FAILED) omg_no_memory();
#ifdef MADV_NOHUGEPAGE
        madvise(p, size * n, MADV_NOHUGEPAGE);  /* the first word would cost 2 MiB */
#endif
#if defined(OMG_ASAN) && defined(__linux__)
        /* What only a coroutine holds that stands still at the end is no leak. */
        __lsan_register_root_region(p, size * n);
#endif
        while (n-- > 0) {
            *(char **)(p + n * size) = omg_stacks;
            omg_stacks = p + n * size;
        }
    }
    char *low = omg_stacks, *top = low + size;
    omg_stacks = *(char **)low;
    omg_block(0, OMG_CO_COUNTED);
    c->low = low;
    c->rows = (Value *)(low + OMG_CO_HEAD);
    c->rows_end = (Value *)(low + rows) - omg_rows_spare;
    c->limit = (uintptr_t)(low + rows + OMG_CO_STACK_KEPT);
#ifdef OMG_ASAN
    ASAN_UNPOISON_MEMORY_REGION(low, size);
    c->spot.low = low + rows;
    c->spot.size = OMG_CO_STACK;
#endif
#ifdef OMG_UCONTEXT
    getcontext(&c->spot.at);
    c->spot.at.uc_stack.ss_sp = low + rows;
    c->spot.at.uc_stack.ss_size = OMG_CO_STACK;
    c->spot.at.uc_link = NULL;
    (void)top;
    makecontext(&c->spot.at, omg_co_begin, 0);
#else
    /* What omg_switch() takes from it: nothing in the registers, and omg_co_begin(). */
    void **sp = (void **)top - OMG_SWITCH_WORDS;
    memset(sp, 0, OMG_SWITCH_WORDS * sizeof(void *));
    sp[OMG_SWITCH_AT] = (void *)omg_co_begin;
    c->spot.sp = sp;
#endif
}

/* When much of it was used, that memory goes back. Some words tell: those that nobody
 * wrote are 0. */
static void omg_stack_free(OmgCo *c) {
    char *low = c->low;
    omg_block(OMG_CO_COUNTED, 0);
#ifdef __linux__
    size_t rows = omg_co_rows();
    uint64_t used = 0, *at = (uint64_t *)(low + rows + OMG_CO_STACK - OMG_CO_WARM);
#ifdef OMG_ASAN
    ASAN_UNPOISON_MEMORY_REGION(low, rows + OMG_CO_STACK);
#endif
    for (int i = 1; i <= 256; i++) used |= at[-i];
    if (used) madvise(low + rows, OMG_CO_STACK - OMG_CO_WARM, MADV_DONTNEED);
    at = (uint64_t *)(low + OMG_CO_WARM);
    used = 0;
    for (int i = 0; i < 256; i++) used |= at[i];
    if (used) madvise(low + OMG_CO_WARM, rows - OMG_CO_WARM, MADV_DONTNEED);
#endif
    *(char **)low = omg_stacks;
    omg_stacks = low;
}
#endif

/* --- going over --- */

/* Go on with `to`. Comes back when somebody goes on with the one that runs now. */
OMG_NOINLINE static void omg_co_to(OmgCo *to, int last) {
    OmgCo *from = omg_co_now;
    int on_first = omg_first == NULL;
    if (on_first) omg_first = &from->spot;
#define OMG_CO_EACH(DO) \
    DO(rows, omg_rows) DO(rows_end, omg_rows_end) DO(blocks, omg_block_stack) DO(block_top, omg_block_top) \
    DO(block_max, omg_block_max) DO(frames, omg_frame_stack) DO(frame_top, omg_frame_top) \
    DO(frame_max, omg_frame_max) DO(frame_dropped, omg_frame_dropped) DO(held, omg_co_held) \
    DO(ffi_depth, omg_ffi_call_depth) DO(ffi_has_err, omg_ffi_cb_has_err) DO(ffi_err, omg_ffi_cb_err) \
    DO(limit, omg_stack_limit)
#define OMG_CO_KEEP(FIELD, VAR) from->FIELD = VAR;
#define OMG_CO_TAKE(FIELD, VAR) VAR = to->FIELD;
    OMG_CO_EACH(OMG_CO_KEEP)
    OMG_CO_EACH(OMG_CO_TAKE)
    omg_co_now = to;
    omg_go(&from->spot, &to->spot, last);
    if (!on_first) return;
    /* A call that is to run here (omg_on_first), before anybody goes on with us? */
    while (omg_wanted.call) {
        void (*call)(void *) = omg_wanted.call;
        OmgSpot *back = omg_wanted.back;
        omg_wanted.call = NULL;
        call(omg_wanted.with);
        omg_go(&from->spot, back, 0);
    }
    omg_first = NULL;
}

/* Its proc has ended, or will never go on: what the runtime had for its stack. */
static void omg_co_over(OmgBlock *blocks, OmgFrame *frames) {
    free(blocks);
    free(frames);
}

/* The proc of a coroutine, with what it needs in a row, as in omg_ffi_cb_exec_inner(). */
OMG_NOINLINE static Value omg_co_call(Value work) {
    Value n = omg_none();
    Value *const omg_row = OMG_ROW_NEW();
    omg_row[0] = work;
    omg_row[1] = n;
    OMG_ROW(2, 0, 0);
    omg_row[1] = omg_unwrap_callable(work);
    if (omg_row[1].tag != OMG_CLOSURE) omg_panic("TypeError", "a coroutine is made of a proc");
    OmgClosure *c = omg_row[1].v.c;
    omg_args = &n;
    omg_frame_push(c->name, omg_current_file_idx, omg_current_line);
    Value v = c->fn(c->captured, c->cap_count, 0,
                    n, n, n, n, n, n OMG_MORE_NONE);
    omg_frame_pop();
    OMG_ROW_END();
    omg_dec(omg_row[1]);
    omg_dec(omg_row[0]);
    return v;
}

/* The first thing on a new stack. */
static void omg_co_begin(void) {
    OMG_ARRIVED(NULL);
    OmgCo *c = omg_co_now;
    /* The proc is given back when it has ended, and not only with the coroutine. */
    Value work = c->holds[OMG_CO_WORK];
    c->holds[OMG_CO_WORK] = omg_none();
    if (c->fail) {
        /* It is told to end before it has begun. */
        Value text = omg_str_from_obj(c->fail);
        c->fail = NULL;
        c->state = OMG_CO_FAILED;
        omg_assign(&c->holds[OMG_CO_VALUE], text);
        omg_dec(work);
    } else {
        jmp_buf end;
        omg_block_open(&end, 0, 0, NULL);
        omg_block_stack[0].saved_frame_top = 1;     /* a traceback has the calls in here only */
        if (setjmp(end) != 0) {
            c->state = OMG_CO_FAILED;
            c->trail = omg_builtin_error_trail();
            omg_assign(&c->holds[OMG_CO_VALUE], omg_pending_error);
        } else {
            Value v = omg_co_call(work);
            omg_block_close();
            c->state = OMG_CO_ENDED;
            omg_assign(&c->holds[OMG_CO_VALUE], v);
        }
    }
    omg_co_over(omg_block_stack, omg_frame_stack);
    omg_block_stack = NULL;
    omg_block_top = omg_block_max = 0;
    omg_frame_stack = NULL;
    omg_frame_top = omg_frame_max = omg_frame_dropped = 0;
    if (c->is_task) omg_co_task = c->outer;
    omg_co_to(c->back, 1);      /* comes back for the next one, on Windows only */
}

/* --- the builtins --- */

static Value omg_co_called(Value *captured, int cap_count, int argc,
                           Value a0, Value a1, Value a2, Value a3, Value a4, Value a5 OMG_MORE_PARAMS) {
    (void)captured; (void)cap_count;
    omg_drop_args(argc);
    omg_frame_pop();
    omg_panic("TypeError", "a coroutine is not called: co_run() goes on with it");
}

static Value omg_co_make(Value work, Value owner, int is_task) {
    int right = work.tag == OMG_CLOSURE && work.v.c->nparams == work.v.c->optional;
    if (work.tag == OMG_DICT) {
        Value callee = omg_unwrap_callable(work);
        right = callee.tag == OMG_CLOSURE && callee.v.c->nparams == callee.v.c->optional;
        omg_dec(callee);
    }
    if (!right) omg_panic("TypeError", "co_make() expects a proc that takes no arguments");
    if (!omg_co_now) {
#ifdef _WIN32
        if (!ConvertThreadToFiberEx(NULL, FIBER_FLAG_FLOAT_SWITCH)) omg_panic("RuntimeError", "no fibers here");
#endif
        omg_first_limit = omg_stack_limit;
        omg_co_main.state = OMG_CO_RUNS;
        omg_co_now = &omg_co_main;
    }
    OMG_MAY_SEARCH();
    OmgCo *c = (OmgCo *)calloc(1, sizeof(OmgCo));
    if (!c) omg_no_memory();
    omg_inc(work);
    omg_inc(owner);
    c->holds[OMG_CO_WORK] = work;
    c->holds[OMG_CO_OWNER] = owner;
    c->holds[OMG_CO_VALUE] = omg_none();
    c->trail = omg_none();
    c->ffi_err = omg_unset();
    c->is_task = is_task;
    Value v = omg_closure(omg_co_called, "", 1, c->holds, OMG_CO_HOLDS);
    c->shell = v.v.c;
    return v;
}

static Value omg_builtin_co_make_1(Value work) { return omg_co_make(work, omg_none(), 0); }
static Value omg_builtin_co_make_2(Value work, Value owner) { return omg_co_make(work, owner, 1); }

static OmgCo *omg_co_of(Value v, const char *what) {
    if (v.tag != OMG_CLOSURE || v.v.c->fn != omg_co_called) {
        omg_panicf("TypeError", "%s() expects what co_make() gives", what);
    }
    return (OmgCo *)v.v.c->captured;
}

static OmgClosure *omg_co_copied;    /* after fork(), in the copy, the task that called it */

/* Go on with it, with a value for the co_rest() at which it stands or an error to be
 * raised there; both are given away. True when it stands still once more, false when it
 * has ended. */
static Value omg_co_run(OmgCo *c, Value value, OmgStr *fail) {
    if (c->state >= OMG_CO_RUNS) {
        omg_dec(value);
        if (fail) omg_dec(omg_str_from_obj(fail));
        if (c->state == OMG_CO_RUNS) omg_panic("RuntimeError", "this coroutine runs already");
        omg_panic("ValueError", "this coroutine has ended");
    }
    if (c->state == OMG_CO_NEW) {
        omg_stack_new(c);
        c->frame_max = 16;
        c->frames = (OmgFrame *)malloc((size_t)c->frame_max * sizeof(OmgFrame));
        if (!c->frames) omg_no_memory();
    }
    Value shell;
    shell.tag = OMG_CLOSURE;
    shell.v.c = c->shell;
    omg_inc(shell);             /* it can lose all who hold it meanwhile */
    omg_assign(&c->holds[OMG_CO_VALUE], value);
    c->fail = fail;
    c->state = OMG_CO_RUNS;
    c->back = omg_co_now;
    c->ran_file = omg_current_file_idx;
    c->ran_line = omg_current_line;
    OmgCo *to = c;
    if (c->is_task) {
        c->outer = omg_co_task;
        omg_co_task = c;
        if (c->inner) {
            to = c->inner;
            c->inner = NULL;
        }
    }
    omg_co_to(to, 0);
    int more = c->state == OMG_CO_RESTS;
    if (!more) omg_stack_free(c);
    omg_dec(shell);
    if (omg_co_copied == shell.v.c) {
        omg_co_copied = NULL;
        return omg_int(more);
    }
    return omg_bool(more);
}

static Value omg_builtin_co_run_1(Value c) { return omg_co_run(omg_co_of(c, "co_run"), omg_none(), NULL); }
static Value omg_builtin_co_run_2(Value of, Value value) {
    OmgCo *c = omg_co_of(of, "co_run");
    omg_inc(value);
    return omg_co_run(c, value, NULL);
}

static Value omg_builtin_co_fail(Value of, Value text) {
    OmgCo *c = omg_co_of(of, "co_fail");
    if (text.tag != OMG_STR) omg_panic("TypeError", "co_fail() expects the text of an error");
    omg_inc(text);
    return omg_co_run(c, omg_none(), text.v.s);
}

static Value omg_builtin_co_value_2(Value of, Value more) {
    OmgCo *c = omg_co_of(of, "co_value");
    Value v = c->holds[OMG_CO_VALUE];
    if (c->state == OMG_CO_RUNS) omg_panic("RuntimeError", "this coroutine runs, and has no value yet");
    if (more.tag != OMG_STR && more.tag != OMG_NONE) omg_panic("TypeError", "co_value() expects a string");
    omg_inc(v);
    if (c->state == OMG_CO_FAILED) {
        if (more.tag == OMG_STR) {
            Value whole = omg_str_concat(v, more);
            omg_dec(v);
            v = whole;
        }
        if (c->trail.tag == OMG_BYTES) {
            omg_builtin_error_trail_back(v, c->trail);
            omg_again = OMG_AGAIN_HERE;
        }
        omg_throw(v.v.s);
    }
    return v;
}
static Value omg_builtin_co_value_1(Value of) { return omg_builtin_co_value_2(of, omg_none()); }

/* After standing still: the error that is to be raised here, or the value that co_run()
 * was given. Whoever waited takes over its count. */
static Value omg_co_back(OmgCo *c) {
    OmgStr *text = c->fail;
    if (text) {
        c->fail = NULL;
        omg_throw(text);
    }
    Value v = c->holds[OMG_CO_VALUE];
    c->holds[OMG_CO_VALUE] = omg_none();
    return v;
}

#define OMG_CO_HELD_TEXT "nobody can wait in a proc that C or the runtime has called"

static Value omg_builtin_co_rest(Value value) {
    OmgCo *c = omg_co_now;
    if (!c || c == &omg_co_main || c->is_task) omg_panic("RuntimeError", "co_rest() outside of a coroutine");
    if (omg_co_held) omg_panic("RuntimeError", OMG_CO_HELD_TEXT);
    omg_inc(value);
    omg_assign(&c->holds[OMG_CO_VALUE], value);
    c->state = OMG_CO_RESTS;
    omg_co_to(c->back, 0);
    return omg_co_back(c);
}

/* Can the task that runs not be left standing here? */
static int omg_co_held_here(void) {
    int held = omg_co_held;
    for (OmgCo *c = omg_co_now; !held && c != omg_co_task;) {
        c = c->back;
        held = c->held;
    }
    return held;
}

/* The task stands still. `until` is for whoever runs it. */
static OmgCo *omg_co_pause(Value until) {
    OmgCo *c = omg_co_task;
    omg_assign(&c->holds[OMG_CO_VALUE], until);
    c->state = OMG_CO_RESTS;
    c->inner = omg_co_now;
    omg_co_task = c->outer;
    omg_co_to(c->back, 0);
    return c;
}

static Value omg_builtin_co_wait(Value until) {
    if (!omg_co_task) omg_panic("RuntimeError", "co_wait() outside of a task");
    if (omg_co_held_here()) omg_panic("RuntimeError", OMG_CO_HELD_TEXT);
    omg_inc(until);
    return omg_co_back(omg_co_pause(until));
}

/* --- waiting for the system ---
 * All tasks that wait for files are in one list, and co_ready() asks the system about all
 * of them. */
static OmgCo *omg_waiting = NULL, *omg_waiting_last = NULL;
static int omg_waiting_n = 0;           /* so many things */
static Value omg_co_can_go = { 0 };     /* the owners of those that can go on, a list, or no list */

static int omg_in_task(void) { return omg_co_task != NULL; }
static void omg_co_owns(void *memory) { if (omg_co_task) omg_co_task->owns = memory; }

static void omg_co_look(void) {
    OmgCo *c = omg_co_task;
    if (!c || !c->fail) return;
    OmgStr *text = c->fail;
    c->fail = NULL;
    omg_throw(text);
}

static void omg_co_waits_over(OmgCo *c) {
    if (c->wait_before) c->wait_before->wait_next = c->wait_next; else omg_waiting = c->wait_next;
    if (c->wait_next) c->wait_next->wait_before = c->wait_before; else omg_waiting_last = c->wait_before;
    omg_waiting_n -= c->waits;
    c->waits = 0;
    Value shell;
    shell.tag = OMG_CLOSURE;
    shell.v.c = c->shell;
    omg_dec(shell);
}

/* Stand still until one of these can be read or written, or until a moment (below 0: for ever). */
static int omg_co_stands(omg_sock_t *socks, const char *other, const char *want, int n, int64_t until) {
    OmgCo *c = omg_co_task;
    if (omg_co_held_here()) {
        Value text = omg_str("RuntimeError: " OMG_CO_HELD_TEXT);
        c->fail = text.v.s;
        return OMG_STOPPED;
    }
    if (n > 0) {
        c->socks = socks;
        c->other = other;
        c->want = want;
        c->waits = n;
        c->wait_next = NULL;
        c->wait_before = omg_waiting_last;
        if (omg_waiting_last) omg_waiting_last->wait_next = c; else omg_waiting = c;
        omg_waiting_last = c;
        omg_waiting_n += n;
        Value shell;
        shell.tag = OMG_CLOSURE;
        shell.v.c = c->shell;
        omg_inc(shell);                 /* who waits is in use */
    }
    omg_co_pause(omg_int(until));
    if (c->waits) omg_co_waits_over(c);
    omg_assign(&c->holds[OMG_CO_VALUE], omg_none());
    return c->fail ? OMG_STOPPED : 0;
}

/* omg_wait_many() in a task. */
static int omg_co_awaits(omg_sock_t *socks, const char *other, const char *want, char *ready, int n, int64_t ms) {
    int r = n > 0 ? omg_poll_many(socks, other, want, ready, n, 0, 0) : 0;
    if (r != 0 || ms == 0) return r;
    int64_t until = ms < 0 ? -1 : omg_ticks() + ms;
    for (;;) {
        if (omg_co_stands(socks, other, want, n, until) == OMG_STOPPED) return OMG_STOPPED;
        if (n > 0) r = omg_poll_many(socks, other, want, ready, n, 0, 0);
        if (r != 0 || (until >= 0 && omg_ticks() >= until)) return r;
    }
}

/* Task c can go on. */
static void omg_co_can(OmgCo *c) {
    if (omg_co_can_go.tag != OMG_LIST) omg_co_can_go = omg_list_new();
    omg_inc(c->holds[OMG_CO_OWNER]);
    omg_list_push(omg_co_can_go.v.l, c->holds[OMG_CO_OWNER]);
    omg_co_waits_over(c);
}

/* This one is closed now. Its number can be that of another file soon, and who waits for it
 * goes on and finds out. */
static void omg_co_closed(omg_sock_t fd, int other) {
    for (OmgCo *c = omg_waiting, *next; c; c = next) {
        int lost = 0;
        next = c->wait_next;
        for (int i = 0; i < c->waits; i++) {
            if (c->socks[i] != fd || c->other[i] != other) continue;
            c->socks[i] = OMG_SOCK_NONE;
            lost = 1;
        }
        if (lost) omg_co_can(c);
    }
}

/* fork() was called in a task, and this is the copy. Nobody else goes on in it, and nobody waits
 * for them. The task stands still at once, and
 * co_run() gives 1 instead of true, which tells whoever runs the tasks before the copy does
 * anything. (On top of a call of C it cannot; then that is so the next time.) */
static void omg_co_forked(void) {
    while (omg_waiting) omg_co_waits_over(omg_waiting);
    omg_dec(omg_co_can_go);
    omg_co_can_go = omg_none();
    if (!omg_co_task) return;
    omg_co_copied = omg_co_task->shell;
    if (!omg_co_held_here()) omg_dec(omg_co_back(omg_co_pause(omg_int(0))));
}

/* In a task others go on while it sleeps. */
static int omg_co_sleeps(int64_t ms) {
    if (!omg_co_task) return 0;
    omg_dec(omg_builtin_co_wait(omg_int(omg_builtin_clock_ms().v.i + ms)));
    return 1;
}

/* co_ready(ms): waits up to so many milliseconds (below 0: for ever) for what tasks wait
 * for, and gives the owners of those that can go on; none when nobody waits for anything
 * and that would be for ever. */
static Value omg_builtin_co_ready(Value ms) {
    if (ms.tag != OMG_INT) omg_panic("TypeError", "co_ready() expects milliseconds");
    if (omg_co_task) omg_panic("RuntimeError", "co_ready() in a task");
    if (!omg_waiting && omg_co_can_go.tag != OMG_LIST) {
        if (ms.v.i < 0) return omg_none();
        fflush(stdout);
        if (ms.v.i > 0) omg_os_sleep_ms(ms.v.i);
        return omg_list_new();
    }
    if (omg_waiting) {
        static omg_sock_t *socks = NULL;
        static char *other, *want, *ready;
        static int room = 0;
        int n = 0;
        if (omg_waiting_n > room) {
            room = omg_waiting_n * 2 + 64;
            free(socks);
            socks = (omg_sock_t *)malloc((size_t)room * (sizeof(omg_sock_t) + 3));
            if (!socks) omg_no_memory();
            other = (char *)(socks + room);
            want = other + room;
            ready = want + room;
        }
        for (OmgCo *c = omg_waiting; c; c = c->wait_next) {
            memcpy(socks + n, c->socks, (size_t)c->waits * sizeof(omg_sock_t));
            memcpy(other + n, c->other, (size_t)c->waits);
            memcpy(want + n, c->want, (size_t)c->waits);
            n += c->waits;
        }
        int wait = omg_co_can_go.tag != OMG_LIST && ms.v.i != 0;
        if (wait) fflush(stdout);
        if (omg_poll_many(socks, other, want, ready, n, wait ? ms.v.i : 0, 0) < 0) {
            /* Each finds out for itself what is wrong. */
            if (wait) omg_os_sleep_ms(1);
            memset(ready, 1, (size_t)n);
        }
        n = 0;
        for (OmgCo *c = omg_waiting, *next; c; c = next) {
            int some = 0;
            next = c->wait_next;
            for (int i = 0; i < c->waits; i++) some |= ready[n + i];
            n += c->waits;
            if (some) omg_co_can(c);
        }
    }
    Value out = omg_co_can_go.tag == OMG_LIST ? omg_co_can_go : omg_list_new();
    omg_co_can_go = omg_none();
    return out;
}

/* --- what it holds, for a search ---
 * An object often holds a coroutine that knows the object, by a variable of the proc that it
 * runs. So a search of everything has to see all that omg_co_gone() would give back. Only
 * what stands still is asked: what a proc works with that runs, counts as held from
 * outside. So does what is on a stack that is deep: it has to be read in one go. */
#define OMG_CO_SEEN 4096                    /* in values */
static Value *omg_co_row = NULL;
static size_t omg_co_row_max = 0;

/* As omg_rows_drop(), but the values are written behind `to`. */
static Value *omg_rows_copy(const Value *row, const Value *end, Value *to) {
    while (row < end) {
        row += OMG_ROW_HEAD;
        OmgRow head = ((const OmgRow *)row)[-1];
        uint32_t temps = head.temps & ~OMG_ROW_COUNTS;
        for (uint32_t i = 0; i < head.vars; i++) *to++ = row[i];
        row += head.vars;
        for (uint32_t i = 0; i < temps && head.held; i++) {
            if (head.temps & OMG_ROW_COUNTS) {
                if (i == head.held) break;
                *to++ = row[i];
            } else {
                if (head.held & 1) *to++ = row[i];
                head.held >>= 1;
            }
        }
        row += temps;
    }
    return to;
}

/* What a closure holds: what it has captured, and when it is a coroutine, all else too. */
static Value *omg_co_all(OmgClosure *closure, int *n) {
    OmgCo *c = (OmgCo *)closure->captured;
    if (closure->fn != omg_co_called || c->state != OMG_CO_RESTS) return closure->captured;
    size_t room = OMG_CO_HOLDS;
    OmgCo *at = c->inner ? c->inner : c;
    for (;; at = at->back) {
        size_t rows = (size_t)(at->rows - (Value *)(at->low + OMG_CO_HEAD));
        if (rows <= OMG_CO_SEEN) room += rows;
        if (at == c) break;
    }
    if (room > omg_co_row_max) {
        Value *row = (Value *)realloc(omg_co_row, room * 2 * sizeof(Value));
        if (!row) return closure->captured;
        omg_co_row = row;
        omg_co_row_max = room * 2;
    }
    Value *to = omg_co_row;
    for (int i = 0; i < OMG_CO_HOLDS; i++) *to++ = c->holds[i];
    for (at = c->inner ? c->inner : c;; at = at->back) {
        Value *first = (Value *)(at->low + OMG_CO_HEAD);
        if (at->rows - first <= OMG_CO_SEEN) to = omg_rows_copy(first, at->rows, to);
        if (at == c) break;
    }
    *n = (int)(to - omg_co_row);
    return omg_co_row;
}

/* --- nobody holds it any more --- */

/* Give back what the stack of one that stands still holds. */
static void omg_co_let_go(OmgCo *c) {
    omg_rows_drop((Value *)(c->low + OMG_CO_HEAD), c->rows);
    omg_co_over(c->blocks, c->frames);
    c->left = 1;
    omg_stack_free(c);
}

/* What was on its stack can hold others, and those others again. So they are taken one
 * after the other, however many there are. */
static void omg_co_gone(OmgCo *c) {
    static int giving = 0;
    static OmgCo *waiting = NULL;
    if (giving) {
        c->next = waiting;
        waiting = c;
        return;
    }
    giving = 1;
    for (;;) {
        if (c->state == OMG_CO_RESTS) {
            /* The task and the coroutines that it was running when it stood still. */
            for (OmgCo *at = c->inner ? c->inner : c; at != c;) {
                OmgCo *next = at->back;
                Value shell;
                shell.tag = OMG_CLOSURE;
                shell.v.c = at->shell;
                omg_co_let_go(at);
                at->state = OMG_CO_ENDED;
                omg_dec(shell);         /* omg_co_run() had counted it */
                at = next;
            }
            omg_co_let_go(c);
        }
        omg_dec(c->trail);
        free(c->owns);
        free(c);
        c = waiting;
        if (!c) break;
        waiting = c->next;
    }
    giving = 0;
}

/* What a closure has captured, when the closure goes. */
static void omg_captured_free(OmgClosure *c) {
    if (c->fn == omg_co_called) omg_co_gone((OmgCo *)c->captured);
    else free(c->captured);
}

#else
/* A program that has no co_make() can still ask call_builtin() for them. */
static Value omg_builtin_co_make_1(Value work) {
    (void)work;
    omg_panic("RuntimeError", "co_make() is only there in a program that calls it by its name");
}
static Value omg_builtin_co_make_2(Value work, Value owner) { (void)owner; return omg_builtin_co_make_1(work); }
static Value omg_co_none(const char *what) { omg_panicf("TypeError", "%s() expects what co_make() gives", what); }
static Value omg_builtin_co_run_1(Value c) { (void)c; return omg_co_none("co_run"); }
static Value omg_builtin_co_run_2(Value c, Value v) { (void)c; (void)v; return omg_co_none("co_run"); }
static Value omg_builtin_co_fail(Value c, Value t) { (void)c; (void)t; return omg_co_none("co_fail"); }
static Value omg_builtin_co_value_1(Value c) { (void)c; return omg_co_none("co_value"); }
static Value omg_builtin_co_value_2(Value c, Value v) { (void)c; (void)v; return omg_co_none("co_value"); }
static Value omg_builtin_co_rest(Value v) { (void)v; omg_panic("RuntimeError", "co_rest() outside of a coroutine"); }
static Value omg_builtin_co_wait(Value v) { (void)v; omg_panic("RuntimeError", "co_wait() outside of a task"); }
static Value omg_builtin_co_ready(Value v) { (void)v; omg_panic("RuntimeError", "co_ready() without tasks"); }
#endif

/* === Reflective dispatch ================================================== */

/* call_builtin(name, args_list) — dispatch to another builtin by name.
 * Used by the OMG-in-OMG interpreter to evaluate generic OP_BUILTIN
 * instructions without a hard-coded switch. */
static Value omg_call_builtin(Value name, Value args) {
    if (name.tag != OMG_STR || args.tag != OMG_LIST) {
        omg_panic("TypeError", "call_builtin() expects a name and argument list");
    }
    const char *n = name.v.s->data;
    if (memchr(n, '\0', name.v.s->len) != NULL) {
        omg_panicf("TypeError", "unknown builtin: %.*s", (int)name.v.s->len, n);
    }
    OmgList *l = args.v.l;
    int argc = l->len;
    Value *a = l->items;

    if (argc == 1) {
        if (strcmp(n, "bytes_shared") == 0) return omg_builtin_bytes_shared(a[0]);
        if (strcmp(n, "co_make") == 0) return omg_builtin_co_make_1(a[0]);
        if (strcmp(n, "co_run") == 0) return omg_builtin_co_run_1(a[0]);
        if (strcmp(n, "co_value") == 0) return omg_builtin_co_value_1(a[0]);
        if (strcmp(n, "co_rest") == 0) return omg_builtin_co_rest(a[0]);
        if (strcmp(n, "co_wait") == 0) return omg_builtin_co_wait(a[0]);
        if (strcmp(n, "co_ready") == 0) return omg_builtin_co_ready(a[0]);
        if (strcmp(n, "shared_make") == 0) return omg_builtin_shared_make(a[0]);
        if (strcmp(n, "shared_open") == 0) return omg_builtin_shared_open(a[0]);
        if (strcmp(n, "shared_remove") == 0) return omg_builtin_shared_remove(a[0]);
        if (strcmp(n, "length") == 0)          return omg_length(a[0]);
        if (strcmp(n, "chr") == 0)             return omg_chr(a[0]);
        if (strcmp(n, "ascii") == 0)           return omg_ascii(a[0]);
        if (strcmp(n, "freeze") == 0)          return omg_dict_freeze(a[0]);
        if (strcmp(n, "dict_keys") == 0)       return omg_dict_keys(a[0]);
        if (strcmp(n, "list_pop") == 0)        return omg_builtin_list_pop1(a[0]);
        if (strcmp(n, "int") == 0)             return omg_builtin_int(a[0]);
        if (strcmp(n, "float") == 0)           return omg_builtin_float(a[0]);
        if (strcmp(n, "floor") == 0)           return omg_builtin_floor(a[0]);
        if (strcmp(n, "ceil") == 0)            return omg_builtin_ceil(a[0]);
        if (strcmp(n, "round") == 0)           return omg_builtin_round(a[0]);
        if (strcmp(n, "abs") == 0)             return omg_builtin_abs(a[0]);
        if (strcmp(n, "sqrt") == 0)            return omg_builtin_sqrt(a[0]);
        if (strcmp(n, "log") == 0)             return omg_builtin_log(a[0]);
        if (strcmp(n, "sin") == 0)             return omg_builtin_sin(a[0]);
        if (strcmp(n, "cos") == 0)             return omg_builtin_cos(a[0]);
        if (strcmp(n, "tan") == 0)             return omg_builtin_tan(a[0]);
        if (strcmp(n, "hex") == 0)             return omg_builtin_hex(a[0]);
        if (strcmp(n, "binary") == 0)          return omg_builtin_binary1(a[0]);
        if (strcmp(n, "string_bytes") == 0)    return omg_builtin_string_bytes(a[0]);
        if (strcmp(n, "bytes_to_string") == 0) return omg_builtin_bytes_to_string(a[0]);
        if (strcmp(n, "to_bytes") == 0)        return omg_builtin_to_bytes(a[0]);
        if (strcmp(n, "value_to_bytes") == 0)  return omg_builtin_value_to_bytes(a[0]);
        if (strcmp(n, "bytes_to_value") == 0)  return omg_builtin_bytes_to_value(a[0]);
        if (strcmp(n, "float_bits") == 0)      return omg_builtin_float_bits(a[0]);
        if (strcmp(n, "bits_to_float") == 0)   return omg_builtin_bits_to_float(a[0]);
        if (strcmp(n, "file_read") == 0)       return omg_builtin_file_read(a[0]);
        if (strcmp(n, "file_close") == 0)      return omg_builtin_file_close(a[0]);
        if (strcmp(n, "file_tell") == 0)       return omg_builtin_file_tell(a[0]);
        if (strcmp(n, "read_file") == 0)       return omg_builtin_read_file(a[0]);
        if (strcmp(n, "file_exists") == 0)     return omg_builtin_file_exists(a[0]);
        if (strcmp(n, "is_dir") == 0)          return omg_builtin_is_dir(a[0]);
        if (strcmp(n, "read_dir") == 0)        return omg_builtin_read_dir(a[0]);
        if (strcmp(n, "make_dir") == 0)        return omg_builtin_make_dir(a[0]);
        if (strcmp(n, "remove_dir") == 0)      return omg_builtin_remove_dir(a[0]);
        if (strcmp(n, "open_dir") == 0)        return omg_builtin_open_dir(a[0]);
        if (strcmp(n, "panic") == 0)           return omg_builtin_panic(a[0]);
        if (strcmp(n, "raise") == 0)           return omg_builtin_raise(a[0]);
        if (strcmp(n, "exit_with_error") == 0) return omg_builtin_exit_with_error(a[0]);
        if (strcmp(n, "exit") == 0)            return omg_builtin_exit(a[0]);
        if (strcmp(n, "subprocess") == 0)      return omg_builtin_subprocess(a[0]);
        if (strcmp(n, "tcp_accept") == 0)      return omg_builtin_tcp_accept(a[0]);
        if (strcmp(n, "tcp_close") == 0)       return omg_builtin_tcp_close(a[0]);
        if (strcmp(n, "tcp_peer") == 0)        return omg_builtin_tcp_peer(a[0]);
        if (strcmp(n, "tcp_local") == 0)       return omg_builtin_tcp_local(a[0]);
        if (strcmp(n, "tcp_peer_user") == 0)   return omg_builtin_tcp_peer_user(a[0]);
        if (strcmp(n, "window_poll") == 0)     return omg_builtin_window_poll(a[0]);
        if (strcmp(n, "window_close") == 0)    return omg_builtin_window_close(a[0]);
        if (strcmp(n, "clipboard_get") == 0)   return omg_builtin_clipboard_get(a[0]);
        if (strcmp(n, "fork") == 0)            return omg_builtin_fork1(a[0]);
        if (strcmp(n, "random_bytes") == 0)    return omg_builtin_random_bytes(a[0]);
        if (strcmp(n, "type_of") == 0)         return omg_builtin_type_of(a[0]);
        if (strcmp(n, "method_self") == 0)     return omg_builtin_method_self(a[0]);
        if (strcmp(n, "at_no_memory") == 0)     return omg_builtin_at_no_memory(a[0]);
        if (strcmp(n, "audio_played") == 0)    return omg_builtin_audio_played(a[0]);
        if (strcmp(n, "audio_close") == 0)     return omg_builtin_audio_close(a[0]);
        if (strcmp(n, "file_size") == 0)       return omg_builtin_file_size(a[0]);
        if (strcmp(n, "file_mtime") == 0)      return omg_builtin_file_mtime(a[0]);
        if (strcmp(n, "file_info") == 0)       return omg_builtin_file_info(a[0]);
        if (strcmp(n, "disk_space") == 0)      return omg_builtin_disk_space(a[0]);
        if (strcmp(n, "link_target") == 0)     return omg_builtin_link_target(a[0]);
        if (strcmp(n, "terminal_size") == 0)   return omg_builtin_terminal_size(a[0]);
        if (strcmp(n, "terminal_settings") == 0) return omg_builtin_terminal_settings(a[0]);
        if (strcmp(n, "umask") == 0)           return omg_builtin_umask1(a[0]);
        if (strcmp(n, "file_sync") == 0)       return omg_builtin_file_sync(a[0]);
        if (strcmp(n, "process_nice") == 0)    return omg_builtin_process_nice(a[0]);
        if (strcmp(n, "process_limit") == 0)   return omg_builtin_process_limit(a[0]);
        if (strcmp(n, "time_set") == 0)        return omg_builtin_time_set(a[0]);
        if (strcmp(n, "clock_adjust") == 0)    return omg_builtin_clock_adjust(a[0]);
        if (strcmp(n, "dns_lookup") == 0)      return omg_builtin_dns_lookup(a[0]);
        if (strcmp(n, "udp_error") == 0)       return omg_builtin_udp_error(a[0]);
        if (strcmp(n, "tcp_finish") == 0)      return omg_builtin_tcp_finish(a[0]);
        if (strcmp(n, "signal_action") == 0)   return omg_builtin_signal_action(a[0]);
        if (strcmp(n, "terminal_group") == 0)  return omg_builtin_terminal_group1(a[0]);
        if (strcmp(n, "file_remove") == 0)     return omg_builtin_file_remove(a[0]);
        if (strcmp(n, "env_get") == 0)         return omg_builtin_env_get(a[0]);
    }
    if (argc == 0) {
        if (strcmp(n, "disk_sync") == 0)       return omg_builtin_disk_sync();
        if (strcmp(n, "process_confine") == 0) return omg_builtin_process_confine();
        if (strcmp(n, "getpid") == 0)            return omg_builtin_getpid();
        if (strcmp(n, "umask") == 0)             return omg_builtin_umask();
        if (strcmp(n, "signals_seen") == 0)      return omg_builtin_signals_seen();
        if (strcmp(n, "terminal_group") == 0)    return omg_builtin_terminal_group();
        if (strcmp(n, "user_ids") == 0)          return omg_builtin_user_ids();
        if (strcmp(n, "system_authorities") == 0) return omg_builtin_system_authorities();
        if (strcmp(n, "stdin_readline") == 0)    return omg_builtin_stdin_readline();
        if (strcmp(n, "stdin_read") == 0)        return omg_builtin_stdin_read();
        if (strcmp(n, "stdin_read_bytes") == 0)  return omg_builtin_stdin_read_bytes();
        if (strcmp(n, "stdin_read_key") == 0)    return omg_builtin_stdin_read_key();
        if (strcmp(n, "time_ms") == 0)           return omg_builtin_time_ms();
        if (strcmp(n, "time_zone") == 0)         return omg_builtin_time_zone();
        if (strcmp(n, "clock_ms") == 0)          return omg_builtin_clock_ms();
        if (strcmp(n, "time_us") == 0)           return omg_builtin_time_us();
        if (strcmp(n, "clock_us") == 0)          return omg_builtin_clock_us();
        if (strcmp(n, "executable_path") == 0)   return omg_builtin_executable_path();
        if (strcmp(n, "fork") == 0)              return omg_builtin_fork();
        if (strcmp(n, "tcp_pair") == 0)          return omg_builtin_tcp_pair();
        if (strcmp(n, "interrupted") == 0)       return omg_builtin_interrupted();
        if (strcmp(n, "traceback") == 0)         return omg_builtin_traceback();
    }
    if (argc == 1) {
        if (strcmp(n, "print") == 0)           return omg_builtin_print(a[0]);
        if (strcmp(n, "sleep_ms") == 0)        return omg_builtin_sleep_ms(a[0]);
        if (strcmp(n, "stdin_set_raw") == 0)   return omg_builtin_stdin_set_raw(a[0]);
        if (strcmp(n, "pty_spawn") == 0)       return omg_builtin_pty_spawn(a[0]);
        if (strcmp(n, "pty_read") == 0)        return omg_builtin_pty_read(a[0]);
        if (strcmp(n, "pty_close") == 0)       return omg_builtin_pty_close(a[0]);
        if (strcmp(n, "ffi_open") == 0)        return omg_builtin_ffi_open(a[0]);
        if (strcmp(n, "ffi_close") == 0)       return omg_builtin_ffi_close(a[0]);
        if (strcmp(n, "ffi_alloc") == 0)       return omg_builtin_ffi_alloc(a[0]);
        if (strcmp(n, "ffi_free") == 0)        return omg_builtin_ffi_free(a[0]);
        if (strcmp(n, "ffi_callback_free") == 0) return omg_builtin_ffi_callback_free(a[0]);
    }
    if (argc == 2) {
        if (strcmp(n, "add_wrap") == 0)        return omg_builtin_add_wrap(a[0], a[1]);
        if (strcmp(n, "sub_wrap") == 0)        return omg_builtin_sub_wrap(a[0], a[1]);
        if (strcmp(n, "mul_wrap") == 0)        return omg_builtin_mul_wrap(a[0], a[1]);
        if (strcmp(n, "mul_high") == 0)        return omg_builtin_mul_high(a[0], a[1]);
        if (strcmp(n, "pow") == 0)        return omg_builtin_pow(a[0], a[1]);
        if (strcmp(n, "binary") == 0)     return omg_builtin_binary2(a[0], a[1]);
        if (strcmp(n, "has_key") == 0)    return omg_has_key(a[0], a[1]);
        if (strcmp(n, "_omg_has") == 0)   return omg_has_item(a[0], a[1]);
        if (strcmp(n, "same") == 0)       return omg_builtin_same(a[0], a[1]);
        if (strcmp(n, "list_repeat") == 0) return omg_list_repeat(a[0], a[1]);
        if (strcmp(n, "bytes_repeat") == 0) return omg_builtin_bytes_repeat(a[0], a[1]);
        if (strcmp(n, "append") == 0)     return omg_builtin_append(a[0], a[1]);
        if (strcmp(n, "list_pop") == 0)   return omg_builtin_list_pop2(a[0], a[1]);
        if (strcmp(n, "list_truncate") == 0) return omg_builtin_list_truncate(a[0], a[1]);
        if (strcmp(n, "dict_delete") == 0) return omg_builtin_dict_delete(a[0], a[1]);
        if (strcmp(n, "str_find") == 0)   return omg_builtin_str_find2(a[0], a[1]);
        if (strcmp(n, "bytes_find") == 0) return omg_builtin_bytes_find2(a[0], a[1]);
        if (strcmp(n, "list_join") == 0)  return omg_builtin_list_join(a[0], a[1]);
        if (strcmp(n, "chmod") == 0)      return omg_builtin_chmod(a[0], a[1]);
        if (strcmp(n, "file_rename") == 0) return omg_builtin_file_rename(a[0], a[1]);
        if (strcmp(n, "file_open") == 0)  return omg_builtin_file_open(a[0], a[1]);
        if (strcmp(n, "file_info") == 0)  return omg_builtin_file_info2(a[0], a[1]);
        if (strcmp(n, "file_write") == 0) return omg_builtin_file_write(a[0], a[1]);
        if (strcmp(n, "file_seek") == 0)  return omg_builtin_file_seek(a[0], a[1]);
        if (strcmp(n, "call_builtin") == 0) return omg_call_builtin(a[0], a[1]);
        if (strcmp(n, "tcp_listen") == 0)  return omg_builtin_tcp_listen(a[0], a[1]);
        if (strcmp(n, "udp_open") == 0)    return omg_builtin_udp_open(a[0], a[1]);
        if (strcmp(n, "udp_set") == 0)     return omg_builtin_udp_set(a[0], a[1]);
        if (strcmp(n, "terminal_settings") == 0) return omg_builtin_terminal_settings2(a[0], a[1]);
        if (strcmp(n, "udp_recv") == 0)    return omg_builtin_udp_recv(a[0], a[1]);
        if (strcmp(n, "tcp_connect") == 0) return omg_builtin_tcp_connect(a[0], a[1]);
        if (strcmp(n, "value_to_bytes") == 0) return omg_builtin_value_to_bytes2(a[0], a[1]);
        if (strcmp(n, "bytes_to_value") == 0) return omg_builtin_bytes_to_value2(a[0], a[1]);
        if (strcmp(n, "make_link") == 0)   return omg_builtin_make_link(a[0], a[1]);
        if (strcmp(n, "file_set_mtime") == 0) return omg_builtin_file_set_mtime(a[0], a[1]);
        if (strcmp(n, "make_hard_link") == 0) return omg_builtin_make_hard_link(a[0], a[1]);
        if (strcmp(n, "make_fifo") == 0)   return omg_builtin_make_fifo(a[0], a[1]);
        if (strcmp(n, "file_truncate") == 0) return omg_builtin_file_truncate(a[0], a[1]);
        if (strcmp(n, "process_start") == 0) return omg_builtin_process_start(a[0], a[1]);
        if (strcmp(n, "process_exec") == 0) return omg_builtin_process_exec(a[0], a[1]);
        if (strcmp(n, "process_nice") == 0) return omg_builtin_process_nice2(a[0], a[1]);
        if (strcmp(n, "process_wait") == 0)  return omg_builtin_process_wait(a[0], a[1]);
        if (strcmp(n, "process_event") == 0) return omg_builtin_process_event(a[0], a[1]);
        if (strcmp(n, "process_signal") == 0) return omg_builtin_process_signal(a[0], a[1]);
        if (strcmp(n, "signal_action") == 0) return omg_builtin_signal_action2(a[0], a[1]);
        if (strcmp(n, "process_stop") == 0)  return omg_builtin_process_stop(a[0], a[1]);
        if (strcmp(n, "process_kill") == 0)  return omg_builtin_process_kill(a[0], a[1]);
        if (strcmp(n, "tcp_read") == 0)    return omg_builtin_tcp_read(a[0], a[1]);
        if (strcmp(n, "tcp_write") == 0)   return omg_builtin_tcp_write(a[0], a[1]);
        if (strcmp(n, "tcp_nonblocking") == 0) return omg_builtin_tcp_nonblocking(a[0], a[1]);
        if (strcmp(n, "file_read") == 0)   return omg_builtin_file_read2(a[0], a[1]);
        if (strcmp(n, "pty_write") == 0)   return omg_builtin_pty_write(a[0], a[1]);
        if (strcmp(n, "audio_open") == 0)  return omg_builtin_audio_open(a[0], a[1]);
        if (strcmp(n, "audio_pause") == 0) return omg_builtin_audio_pause(a[0], a[1]);
        if (strcmp(n, "window_title") == 0) return omg_builtin_window_title(a[0], a[1]);
        if (strcmp(n, "window_cursor") == 0) return omg_builtin_window_cursor(a[0], a[1]);
        if (strcmp(n, "clipboard_set") == 0) return omg_builtin_clipboard_set(a[0], a[1]);
        if (strcmp(n, "ffi_sym") == 0)       return omg_builtin_ffi_sym(a[0], a[1]);
        if (strcmp(n, "ffi_callback") == 0)  return omg_builtin_ffi_callback(a[0], a[1]);
        if (strcmp(n, "co_make") == 0) return omg_builtin_co_make_2(a[0], a[1]);
        if (strcmp(n, "co_run") == 0) return omg_builtin_co_run_2(a[0], a[1]);
        if (strcmp(n, "co_value") == 0) return omg_builtin_co_value_2(a[0], a[1]);
        if (strcmp(n, "co_fail") == 0) return omg_builtin_co_fail(a[0], a[1]);
    }
    if (argc == 3) {
        if (strcmp(n, "_omg_fits") == 0) return omg_builtin_omg_fits(a[0], a[1], a[2]);
        if (strcmp(n, "pty_resize") == 0) return omg_builtin_pty_resize(a[0], a[1], a[2]);
        if (strcmp(n, "tcp_write") == 0)  return omg_builtin_tcp_write3(a[0], a[1], a[2]);
        if (strcmp(n, "tcp_connect") == 0) return omg_builtin_tcp_connect3(a[0], a[1], a[2]);
        if (strcmp(n, "tcp_poll") == 0)   return omg_builtin_tcp_poll(a[0], a[1], a[2]);
        if (strcmp(n, "window_open") == 0) return omg_builtin_window_open(a[0], a[1], a[2]);
        if (strcmp(n, "window_draw") == 0) return omg_builtin_window_draw(a[0], a[1], a[2]);
        if (strcmp(n, "audio_write") == 0) return omg_builtin_audio_write(a[0], a[1], a[2]);
        if (strcmp(n, "file_open") == 0)   return omg_builtin_file_open3(a[0], a[1], a[2]);
        if (strcmp(n, "str_find") == 0)    return omg_builtin_str_find3(a[0], a[1], a[2]);
        if (strcmp(n, "bytes_find") == 0)  return omg_builtin_bytes_find3(a[0], a[1], a[2]);
        if (strcmp(n, "ffi_call") == 0)    return omg_builtin_ffi_call(a[0], a[1], a[2]);
        if (strcmp(n, "ffi_read") == 0)    return omg_builtin_ffi_read(a[0], a[1], a[2]);
        if (strcmp(n, "file_set_owner") == 0) return omg_builtin_file_set_owner(a[0], a[1], a[2]);
        if (strcmp(n, "file_set_times") == 0) return omg_builtin_file_set_times(a[0], a[1], a[2]);
        if (strcmp(n, "process_limit") == 0) return omg_builtin_process_limit3(a[0], a[1], a[2]);
    }
    if (argc == 4) {
        if (strcmp(n, "file_set_times") == 0) return omg_builtin_file_set_times4(a[0], a[1], a[2], a[3]);
        if (strcmp(n, "ffi_write") == 0)   return omg_builtin_ffi_write(a[0], a[1], a[2], a[3]);
        if (strcmp(n, "udp_send") == 0)    return omg_builtin_udp_send(a[0], a[1], a[2], a[3]);
    }
    if (argc == 5) {
        if (strcmp(n, "bytes_copy") == 0) return omg_builtin_bytes_copy(a[0], a[1], a[2], a[3], a[4]);
        if (strcmp(n, "_omg_digest") == 0) return omg_builtin_digest(a[0], a[1], a[2], a[3], a[4]);
        if (strcmp(n, "_omg_cipher") == 0) return omg_builtin_cipher(a[0], a[1], a[2], a[3], a[4]);
    }
    omg_panicf("TypeError", "there is no builtin %s that takes %d argument(s)", n, argc);
    return omg_none(); /* unreachable */
}

/* === Program entry ==========================================================
 * The generated code ends with
 *
 *     int main(int argc, char **argv) { return omg_start(argc, argv, omg_main); }
 *
 * where omg_main() holds the program's top-level statements.
 * omg_start() is the per-platform start-up:
 *
 *   POSIX    line-buffer stdout, then run omg_main.
 *   Windows  binary stdio (no "\r\n" translation), a console that
 *            understands ANSI escapes and UTF-8, the command line as
 *            UTF-8 (the `argv` Windows hands to main is in the legacy
 *            code page), and omg_main on a thread with a 64 MiB stack,
 *            because the main thread's stack size is fixed by the
 *            linker (1 or 2 MiB) and OMG recursion uses the C stack.
 */
typedef int (*OmgEntry)(int argc, char **argv);

#ifdef _WIN32
static UINT omg_saved_output_cp = 0;

static void omg_os_restore_output_cp(void) {
    if (omg_saved_output_cp != 0) SetConsoleOutputCP(omg_saved_output_cp);
}

typedef struct {
    OmgEntry entry;
    int argc;
    char **argv;
    int rc;
} OmgMainArgs;

static DWORD WINAPI omg_main_thread(LPVOID p) {
    OmgMainArgs *a = (OmgMainArgs *)p;
    a->rc = a->entry(a->argc, a->argv);
    return 0;
}

static int omg_start(int argc, char **argv, OmgEntry entry) {
    _setmode(_fileno(stdin), _O_BINARY);
    _setmode(_fileno(stdout), _O_BINARY);
    _setmode(_fileno(stderr), _O_BINARY);

    /* Windows Terminal interprets ANSI escapes already; the classic
     * console host has to be asked. Fails harmlessly on a pipe. */
    DWORD which[2] = {STD_OUTPUT_HANDLE, STD_ERROR_HANDLE};
    for (int i = 0; i < 2; i++) {
        HANDLE h = GetStdHandle(which[i]);
        DWORD mode = 0;
        if (h != NULL && h != INVALID_HANDLE_VALUE && GetConsoleMode(h, &mode)) {
            SetConsoleMode(h, mode | ENABLE_VIRTUAL_TERMINAL_PROCESSING);
        }
    }
    /* OMG strings are UTF-8 and are written as bytes, so the console
     * must decode UTF-8. The code page belongs to the console, not to
     * this process: put the old one back on exit. */
    UINT cp = GetConsoleOutputCP();
    if (cp != 0 && cp != CP_UTF8 && SetConsoleOutputCP(CP_UTF8)) {
        omg_saved_output_cp = cp;
        atexit(omg_os_restore_output_cp);
    }

    int wargc = 0;
    LPWSTR *wargv = CommandLineToArgvW(GetCommandLineW(), &wargc);
    if (wargv != NULL && wargc > 0) {
        char **u = (char **)malloc(((size_t)wargc + 1) * sizeof(char *));
        if (u) {
            for (int i = 0; i < wargc; i++) {
                u[i] = omg_os_utf8(wargv[i]);
                if (!u[i]) u[i] = (char *)"";
            }
            u[wargc] = NULL;
            argc = wargc;
            argv = u;
        }
        LocalFree(wargv);
    }

    OmgMainArgs a;
    a.entry = entry;
    a.argc = argc;
    a.argv = argv;
    a.rc = 0;
    HANDLE t = CreateThread(NULL, (SIZE_T)64 * 1024 * 1024, omg_main_thread, &a,
                            STACK_SIZE_PARAM_IS_A_RESERVATION, NULL);
    if (t == NULL) return entry(argc, argv);
    WaitForSingleObject(t, INFINITE);
    CloseHandle(t);
    return a.rc;
}
#else
static int omg_start(int argc, char **argv, OmgEntry entry) {
    /* Line-buffered even when piped, the way Rust's println! flushes
     * on "\n". Matters for error tests, where a panic on stderr must
     * come AFTER the emits before it. */
    setvbuf(stdout, NULL, _IOLBF, 0);
    return entry(argc, argv);
}
#endif
