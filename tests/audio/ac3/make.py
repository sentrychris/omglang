#!/usr/bin/env python3
"""Make AC-3 and E-AC-3 files at random that use what the format allows.

    make.py FOLDER SEED COUNT [still] [wild] [fine] [between] [long] [plain|more]

Programs that write AC-3 use a small part of it. These files have all ways to
place channels, long and short blocks beside each other, shared pitches with
every way to join the pieces, turned and mixed channels, every model of the
ear and changes to it, all kinds of numbers, fields that nobody reads, and in
E-AC-3 blocks of one to six at a time, six blocks packed together, the finer
way to share, pitches made of lower ones, half rates, and frames of other
programs in between. What they sound like has no sense, but every program must
give the same.

`still` has no noise in it (every program makes its own), so that the numbers
can be compared. `wild` adds what the standard allows and ffmpeg does in another
way, `fine` the finer way to share, which ffmpeg does not know, and `between`
the frames of other programs. `plain` makes AC-3 only, `more` E-AC-3 only, and
`long` files of three times the length.

A list NAME.txt beside each file says how loud the middle and what is behind it
are to be mixed. ../README.md says how to compare the files with other programs.
"""
import os, random, sys

DEEP, SHARED = 5, 6
RATES = [48000, 44100, 32000]
SPEEDS = [32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 384, 448, 512, 576, 640]
CHANNELS = [2, 1, 2, 3, 3, 4, 4, 5]
LEVELS = [2 ** .5, 2 ** .25, 1, 2 ** -.25, 2 ** -.5, 2 ** -.75, .5, 0]
FINE = [13, 19, 25, 31] + [37 + 12 * i for i in range(19)]


class Bits:
    """The highest bit first."""
    def __init__(self):
        self.text = []
        self.n = 0

    def put(self, v, n):
        v = int(v)
        assert 0 <= v < 1 << n or n == 0, (v, n)
        if n:
            self.text.append(format(v, '0%db' % n))
            self.n += n

    def bytes(self, size):
        s = ''.join(self.text)
        assert len(s) <= 8 * size
        return int(s.ljust(8 * size, '0'), 2).to_bytes(size, 'big')


# --- how many bits: written for this file, not taken from tools/audio/ac3.omg ----------------------

SIZE = [1] * 28 + [3] * 7 + [6] * 6 + [12] * 4 + [24] * 5
START = [sum(SIZE[:i]) for i in range(51)]
WHERE = [b for b in range(50) for _ in range(SIZE[b])]
LATAB = [v for v, n in zip(range(64, -1, -1), [
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 2, 2, 1, 2, 2,
    1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 3, 3, 3, 3, 3, 3, 4, 4, 4, 5, 5, 6, 6, 8, 8, 11, 14, 19, 32, 46]) for _ in range(n)]
HTH = [[16 * int(s[i:i + 2], 16) for i in range(0, 100, 2)] for s in (
    "4d4d44403e3c3b3b3a3a3a3a3a39393938383737363635353434333231302f2f2f2f303134393e4246494a46444452808484",
    "4f4f46413e3d3c3b3b3a3a3a3a3a39393938383837373636353534343231302f2f2f2f303235393e42454a49464448638484",
    "58584b45423f3e3d3c3b3b3b3a3a3a3a3a3a3a3a3939393938383837363534333231302f2f2f303133353c41474a4644454e")]


def table(counts):
    return [v for v, n in enumerate(counts) for _ in range(n)]


BAP = table([1, 5, 2, 3, 2, 2, 4, 4, 4, 4, 4, 4, 4, 4, 8, 9])
HEBAP = table([1] * 8 + [4, 3] + [4] * 8 + [8, 9])
QNT = [0, 0, 0, 3, 0, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 16]


def lowcomp(a, b0, b1, band):
    if band < 20:
        if b0 + 256 == b1:
            return 384 if band < 7 else 320
        return max(0, a - 64) if b0 > b1 else a
    return max(0, a - 128)


def allocate(exp, start, stop, ear, half, model, near, coarse, fine, leaks, delta, six):
    """The kind of number for each frequency from start to stop."""
    sd, fd, sg, db, fl = model
    sdecay = [15, 17, 19, 21][sd] >> half
    fdecay = [63, 83, 103, 123][fd] >> half
    sgain = [0x540, 0x4d8, 0x478, 0x410][sg]
    knee = [0, 0x700, 0x900, 0xb00][db]
    floor = [0x2f0, 0x2b0, 0x270, 0x230, 0x1f0, 0x170, 0xf0, -2048][fl]
    fgain = 128 * (near + 1)
    offset = (((coarse - 15) << 4) + fine) << 2
    psd = {i: 3072 - 128 * exp[i] for i in range(start, stop)}
    b0, b1 = WHERE[start], WHERE[stop - 1] + 1
    bnd = {}
    for b in range(b0, b1):
        v = None
        for i in range(max(start, START[b]), min(stop, START[b + 1])):
            if v is None:
                v = psd[i]
            else:
                v = max(v, psd[i]) + LATAB[min(255, abs(v - psd[i]) >> 1)]
        bnd[b] = v
    ex = {}
    if b0 == 0:
        a = lowcomp(0, bnd[0], bnd[1], 0)
        ex[0] = bnd[0] - fgain - a
        a = lowcomp(a, bnd[1], bnd[2], 1)
        ex[1] = bnd[1] - fgain - a
        begin = 7
        for b in range(2, 7):
            last = b1 == 7 and b == 6
            if not last:
                a = lowcomp(a, bnd[b], bnd.get(b + 1, 0), b)
            fast, slow = bnd[b] - fgain, bnd[b] - sgain
            ex[b] = fast - a
            if not last and bnd[b] <= bnd.get(b + 1, 0):
                begin = b + 1
                break
        for b in range(begin, min(b1, 22)):
            if not (b1 == 7 and b == 6):
                a = lowcomp(a, bnd[b], bnd.get(b + 1, 0), b)
            fast = max(fast - fdecay, bnd[b] - fgain)
            slow = max(slow - sdecay, bnd[b] - sgain)
            ex[b] = max(fast - a, slow)
        begin = 22
    else:
        begin = b0
        fast, slow = 256 * leaks[0] + 768, 256 * leaks[1] + 768
    for b in range(begin, b1):
        fast = max(fast - fdecay, bnd[b] - fgain)
        slow = max(slow - sdecay, bnd[b] - sgain)
        ex[b] = max(fast, slow)
    out = {}
    mask = {}
    for b in range(b0, b1):
        v = ex[b] + (knee - bnd[b] >> 2 if bnd[b] < knee else 0)
        mask[b] = max(v, HTH[ear][b >> half])
    b = 0
    for off, long, d in delta or []:
        b += off
        for k in range(long):
            if b in mask:
                mask[b] += (d - 3 if d > 3 else d - 4) * 128
            b += 1
    for b in range(b0, b1):
        m = (max(0, mask[b] - offset - floor) & 0x1fe0) + floor
        for i in range(max(start, START[b]), min(stop, START[b + 1])):
            out[i] = (HEBAP if six else BAP)[max(0, min(63, (psd[i] - m) >> 5))]
    return out


# --- a frame ------------------------------------------------------------------------------------------

class TooLong(Exception):
    pass


class Frame:
    def __init__(self, r, song, more, still, wild, rich):
        self.r, self.song, self.more, self.still, self.wild, self.rich = r, song, more, still, wild, rich
        self.b = Bits()
        self.way = song['way']
        self.deep = song['deep']
        self.n = CHANNELS[self.way]
        self.blocks = song['blocks'] if more else 6
        self.half = song['half']
        self.first = song['first']
        self.top, self.is_top, self.calm = False, {}, False

    def chance(self, p):
        return self.r.random() < p

    def flag(self, p=.5):
        v = self.chance(p)
        self.b.put(v, 1)
        return v

    def any(self, n):
        v = self.r.getrandbits(n) if n else 0
        self.b.put(v, n)
        return v

    def maybe(self, n, p=.3):
        if self.flag(p):
            self.any(n)

    def pick(self, v, n):
        self.b.put(v, n)
        return v

    # --- heads

    def head(self):
        b, r, way = self.b, self.r, self.way
        self.pick(0x0b77, 16)
        b.put(0, 16)                                    # the sum, later
        b.put(self.song['rate'], 2)
        b.put(0, 6)                                     # the size, later
        version = self.pick(self.song['version'], 5)
        self.any(3)
        b.put(way, 3)
        if way & 1 and way > 1:
            b.put(self.song['mix'][0], 2)
        if way & 4:
            b.put(self.song['mix'][1], 2)
        if way == 2:
            self.any(2)
        b.put(self.deep, 1)
        for i in range(2 if way == 0 else 1):
            self.any(5)
            self.maybe(8)
            self.maybe(8)
            self.maybe(7)
        self.any(2)
        if version == 6:
            if self.pick(self.song['newer'] is not None, 1):
                self.any(8)
                b.put(self.song['newer'][0], 3)
                b.put(self.song['newer'][1], 3)
            self.maybe(14)
        else:
            self.maybe(14)
            self.maybe(14)
        self.more_bytes()

    def more_bytes(self):
        if self.flag(.1):
            n = self.pick(self.r.choice([0, 1, 5, 63]), 6)
            for i in range(n + 1):
                self.any(8)

    def more_head(self, kind=0, number=0):
        b, r, way = self.b, self.r, self.way
        self.kind = kind
        self.pick(0x0b77, 16)
        b.put(kind, 2)
        b.put(number, 3)
        b.put(0, 11)                                    # the size, later
        if self.half:
            b.put(3, 2)
            b.put(self.song['rate'], 2)
        else:
            b.put(self.song['rate'], 2)
            b.put([1, 2, 3, 6].index(self.blocks), 2)
        b.put(way, 3)
        b.put(self.deep, 1)
        b.put(self.song['version'], 5)
        twice = 2 if way == 0 else 1
        for i in range(twice):
            self.any(5)
            self.maybe(8)
        if kind == 1:
            self.maybe(16)
        if self.pick(self.song['newer'] is not None, 1):
            if way > 2:
                self.any(2)
            if way & 1 and way > 2:
                self.any(3)
                b.put(self.song['newer'][0], 3)
            if way & 4:
                self.any(3)
                b.put(self.song['newer'][1], 3)
            if self.deep:
                self.maybe(5)
            if kind == 0:
                for i in range(twice + 1):
                    self.maybe(6)
                what = self.any(2)
                if what == 1:
                    self.any(5)
                elif what == 2:
                    self.any(12)
                elif what == 3:
                    n = self.any(5)
                    for i in range(n + 2):
                        self.any(8)
                if way < 2:
                    for i in range(twice):
                        self.maybe(14)
                if self.flag(.3):
                    if self.blocks == 1:
                        self.any(5)
                    else:
                        for i in range(self.blocks):
                            self.maybe(5)
        if self.flag(.4):
            self.any(5)
            if way == 2:
                self.any(4)
            if way > 5:
                self.any(2)
            for i in range(twice):
                self.maybe(8)
            if not self.half:
                self.any(1)
        if kind == 0 and self.blocks != 6:
            self.any(1)
        if kind == 2:
            if self.blocks == 6 or self.flag():
                self.any(6)
        self.more_bytes()

    # --- what happens in which block, chosen before anything is written

    def choose(self):
        r, n = self.r, self.n
        self.common, self.news = [], []
        self.ways = {c: [] for c in list(range(n)) + [SHARED] + ([DEEP] if self.deep else [])}
        lazy = r.random()
        often = r.choice([0, .15, .5])
        on = False
        for k in range(self.blocks):
            new = k == 0 or self.chance(often)
            if new:
                on = self.way > 1 and self.chance(.6)
            self.common.append(on)
            self.news.append(new and self.way > 1 or (new and not self.more))
            for c in self.ways:
                must = k == 0 or new or c == SHARED and on and not (k and self.common[k - 1])
                if c == DEEP:
                    self.ways[c].append(1 if k == 0 or self.chance(.3) else 0)
                elif c == SHARED and not on:
                    self.ways[c].append(0)
                else:
                    self.ways[c].append(r.choice([1, 2, 3, 3]) if must or self.chance(lazy * .5) else 0)
        self.each = True
        self.six = {}
        if self.more and self.blocks == 6:
            self.each = self.chance(.5)
            if not self.each or self.chance(.5):
                # one of the 32 ways, or numbers once in a frame
                for c in self.ways:
                    if c != DEEP and (c != SHARED or any(self.common)) and (self.chance(.5) or not self.each):
                        row = SIX[r.choice([0, 0, r.randrange(32)])]
                        self.ways[c] = [int(v) for v in row]
                # where something begins there have to be new ones
                for k in range(self.blocks):
                    if self.news[k] and k:
                        need = [c for c in self.ways if c != DEEP and (c != SHARED or self.common[k]) and self.ways[c][k] == 0]
                        if need:
                            self.news[k] = False
                for k in range(1, self.blocks):
                    if not self.news[k]:
                        self.common[k] = self.common[k - 1]
                if not self.each and not any(self.common):
                    self.ways[SHARED] = [0] * 6
        for k in range(self.blocks):
            if not self.common[k] and self.each:
                self.ways[SHARED][k] = 0

    def plan(self):
        b, r, n = self.b, self.r, self.n
        self.together = False
        if self.blocks == 6:
            b.put(self.each, 1)
            self.together = self.flag(.6)
        # ffmpeg reads the other two in another way than the standard writes them
        self.offsets = self.pick(r.randrange(3) if self.wild else 0, 2)
        before = self.flag(.2)
        self.has_short = self.pick(self.first or self.chance(.5), 1)
        self.has_noise = self.pick(1 if self.still else self.chance(.5), 1)
        self.has_model = self.flag()
        # ffmpeg has no usual gain for what is shared where that begins later
        late = any(self.common) and not self.common[0] and not self.wild
        self.has_near = self.flag(1 if late else .5)
        self.near_first = 1 if late else .3
        self.has_changes = self.flag()
        self.has_skip = self.flag()
        soft = self.flag(.4)
        if self.way > 1:
            for k in range(self.blocks):
                if k:
                    b.put(self.news[k], 1)
                if self.news[k]:
                    b.put(self.common[k], 1)
        many = sum(self.common)
        if self.each:
            for k in range(self.blocks):
                if self.common[k]:
                    b.put(self.ways[SHARED][k], 2)
                for c in range(n):
                    b.put(self.ways[c][k], 2)
        else:
            for c in ([SHARED] if many else []) + list(range(n)):
                b.put(SIX.index(''.join(map(str, self.ways[c]))), 5)
        if self.deep:
            for k in range(self.blocks):
                b.put(self.ways[DEEP][k], 1)
        if self.kind == 0 and (self.blocks == 6 or self.flag()):
            for c in range(n):
                self.any(5)
        if self.together:
            for c in ([SHARED] if many == 6 else []) + list(range(n)) + ([DEEP] if self.deep else []):
                if sum(1 for k in range(6) if self.ways[c][k] or c == SHARED and self.news[k]) == 1:
                    self.six[c] = self.flag(.7)
        # ffmpeg asks in later blocks how many bits there are, also for what came at once. So
        # nothing changes then
        self.calm = bool(self.six.get(SHARED)) and not self.wild
        if self.calm:
            self.near_first = 0
        self.coarse, self.fines = 0, {c: 0 for c in range(7)}
        if self.offsets == 0:
            self.coarse = b.put(self.wanted(), 6) or self.last
            v = self.any(4)
            self.fines = {c: v for c in range(7)}
        if before:
            for c in range(n):
                self.maybe(18)
        self.softer = {}
        if soft:
            for c in range(n):
                if self.flag():
                    self.softer[c] = self.any(5)
        # ffmpeg gives up where a frame says how long its blocks are
        if self.blocks != 1 and self.flag(.2 if self.wild else 0):
            self.start_info = (len(b.text), b.n)
            b.text.append(None)                          # its length depends on the size of the frame
        else:
            self.start_info = None

    def wanted(self):
        """How many bits there are to be, roughly."""
        low = 24 if self.still and any(self.six.values()) else 0
        self.last = self.r.choice([0] if self.chance(.02) and not low else [min(63, low + self.r.randrange(0, 1 + self.rich))])
        return self.last

    # --- blocks

    def block(self, k):
        b, r, n, more, way = self.b, self.r, self.n, self.more, self.way
        if not more or self.has_short:
            same = self.chance(.7)
            v = self.chance(.2)
            for c in range(n):
                # ffmpeg mixes up channels where they differ for the first time: it does no harm
                # in front of all
                b.put(c == 0 if k == 0 and self.first and not self.wild else v if same else self.chance(.5), 1)
        if not more or self.has_noise:
            for c in range(n):
                b.put(0 if self.still else self.chance(.7), 1)
        for i in range(2 if way == 0 else 1):
            if self.flag(.2):
                # not much louder, else all is too loud
                b.put(r.choice([r.randrange(48), r.randrange(160, 256)]), 8)
        if more:
            self.tops(k)
        self.sharing(k)
        if way == 2:
            if more and k == 0 or self.pick(k == 0 or self.chance(.3), 1):
                for i in range(self.bands()):
                    self.any(1)
        self.loudness(k)
        self.model_of(k)
        if not more or self.has_skip:
            if self.flag(.1):
                m = self.pick(r.choice([0, 1, 3, 20]), 9)
                for i in range(m):
                    self.any(8)
        self.numbers(k)
        if b.n > self.song['most']:
            raise TooLong

    def usual(self, known):
        """May a frame leave out which pieces are joined? ffmpeg knows the usual ones only from
        the first block of a frame."""
        return known or self.wild

    def tops(self, k):
        b, r, n = self.b, self.r, self.n
        if k == 0:
            self.top, self.is_top, self.top_seen, self.top_joined = False, {}, set(), list(TOP_JOINED)
            self.top_usual = False
        # it moves where channels end, so only where they have new numbers
        may = k == 0 or all(self.ways[c][k] for c in range(n)) and (not self.common[k] or self.news[k] and self.ways[SHARED][k])
        # and what is shared ends where it begins
        new = k == 0 or may and self.chance(.3)
        if k:
            b.put(new, 1)
        if new:
            was = self.top
            self.top = self.flag(.5)
            if self.top:
                self.is_top = {c: True if self.way == 1 else self.flag(.7) for c in range(n)}
                while True:
                    copy, code, end = r.randrange(4), r.randrange(8), r.randrange(8)
                    frm = code + 2 if code < 6 else 2 * code - 3
                    to = end + 5 if end < 3 else 2 * end + 3
                    if frm < to and copy < frm:
                        break
                b.put(copy, 2)
                b.put(code, 3)
                b.put(end, 3)
                self.top_code, self.top_from, self.top_to = code, frm, to
                self.top_usual = self.top_usual or k == 0
                if self.flag(.5 if self.usual(self.top_usual) else 1):
                    for i in range(frm + 1, to):
                        # a narrow last piece has some noise whatever the frame says
                        self.top_joined[i] = b.put(1, 1) or 1 if self.still and i > 12 and i == to - 1 else self.any(1)
                now = 1 + sum(1 for i in range(frm + 1, to) if not self.top_joined[i])
                if now != getattr(self, 'top_bands', 0) or not was:
                    # other pieces: all has to come again
                    self.top_again = True
                self.top_bands = now
            else:
                self.is_top = {}
                self.top_seen = set()
        if self.top:
            again = new
            for c in range(n):
                if self.is_top[c]:
                    if c in self.top_seen:
                        if not self.pick(again or self.chance(.3), 1):
                            continue
                    self.top_seen.add(c)
                    b.put(31 if self.still else r.randrange(32), 5)
                    self.any(2)
                    for i in range(self.top_bands):
                        b.put(r.choice([15, r.randrange(3, 16), r.randrange(3, 10)]), 4)
                        self.any(2)
                else:
                    self.top_seen.discard(c)

    def sharing(self, k):
        b, r, n, more, way = self.b, self.r, self.n, self.more, self.way
        if k == 0:
            self.on, self.fine, self.shares, self.seen = False, False, set(), set()
            self.joined = list(JOINED)
            self.joined_fine = list(JOINED_FINE)
            self.leaks, self.turns = None, False
            self.share_usual = False
        if not more:
            b.put(self.news[k], 1)
            if self.news[k]:
                b.put(self.common[k], 1)
        fresh = False
        if self.news[k]:
            fresh = True
            self.on = self.common[k]
            if not self.on:
                self.shares, self.seen, self.fine, self.leaks, self.turns = set(), set(), False, None, False
            else:
                self.fine = more and self.flag(.3 if self.song['fine'] else 0)
                if more and way == 2:
                    self.shares = {0, 1}
                else:
                    while True:
                        self.shares = {c for c in range(n) if self.chance(.7)}
                        if len(self.shares) > 1:
                            break
                    for c in range(n):
                        b.put(c in self.shares, 1)
                if self.fine:
                    while True:
                        code, end = r.randrange(16), r.randrange(16)
                        frm = 2 * code if code < 3 else code + 2 if code < 13 else 2 * code - 10
                        to = end + 7 if not self.top else self.top_code + 5 if self.top_code < 6 else 2 * self.top_code
                        if frm < to:
                            break
                    b.put(code, 4)
                    if not self.top:
                        b.put(end, 4)
                    if self.flag():
                        for i in range(max(9, frm + 1), to):
                            self.joined_fine[i] = self.any(1)
                    self.edges = (FINE[frm], FINE[to])
                    joined = [0] * 9 + self.joined_fine[9:]
                else:
                    if way == 2:
                        self.turns = self.flag()
                    while True:
                        code, end = r.randrange(16), r.randrange(16)
                        frm = code
                        to = end + 3 if not self.top else self.top_code + 1 if self.top_code < 6 else 2 * self.top_code - 4
                        if frm < to:
                            break
                    b.put(code, 4)
                    if not self.top:
                        b.put(end, 4)
                    self.share_usual = self.share_usual or k == 0
                    if not more or self.flag(.5 if self.usual(self.share_usual) else 1):
                        for i in range(frm + 1, to):
                            self.joined[i] = self.any(1)
                    self.edges = (37 + 12 * frm, 37 + 12 * to)
                    joined = self.joined
                self.code = code
                self.pieces = 1 + sum(1 for i in range(frm + 1, to) if not joined[i])
        if not self.on:
            return
        if self.fine:
            self.any(1)
            first = True
            for c in range(n):
                if c in self.shares:
                    new = c not in self.seen
                    sent = new or self.pick(fresh or self.chance(.3), 1)
                    rest = not first and (new or self.flag())
                    if sent:
                        for i in range(self.pieces):
                            self.any(5)
                    if rest:
                        for i in range(self.pieces - 1):
                            self.any(9)
                    if not first:
                        self.any(1)
                    first = False
                    self.seen.add(c)
                else:
                    self.seen.discard(c)
            return
        some = False
        for c in range(n):
            if c in self.shares:
                new = more and c not in self.seen
                if new or self.pick(k == 0 or fresh or self.chance(.3), 1):
                    some = True
                    b.put(r.choice([0, 0, 1, 2, 3]), 2)
                    for i in range(self.pieces):
                        b.put(r.choice([15, r.randrange(1, 16), r.randrange(1, 7)]), 4)
                        self.any(4)
                self.seen.add(c)
            else:
                self.seen.discard(c)
        if way == 2 and self.turns and some:
            for i in range(self.pieces):
                self.any(1)

    def bands(self):
        if self.on:
            if self.fine:
                return [0, 1, 2, 3, 3, 4][min(5, self.code)]
            return 2 if self.code == 0 else 3 if self.code < 3 else 4
        return 3 if self.more and self.top and self.top_code < 2 else 4

    def loudness(self, k):
        b, r, n = self.b, self.r, self.n
        if k == 0:
            self.exp, self.stop, self.start = {}, {DEEP: 7}, {}
        ways = {c: w[k] for c, w in self.ways.items()}
        if not self.more:
            for c in ([SHARED] if self.on else []) + list(range(n)):
                b.put(ways[c], 2)
            if self.deep:
                b.put(ways[DEEP], 1)
        wide = r.choice([0, 20, 47, 60])
        for c in range(n):
            if ways[c]:
                if c in self.shares:
                    self.stop[c] = self.edges[0]
                elif self.more and self.top and self.is_top[c]:
                    self.stop[c] = 25 + 12 * self.top_from
                else:
                    self.stop[c] = 73 + 3 * self.pick(min(60, max(0, wide + r.randrange(-3, 4))), 6)
        order = ([SHARED] if self.on else []) + list(range(n)) + ([DEEP] if self.deep else [])
        for c in order:
            w = ways[c]
            if not w:
                continue
            size = 3 << (w - 1)
            if c == SHARED:
                frm, self.stop[c] = self.edges
                self.start[c] = frm
                v = self.pick(r.randrange(3, 10), 4) * 2
                groups, at, out = (self.stop[c] - frm) // size, frm, {}
                if (self.stop[c] - frm) % size:
                    raise TooLong                         # half a group: nobody says what that means
            else:
                self.start[c] = 0
                v = self.pick(r.randrange(5, 16), 4)
                groups, at, out = 2 if c == DEEP else (self.stop[c] - 4 + size) // size, 1, {0: v}
            calm = r.random()
            for i in range(groups):
                steps = []
                for j in range(3):
                    while True:
                        d = 0 if r.random() < calm else r.randrange(-2, 3)
                        if v + d > 24 or v + d < 4 and d < 0:
                            continue
                        break
                    v += d
                    steps.append(d + 2)
                    for q in range(1 << (w - 1)):
                        out[at] = v
                        at += 1
                b.put(25 * steps[0] + 5 * steps[1] + steps[2], 7)
            if c not in (SHARED, DEEP):
                self.any(2)
            self.exp[c] = out

    def later(self, p):
        return self.chance(p) and not self.calm

    def model_of(self, k):
        b, r, n, more = self.b, self.r, self.n, self.more
        order = ([SHARED] if self.on else []) + list(range(n)) + ([DEEP] if self.deep else [])
        if k == 0:
            self.near = {c: 4 for c in range(7)}
            self.delta, self.given = {}, {}
            if not more:
                self.coarse, self.fines = 0, {c: 0 for c in range(7)}
        if more and not self.has_model:
            self.model = [2, 1, 1, 2, 7]
        elif self.pick(k == 0 or self.later(.2), 1):
            self.model = [self.any(2), self.any(2), self.any(2), self.any(2), self.any(3)]
        fresh_share = self.on and (k == 0 or not self.common[k - 1])
        if not more or self.offsets:
            if more and k == 0 or self.pick(k == 0 or fresh_share or self.later(.2), 1):
                b.put(self.wanted(), 6)
                self.coarse = self.last
                if more and self.offsets == 1:
                    v = self.any(4)
                    self.fines = {c: v for c in range(7)}
                else:
                    zero = self.coarse == 0 and self.chance(.7)
                    for c in order:
                        self.fines[c] = self.pick(0 if zero else r.randrange(16), 4)
                        if not more:
                            self.near[c] = self.any(3)
                    if self.coarse == 0 and not self.wild:
                        # silence for some channels only: programs differ
                        if len({self.fines[c] == 0 for c in order}) > 1:
                            raise TooLong
        if more:
            if self.has_near and self.flag(self.near_first if k == 0 else .3 if self.wild else self.near_sent):
                self.near_sent = True
                for c in order:
                    self.near[c] = self.any(3)
            else:
                if k == 0:
                    self.near_sent = False
                self.near = {c: 4 for c in range(7)}
            if self.kind == 0:
                self.maybe(10)
        if self.on:
            if more and self.leaks is None or self.pick(self.leaks is None or self.later(.2), 1):
                self.leaks = [self.any(3), self.any(3)]
        else:
            self.leaks = None
        if not more or self.has_changes:
            if self.pick(self.chance(.3) if k == 0 else self.later(.3), 1):
                what = {}
                for c in order:
                    if c != DEEP:
                        old = c in self.given
                        what[c] = self.pick(r.choice([0, 1, 2] if old else [1, 2]), 2)
                        if c == SHARED and what[c] == 1 and not self.wild:
                            raise TooLong                 # programs do not agree where it begins
                for c in order:
                    if what.get(c) == 1:
                        rows = []
                        band = 0
                        for i in range(self.pick(r.randrange(8), 3) + 1):
                            off = min(r.choice([r.randrange(4), r.randrange(32)]), 49 - band)
                            long = r.randrange(0, min(15, 49 - band - off) + 1)
                            self.pick(off, 5)
                            self.pick(long, 4)
                            rows.append((off, long, self.any(3)))
                            band += off + long
                        self.delta[c] = self.given[c] = rows
                    elif what.get(c) == 2:
                        self.delta[c] = None
                    elif what.get(c) == 0:
                        # also after a time without any
                        self.delta[c] = self.given[c]

    def kinds(self, c):
        order = ([SHARED] if self.on else []) + list(range(self.n)) + ([DEEP] if self.deep else [])
        frm = self.edges[0] if c == SHARED else 0
        stop = self.edges[1] if c == SHARED else self.stop[c]
        if self.coarse == 0 and all(self.fines[x] == 0 for x in order):
            return {i: 0 for i in range(frm, stop)}
        return allocate(self.exp[c], frm, stop, self.song['rate'], self.half, self.model, self.near[c], self.coarse, self.fines[c],
                        self.leaks, self.delta.get(c), self.six.get(c))

    def numbers(self, k):
        self.left = {1: 0, 2: 0, 4: 0}
        shared = not self.on
        for c in range(self.n):
            self.channel(c, k)
            if c in self.shares and not shared:
                shared = True
                self.channel(SHARED, k)
        if self.deep:
            self.channel(DEEP, k)

    def channel(self, c, k):
        b, r = self.b, self.r
        if self.six.get(c):
            if k == 0:
                self.packed(self.kinds(c))
            return
        for i, v in sorted(self.kinds(c).items()):
            if v in self.left:
                if self.left[v] == 0:
                    b.put(r.randrange({1: 27, 2: 125, 4: 121}[v]), {1: 5, 2: 7, 4: 7}[v])
                    self.left[v] = {1: 3, 2: 3, 4: 2}[v]
                self.left[v] -= 1
            elif v == 3:
                b.put(r.randrange(7), 3)
            elif v == 5:
                b.put(r.randrange(15), 4)
            elif v:
                self.any(QNT[v])
            if b.n > self.song['most']:
                raise TooLong

    def packed(self, kinds):
        """Six blocks at once."""
        b, r = self.b, self.r
        if self.still and 0 in kinds.values():
            raise TooLong                                 # there would be noise
        way = self.any(2)
        last = 12 if way < 2 else 17
        many = sum(1 for v in kinds.values() if 8 <= v < last)
        louder = []
        if way == 3:
            for i in range((many + 2) // 3):
                three = self.pick(r.randrange(27), 5)
                louder += [three // 9, three % 9 // 3, three % 3]
        elif way:
            louder = [way * self.any(1) for i in range(many)]
        at = 0
        for i, v in sorted(kinds.items()):
            if v == 0:
                continue
            if v < 8:
                self.any([0, 2, 3, 4, 5, 7, 8, 9][v])
                continue
            n = 14 if v == 18 else 16 if v == 19 else v - 5
            g = 0
            if way and v < last:
                g = louder[at]
                at += 1
            for j in range(6):
                loud = self.chance(.2)
                if g and loud:
                    b.put(1 << (n - g - 1), n - g)
                    self.any(n - 1 if g == 1 else n)
                else:
                    while True:
                        x = r.getrandbits(n - g)
                        if x != 1 << (n - g - 1):
                            break
                    b.put(x, n - g)
            if b.n > self.song['most']:
                raise TooLong


SIX = ["100000", "100003", "100020", "100033", "200200", "200203", "200320", "200333", "201000", "202003", "202020",
       "202033", "203200", "203203", "203320", "203333", "310000", "310003", "320020", "320033", "320200", "320203", "320320", "320333",
       "331000", "332003", "332020", "332033", "333200", "333203", "333320", "333333"]
JOINED = [0] * 8 + [1, 0, 1, 1, 0, 1, 1, 1, 1, 1]
JOINED_FINE = [0] * 9 + [1, 0, 1, 0, 1, 0, 1, 1, 1, 0, 1, 1, 1]
TOP_JOINED = [0] * 8 + [1, 0, 1, 0, 1, 0, 1, 0, 1]


def crc(b, sum=0):
    for v in b:
        sum ^= v << 8
        for i in range(8):
            sum = sum << 1 ^ (0x18005 if sum & 0x8000 else 0)
    return sum


def sized(f, size):
    """The bytes of a frame, with all sums right."""
    b = f.b
    out = bytearray(b.bytes(size))
    if f.more:
        out[2] |= (size // 2 - 1) >> 8
        out[3] |= (size // 2 - 1) & 255
    # the bits that are left over, and two that nobody reads
    left = size * 8 - 18 - b.n
    for i in range(b.n, b.n + left):
        out[i >> 3] |= f.r.getrandbits(1) << 7 - (i & 7)
    out[-2:] = b'\0\0'
    if not f.more:
        # a sum over the first 5/8 that is in front of what it is of: the one that
        # makes the end come out as nothing
        five = 2 * ((size >> 2) + (size >> 4))
        want = crc(out[4:five])
        # the state in front of what follows, so that all together gives 0
        state = want
        for i in range(8 * (five - 4)):
            state = (state ^ 0x18005) >> 1 if state & 1 else state >> 1
        # two bytes more in front, which are the sum itself
        out[2], out[3] = solve(state)
        assert crc(out[2:five]) == 0
    s = crc(out[2:-2])
    out[-2:] = s.to_bytes(2, 'big')
    assert crc(out[2:]) == 0
    return bytes(out)


def solve(state):
    """The two bytes after which the sum is `state`."""
    # shift back 16 bits: a sum of two bytes is the same as if they had been in it from the start
    for i in range(16):
        state = (state ^ 0x18005) >> 1 if state & 1 else state >> 1
    return state >> 8, state & 255


def frame(r, song, more, still, wild, kind=0, number=0):
    rich = song['rich']
    for turn in range(200):
        song['most'] = 8 * 4096 - 300 if more else 8 * (3840 if song['rate'] == 2 else 2780 if song['rate'] == 1 else 2560) - 20
        f = Frame(r, song, more, still, wild, rich)
        if turn > 20:
            rich = max(6, rich - 1)
        try:
            f.choose()
            f.kind = kind
            if more:
                f.more_head(kind, number)
                f.plan()
            else:
                f.head()
            for k in range(f.blocks):
                f.block(k)
        except TooLong:
            continue
        b = f.b
        if more:
            room = r.choice([0, 0, 2, 40])
            # how long one field is depends on the size of all
            size = 0
            if f.start_info:
                at = f.start_info[0]
                for words in range(1, 2049):
                    long = (f.blocks - 1) * (4 + (words - 1).bit_length())
                    if b.n + long + 18 <= 16 * words:
                        break
                else:
                    continue
                words = min(2048, words)
                b.text[at] = format(r.getrandbits(long), '0%db' % long)
                b.n += long
                size = 2 * words
            else:
                size = 2 * ((b.n + 18 + 15) // 16) + room
            if size > 4096 or size < 8:
                continue
            return sized(f, size)
        for code in range(38):
            kilo = SPEEDS[code >> 1]
            words = [2 * kilo, kilo * 96000 // 44100 + (code & 1), 3 * kilo][song['rate']]
            five = 16 * ((words >> 1) + (words >> 3))
            if 16 * words >= b.n + 18:
                break
        else:
            continue
        if r.random() < .2:
            code = min(37, code + r.randrange(6))
            kilo = SPEEDS[code >> 1]
            words = [2 * kilo, kilo * 96000 // 44100 + (code & 1), 3 * kilo][song['rate']]
        # the size is behind the sum and the rate
        s = ''.join(b.text)
        b.text = [s[:34] + format(code, '06b') + s[40:]]
        return sized(f, 2 * words)
    raise SystemExit('no frame fits')


def song_of(r, how):
    more = 'more' in how or 'plain' not in how and r.random() < .5
    still, wild, between = 'still' in how, 'wild' in how, 'between' in how
    way = r.randrange(8)
    song = {
        'way': way, 'deep': r.random() < .5, 'rate': r.randrange(3), 'half': int(r.random() < .15), 'fine': 'fine' in how,
        'blocks': r.choice([1, 2, 3, 6, 6, 6]), 'mix': [r.randrange(4), r.randrange(4)], 'newer': None, 'rich': r.choice([10, 20, 30, 45, 63])}
    if more:
        song['version'] = r.choice([16, 16, 11, 12, 13, 14, 15]) if wild else 16
        song['half'] = song['half'] and wild                # ffmpeg does not play these
        if song['half']:
            song['blocks'] = 6
        if r.random() < .6:
            song['newer'] = [r.randrange(8), r.randrange(8)]
    else:
        song['version'] = 8 + song['half'] if song['half'] else r.choice([8, 8, 8, 6, 5, 0])
        if song['version'] == 6 and r.random() < .7:
            song['newer'] = [r.randrange(8), r.randrange(8)]
    if song['newer']:
        middle, behind = LEVELS[song['newer'][0]], LEVELS[max(3, song['newer'][1])]
    elif more:
        middle, behind = LEVELS[5], LEVELS[6]
    else:
        middle, behind = LEVELS[[4, 5, 6, 5][song['mix'][0]]], LEVELS[[4, 6, 7, 6][song['mix'][1]]]
    out = []
    for i in range(r.choice([2, 3, 5]) * (3 if 'long' in how else 1)):
        song['first'] = i == 0
        out.append(frame(r, song, more, still, wild))
        if more and r.random() < .15 * between:
            # more channels for it, or another sound: to be passed over
            out.append(frame(r, dict(song, way=r.randrange(8), rich=10), True, still, wild, 1, 0))
        if more and r.random() < .1 * between:
            out.append(frame(r, dict(song, way=r.randrange(8), rich=10), True, still, wild, 0, 1))
    return 'eac3' if more else 'ac3', b''.join(out), middle, behind


def main():
    folder, seed, count = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    how = sys.argv[4:]
    for i in range(count):
        r = random.Random(seed * 1000003 + i)
        kind, b, middle, behind = song_of(r, how)
        name = os.path.join(folder, 'odd-%d-%d.%s' % (seed, i, kind))
        open(name, 'wb').write(b)
        open(name + '.txt', 'w').write('%.17g %.17g\n' % (middle, behind))


if __name__ == "__main__":
    main()
