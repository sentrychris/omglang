/* raw_rt.h: what raw-mode programs through C stand on (src/backends/raw-c.omg):
 * the intrinsics of raw mode (docs/12-raw-mode.md) for x86-64 and 64-bit ARM.
 * No C library. `omg --build --raw --target c` compiles with
 *
 *   -O2 -ffreestanding -fno-builtin -fno-strict-aliasing -fno-stack-protector
 *   -nostdlib -static      and -lgcc after the C file
 *
 * and gcc also needs -fno-tree-loop-distribute-patterns, or it makes a call
 * of memcpy out of the loop that is memcpy; for 64-bit ARM both compilers need
 * -mno-outline-atomics. libgcc is a part of the compiler and needs no C library:
 * clang takes a division of 128-bit numbers from it when it works out a loop.
 */
#include <stdint.h>

typedef uint64_t W;             /* every value of raw mode */
typedef int64_t S;

#define ALWAYS static inline __attribute__((always_inline, unused))
#define HELPER static __attribute__((unused))

/* --- numbers ----------------------------------------------------------- */

/* Division by zero ends in a processor exception, as on x86-64; there the
 * smallest number divided by -1 does too, here it wraps. */
ALWAYS W divide(W a, W b) {
    if (b == 0) __builtin_trap();
    return b == ~0ull ? 0 - a : (W)((S)a / (S)b);
}
ALWAYS W remain(W a, W b) {
    if (b == 0) __builtin_trap();
    return b == ~0ull ? 0 : (W)((S)a % (S)b);
}
ALWAYS W i__udiv(W a, W b) { if (b == 0) __builtin_trap(); return a / b; }
ALWAYS W i__umod(W a, W b) { if (b == 0) __builtin_trap(); return a % b; }
ALWAYS W i__ult(W a, W b) { return a < b; }
ALWAYS W i__lsr(W a, W n) { return a >> (n & 63); }
ALWAYS W i__mulhi(W a, W b) { return (W)(((unsigned __int128)a * b) >> 64); }

/* The bits of a double. A macro, so that a kernel that is built without
 * float registers never sees a function that has a double. */
typedef union { W w; double d; } raw_double;
typedef union { uint32_t w; float f; } raw_float;
#define D(x) (((raw_double){ .w = (x) }).d)
#define BITS(x) (((raw_double){ .d = (x) }).w)
#define i__fadd(a, b) BITS(D(a) + D(b))
#define i__fsub(a, b) BITS(D(a) - D(b))
#define i__fmul(a, b) BITS(D(a) * D(b))
#define i__fdiv(a, b) BITS(D(a) / D(b))
#define i__flt(a, b) ((W)(D(a) < D(b)))
#define i__fle(a, b) ((W)(D(a) <= D(b)))
#define i__feq(a, b) ((W)(D(a) == D(b)))
#define i__i2f(a) BITS((double)(S)(a))
/* What does not fit gives the smallest number, as cvttsd2si does. */
#define i__f2i(a) (D(a) >= -9223372036854775808.0 && D(a) < 9223372036854775808.0 ? (W)(S)D(a) : 1ull << 63)
#define i__f64_to_f32(a) ((W)((raw_float){ .f = (float)D(a) }).w)
#define i__f32_to_f64(a) BITS((double)((raw_float){ .w = (uint32_t)(a) }).f)

/* --- memory ------------------------------------------------------------ */

#define AT(type, p) (*(volatile type *)(uintptr_t)(p))

/* A core of x86-64 shows the others what it writes in the order it was
 * written in, and reads in order too. One of 64-bit ARM does neither, and a
 * program for several cores that was written for x86-64 relies on it all over.
 * With RAW_ORDERED every __peek and __poke and every global variable is read
 * by a load-acquire and written by a store-release, which gives the same
 * order. Those instructions want an address that is a multiple of their size;
 * for others a barrier does it. __memcpy and __memset stay as they are: they
 * are in order against the __peek and __poke before and after them. */
#if defined(__aarch64__) && defined(RAW_ORDERED)
#define FIT(type, p) __builtin_expect(((p) & (sizeof(type) - 1)) == 0, 1)
#define ORDERED(type, name) \
    ALWAYS W i__peek##name(W p) { \
        if (FIT(type, p)) return __atomic_load_n((type *)(uintptr_t)p, __ATOMIC_ACQUIRE); \
        W v = AT(type, p); \
        __asm__ volatile("dmb ishld" : : : "memory"); \
        return v; \
    } \
    ALWAYS W i__poke##name(W p, W v) { \
        if (FIT(type, p)) { __atomic_store_n((type *)(uintptr_t)p, (type)v, __ATOMIC_RELEASE); return 0; } \
        __asm__ volatile("dmb ish" : : : "memory"); \
        AT(type, p) = (type)v; \
        return 0; \
    }
ORDERED(uint8_t, 8)
ORDERED(uint16_t, 16)
ORDERED(uint32_t, 32)
ORDERED(uint64_t, 64)
#define GET(v) __atomic_load_n(&(v), __ATOMIC_ACQUIRE)
#define PUT(v, to) __atomic_store_n(&(v), (to), __ATOMIC_RELEASE)
#else
ALWAYS W i__peek8(W p) { return AT(uint8_t, p); }
ALWAYS W i__peek16(W p) { return AT(uint16_t, p); }
ALWAYS W i__peek32(W p) { return AT(uint32_t, p); }
ALWAYS W i__peek64(W p) { return AT(uint64_t, p); }
ALWAYS W i__poke8(W p, W v) { AT(uint8_t, p) = (uint8_t)v; return 0; }
ALWAYS W i__poke16(W p, W v) { AT(uint16_t, p) = (uint16_t)v; return 0; }
ALWAYS W i__poke32(W p, W v) { AT(uint32_t, p) = (uint32_t)v; return 0; }
ALWAYS W i__poke64(W p, W v) { AT(uint64_t, p) = v; return 0; }
#define GET(v) (v)
#define PUT(v, to) ((v) = (to))
#endif

/* For a compiler that writes a call of them by itself. */
void *memcpy(void *to, const void *from, __SIZE_TYPE__ n);
void *memmove(void *to, const void *from, __SIZE_TYPE__ n);
void *memset(void *to, int byte, __SIZE_TYPE__ n);
int memcmp(const void *a, const void *b, __SIZE_TYPE__ n);

/* Forwards, also when the two overlap: from + 1 to from repeats a byte. */
HELPER W i__memcpy(W to, W from, W n) {
#if defined(__x86_64__)
    __asm__ volatile("rep movsb" : "+D"(to), "+S"(from), "+c"(n) : : "memory");
#else
    if (to - from >= 64 && n >= 16) {           /* no word is read after it was written */
        while (to & 7) { AT(uint8_t, to) = AT(uint8_t, from); to++; from++; n--; }
        if ((from & 7) == 0) {
            for (; n >= 64; n -= 64)
                __asm__ volatile(
                    "ldp x4, x5, [%1], #16\n ldp x6, x7, [%1], #16\n ldp x8, x9, [%1], #16\n ldp x10, x11, [%1], #16\n"
                    "stp x4, x5, [%0], #16\n stp x6, x7, [%0], #16\n stp x8, x9, [%0], #16\n stp x10, x11, [%0], #16"
                    : "+r"(to), "+r"(from) : : "x4", "x5", "x6", "x7", "x8", "x9", "x10", "x11", "memory");
            for (; n >= 8; n -= 8) { AT(uint64_t, to) = AT(uint64_t, from); to += 8; from += 8; }
        } else {
            for (; n >= 8; n -= 8) { W v; __asm__ volatile("ldr %0, [%1], #8\n str %0, [%2], #8" : "=&r"(v), "+r"(from), "+r"(to) : : "memory"); }
        }
    }
    for (; n; n--) { AT(uint8_t, to) = AT(uint8_t, from); to++; from++; }
#endif
    return 0;
}
HELPER W i__memset(W to, W byte, W n) {
#if defined(__x86_64__)
    __asm__ volatile("rep stosb" : "+D"(to), "+c"(n) : "a"(byte) : "memory");
#else
    byte = (byte & 255) * 0x0101010101010101ull;
    for (; n && (to & 7); n--) { AT(uint8_t, to) = (uint8_t)byte; to++; }
    for (; n >= 64; n -= 64)
        __asm__ volatile("stp %1, %1, [%0], #16\n stp %1, %1, [%0], #16\n stp %1, %1, [%0], #16\n stp %1, %1, [%0], #16" : "+r"(to) : "r"(byte) : "memory");
    for (; n >= 8; n -= 8) { AT(uint64_t, to) = byte; to += 8; }
    for (; n; n--) { AT(uint8_t, to) = (uint8_t)byte; to++; }
#endif
    return 0;
}
HELPER W i__memcpy64(W to, W from, W count) {
#if defined(__aarch64__)
    if (to - from >= 64 && ((to | from) & 7) == 0) return i__memcpy(to, from, count * 8);
#endif
    for (; count; count--) { AT(uint64_t, to) = AT(uint64_t, from); to += 8; from += 8; }
    return 0;
}
HELPER W i__memcpy32(W to, W from, W count) {
#if defined(__aarch64__)
    if (to - from >= 64 && ((to ^ from) & 7) == 0 && count >= 8) {
        if (to & 4) { AT(uint32_t, to) = AT(uint32_t, from); to += 4; from += 4; count--; }
        W pairs = count / 2;
        i__memcpy64(to, from, pairs);
        to += pairs * 8; from += pairs * 8; count &= 1;
    }
#endif
    for (; count; count--) { AT(uint32_t, to) = AT(uint32_t, from); to += 4; from += 4; }
    return 0;
}
HELPER W i__memset32(W to, W word, W count) {
#if defined(__aarch64__)
    if (count && (to & 4)) { AT(uint32_t, to) = (uint32_t)word; to += 4; count--; }
    word = (word & 0xffffffffull) * 0x100000001ull;
    for (; count >= 16; count -= 16)
        __asm__ volatile("stp %1, %1, [%0], #16\n stp %1, %1, [%0], #16\n stp %1, %1, [%0], #16\n stp %1, %1, [%0], #16" : "+r"(to) : "r"(word) : "memory");
#endif
    for (; count; count--) { AT(uint32_t, to) = (uint32_t)word; to += 4; }
    return 0;
}
HELPER W i__memcmp(W a, W b, W n) {
    for (; n; n--, a++, b++) {
        uint8_t x = AT(uint8_t, a), y = AT(uint8_t, b);
        if (x != y) return x > y ? 1 : ~0ull;
    }
    return 0;
}

void *memcpy(void *to, const void *from, __SIZE_TYPE__ n) { i__memcpy((W)to, (W)from, n); return to; }
void *memset(void *to, int byte, __SIZE_TYPE__ n) { i__memset((W)to, (W)byte, n); return to; }
void *memmove(void *to, const void *from, __SIZE_TYPE__ n) {
    if ((W)to - (W)from >= n) { i__memcpy((W)to, (W)from, n); return to; }
    while (n--) AT(uint8_t, (W)to + n) = AT(uint8_t, (W)from + n);
    return to;
}
int memcmp(const void *a, const void *b, __SIZE_TYPE__ n) { return (int)(S)i__memcmp((W)a, (W)b, n); }

/* --- atomic operations: each is a full barrier ------------------------- */

#define WORD(p) ((W *)(uintptr_t)(p))
ALWAYS W i__mfence(void) { __atomic_thread_fence(__ATOMIC_SEQ_CST); return 0; }
ALWAYS W i__sync_code(W p, W n) { __builtin___clear_cache((char *)p, (char *)p + n); return 0; }
#if defined(__aarch64__)
/* A load-acquire and a store-release still let what is around them pass
 * into the middle; a lock of x86-64 does not. */
#define FULL() __asm__ volatile("dmb ish" : : : "memory")
#else
#define FULL() ((void)0)
#endif
ALWAYS W i__xchg(W p, W v) { W r = __atomic_exchange_n(WORD(p), v, __ATOMIC_SEQ_CST); FULL(); return r; }
ALWAYS W i__xadd(W p, W v) { W r = __atomic_fetch_add(WORD(p), v, __ATOMIC_SEQ_CST); FULL(); return r; }
ALWAYS W i__cmpxchg(W p, W expected, W v) {
    __atomic_compare_exchange_n(WORD(p), &expected, v, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
    FULL();
    return expected;
}

/* --- calls ------------------------------------------------------------- */

#define F(...) ((W (*)(__VA_ARGS__))(uintptr_t)f)
ALWAYS W i__icall0(W f) { return F(void)(); }
ALWAYS W i__icall1(W f, W a) { return F(W)(a); }
ALWAYS W i__icall2(W f, W a, W b) { return F(W, W)(a, b); }
ALWAYS W i__icall3(W f, W a, W b, W c) { return F(W, W, W)(a, b, c); }
ALWAYS W i__icall4(W f, W a, W b, W c, W d) { return F(W, W, W, W)(a, b, c, d); }
ALWAYS W i__icall5(W f, W a, W b, W c, W d, W e) { return F(W, W, W, W, W)(a, b, c, d, e); }
ALWAYS W i__icall6(W f, W a, W b, W c, W d, W e, W g) { return F(W, W, W, W, W, W)(a, b, c, d, e, g); }
ALWAYS W i__icall8(W f, W a, W b, W c, W d, W e, W g, W h, W i) { return F(W, W, W, W, W, W, W, W)(a, b, c, d, e, g, h, i); }
ALWAYS W i__icall10(W f, W a, W b, W c, W d, W e, W g, W h, W i, W j, W k) {
    return F(W, W, W, W, W, W, W, W, W, W)(a, b, c, d, e, g, h, i, j, k);
}
#undef F

/* --- the processor ----------------------------------------------------- */

#define asm_0(text) __asm__ volatile(text : : : "memory")
#define asm_1(text, v) __asm__ volatile(text : : "r"(v) : "memory")

#if defined(__aarch64__)

#define asm_mrs(name, to) __asm__ volatile("mrs %0, " name : "=r"(to) : : "memory")
#define asm_msr(name, v) __asm__ volatile("msr " name ", %0" : : "r"((W)(v)) : "memory")

#define i__fsqrt(a) ({ double r_; __asm__("fsqrt %d0, %d1" : "=w"(r_) : "w"(D(a))); BITS(r_); })

ALWAYS W i__rsp(void) { W r; __asm__ volatile("mov %0, sp" : "=r"(r)); return r; }
ALWAYS W i__rbp(void) { W r; __asm__ volatile("mov %0, x29" : "=r"(r)); return r; }
ALWAYS W i__brk(void) { __asm__ volatile("brk #0"); return 0; }
ALWAYS W i__pause(void) { __asm__ volatile("yield" : : : "memory"); return 0; }
ALWAYS W i__cli(void) { __asm__ volatile("msr daifset, #2" : : : "memory"); return 0; }
ALWAYS W i__sti(void) { __asm__ volatile("msr daifclr, #2" : : : "memory"); return 0; }
/* On x86-64 `sti; hlt` loses no interrupt. Here one that waits ends the
 * wfi also while interrupts are off: turn them on after it. */
ALWAYS W i__hlt(void) { __asm__ volatile("dsb sy\n wfi" : : : "memory"); return 0; }
/* Bit 9 is whether interrupts are on, as it is there. */
ALWAYS W i__get_rflags(void) { W r; __asm__ volatile("mrs %0, daif" : "=r"(r) : : "memory"); return ((~r >> 7) & 1) << 9; }
/* A clock of 24 MHz or so, the same on all processors. */
ALWAYS W i__rdtsc(void) { W r; __asm__ volatile("isb\n mrs %0, cntvct_el0" : "=r"(r) : : "memory"); return r; }

/* Raw programs call Linux by the numbers of x86-64. */
HELPER W raw_syscall(W n, W a, W b, W c, W d, W e, W f) {
    register W x8 __asm__("x8") = n, x0 __asm__("x0") = a, x1 __asm__("x1") = b, x2 __asm__("x2") = c;
    register W x3 __asm__("x3") = d, x4 __asm__("x4") = e, x5 __asm__("x5") = f;
    __asm__ volatile("svc #0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2), "r"(x3), "r"(x4), "r"(x5) : "memory");
    return x0;
}
HELPER W i__syscall(W n, W a, W b, W c, W d, W e, W f) {
    static const short numbers[][2] = {
        { 0, 63 }, { 1, 64 }, { 3, 57 }, { 8, 62 }, { 9, 222 }, { 10, 226 }, { 11, 215 }, { 12, 214 }, { 16, 29 },
        { 24, 124 }, { 35, 101 }, { 39, 172 }, { 60, 93 }, { 228, 113 }, { 231, 94 }, { 257, 56 }, { 318, 278 },
    };
    for (unsigned i = 0; i < sizeof numbers / sizeof *numbers; i++)
        if ((W)numbers[i][0] == n) return raw_syscall((W)numbers[i][1], a, b, c, d, e, f);
    return (W)-38;              /* ENOSYS */
}

#elif defined(__x86_64__)

#define i__fsqrt(a) ({ double r_; __asm__("sqrtsd %1, %0" : "=x"(r_) : "x"(D(a))); BITS(r_); })

ALWAYS W i__rsp(void) { W r; __asm__ volatile("mov %%rsp, %0" : "=r"(r)); return r; }
ALWAYS W i__rbp(void) { W r; __asm__ volatile("mov %%rbp, %0" : "=r"(r)); return r; }
ALWAYS W i__brk(void) { __asm__ volatile("int3"); return 0; }
ALWAYS W i__pause(void) { __asm__ volatile("pause" : : : "memory"); return 0; }
ALWAYS W i__cli(void) { __asm__ volatile("cli" : : : "memory"); return 0; }
ALWAYS W i__sti(void) { __asm__ volatile("sti" : : : "memory"); return 0; }
ALWAYS W i__hlt(void) { __asm__ volatile("hlt" : : : "memory"); return 0; }
ALWAYS W i__get_rflags(void) { return __builtin_ia32_readeflags_u64(); }
ALWAYS W i__rdtsc(void) { uint32_t a, d; __asm__ volatile("rdtsc" : "=a"(a), "=d"(d)); return (W)d << 32 | a; }
ALWAYS W i__fxsave(W p) { __asm__ volatile("fxsave64 (%0)" : : "r"(p) : "memory"); return 0; }
ALWAYS W i__fxrstor(W p) { __asm__ volatile("fxrstor64 (%0)" : : "r"(p) : "memory"); return 0; }
ALWAYS W i__fninit(void) { __asm__ volatile("fninit"); return 0; }
HELPER W i__cpuid(W leaf, W subleaf, W p) {
    uint32_t a = (uint32_t)leaf, b, c = (uint32_t)subleaf, d;
    __asm__ volatile("cpuid" : "+a"(a), "=b"(b), "+c"(c), "=d"(d));
    AT(uint32_t, p) = a; AT(uint32_t, p + 4) = b; AT(uint32_t, p + 8) = c; AT(uint32_t, p + 12) = d;
    return 0;
}
HELPER W i__syscall(W n, W a, W b, W c, W d, W e, W f) {
    register W r10 __asm__("r10") = d, r8 __asm__("r8") = e, r9 __asm__("r9") = f;
    __asm__ volatile("syscall" : "+a"(n) : "D"(a), "S"(b), "d"(c), "r"(r10), "r"(r8), "r"(r9) : "rcx", "r11", "memory");
    return n;
}

#else
#error "raw_rt.h knows x86-64 and 64-bit ARM"
#endif

/* --- a program for Linux ----------------------------------------------- */

W raw_globals(void);

#if defined(RAW_PROGRAM)
/* The compiler's own `main` has rules; this one has none of them. */
#define main raw_main
#if RAW_PROGRAM == 2
W raw_main(W stack);
#else
W raw_main(void);
#endif
#if defined(__aarch64__)
__asm__(".globl _start\n_start: mov x29, #0\n mov x30, #0\n mov x0, sp\n and sp, x0, #-16\n bl raw_begin");
#else
__asm__(".globl _start\n_start: xor %ebp, %ebp\n mov %rsp, %rdi\n and $-16, %rsp\n call raw_begin");
#endif
__attribute__((used, noreturn)) void raw_begin(W stack) {
    raw_globals();
#if RAW_PROGRAM == 2
    W code = raw_main(stack);
#else
    W code = raw_main();
#endif
    for (;;) i__syscall(231, code, 0, 0, 0, 0, 0);
}
#endif
