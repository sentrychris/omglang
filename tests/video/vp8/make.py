#!/usr/bin/env python3
"""Random VP8 films that use all of the format.

    python3 make.py FOLDER SEED HOW_MANY [LARGEST SIDE]

writes IVF files. Every bit of the head of a picture is chosen here. The
macroblocks are random bytes: whatever the bytes are, they mean something, and
the chances in the head say how often each thing comes. So one film has all
kinds of guesses, vectors far outside of the picture, macroblocks in 16 parts,
numbers of any size. An encoder uses a small part of that.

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


class BoolWriter:
    """The encoder of RFC 6386, section 7.3."""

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

    def flag(self, value):
        self.bit(128, value)
        return value

    def bits(self, n, value):
        for i in reversed(range(n)):
            self.bit(128, value >> i & 1)

    def maybe(self, n, value):
        if self.flag(value is not None):
            self.bits(n, abs(value))
            self.bit(128, value < 0)


def numbers(path, name):
    """The numbers of a table in one of our programs."""
    with open(os.path.join(HERE, "../../..", path), encoding="utf-8") as f:
        text = f.read()
    text = text[text.index("alloc " + name) :].split(":=", 1)[1].split("]")[0]
    return [int(x) for x in re.findall(r"\d+", text)]


def chance(p):
    return R.random() < p


def some(low, high, p=0.5):
    return R.randint(low, high) if chance(p) else None


class Film:
    def __init__(self, largest):
        self.new_chances = numbers("tools/draw/vp8.omg", "NEW_PROBS")[:1056]
        self.new_vectors = numbers("tools/video/vp8.omg", "NEW_VECTORS")[:38]
        self.largest = largest
        self.version = R.choice([0, 0, 0, 1, 2, 3])
        self.most = R.choice([10, 30, 30, 127])     # larger steps give numbers over 16 bits
        self.quiet = R.choice([0.3, 0.6, 0.9, 0.97])  # how many numbers are none
        self.size()

    def size(self):
        self.w, self.h = R.randint(1, self.largest), R.randint(1, self.largest)

    def picture(self, key):
        e = BoolWriter()
        shown = chance(0.85)
        spare = not key and chance(0.15)            # no other picture needs it, if it is like this in nearly everything
        own = (lambda p: chance(p / 10)) if spare else chance
        if key and chance(0.3):
            self.size()
        if key:
            e.bits(1, R.randrange(2))
            e.flag(chance(0.2))                     # "no sample gets too large": nobody may rely on it
        if e.flag(chance(0.5)):                     # kinds of macroblocks
            mapped, steps = e.flag(own(0.5)), e.flag(own(0.5))
            if steps:
                whole = e.flag(chance(0.5))
                for _ in range(4):
                    e.maybe(7, some(0 if whole else -self.most, self.most, 0.8))
                for _ in range(4):
                    e.maybe(6, some(0 if whole else -63, 63, 0.8))
            if mapped:
                for _ in range(3):
                    v = some(0, 255, 0.8)
                    if e.flag(v is not None):
                        e.bits(8, v)
        e.flag(chance(0.3))                         # the simple way to smooth
        e.bits(6, R.choice([0, 3, 10, 20, 40, 63, R.randrange(64)]))
        e.bits(3, R.choice([0, 0, R.randrange(8)]))
        if e.flag(chance(0.6)) and e.flag(own(0.6)):
            for _ in range(8):
                e.maybe(6, some(R.choice([-63, -12, -12]), R.choice([12, 12, 63])))
        streams = R.randrange(4)
        e.bits(2, streams)
        e.bits(7, R.randint(0, self.most))
        for _ in range(5):
            e.maybe(4, some(-15, 15, 0.3))
        if key:
            e.flag(chance(0.5))                     # the chances stay as they are now
        else:
            golden, alternate = e.flag(own(0.2)), e.flag(own(0.2))
            copy = R.choice([0, 0, 1, 2]) if own(0.99) else 0
            if not golden:
                e.bits(2, copy)
            if not alternate:
                # both 2: libvpx has the old golden picture in both places after it, ffmpeg changes their places
                e.bits(2, R.choice([0, 0, 1] if copy == 2 and not golden else [0, 0, 1, 2]) if own(0.99) else 0)
            e.flag(chance(0.4))
            e.flag(chance(0.4))
            e.flag(own(0.5))
            e.flag(own(0.8))                        # the next one builds on this one
        for i, p in enumerate(self.new_chances):
            v = None
            if i % 11 == 0 and chance(0.3):         # no more numbers
                v = 255 - int(255 * self.quiet) or 1
            elif i % 11 < 3 and chance(0.2):
                v = R.choice([[60, 120, 200], [128, 200], [200, 240, 250]][i % 11])
            elif chance(0.01):
                v = R.randint(1, 255)
            e.bit(p, v is not None)
            if v is not None:
                e.bits(8, v)
        if e.flag(chance(0.7)):                     # macroblocks without numbers
            e.bits(8, R.choice([20, 128, R.randint(1, 255)]))
        if not key:
            e.bits(8, R.choice([10, 60, 200, R.randrange(256)]))    # from this picture
            e.bits(8, R.randrange(256))
            e.bits(8, R.randrange(256))
            if e.flag(chance(0.3)):
                e.bits(32, R.getrandbits(32))
            if e.flag(chance(0.3)):
                e.bits(24, R.getrandbits(24))
            wild = R.choice([0, 0.05, 0.5])
            for i, p in enumerate(self.new_vectors):
                v = None
                if i % 19 == 0 and chance(0.5):     # short or long
                    v = R.choice([5, 60, 120, 126])
                elif chance(wild):
                    v = R.randrange(128)
                e.bit(p, v is not None)
                if v is not None:
                    e.bits(7, v)
        e.bits(24, R.getrandbits(24))
        across, down = (self.w + 15) // 16, (self.h + 15) // 16
        first = bytes(e.out) + R.randbytes(110 * across * down + 30)
        n = 1 << streams
        size = 700 * ((down + n - 1) // n) * across
        head = (not key) | self.version << 1 | shown << 4 | len(first) << 5
        out = struct.pack("<I", head)[:3]
        if key:
            out += b"\x9d\x01\x2a" + struct.pack("<HH", self.w | R.randrange(4) << 14, self.h | R.randrange(4) << 14)
        out += first + struct.pack("<I", size)[:3] * (n - 1)
        return out + R.randbytes(size * n)


def film(largest, many):
    f = Film(largest)
    pictures = [f.picture(i == 0 or chance(0.06)) for i in range(many)]
    out = b"DKIF" + struct.pack("<HH4sHHIIII", 0, 32, b"VP80", f.w, f.h, 30, 1, many, 0)
    for i, p in enumerate(pictures):
        out += struct.pack("<IQ", len(p), i) + p
    return out


def main():
    folder, seed, many = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    largest = int(sys.argv[4]) if len(sys.argv) > 4 else 80
    R.seed(seed)
    os.makedirs(folder, exist_ok=True)
    for i in range(many):
        with open(os.path.join(folder, f"{seed}-{i}.ivf"), "wb") as f:
            f.write(film(largest, R.randint(4, 14)))


if __name__ == "__main__":
    main()
