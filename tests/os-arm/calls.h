/* calls.h: raw programs written for x86-64 make their system calls on 64-bit
 * ARM. tests/os-arm.sh puts this in the place of i__syscall of raw_rt.h.
 *
 * Most calls have only another number: ARM_CALLS, which the test makes from the
 * headers of both. ARM came later, and what was old by then has no call of its
 * own there. A newer one does it, as in every C library. Two structs and a few
 * flags for open are different too. */

#define HERE -100                       /* AT_FDCWD */

static const short arm_calls[] = { ARM_CALLS };

/* O_DIRECTORY, O_NOFOLLOW, O_DIRECT and O_LARGEFILE. Each way is the same. */
static W open_flags(W f) {
    W same = f & ~(W)0x3C000;
    return same | (f & 0xC000) << 2 | (f & 0x30000) >> 2;
}

static W raw_stat(W r, unsigned *from, W to) {
    unsigned *t = (unsigned *)to;
    if (r != 0) return r;
    *(W *)(t + 4) = from[5];            /* names; device and number are the same */
    t[6] = from[4], t[7] = from[6], t[8] = from[7], t[9] = 0;
    for (int i = 0; i < 4; i++) t[i] = from[i];
    *(W *)(t + 10) = *(W *)(from + 8);
    *(W *)(t + 12) = *(W *)(from + 12); /* size */
    *(W *)(t + 14) = from[14];
    for (int i = 16; i < 30; i++) t[i] = from[i];
    for (int i = 30; i < 36; i++) t[i] = 0;
    return 0;
}

static W wait_epoll(W e, W to, W most, W ms, W mask, W size) {
    static struct { unsigned events, none; W data; } got[64];
    if ((int)most > 64) most = 64;
    W n = raw_syscall(22, e, (int)most > 0 && to >= 4096 ? (W)got : to, most, ms, mask, size);
    for (int i = 0; i < (int)n; i++) {
        unsigned *t = (unsigned *)(to + i * 12);
        t[0] = got[i].events, t[1] = got[i].data, t[2] = got[i].data >> 32;
    }
    return n;
}

/* ulimits writes a handler in machine code: `mov rax, address`, `inc dword [rax]`. */
static unsigned *counts[65];
static void counted(int sig) { ++*counts[sig]; }

static W i__syscall(W n, W a, W b, W c, W d, W e, W f) {
    W pair[2];
    unsigned st[32];
    switch (n) {
    case 2: return raw_syscall(56, HERE, a, open_flags(b), c, 0, 0);
    case 257: return raw_syscall(56, a, b, open_flags(c), d, 0, 0);
    case 85: return raw_syscall(56, HERE, a, 01101, b, 0, 0);
    case 4: return raw_stat(raw_syscall(79, HERE, a, (W)st, 0, 0, 0), st, b);
    case 5: return raw_stat(raw_syscall(80, a, (W)st, 0, 0, 0, 0), st, b);
    case 6: return raw_stat(raw_syscall(79, HERE, a, (W)st, 0x100, 0, 0), st, b);
    case 262: return raw_stat(raw_syscall(79, a, b, (W)st, d, 0, 0), st, c);
    case 7:
        pair[0] = (int)c / 1000, pair[1] = (int)c % 1000 * 1000000;
        return raw_syscall(73, a, b, (int)c < 0 ? 0 : (W)pair, 0, 8, 0);
    case 23:
        if (e) pair[0] = ((W *)e)[0], pair[1] = ((W *)e)[1] * 1000;
        n = raw_syscall(72, a, b, c, d, e ? (W)pair : 0, 0);
        if (e) ((W *)e)[0] = pair[0], ((W *)e)[1] = pair[1] / 1000;
        return n;
    case 13:
        if (b && *(W *)b > 1 && *(unsigned short *)*(W *)b == 0xB848) {
            W act[4] = { (W)counted, ((W *)b)[1] & ~(W)0x04000000, 0, ((W *)b)[3] };
            counts[a] = *(unsigned **)(*(W *)b + 2);
            return raw_syscall(134, a, (W)act, c, d, 0, 0);
        }
        break;
    case 21: return raw_syscall(48, HERE, a, b, 0, 0, 0);
    case 22: return raw_syscall(59, a, 0, 0, 0, 0, 0);
    case 33:
        if ((int)a != (int)b) return raw_syscall(24, a, b, 0, 0, 0, 0);
        n = raw_syscall(25, a, 1, 0, 0, 0, 0);
        return (int)n < 0 ? n : b;
    case 34: return raw_syscall(73, 0, 0, 0, 0, 8, 0);
    case 37: {
        W t[4] = { 0, 0, a, 0 }, was[4] = { 0 };
        raw_syscall(103, 0, (W)t, (W)was, 0, 0, 0);
        return was[2] + (was[3] > 0);
    }
    case 56: return raw_syscall(220, a, b, c, e, d, 0);
    case 57: case 58: return raw_syscall(220, 17, 0, 0, 0, 0, 0);
    case 72:
        if (b == 4) c = open_flags(c);
        n = raw_syscall(25, a, b, c, 0, 0, 0);
        return b == 3 && (int)n >= 0 ? open_flags(n) : n;
    case 82: return raw_syscall(38, HERE, a, HERE, b, 0, 0);
    case 83: return raw_syscall(34, HERE, a, b, 0, 0, 0);
    case 84: return raw_syscall(35, HERE, a, 0x200, 0, 0, 0);
    case 86: return raw_syscall(37, HERE, a, HERE, b, 0, 0);
    case 87: return raw_syscall(35, HERE, a, 0, 0, 0, 0);
    case 88: return raw_syscall(36, a, HERE, b, 0, 0, 0);
    case 89: return raw_syscall(78, HERE, a, b, c, 0, 0);
    case 90: return raw_syscall(53, HERE, a, b, 0, 0, 0);
    case 92: return raw_syscall(54, HERE, a, b, c, 0, 0);
    case 94: return raw_syscall(54, HERE, a, b, c, 0x100, 0);
    case 111: return raw_syscall(155, 0, 0, 0, 0, 0, 0);
    case 132: case 235: case 261: {
        W base = n == 261 ? a : HERE, path = n == 261 ? b : a, in = n == 261 ? c : b, t[4];
        if (in && in < 4096) return raw_syscall(88, base, path, in, 0, 0, 0);
        if (in) for (int i = 0; i < 2; i++) {
            t[i * 2] = ((W *)in)[n == 132 ? i : i * 2];
            t[i * 2 + 1] = n == 132 ? 0 : ((W *)in)[i * 2 + 1] * 1000;
        }
        return raw_syscall(88, base, path, in ? (W)t : 0, 0, 0, 0);
    }
    case 133: return raw_syscall(33, HERE, a, b, c, 0, 0);
    case 201:
        raw_syscall(113, 5, (W)pair, 0, 0, 0, 0);
        if (a) *(W *)a = pair[0];
        return pair[0];
    case 213: return (int)a <= 0 ? -22 : raw_syscall(20, 0, 0, 0, 0, 0, 0);
    case 232: return wait_epoll(a, b, c, d, 0, 8);
    case 281: return wait_epoll(a, b, c, d, e, f);
    case 233: {
        struct { unsigned events, none; W data; } ev = { 0 };
        if (d < 4096 || c == 2) return raw_syscall(21, a, b, c, d, 0, 0);
        ev.events = *(unsigned *)d, ev.data = (W)*(unsigned *)(d + 4) | (W)*(unsigned *)(d + 8) << 32;
        return raw_syscall(21, a, b, c, (W)&ev, 0, 0);
    }
    case 253: return raw_syscall(26, 0, 0, 0, 0, 0, 0);
    case 282: return raw_syscall(74, a, b, c, 0, 0, 0);
    case 284: return raw_syscall(19, a, 0, 0, 0, 0, 0);
    }
    if (n < (sizeof arm_calls / sizeof *arm_calls)) {
        if (arm_calls[n] < 0) return -38;
        n = arm_calls[n];
    }
    return raw_syscall(n, a, b, c, d, e, f);
}
