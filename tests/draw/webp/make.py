#!/usr/bin/env python3
"""Writes WebP pictures that no usual program writes, to compare
tools/draw/webp.omg with libwebp.

    python3 tests/draw/webp/make.py FOLDER SEED HOW_MANY [SIZE]
    draw_test FOLDER --pictures FOLDER/list.txt

An encoder uses a small part of what the format allows. These pictures
use the rest of it as well: settings, codes and symbols are chosen at
random, so they look like noise. list.txt says for each one how large it
is and the CRC-32 of its pixels (red, green, blue, alpha), as libwebp
gives them. Needs Pillow, which has libwebp in it.

A lossy picture is a head with random settings and after it random bytes,
which always mean something to a VP8 decoder. (Not the byte 0xFF at the
beginning of a stream: no encoder can write that, and decoders differ in
what they make of it. And they differ where a number has more than 16
bits, which happens in one of 2,000 pictures here.) For a lossless one
that would hardly ever be a picture, so there is a small encoder below.
"""

import io
import os
import random
import re
import struct
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
R = random.Random()


def chunk(name, data):
    return name + struct.pack("<I", len(data)) + data + b"\0" * (len(data) & 1)


def riff(*chunks):
    body = b"WEBP" + b"".join(chunks)
    return b"RIFF" + struct.pack("<I", len(body)) + body


# --- lossy: VP8, RFC 6386 ---------------------------------------------------


class BoolWriter:
    """The encoder of section 7.3."""

    def __init__(self):
        self.out, self.range, self.low, self.left = bytearray(), 255, 0, 24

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

    def bits(self, n, value):
        for i in reversed(range(n)):
            self.bit(128, value >> i & 1)

    def maybe(self, n, value):
        self.bit(128, value is not None)
        if value is not None:
            self.bits(n, abs(value))
            self.bit(128, value < 0)


def new_chances():
    """How likely each chance is to be changed: section 13.4, from the
    table in webp.omg."""
    with open(os.path.join(HERE, "../../../tools/draw/webp.omg"), encoding="utf-8") as f:
        text = f.read()
    text = text[text.index("alloc NEW_PROBS") :].split(":=", 1)[1].split("]")[0]
    return [int(x) for x in re.findall(r"\d+", text)][:1056]


def vp8(w, h, new):
    e = BoolWriter()
    most = R.choice([30, 30, 30, 60])       # larger steps give numbers over 16 bits

    def some(low, high, chance=0.5):
        return R.randint(low, high) if R.random() < chance else None

    e.bits(2, 0)
    parted = R.random() < 0.6
    e.bit(128, parted)
    if parted:
        mapped, steps = R.random() < 0.8, R.random() < 0.9
        e.bit(128, mapped)
        e.bit(128, steps)
        if steps:
            whole = R.random() < 0.5
            e.bit(128, whole)
            for _ in range(4):
                e.maybe(7, some(0 if whole else -most, most, 0.8))
            for _ in range(4):
                e.maybe(6, some(0 if whole else -63, 63, 0.8))
        if mapped:
            for _ in range(3):
                v = some(0, 255, 0.8)
                e.bit(128, v is not None)
                if v is not None:
                    e.bits(8, v)
    e.bit(128, R.random() < 0.3)
    e.bits(6, R.choice([0, 3, 10, 20, 40, 63, R.randrange(64)]))
    e.bits(3, R.choice([0, 0, R.randrange(8)]))
    more = R.random() < 0.6
    e.bit(128, more)
    if more:
        change = R.random() < 0.9
        e.bit(128, change)
        if change:
            for _ in range(8):
                e.maybe(6, some(R.choice([-63, -12, -12]), R.choice([12, 12, 63])))
    streams = R.randrange(4)
    e.bits(2, streams)
    e.bits(7, R.randint(0, most))
    for _ in range(5):
        e.maybe(4, some(-15, 15, 0.3))
    e.bit(128, R.random() < 0.5)
    calm = R.random() < 0.7                 # few numbers over 1
    for i, p in enumerate(new):
        v = None
        if calm and i % 11 < 3:
            v = R.choice([[60, 120, 200], [128, 200], [200, 240, 250]][i % 11])
        elif R.random() < 0.02:
            v = R.randint(1, 255)
        e.bit(p, v is not None)
        if v is not None:
            e.bits(8, v)
    empty = R.random() < 0.5
    e.bit(128, empty)
    if empty:
        e.bits(8, R.randint(1, 255))
    e.bits(24, R.getrandbits(24))

    blocks = ((w + 15) // 16) * ((h + 15) // 16)
    first = bytes(e.out) + R.randbytes(30 * blocks + 30)
    n = 1 << streams
    size = 700 * ((h + 15) // 16 + n - 1) // n * ((w + 15) // 16)
    out = struct.pack("<I", len(first) << 5 | 16 | R.randrange(4) << 1)[:3] + b"\x9d\x01\x2a"
    out += struct.pack("<HH", w | R.randrange(4) << 14, h | R.randrange(4) << 14) + first
    out += struct.pack("<I", size)[:3] * (n - 1)
    for _ in range(n):
        out += bytes([R.randrange(255)]) + R.randbytes(size - 1)
    return out


def lossy(w, h, new):
    body = chunk(b"VP8 ", vp8(w, h, new))
    if R.random() < 0.6:
        return riff(body)
    # with an alpha that is not packed: all four filters
    head = struct.pack("<I", 16) + struct.pack("<I", w - 1)[:3] + struct.pack("<I", h - 1)[:3]
    alpha = bytes(R.choice([0, 0, 1, 255, R.randrange(256)]) for _ in range(w * h))
    how = R.randrange(4) << 2 | R.randrange(2) << 4
    return riff(chunk(b"VP8X", head), chunk(b"ALPH", bytes([how]) + alpha), body)


# --- lossless: VP8L, RFC 9649 -----------------------------------------------


class BitWriter:
    def __init__(self):
        self.value, self.size = 0, 0

    def bits(self, n, value):
        assert 0 <= value < 1 << n or n == 0
        self.value |= value << self.size
        self.size += n

    def bytes(self):
        return self.value.to_bytes((self.size + 7) // 8, "little")


# Section 4.2.2: the near distances, as 16 * down + 8 - right.
NEAR = [int(x, 16) for x in """
18 07 17 19 28 06 27 29 16 1a 26 2a 38 05 37 39 15 1b 36 3a 25 2b 48 04 47 49 14 1c 35 3b
46 4a 24 2c 58 45 4b 34 3c 03 57 59 13 1d 56 5a 23 2d 44 4c 55 5b 33 3d 68 02 67 69 12 1e
66 6a 22 2e 54 5c 43 4d 65 6b 32 3e 78 01 77 79 53 5d 11 1f 64 6c 42 4e 76 7a 21 2f 75 7b
31 3f 63 6d 52 5e 00 74 7c 41 4f 10 20 62 6e 30 73 7d 51 5f 40 72 7e 61 6f 50 71 7f 60 70
""".split()]


def distance(code, w):
    if code > 120:
        return code - 120
    p = NEAR[code - 1]
    return max(1, (p >> 4) * w + 8 - (p & 15))


def tree(leaves, deepest):
    """The depths of the leaves of a random tree."""
    out = [0]
    while len(out) < leaves:
        i = R.randrange(len(out))
        if R.random() < 0.5 and max(out) < deepest:
            i = out.index(max(out))
        if out[i] < deepest:
            d = out.pop(i)
            out += [d + 1, d + 1]
    return out


def codes(lengths):
    """{symbol: (its bits, turned round; how many)}"""
    used = [s for s, n in enumerate(lengths) if n]
    if len(used) == 1:
        return {used[0]: (0, 0)}
    out, code = {}, 0
    for n in range(1, 16):
        for s in used:
            if lengths[s] == n:
                out[s] = (int(format(code, f"0{n}b")[::-1], 2), n)
                code += 1
        code <<= 1
    return out


ORDER = [17, 18, 0, 1, 2, 3, 4, 5, 16, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]


def put_code(o, size, symbols):
    """Write a random code for some of `size` symbols, and return it."""
    symbols = sorted(symbols)
    if len(symbols) <= 2 and symbols[-1] < 256 and R.random() < 0.7:
        o.bits(1, 1)
        o.bits(1, len(symbols) - 1)
        if symbols[0] < 2 and R.random() < 0.7:
            o.bits(2, symbols[0] << 1)
        else:
            o.bits(1, 1)
            o.bits(8, symbols[0])
        if len(symbols) == 1:
            return {symbols[0]: (0, 0)}
        o.bits(8, symbols[1])
        return {symbols[0]: (0, 1), symbols[1]: (1, 1)}
    o.bits(1, 0)
    lengths = [0] * size
    depths = [R.randint(1, 15)] if len(symbols) == 1 else tree(len(symbols), 15)
    R.shuffle(depths)
    for s, d in zip(symbols, depths):
        lengths[s] = d
    # the lengths have a code of their own, with signs for repeating
    end = symbols[-1] + 1 if R.random() < 0.6 else size
    signs, i, last = [], 0, 8
    while i < end:
        run = 1
        while i + run < end and lengths[i + run] == lengths[i]:
            run += 1
        if lengths[i] == 0 and run >= 11 and R.random() < 0.95:
            run = R.randint(11, min(run, 138))
            signs.append((18, 7, run - 11))
        elif lengths[i] == 0 and run >= 3 and R.random() < 0.8:
            run = R.randint(3, min(run, 10))
            signs.append((17, 3, run - 3))
        elif lengths[i] == last and run >= 3 and R.random() < 0.8:
            run = min(run, 6)
            signs.append((16, 2, run - 3))
        else:
            run = 1
            last = lengths[i] or last
            signs.append((lengths[i], 0, 0))
        i += run
    if end < size and len(signs) < 2:
        signs.append((0, 0, 0))
        end += 1
    kinds = sorted({s[0] for s in signs})
    second = [0] * 19
    for s, d in zip(kinds, [R.randint(1, 7)] if len(kinds) == 1 else tree(len(kinds), 7)):
        second[s] = d
    many = max(4, max(ORDER.index(s) for s in kinds) + 1)
    o.bits(4, many - 4)
    for s in ORDER[:many]:
        o.bits(3, second[s])
    o.bits(1, end < size)
    if end < size:
        pairs = max(1, (max(len(signs) - 2, 1).bit_length() + 1) // 2)
        o.bits(3, pairs - 1)
        o.bits(2 * pairs, len(signs) - 2)
    code = codes(second)
    for s, n, more in signs:
        o.bits(code[s][1], code[s][0])
        o.bits(n, more)
    return codes(lengths)


def some_of(size):
    return set(R.sample(range(size), min(R.choice([1, 1, 2, 3, 5, 12, 40]), size)))


def prefixed(symbol):
    """A length or distance that begins with a symbol: itself, and the
    bits after the symbol."""
    if symbol < 4:
        return symbol + 1, 0, 0
    n = (symbol - 2) >> 1
    more = R.choice([R.getrandbits(n), 0, (1 << n) - 1])
    return ((2 + (symbol & 1)) << n) + more + 1, n, more


def image(o, w, h, main, greens=None, reds=None):
    """Write a picture of random symbols, and return its pixels."""
    cache_bits = 0 if reds else R.choice([0, 0, 1, 3, 6, 11])
    o.bits(1, cache_bits > 0)
    if cache_bits:
        o.bits(4, cache_bits)
    tiles, groups, shift, across = None, 1, 0, 0
    if main:
        tiled = R.random() < 0.6
        o.bits(1, tiled)
        if tiled:
            shift = R.randint(2, 5)
            o.bits(3, shift - 2)
            across, down = (w + (1 << shift) - 1) >> shift, (h + (1 << shift) - 1) >> shift
            which = R.sample(range(5), R.randint(1, 5))
            tiles = [p >> 8 & 0xFFFF for p in image(o, across, down, False, which, [0])]
            groups = max(tiles) + 1
    sets = []
    for _ in range(groups):
        size = 280 + (1 << cache_bits if cache_bits else 0)
        green = set(greens) if greens else some_of(size)
        if greens and R.random() < 0.5:
            green.add(256 + R.randrange(6))
        if min(green) > 255:
            green.add(R.randrange(256))
        far = {R.randrange(12) for _ in range(R.randint(1, 6))}
        if R.random() < 0.3:
            far.add(R.randrange(40))
        sets.append([put_code(o, size, green), put_code(o, 256, reds or some_of(256)),
                     put_code(o, 256, some_of(256)), put_code(o, 256, some_of(256)), put_code(o, 40, far)])
    lists = [[sorted(code) for code in one] for one in sets]
    pixels, cache, kept = [], [0] * (1 << cache_bits), 0

    def put(code, symbol):
        o.bits(code[symbol][1], code[symbol][0])

    while len(pixels) < w * h:
        at = len(pixels)
        g = tiles[(at // w >> shift) * across + (at % w >> shift)] if tiles else 0
        code, known = sets[g], lists[g]
        while cache_bits and kept < at:
            cache[(0x1E35A7BD * pixels[kept] & 0xFFFFFFFF) >> (32 - cache_bits)] = pixels[kept]
            kept += 1
        # a copy that does not fit is another try; the lowest is a colour
        for symbol in [R.choice(known[0]) for _ in range(30)] + known[0][:1]:
            if symbol < 256:
                r, b, a = (R.choice(known[i]) for i in (1, 2, 3))
                put(code[0], symbol)
                put(code[1], r)
                put(code[2], b)
                put(code[3], a)
                pixels.append(a << 24 | r << 16 | symbol << 8 | b)
                break
            if symbol >= 280:
                put(code[0], symbol)
                pixels.append(cache[symbol - 280])
                break
            length, n, more = prefixed(symbol - 256)
            far = R.choice(known[4])
            back, n2, more2 = prefixed(far)
            back = distance(back, w)
            if back <= at and at + length <= w * h:
                put(code[0], symbol)
                o.bits(n, more)
                put(code[4], far)
                o.bits(n2, more2)
                for _ in range(length):
                    pixels.append(pixels[-back])
                break
    return pixels


def lossless(w, h):
    o = BitWriter()
    o.bits(8, 0x2F)
    o.bits(14, w - 1)
    o.bits(14, h - 1)
    o.bits(1, R.random() < 0.7)
    o.bits(3, 0)
    kinds = [0, 1, 2, 3]
    R.shuffle(kinds)
    for kind in kinds[: R.choice([0, 1, 1, 2, 3, 4])]:
        o.bits(1, 1)
        o.bits(2, kind)
        if kind < 2:
            shift = R.randint(2, 5)
            o.bits(3, shift - 2)
            image(o, (w + (1 << shift) - 1) >> shift, (h + (1 << shift) - 1) >> shift, False,
                  R.sample(range(16 if kind == 0 else 256), R.randint(1, 12)))
        elif kind == 3:
            colours = R.choice([1, 2, 3, 4, 7, 16, 17, 60, 256])
            o.bits(8, colours - 1)
            image(o, colours, 1, False)
            pack = 8 if colours <= 2 else 4 if colours <= 4 else 2 if colours <= 16 else 1
            w = (w + pack - 1) // pack
    o.bits(1, 0)
    image(o, w, h, True)
    return riff(chunk(b"VP8L", o.bytes()))


def main():
    from PIL import Image

    folder, seed, many = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    size = int(sys.argv[4]) if len(sys.argv) > 4 else 60
    R.seed(seed)
    new = new_chances()
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "list.txt"), "w", encoding="ascii", newline="\n") as list_file:
        for i in range(many):
            w, h = R.randint(1, size), R.randint(1, size)
            name = f"{'lossless' if i & 1 else 'lossy'}-{seed}-{i}.webp"
            data = lossless(w, h) if i & 1 else lossy(w, h, new)
            with open(os.path.join(folder, name), "wb") as f:
                f.write(data)
            pixels = Image.open(io.BytesIO(data)).convert("RGBA").tobytes()
            print(name, w, h, format(zlib.crc32(pixels), "08x"), file=list_file)


if __name__ == "__main__":
    main()
