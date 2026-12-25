#!/usr/bin/env python3
"""Writes JPEG pictures that no usual program writes, to compare
tools/draw/image.omg with libjpeg-turbo.

    python3 tests/draw/jpeg/make.py FOLDER SEED HOW_MANY [SIZE]
    draw_test FOLDER --pictures FOLDER/list.txt

Cameras and programs use a small part of what the format allows. These
pictures use the rest of it as well: how much smaller each colour is
stored, which colours and which frequencies come in which pass, codes,
steps and restarts are chosen at random. list.txt says for each one how
large it is and the CRC-32 of its pixels (red, green, blue, alpha), as
libjpeg-turbo gives them. Needs Pillow, which has libjpeg-turbo in it.

The numbers of a block are kept small enough for pixels between -384 and
640 before they are cut to 0 to 255: beyond that decoders differ.
"""

import io
import os
import random
import struct
import sys
import zlib

R = random.Random()

ZIGZAG = [
    0, 1, 8, 16, 9, 2, 3, 10, 17, 24, 32, 25, 18, 11, 4, 5, 12, 19, 26, 33, 40, 48, 41, 34, 27, 20, 13, 6, 7, 14, 21, 28,
    35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23, 30, 37, 44, 51, 58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54, 47, 55, 62, 63]


def segment(marker, data):
    return b"\xff" * R.choice([1, 1, 1, 2, 5]) + bytes([marker]) + struct.pack(">H", len(data) + 2) + data


def codes(symbols):
    """A code for each symbol, at random: {symbol: (length, code)}, and the segment's bytes."""
    lengths = [0]
    while len(lengths) < len(symbols) + 1:          # one more, as the code of ones only is not allowed
        i = R.randrange(len(lengths)) if R.random() < 0.7 else lengths.index(min(lengths))
        if lengths[i] == 16:
            i = lengths.index(min(lengths))
        lengths[i] += 1
        lengths.append(lengths[i])
    lengths.sort()
    lengths.pop()
    symbols = list(symbols)
    R.shuffle(symbols)
    out, code, before = {}, 0, 0
    for n, s in zip(lengths, symbols):
        code <<= n - before
        before = n
        out[s] = (n, code)
        code += 1
    return out, bytes(lengths.count(n) for n in range(1, 17)) + bytes(symbols)


class Bits:
    def __init__(self):
        self.out, self.word, self.n = bytearray(), 0, 0

    def put(self, n, v):
        self.word, self.n = self.word << n | v, self.n + n
        while self.n >= 8:
            self.n -= 8
            byte = self.word >> self.n & 255
            self.out.append(byte)
            if byte == 255:
                self.out.append(0)
        self.word &= (1 << self.n) - 1

    def end(self):
        if self.n:
            self.put(8 - self.n, (1 << 8 - self.n) - 1)


class Pass:
    """What a pass says, before the codes are known: (table, symbol) and (None, how many bits, bits)."""

    def __init__(self, first, last, high, low, progressive):
        self.first, self.last, self.high, self.low, self.progressive = first, last, high, low, progressive
        self.said, self.run, self.kept, self.table = [], 0, [], None

    def number(self, table, zeros, v):
        n = abs(v).bit_length()
        self.said.append((table, zeros << 4 | n))
        if n:
            self.said.append((None, n, v if v > 0 else v + (1 << n) - 1))

    def flush(self):
        """Blocks in a row that hold nothing more."""
        if self.run:
            n = self.run.bit_length() - 1
            self.said.append((self.table, n << 4))
            if n:
                self.said.append((None, n, self.run - (1 << n)))
            self.said += [(None, 1, b) for b in self.kept]
            self.run, self.kept = 0, []

    def block(self, c, co):
        if self.first == 0:
            if self.high:
                self.said.append((None, 1, co[0] >> self.low & 1))
            else:
                v = co[0] >> self.low
                self.number(("dc", c.dc), 0, v - c.before)
                c.before = v
            if self.progressive:
                return
        self.table = ("ac", c.ac)
        if self.high:
            return self.refine(co)
        zeros = 0
        for k in range(max(self.first, 1), self.last + 1):
            v = co[ZIGZAG[k]]
            v = v >> self.low if v >= 0 else -(-v >> self.low)
            if v == 0:
                zeros += 1
                continue
            self.flush()
            while zeros > 15:
                self.said.append((self.table, 0xF0))
                zeros -= 16
            self.number(self.table, zeros, v)
            zeros = 0
        if zeros:
            self.run += 1
            if not self.progressive or self.run == 32767 or R.random() < 0.1:
                self.flush()

    def refine(self, co):
        """One more bit for each number that is there, and the new ones."""
        now = [abs(co[ZIGZAG[k]]) >> self.low for k in range(64)]
        new = [k for k in range(self.first, self.last + 1) if now[k] == 1]
        zeros, bits = 0, []
        for k in range(self.first, self.last + 1):
            if now[k] == 0:
                zeros += 1
                continue
            while zeros > 15 and new and k <= new[-1]:
                self.flush()
                self.said.append((self.table, 0xF0))
                self.said += [(None, 1, b) for b in bits]
                zeros, bits = zeros - 16, []
            if now[k] > 1:
                bits.append(now[k] & 1)
                continue
            self.flush()
            self.said.append((self.table, zeros << 4 | 1))
            self.said.append((None, 1, int(co[ZIGZAG[k]] > 0)))
            self.said += [(None, 1, b) for b in bits]
            zeros, bits = 0, []
        if zeros or bits:
            self.run += 1
            self.kept += bits
            if self.run == 32767 or len(self.kept) > 900 or R.random() < 0.1:
                self.flush()


class Colour:
    """One of the planes of a picture."""


def blocks(count, steps, busy):
    """The numbers of some blocks. `steps` is what each is multiplied with."""
    out = []
    dc = 0
    for _ in range(count):
        co = [0] * 64
        room = 1500
        dc = max(-900, min(900, dc + R.randint(-300, 300))) if R.random() < 0.8 else dc
        co[0] = int(dc / steps[0])
        for _ in range(R.choice(busy)):
            z = ZIGZAG[min(63, int(R.expovariate(1 / 12)) + 1)] if R.random() < 0.8 else R.randrange(1, 64)
            most = min(room // steps[z], 1023)
            if co[z] == 0 and most > 0:
                co[z] = R.choice([-1, 1]) * min(most, 1 + int(R.expovariate(1 / 3)))
                room -= abs(co[z]) * steps[z]
        out.append(co)
    return out


def passes(colours, progressive, most_blocks):
    """Which colours, frequencies and bits come in which pass."""

    def groups():
        left = colours[:]
        out = []
        while left:
            n = R.choice([1, len(left), len(left)])
            if n > 1 and sum(c.h * c.v for c in left[:n]) > most_blocks:
                n = 1
            out.append(left[:n])
            left = left[n:]
        R.shuffle(out)
        return out

    if not progressive:
        return [(g, 0, 63, 0, 0) for g in groups()]
    low = R.choice([0, 0, 1, 2, 3])
    first = [(g, 0, 0, 0, low) for g in groups()]
    lines = [[(g, 0, 0, bit + 1, bit) for bit in range(low - 1, -1, -1) for g in groups()]]
    for c in colours:
        k = 1
        while k < 64:
            last = R.choice([63, R.randint(k, 63)])
            low = R.choice([0, 0, 1, 2, 4])
            lines.append([([c], k, last, 0, low)] + [([c], k, last, bit + 1, bit) for bit in range(low - 1, -1, -1)])
            k = last + 1
    out = first
    lines = [line for line in lines if line]
    while lines:
        line = R.choice(lines)
        out.append(line.pop(0))
        lines = [line for line in lines if line]
    return out


def jpeg(w, h):
    progressive = R.random() < 0.5
    many = R.choice([1, 3, 3, 3, 3, 4])
    ids = R.choice([[1, 2, 3, 4], [0, 1, 2, 3], [82, 71, 66, 75], [7, 200, 9, 255], [1, 2, 3, 4]])
    colours = []
    most_h, most_v = R.choice([(1, 1), (2, 1), (2, 2), (2, 2), (1, 2), (4, 1), (3, 2), (4, 4), (2, 4)])
    for i in range(many):
        c = Colour()
        c.id, c.dc, c.ac, c.steps = ids[i], 0, 0, R.randrange(4)
        c.h = R.choice([n for n in range(1, most_h + 1) if most_h % n == 0])
        c.v = R.choice([n for n in range(1, most_v + 1) if most_v % n == 0])
        if i == 0 and R.random() < 0.8:
            c.h, c.v = most_h, most_v
        if i and R.random() < 0.6:
            c.h = c.v = 1
        colours.append(c)
    most_h, most_v = max(c.h for c in colours), max(c.v for c in colours)
    if any(most_h % c.h or most_v % c.v for c in colours):
        return None
    out = [b"\xff\xd8"]
    marks = []
    if R.random() < 0.4:
        marks.append(segment(0xE0, b"JFIF\0\1\1\0\0\1\0\1\0\0"))
    if R.random() < 0.3:
        marks.append(segment(0xEE, b"Adobe\0\x64\0\0\0\0" + bytes([R.choice([0, 1, 2])])))
    if R.random() < 0.2:
        marks.append(segment(R.choice([0xE1, 0xE5, 0xFE]), bytes(R.randrange(256) for _ in range(R.randrange(40)))))
    R.shuffle(marks)
    out += marks

    wide = R.random() < 0.2
    steps = []
    for i in range(4):
        most = R.choice([1, 3, 20, 60, 255, 700 if wide else 99])
        steps.append([R.randint(1, most) for _ in range(64)])
    data = b""
    for i, s in enumerate(steps):
        two = max(s) > 255 or wide and R.random() < 0.5
        data += bytes([two << 4 | i]) + (struct.pack(">64H", *(s[z] for z in ZIGZAG)) if two else bytes(s[z] for z in ZIGZAG))
    out.append(segment(0xDB, data))
    head = struct.pack(">BHHB", 8, h, w, many) + b"".join(bytes([c.id, c.h << 4 | c.v, c.steps]) for c in colours)
    out.append(segment(0xC2 if progressive else 0xC1 if wide or R.random() < 0.3 else 0xC0, head))

    across, down = -(-w // (8 * most_h)), -(-h // (8 * most_v))
    busy = R.choice([[0, 1, 2], [0, 0, 3, 10], [0, 5, 20, 40], [0]])
    for c in colours:
        c.wide = across * c.h
        c.blocks = blocks(c.wide * down * c.v, steps[c.steps], busy)
        c.across, c.down = -(-(-(-w * c.h // most_h)) // 8), -(-(-(-h * c.v // most_v)) // 8)
    baseline = out[-1].find(b"\xc0") >= 0 and not progressive
    restart = 0
    for group, first, last, high, low in passes(colours, progressive, 10):
        if R.random() < 0.3:
            restart = R.choice([0, 1, 2, 7, across, 300])
            out.append(segment(0xDD, struct.pack(">H", restart)))
        for c in group:
            c.dc, c.ac = R.randrange(2 if baseline else 4), R.randrange(2 if baseline else 4)
        p = Pass(first, last, high, low, progressive)
        parts = []

        def units():
            if len(group) == 1:
                c = group[0]
                for y in range(c.down):
                    for x in range(c.across):
                        yield [(c, y * c.wide + x)]
            else:
                for y in range(down):
                    for x in range(across):
                        yield [(c, (y * c.v + i) * c.wide + x * c.h + j) for c in group for i in range(c.v) for j in range(c.h)]

        for c in group:
            c.before = 0
        for number, unit in enumerate(units()):
            if restart and number and number % restart == 0:
                p.flush()
                parts.append(p.said)
                p.said = []
                for c in group:
                    c.before = 0
            for c, at in unit:
                p.block(c, c.blocks[at])
        p.flush()
        parts.append(p.said)

        used = {}
        for part in parts:
            for each in part:
                if each[0]:
                    used.setdefault(each[0], set()).add(each[1])
        if not progressive:
            for c in group:
                used.setdefault(("dc", c.dc), {0})
                used.setdefault(("ac", c.ac), {0})
        tables, data = {}, []
        for table, symbols in used.items():
            for _ in range(R.choice([0, 0, 3, 20])):
                symbols.add(R.randrange(12 if table[0] == "dc" else 256))
            tables[table], raw = codes(symbols)
            data.append(bytes([(table[0] == "ac") << 4 | table[1]]) + raw)
        R.shuffle(data)
        if R.random() < 0.5:
            data = [b"".join(data)] if data else []
        out += [segment(0xC4, d) for d in data]
        out.append(segment(0xDA, bytes([len(group)]) + b"".join(bytes([c.id, c.dc << 4 | c.ac]) for c in group)
                           + bytes([first, last, high << 4 | low])))
        for i, part in enumerate(parts):
            bits = Bits()
            for each in part:
                if each[0]:
                    bits.put(*tables[each[0]][each[1]])
                else:
                    bits.put(each[1], each[2])
            bits.end()
            if i:
                out.append(bytes([0xFF, 0xD0 + (i - 1) % 8]))
            out.append(bytes(bits.out))
    out.append(b"\xff\xd9")
    return b"".join(out)


def pixels(data):
    from PIL import Image

    im = Image.open(io.BytesIO(data))
    if im.mode == "CMYK":
        # libjpeg-turbo stops at the four inks; what follows is what Chromium makes of them. They are
        # stored upside down, and Pillow turns them back.
        raw = im.tobytes()
        out = bytearray()
        for i in range(0, len(raw), 4):
            k = 255 - raw[i + 3]
            out += bytes([(255 - raw[i]) * k // 255, (255 - raw[i + 1]) * k // 255, (255 - raw[i + 2]) * k // 255, 255])
        return im.size, bytes(out)
    return im.size, im.convert("RGBA").tobytes()


def main():
    folder, seed, many = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    size = int(sys.argv[4]) if len(sys.argv) > 4 else 60
    R.seed(seed)
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "list.txt"), "w", encoding="ascii", newline="\n") as list_file:
        i = 0
        while i < many:
            data = jpeg(R.randint(1, size), R.randint(1, size))
            if data is None:
                continue
            name = f"odd-{seed}-{i}.jpg"
            with open(os.path.join(folder, name), "wb") as f:
                f.write(data)
            (w, h), rgba = pixels(data)
            print(name, w, h, format(zlib.crc32(rgba), "08x"), file=list_file)
            i += 1


if __name__ == "__main__":
    main()
