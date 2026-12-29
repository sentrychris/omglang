#!/usr/bin/env python3
"""Random VP9 films that use all of the format (profiles 0 and 2).

    python3 make.py FOLDER SEED HOW_MANY [LARGEST SIDE] [BITS]

writes IVF files, whose samples have 8, 10 or 12 bits. Every bit of the two heads of a picture is chosen here. The
blocks are random bytes: whatever the bytes are, they mean something, and the
chances in the heads say how often each thing comes. So one film has all sizes of
blocks, all kinds of guesses, vectors far outside of the picture, pictures of
different sizes that build on each other, numbers of any size. An encoder uses a
small part of that.

A film of this kind looks like noise, but there is one right answer for each
sample of it. README.md says how the answers were compared.
"""

import os
import random
import re
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
R = random.Random()


class BitWriter:
    def __init__(self):
        self.text = []

    def bits(self, n, value):
        self.text += [value >> i & 1 for i in reversed(range(n))]
        return value

    def flag(self, value):
        return bool(self.bits(1, int(bool(value))))

    def signed(self, n, value):
        self.bits(n, abs(value))
        self.flag(value < 0)

    def bytes(self):
        t = self.text + [0] * (-len(self.text) % 8)
        return bytes(int("".join(map(str, t[i : i + 8])), 2) for i in range(0, len(t), 8))


class BoolWriter:
    """Answers with chances, as section 9.2 of the standard reads them."""

    def __init__(self):
        self.out, self.range, self.low, self.left = bytearray(), 255, 0, 24
        self.bit(128, 0)

    def bit(self, chance, value):
        split = 1 + (((self.range - 1) * chance) >> 8)
        if value:
            self.low += split
            self.range -= split
        else:
            self.range = split
        while self.range < 128:
            self.range <<= 1
            if self.low >> 31:
                i = len(self.out) - 1
                while self.out[i] == 255:
                    self.out[i] = 0
                    i -= 1
                self.out[i] += 1
            self.low = (self.low << 1) & 0xFFFFFFFF
            self.left -= 1
            if self.left == 0:
                self.out.append(self.low >> 24)
                self.low &= 0xFFFFFF
                self.left = 8
        return value

    def bits(self, n, value):
        for i in reversed(range(n)):
            self.bit(128, value >> i & 1)
        return value

    def bytes(self):
        for _ in range(32):
            self.bit(128, 0)
        return bytes(self.out)


def numbers(name):
    """The numbers of a table of our decoder."""
    with open(os.path.join(HERE, "../../../tools/video/vp9tables.omg"), encoding="utf-8") as f:
        text = f.read()
    text = text[text.index("alloc " + name + " ") :].split('"', 2)[1]
    return [int(x) for x in re.findall(r"\d+", text)]


FIRST = numbers("FIRST_NUMBERS") + numbers("FIRST_OTHERS")
CHANGES = numbers("CHANGES")

# where the chances are, as in vp9.omg
SKIP, SIZES8, OTHER, BOTH, WHICH_TWO, WHICH, MOVES = 1728, 1731, 1743, 1747, 1752, 1757, 1767
CURVE, MODES, PARTS, JOINT, VECTORS = 1788, 1796, 1922, 1970, 1973


def changed(p, d):
    """The chance p after the change d."""
    v, m = CHANGES[d], p - 1

    def around(v, m):
        return v if v > 2 * m else m - (v + 1 >> 1) if v & 1 else m + (v >> 1)

    return 1 + around(v, m) if m * 2 <= 255 else 255 - around(v, 254 - m)


def chance(p):
    return R.random() < p


class Film:
    def __init__(self, largest, bits=8):
        self.bits = bits
        self.wide = chance(0.1)                     # enough for two columns of tiles, and a few four
        self.largest = largest
        self.sets = [None] * 4                      # sets of chances, None where a decoder learned them
        self.kept = [None] * 8                      # the sizes of the pictures that others build on
        self.most = R.choice([5, 20, 40, 60, 255])  # larger steps give numbers over 16 bits
        self.quiet = R.choice([0.3, 0.6, 0.9, 0.97])    # how many numbers are none
        self.loud = chance(0.15)                    # few numbers, but large ones
        if self.loud:
            self.most, self.quiet = R.choice([0, 5, 5]), R.choice([0.97, 0.985])
        self.calm = chance(0.5)                     # few pictures of another size
        self.far = chance(0.3)                      # vectors of 500 samples and more
        self.whole = chance(0.15)                   # hardly any block is smaller than 8 x 8
        self.bare = False                           # there are segments without numbers
        self.size = self.some_size()

    def some_size(self):
        if self.wide:
            return R.choice([R.randint(500, 700), R.randint(1000, 1100)]), R.randint(1, 70)
        return R.randint(1, self.largest), R.randint(1, self.largest)

    # --- the first head ---

    def picture(self, key, shown):
        e = BitWriter()
        e.bits(2, 2)
        e.bits(2, 0 if self.bits == 8 else 1)       # the profile, its lower bit first
        have = [i for i in range(8) if self.kept[i]]
        if shown and have and chance(0.04):
            e.flag(1)
            e.bits(3, R.choice(have))
            return e.bytes()
        e.flag(0)
        e.flag(not key)
        e.flag(shown)
        careful = e.flag(chance(0.15))
        alone, reset = key, 0
        if key:
            e.bits(24, 0x498342)
            self.write_colours(e)
            renew = 255
            if chance(0.3):
                self.size = self.some_size()
            self.write_size(e)
            self.write_shown_size(e)
        else:
            if not shown:
                alone = e.flag(chance(0.2))
            if not careful:
                reset = e.bits(2, R.choice([0, 0, 1, 2, 3]))
            renew = R.choice([0, 1, 1, 1 << R.randrange(8), R.randrange(256)])
            if alone:
                e.bits(24, 0x498342)
                if self.bits > 8:
                    self.write_colours(e)
                e.bits(8, renew)
                if chance(0.05 if self.calm else 0.3):
                    self.size = self.some_size()
                self.write_size(e)
                self.write_shown_size(e)
            else:
                e.bits(8, renew)
                refs = [R.randrange(8) for _ in range(3)]
                if not self.can_follow([self.kept[i] for i in refs]):
                    refs = refs[:1] * 3
                turned = [R.randrange(2) for _ in range(3)] if chance(0.7) else [0, 0, 0]
                for i in range(3):
                    e.bits(3, refs[i])
                    e.flag(turned[i])
                if careful:
                    turned = [0, 0, 0]
                self.like_others(e, [self.kept[i] for i in refs])
                self.write_shown_size(e)
                fine = e.flag(chance(0.6))
                curve = 4
                if not e.flag(chance(0.6)):
                    curve = e.bits(2, R.randrange(4))
        stays, learns = False, False
        if not careful:
            stays = e.flag(chance(0.6))
            learns = not e.flag(self.whole or chance(0.4))
        which = e.bits(2, R.randrange(4))
        if alone or careful:
            if key or careful or reset == 3:
                self.sets = [FIRST[:] for _ in range(4)]
            elif reset == 2:
                self.sets[which] = FIRST[:]
            which = 0
        # smoothing
        e.bits(6, R.choice([0, 3, 10, 20, 40, 63, R.randrange(64)]))
        e.bits(3, R.choice([0, 0, R.randrange(8)]))
        if e.flag(chance(0.6)) and e.flag(chance(0.6)):
            for _ in range(6):
                if e.flag(chance(0.5)):
                    e.signed(6, R.randint(-63, 63) if chance(0.3) else R.randint(-12, 12))
        # steps
        q = 0 if chance(0.08) else R.randint(0, self.most)
        e.bits(8, q)
        lossless = q == 0
        for _ in range(3):
            v = 0 if q == 0 and chance(0.8) else R.choice([0, 0, R.randint(-15, 15)])
            lossless = lossless and v == 0
            if e.flag(v != 0):
                e.signed(4, v)
        # segments
        if e.flag(chance(0.4)):
            if e.flag(chance(0.6)):
                for _ in range(7):
                    if e.flag(chance(0.7)):
                        e.bits(8, R.randint(1, 255))
                if e.flag(chance(0.5)):
                    for _ in range(3):
                        if e.flag(chance(0.7)):
                            e.bits(8, R.randint(1, 255))
            # a segment without numbers must have no small blocks, unless the picture stands alone
            may = alone or self.whole
            if e.flag(self.bare and not may or chance(0.6)):
                whole = e.flag(chance(0.5))
                self.bare = False
                for _ in range(8):
                    if e.flag(chance(0.4)):         # steps
                        v = R.randint(0, self.most)
                        e.signed(8, v if whole or chance(0.5) else -v)
                    if e.flag(chance(0.4)):         # smoothing
                        v = R.randrange(64)
                        e.signed(6, v if whole or chance(0.5) else -v)
                    if e.flag(chance(0.1)):         # from which picture
                        e.bits(2, R.randrange(4))
                    if e.flag(may and chance(0.15)):    # without numbers
                        self.bare = True
        # tiles
        squares = (self.size[0] + 63) // 64
        least, most = 0, 1
        while 64 << least < squares:
            least += 1
        while squares >> most >= 4:
            most += 1
        across = least
        while across < most - 1 and e.flag(chance(0.7)):
            across += 1
        down = 0
        if e.flag(chance(0.2)):
            down = 1 + e.flag(chance(0.5))
        # the second head
        chances = self.sets[which]
        e2 = BoolWriter()
        now = self.second(e2, chances, lossless, alone, None if alone else (curve, fine, turned))
        second = e2.bytes()
        e.bits(16, len(second))
        if stays:
            self.sets[which] = None if learns or now is None else now
        for i in range(8):
            if renew >> i & 1:
                self.kept[i] = self.size
        # the blocks
        out = e.bytes() + second
        w, h = self.size
        rows = (h + 63) // 64
        for y in range(1 << down):
            high = (((y + 1) * rows) >> down) - ((y * rows) >> down)
            for x in range(1 << across):
                last = y == (1 << down) - 1 and x == (1 << across) - 1
                part = bytes([R.randrange(128)]) + R.randbytes(50 + 9000 * high * ((squares >> across) + 1))
                out += part if last else struct.pack(">I", len(part)) + part
        return out

    def write_colours(self, e):
        if self.bits > 8:
            e.flag(self.bits == 12)
        e.bits(3, R.randrange(7))
        e.flag(chance(0.3))

    def write_size(self, e):
        e.bits(16, self.size[0] - 1)
        e.bits(16, self.size[1] - 1)

    def write_shown_size(self, e):
        if e.flag(chance(0.1)):
            e.bits(32, R.getrandbits(32))

    def can_follow(self, sizes):
        return all(max((o[k] + 1) // 2 for o in sizes) <= min(16 * o[k] for o in sizes) for k in range(2))

    def like_others(self, e, sizes):
        """The size of a picture that builds on others: up to half as large as they are, or 16 times as large."""
        for i, s in enumerate(sizes):
            fits = all(2 * s[k] >= o[k] and s[k] <= 16 * o[k] for o in sizes for k in range(2))
            if e.flag(fits and chance(0.9 if self.calm else 0.6)):
                self.size = s
                return
        low = [max((o[k] + 1) // 2 for o in sizes) for k in range(2)]
        high = [min(16 * o[k] for o in sizes) for k in range(2)]
        most = [max(low[k], min(high[k], 1100 if self.wide and k == 0 else self.largest)) for k in range(2)]
        self.size = tuple(R.randint(low[k], most[k]) for k in range(2))
        self.write_size(e)

    # --- the second head ---

    def vector_chance(self, v, i):
        """The i-th chance for one side of vectors, v if that does. The longest of all are often too long to be right."""
        if self.far:
            return v // 4 if i in (1, 2, 3, 5, 7, 8) else max(v, 110) if i == 10 else v
        return v | 64 if i in (1, 2, 3, 5, 7, 8, 10) else v

    def second(self, e, old, lossless, alone, moves):
        now = old[:] if old else None

        def change(p, target=None):
            """Change the p-th chance, or leave it."""
            if not e.bit(252, target is not None):
                return
            if now:
                near = [abs(changed(now[p], d) - target) for d in range(255)]
                d = near.index(min(near))
                now[p] = changed(now[p], d)
            else:
                d = R.choice([R.randrange(20), R.randrange(255)])
            if d < 16:
                e.bits(1, 0), e.bits(4, d)
            elif d < 32:
                e.bits(2, 2), e.bits(4, d - 16)
            elif d < 64:
                e.bits(3, 6), e.bits(5, d - 32)
            elif d < 129:
                e.bits(3, 7), e.bits(7, d - 64)
            else:
                e.bits(3, 7), e.bits(7, d + 1 >> 1), e.bits(1, d + 1 & 1)

        def change_some(p, n, often):
            for i in range(n):
                change(p + i, R.randint(1, 255) if chance(often) else None)

        turns = 0
        if not lossless:
            turns = e.bits(2, R.choice([0, 1, 2, 3, 3, 3, 3]))
            if turns == 3:
                turns += e.bits(1, chance(0.8))
        if turns == 4:
            change_some(SIZES8, 12, 0.3)
        for t in range(4 if turns == 4 else turns + 1):
            if not e.bits(1, chance(0.8)):
                continue
            for i in range(24):
                for j in range(3 if i % 6 == 0 else 6):
                    for k in range(3):
                        v = None
                        if k == 0 and chance(0.3):  # no more numbers
                            v = max(1, int(255 * self.quiet))
                        elif k == 2 and self.loud:  # few numbers are 1
                            v = R.choice([1, 5, 20])
                        elif k > 0 and chance(0.2):
                            v = R.choice([[128, 200], [200, 240, 250]][k - 1])
                        elif chance(0.01):
                            v = R.randint(1, 255)
                        change(t * 432 + i * 18 + j * 3 + k, v)
        change_some(SKIP, 3, 0.4)
        if alone:
            return now
        curve, fine, turned = moves
        often = R.choice([0.02, 0.1, 0.5])
        change_some(MOVES, 21, often)
        if curve == 4:
            change_some(CURVE, 8, often)
        change_some(OTHER, 4, often)
        both = 0
        if turned[1] != turned[0] or turned[2] != turned[0]:
            if e.bits(1, chance(0.8)):
                both = 1 + e.bits(1, chance(0.7))
        if both == 2:
            change_some(BOTH, 5, often)
        if both != 1:
            change_some(WHICH, 10, often)
        if both != 0:
            change_some(WHICH_TWO, 5, often)
        change_some(MODES, 36, often)
        for i in range(48):
            if self.whole and now and i < 12:
                change(PARTS + i, 255 if i % 3 == 0 and now[PARTS + i] != 255 else None)
            else:
                change_some(PARTS + i, 1, often)
        wild = R.choice([0.3, 0.6] if self.far else [0, 0.05, 0.3])

        def vectors(p, n):
            for i in range(n):
                v = R.randrange(128) if chance(wild) else None
                # the longest of all are not always right
                if v is not None and VECTORS <= p + i:
                    v = self.vector_chance(v, (p + i - VECTORS) % 33)
                if e.bit(252, v is not None):
                    e.bits(7, v)
                    if now:
                        now[p + i] = v * 2 + 1

        vectors(JOINT, 3)
        for i in range(2):
            vectors(VECTORS + i * 33, 22)
        for i in range(2):
            vectors(VECTORS + i * 33 + 22, 9)
        if fine:
            for i in range(2):
                vectors(VECTORS + i * 33 + 31, 2)
        return now


def packet(pictures):
    """Several pictures as one, with their sizes at the end."""
    wide = max((len(p).bit_length() + 7) // 8 for p in pictures)
    mark = bytes([0xC0 | wide - 1 << 3 | len(pictures) - 1])
    return b"".join(pictures) + mark + b"".join(struct.pack("<I", len(p))[:wide] for p in pictures) + mark


def film(largest, many, bits):
    f = Film(largest, bits)
    packets = []
    for i in range(many):
        pictures = []
        while chance(0.25) and len(pictures) < 7 and (i or pictures):
            pictures.append(f.picture(False, False))
        pictures.append(f.picture(i == 0 and not pictures or chance(0.05), True))
        packets.append(packet(pictures))
    w, h = f.size
    out = b"DKIF" + struct.pack("<HH4sHHIIII", 0, 32, b"VP90", w, h, 30, 1, many, 0)
    for i, p in enumerate(packets):
        out += struct.pack("<IQ", len(p), i) + p
    return out


def main():
    folder, seed, many = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    largest = int(sys.argv[4]) if len(sys.argv) > 4 else 100
    bits = int(sys.argv[5]) if len(sys.argv) > 5 else 8
    os.makedirs(folder, exist_ok=True)
    for i in range(many):
        R.seed(seed * 1000003 + i)
        with open(os.path.join(folder, f"{seed}-{i}.ivf"), "wb") as f:
            f.write(film(largest, R.randint(3, 10), bits))


if __name__ == "__main__":
    main()
