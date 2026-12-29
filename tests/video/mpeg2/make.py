#!/usr/bin/env python3
"""Makes films in MPEG-2 and MPEG-1 at random: whatever the standard allows a television film to be, in any
mixture, with random numbers in it. They look like nothing, but every rule of the format is needed for them.

    make.py OUT SEED [old]        writes OUT.pk, each picture with its length in front; old: MPEG-1
    make.py --raw OUT SEED [old]  writes OUT.m2v, as other programs want it

README.md in tests/video says how they were compared with ffmpeg and how the ones here were chosen.
The tables are those of annex B of the standard (ITU-T H.262, ISO/IEC 13818-2)."""
import random, struct, sys


def row(first, text):
    """The codes for first, first + 1 and so on."""
    return {first + i: c for i, c in enumerate(text.split())}


def numbers(text):
    """Behind each number of zeros the codes for a 1, a 2 and so on after them, without the sign."""
    out, zeros = {}, 0
    for w in text.split():
        if w.endswith(":"):
            zeros, size = int(w[:-1]), 0
        else:
            size += 1
            out[zeros, size] = w
    return out


# Tables B.14 and B.15.
ZERO = numbers("""
0: 11 0100 00101 0000110 00100110 00100001 0000001010 000000011101 000000011000 000000010011 000000010000
0000000011010 0000000011001 0000000011000 0000000010111 00000000011111 00000000011110 00000000011101 00000000011100
00000000011011 00000000011010 00000000011001 00000000011000 00000000010111 00000000010110 00000000010101
00000000010100 00000000010011 00000000010010 00000000010001 00000000010000 000000000011000 000000000010111
000000000010110 000000000010101 000000000010100 000000000010011 000000000010010 000000000010001 000000000010000
1: 011 000110 00100101 0000001100 000000011011 0000000010110 0000000010101 000000000011111 000000000011110
000000000011101 000000000011100 000000000011011 000000000011010 000000000011001 0000000000010011 0000000000010010
0000000000010001 0000000000010000
2: 0101 0000100 0000001011 000000010100 0000000010100
3: 00111 00100100 000000011100 0000000010011
4: 00110 0000001111 000000010010
5: 000111 0000001001 0000000010010
6: 000101 000000011110 0000000000010100
7: 000100 000000010101
8: 0000111 000000010001
9: 0000101 0000000010001
10: 00100111 0000000010000
11: 00100011 0000000000011010
12: 00100010 0000000000011001
13: 00100000 0000000000011000
14: 0000001110 0000000000010111
15: 0000001101 0000000000010110
16: 0000001000 0000000000010101
17: 000000011111
18: 000000011010
19: 000000011001
20: 000000010111
21: 000000010110
22: 0000000011111
23: 0000000011110
24: 0000000011101
25: 0000000011100
26: 0000000011011
27: 0000000000011111
28: 0000000000011110
29: 0000000000011101
30: 0000000000011100
31: 0000000000011011
""")
ONE = numbers("""
0: 10 110 0111 11100 11101 000101 000100 1111011 1111100 00100011 00100010 11111010 11111011 11111110 11111111
00000000011111 00000000011110 00000000011101 00000000011100 00000000011011 00000000011010 00000000011001
00000000011000 00000000010111 00000000010110 00000000010101 00000000010100 00000000010011 00000000010010
00000000010001 00000000010000 000000000011000 000000000010111 000000000010110 000000000010101 000000000010100
000000000010011 000000000010010 000000000010001 000000000010000
1: 010 00110 1111001 00100111 00100000 0000000010110 0000000010101 000000000011111 000000000011110 000000000011101
000000000011100 000000000011011 000000000011010 000000000011001 0000000000010011 0000000000010010 0000000000010001
0000000000010000
2: 00101 0000111 11111100 0000001100 0000000010100
3: 00111 00100110 000000011100 0000000010011
4: 000110 11111101 000000010010
5: 000111 000000100 0000000010010
6: 0000110 000000011110 0000000000010100
7: 0000100 000000010101
8: 0000101 000000010001
9: 1111000 0000000010001
10: 1111010 0000000010000
11: 00100001 0000000000011010
12: 00100101 0000000000011001
13: 00100100 0000000000011000
14: 000000101 0000000000010111
15: 000000111 0000000000010110
16: 0000001101 0000000000010101
17: 000000011111
18: 000000011010
19: 000000011001
20: 000000010111
21: 000000010110
22: 0000000011111
23: 0000000011110
24: 0000000011101
25: 0000000011100
26: 0000000011011
27: 0000000000011111
28: 0000000000011110
29: 0000000000011101
30: 0000000000011100
31: 0000000000011011
""")
# How many blocks further (B.1).
ADDR = row(1, """
1 011 010 0011 0010 00011 00010 0000111 0000110 00001011 00001010 00001001 00001000 00000111 00000110 0000010111
0000010110 0000010101 0000010100 0000010011 0000010010 00000100011 00000100010 00000100001 00000100000 00000011111
00000011110 00000011101 00000011100 00000011011 00000011010 00000011001 00000011000
""")
# Which blocks have numbers (B.9).
PAT = row(0, """
000000001 01011 01001 001101 1101 0010111 0010011 00011111 1100 0010110 0010010 00011110 10011 00011011 00010111
00010011 1011 0010101 0010001 00011101 10001 00011001 00010101 00010001 001111 00001111 00001101 000000011 01111
00001011 00000111 000000111 1010 0010100 0010000 00011100 001110 00001110 00001100 000000010 10000 00011000 00010100
00010000 01110 00001010 00000110 000000110 10010 00011010 00010110 00010010 01101 00001001 00000101 000000101 01100
00001000 00000100 000000100 111 01010 01000 001100
""")
# A step of a vector (B.10).
MOT = row(-16, """
00000011001 00000011011 00000011101 00000011111 00000100001 00000100011 0000010011 0000010101 0000010111 00000111
00001001 00001011 0000111 00011 0011 011 1 010 0010 00010 0000110 00001010 00001000 00000110 0000010110 0000010100
0000010010 00000100010 00000100000 00000011110 00000011100 00000011010 00000011000
""")
# How many bits a mean has (B.12, B.13).
LUMA = row(0, """
100 00 01 101 110 1110 11110 111110 1111110 11111110 111111110 111111111
""")
CHROMA = row(0, """
00 01 10 110 1110 11110 111110 1111110 11111110 111111110 1111111110 1111111111
""")
# What a block has, by the kind of picture: 1 a scale of its own, 2 and 4 vectors, 8 numbers, 16 no other picture (B.2 to B.4).
TYPES = {1: {16: '1', 17: '01'}, 2: {10: '1', 8: '01', 2: '001', 16: '00011', 11: '00010', 9: '00001', 17: '000001'},
    3: {6: '10', 14: '11', 4: '010', 12: '011', 2: '0010', 10: '0011', 16: '00011', 15: '00010', 11: '000011', 13: '000010', 17: '000001'}}
SCALES = [0,1,2,3,4,5,6,7,8,10,12,14,16,18,20,22,24,28,32,36,40,44,48,52,56,64,72,80,88,96,104,112]

class W:
    def __init__(s): s.b = []
    def put(s, n, v): s.b.append(format(v, '0%db' % n)) if n else None; assert v >> n == 0, (n, v)
    def code(s, t): s.b.append(t)
    def size(s): return sum(map(len, s.b))
    def start(s, k):
        n = s.size() % 8
        if n: s.b.append('0' * (8 - n))
        if R.random() < .1: s.b.append('0' * 8 * R.randint(1, 3))
        s.b.append('00000000' * 2 + '00000001' + format(k, '08b'))
    def bytes(s):
        t = ''.join(s.b); t += '0' * (-len(t) % 8)
        return bytes(int(t[i:i+8], 2) for i in range(0, len(t), 8))

class Film:
    def __init__(f, old):
        f.old = old
        f.w = R.choice([16, 18, 33, 48, 64, 80, 97, 128]); f.h = R.choice([16, 31, 32, 34, 48, 64, 66, 96])
        f.whole = old or R.random() < .25
        f.mbw = (f.w + 15) // 16; f.mbh = (f.h + 15) // 16 if f.whole else 2 * ((f.h + 31) // 32)
        f.shape = R.randint(1, 4) if not old else R.randint(1, 14); f.rate = R.randint(1, 8)
        f.tells = R.random() < .3
        f.wild = R.random() < .3
        f.calm = R.random() < .4
    def matrix(f, w):
        for i in range(64): w.put(8, 8 if i == 0 else R.randint(8 if f.old else 1, 255) if f.wild else R.randint(8, 60))
    def head(f, w):
        w.start(0xB3); w.put(12, f.w); w.put(12, f.h); w.put(4, f.shape); w.put(4, f.rate)
        w.put(18, 5000); w.put(1, 1); w.put(10, 100); w.put(1, 0)
        for k in range(2):
            m = R.random() < .3; w.put(1, int(m))
            if m: f.matrix(w)
        if not f.old:
            w.start(0xB5); w.put(4, 1); w.put(8, 0x48); w.put(1, int(f.whole)); w.put(2, 1); w.put(4, 0); w.put(12, 0); w.put(1, 1); w.put(8, 0); w.put(1, 0); w.put(7, 0)
            if f.tells:
                w.start(0xB5); w.put(4, 2); w.put(3, 1); w.put(1, 1); w.put(8, 1); w.put(8, 1); w.put(8, 1); w.put(14, f.w); w.put(1, 1); w.put(14, f.h); w.put(3, 0)
        if R.random() < .3:
            w.start(0xB2); w.code('01010101' * R.randint(1, 9))
        if R.random() < .5:
            w.start(0xB8); w.put(25, 1 << 12); w.put(2, 2 if R.random() < .5 else 0); w.put(5, 0)

class Picture:
    def __init__(p, f, kind, part, second, tff, first_i):
        p.f, p.kind, p.part, p.second, p.first_i = f, kind, part, second, first_i
        p.rows = f.mbh if part == 0 else f.mbh // 2
        p.nochoice = f.whole or (part == 0 and R.random() < .25)
        p.tff = tff
        p.reach = [R.choice([1, 2, 3, 4, 5, 9]) if not f.old else R.randint(1, 7) for _ in range(4)]
        p.full = [0, 0]
        if f.old: p.reach[1], p.reach[3] = p.reach[0], p.reach[2]; p.full = [int(R.random() < .2) for _ in range(2)]
        p.prec = 0 if f.old else R.randint(0, 3)
        p.conceal = 0 if f.old else int(R.random() < .25)
        p.other_scale = 0 if f.old else R.randint(0, 1)
        p.other_codes = 0 if f.old else R.randint(0, 1)
        p.upright = 0 if f.old else R.randint(0, 1)
    def head(p, w, ref):
        f = p.f
        w.start(0); w.put(10, ref); w.put(3, p.kind); w.put(16, 0xFFFF)
        if p.kind > 1:
            w.put(1, p.full[0]); w.put(3, p.reach[0] if f.old else 7)
        if p.kind == 3:
            w.put(1, p.full[1]); w.put(3, p.reach[2] if f.old else 7)
        while R.random() < .1 and f.old: w.put(1, 1); w.put(8, R.randint(0, 255))
        w.put(1, 0)
        if f.old: return
        w.start(0xB5); w.put(4, 8)
        for i in range(4):
            used = (p.kind > 1 or p.conceal) if i < 2 else p.kind == 3
            w.put(4, p.reach[i] if used else 15)
        whole = f.whole or (p.part == 0 and R.random() < .3)
        w.put(2, p.prec); w.put(2, p.part or 3); w.put(1, int(p.tff) if p.part == 0 and not f.whole else 0); w.put(1, int(p.nochoice)); w.put(1, p.conceal)
        w.put(1, p.other_scale); w.put(1, p.other_codes); w.put(1, p.upright); w.put(1, 0); w.put(1, int(whole)); w.put(1, int(whole)); w.put(1, 0)
        if R.random() < .15:
            w.start(0xB5); w.put(4, 3)
            for k in range(2):
                m = R.random() < .5; w.put(1, int(m))
                if m: f.matrix(w)
            w.put(2, 0)
    def slices(p, w):
        f = p.f; at = 0; last = f.mbw * p.rows
        while at < last:
            row = at // f.mbw
            end = (row + 1) * f.mbw
            if f.old and R.random() < .3: end = R.randint(end, last)
            if R.random() < .3: end = R.randint(at + 1, end)
            w.start(row + 1); Slice(p, w).go(at, end, row)
            at = end

class Slice:
    def __init__(s, p, w):
        s.p, s.w = p, w; s.pmv = [0] * 8; s.dc = [128 << p.prec] * 3
    def scale(s):
        c = R.randint(1, 31) if s.p.f.wild else R.choice([1, 1, 2, 2, 3, 4, 6]); s.w.put(5, c)
    def go(s, at, end, row):
        p, w = s.p, s.w; s.scale()
        if not p.f.old and R.random() < .1: w.put(1, 1); w.put(8, 0)
        while R.random() < .1 and p.f.old: w.put(1, 1); w.put(8, R.randint(0, 255))
        w.put(1, 0)
        prev = row * p.f.mbw - 1; first = True; what = 0; skip = 0
        while at < end:
            can = not first and at < end - 1 and (p.kind == 2 and not p.first_i or p.kind == 3 and what & 6)
            if can and p.kind == 3: can = s.skippable(at, what)
            if can and R.random() < (.1 if p.f.calm else .3) + (.6 if skip and R.random() < .3 else 0):
                if p.kind == 2: s.pmv = [0] * 8
                s.dc = [128 << p.prec] * 3
                skip += 1; at += 1; continue
            go = at - prev
            while p.f.old and R.random() < .05: w.code('00000001111')
            while go > 33: w.code('00000001000'); go -= 33
            w.code(ADDR[go]); prev = at; skip = 0
            what = s.block(at); first = False; at += 1
    def room(s, at, step, h, y):
        p = s.p; x = at % p.f.mbw * 16
        return -2 * x, 2 * (p.f.mbw * 16 - 16 - x), -2 * y, 2 * (p.f.mbh * 16 // step - h - y)
    def skippable(s, at, what):
        p = s.p; step = 1 if p.part == 0 else 2
        a, b, c, d = s.room(at, step, 16, at // p.f.mbw * 16)
        for k in range(2):
            if what & 2 << k:
                x, y = s.pmv[2 * k] << p.full[k], s.pmv[2 * k + 1] << p.full[k]
                if not (a <= x <= b and c <= y <= d): return False
        return True
    # one half of a vector within lo..hi
    def half(s, k, reach, lo, hi, halved, full, want=None):
        f = 1 << reach - 1; low, high = -16 * f, 16 * f - 1
        if halved: low, high = -8 * f, 8 * f - 1
        lo, hi = -(-lo >> full) if lo < 0 else lo, hi >> full
        lo = max(lo, low); hi = min(hi, high)
        pred = s.pmv[k] >> 1 if halved else s.pmv[k]
        v = want if want is not None else pred if lo <= pred <= hi and R.random() < .2 else R.randint(lo, hi) if R.random() < .5 else R.choice([lo, hi, min(hi, max(lo, R.randint(-4, 4)))])
        d = v - pred; r = 32 * f
        if d < -16 * f: d += r
        if d >= 16 * f: d -= r
        if d == 0: s.w.code(MOT[0])
        else:
            m = abs(d) - 1; c = m // f + 1
            s.w.code(MOT[c if d > 0 else -c])
            if f > 1: s.w.put(reach - 1, m % f)
        s.pmv[k] = v * 2 if halved else v
        return v << full
    def vector(s, r, k, box, halved=False, dmv=None, want=(None, None)):
        p = s.p; i = r * 4 + k * 2; out = []
        for t in range(2):
            out.append(s.half(i + t, p.reach[k * 2 + t], box[2 * t], box[2 * t + 1], halved and t == 1, p.full[k], want[t]))
            if dmv is not None: s.w.code({0: '0', 1: '10', -1: '11'}[dmv[t]])
        return out
    def copy(s, k): s.pmv[4 + 2 * k:6 + 2 * k] = s.pmv[2 * k:2 + 2 * k]
    def dual(s, at):
        # a vector for both fields that stays inside whatever it becomes
        p = s.p; f = 1 << p.reach[0] - 1; g = 1 << p.reach[1] - 1
        y = at // p.f.mbw * 16 // (2 if p.part == 0 else 1); a, b, c, d = s.room(at, 2, 8 if p.part == 0 else 16, y)
        for _ in range(60):
            v = R.randint(max(a, -16 * f), min(b, 16 * f - 1)), R.randint(max(c, -8 * g), min(d, 8 * g - 1))
            if _ > 20: v = tuple(max(lo, min(hi, R.randint(-3, 3))) for lo, hi in ((a, b), (c, d)))
            m = R.randint(-1, 1), R.randint(-1, 1); ok = True
            for r in ((0, 1) if p.part == 0 else (p.part - 1,)):
                far = 1 if p.part else (1 if (r == 0) == p.tff else 3)
                o = [(q * far + (q * far > 0) >> 1) for q in v]; o[0] += m[0]; o[1] += m[1] + (-1 if r == 0 else 1)
                ok = ok and a <= o[0] <= b and c <= o[1] <= d
            if ok: return v, m
        return None
    def block(s, at):
        p, w = s.p, s.w; f = p.f
        while True:
            what = R.choice(list(TYPES[p.kind]))
            if R.random() < (.7 if f.calm else .4) and what & 16 and p.kind > 1: continue
            if p.first_i and what & 22 == 0: continue
            break
        if p.first_i: what_ok = True
        w.code(TYPES[p.kind][what]); way = 2 if p.part == 0 else 1; dual = None
        if what & 6 and not (p.part == 0 and p.nochoice):
            way = R.randint(1, 3 if p.kind == 2 and not p.first_i and not p.nob else 2)
            if way == 3:
                dual = s.dual(at)
                if not dual: way = 2
            w.put(2, way)
        fields = 0
        if p.part == 0 and not p.nochoice and what & 24: fields = R.randint(0, 1); w.put(1, fields)
        if what & 1: s.scale()
        y = at // f.mbw * 16
        big = (-9999, 9999, -9999, 9999)
        if what & 16:
            if p.conceal:
                if p.part: w.put(1, R.randint(0, 1))
                s.vector(0, 0, big); s.copy(0); w.put(1, 1)
            else: s.pmv = [0] * 8
            for i in range(6): s.numbers(i, True)
            return what
        s.dc = [128 << p.prec] * 3
        if what & 6 == 0: s.pmv = [0] * 8
        for k in range(2):
            if not what & 2 << k: continue
            if p.part == 0:
                if way == 2: s.vector(0, k, s.room(at, 1, 16, y)); s.copy(k)
                elif way == 1:
                    for r in range(2): w.put(1, R.randint(0, 1)); s.vector(r, k, s.room(at, 2, 8, y // 2), True)
                else: s.vector(0, k, big, True, dual[1], dual[0]); s.copy(k)
            else:
                own = p.part - 1
                sel = lambda: w.put(1, 1 - own if p.first_i else R.randint(0, 1))
                if way == 1: sel(); s.vector(0, k, s.room(at, 2, 16, y)); s.copy(k)
                elif way == 2:
                    for r in range(2): sel(); s.vector(r, k, s.room(at, 2, 8, y + 8 * r))
                else: s.vector(0, k, big, False, dual[1], dual[0]); s.copy(k)
        if what & 8:
            c = R.randint(1, 63); w.code(PAT[c])
            for i in range(6):
                if c & 32 >> i: s.numbers(i, False)
        return what
    def numbers(s, i, alone):
        p, w = s.p, s.w; f = p.f; n = 0; codes = ZERO
        if alone:
            c = 0 if i < 4 else i - 3
            v = R.randint(0, (256 << p.prec) - 1) if R.random() < .3 else max(0, min((256 << p.prec) - 1, s.dc[c] + R.randint(-20, 20)))
            d = v - s.dc[c]; s.dc[c] = v; k = abs(d).bit_length()
            w.code((LUMA if i < 4 else CHROMA)[k]); 
            if k: w.put(k, d if d > 0 else d + (1 << k) - 1)
            n = 1
            if p.other_codes: codes = ONE
        many = R.choice([0, 0, 1, 1, 2, 3, 5, 9, 30, 64]) if not f.calm else R.choice([0, 0, 0, 1, 1, 2, 3, 5])
        if not alone and many == 0: many = 1
        begin = n
        while many and n < 64:
            run = R.choice([0, 0, 0, 1, 1, 2, 3, R.randint(0, 31), R.randint(0, 63 - n)])
            if n + run > 63: run = R.randint(0, 63 - n)
            size = R.choice([1, 1, 1, 1, 2, 2, 3, R.randint(1, 40)]) if not (f.wild and R.random() < .2) else R.randint(1, 255 if f.old else 2047)
            if R.random() < .1 and not f.wild: size = R.randint(1, 15)
            minus = R.randint(0, 1)
            if (run, size) in codes and R.random() < .95:
                if n == 0 and not alone and (run, size) == (0, 1): w.code('1')
                else: w.code(codes[(run, size)])
                w.put(1, minus)
            else:
                v = -size if minus else size
                w.code('000001'); w.put(6, run)
                if f.old:
                    if size < 128 : w.put(8, v & 255)
                    else: w.put(16, v & 255 if v > 0 else 0x8000 | v & 255)
                else: w.put(12, v & 4095)
            n += run + 1; many -= 1
        w.code('0110' if alone and p.other_codes else '10')

raw = sys.argv[1] == '--raw'
out, seed, *more = sys.argv[1 + raw:]
R = random.Random(int(seed))
old = more == ['old']
f = Film(old); packets = []; n = 0
order = [1, 2]
for _ in range(R.randint(2, 6)): order += R.choice([[1], [2], [2, 3], [2, 3, 3], [2], [3]])
seen_b = 3 in order
w = W()
shown = 0
for i, kind in enumerate(order):
    if i == 0 or R.random() < .1 and kind == 1: f.head(w)
    parts = [0]
    if not f.whole and R.random() < .5: parts = R.choice([[1, 2], [2, 1]])
    tff = R.random() < .5
    for j, part in enumerate(parts):
        k = kind; first_i = False
        if kind == 1 and j == 1 and R.random() < .5: k = 2; first_i = True
        p = Picture(f, k, part, j == 1, tff, first_i); p.nob = seen_b
        p.head(w, i & 1023); p.slices(w)
    if i == len(order) - 1: w.start(0xB7)
    packets.append(w.bytes()); w = W()
if raw:
    open(out + '.m2v', 'wb').write(b''.join(packets))
else:
    open(out + '.pk', 'wb').write(b''.join(struct.pack('<I', len(q)) + q for q in packets))
print(f.w, f.h, 'old' if old else 'whole' if f.whole else 'fields', ''.join(' IPB'[k] for k in order))
