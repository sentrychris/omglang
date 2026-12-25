#!/usr/bin/env python3
"""Make MP4 files at random with Apple Lossless that use what the format allows.

    make.py FOLDER SEED COUNT

16, 20, 24 and 32 bits, one to eight channels, 0 to 31 weights, numbers that
are written as they are, lower bits that stand beside, long rows of zeros,
packets that are shorter than the others; and around them an MP4 file with its
tables in different ways. What it sounds like has no sense, but every program
must give the same. ../README.md says how to compare them with others.
"""
import os, random, struct, sys

ELEMENTS = {1: [0], 2: [1], 3: [0, 1], 4: [0, 1, 0], 5: [0, 1, 1], 6: [0, 1, 1, 3], 7: [0, 1, 1, 0, 3], 8: [0, 1, 1, 1, 3]}


class Bits:
    def __init__(self):
        self.text = []

    def put(self, v, n):
        if n:
            self.text.append(format(v & ((1 << n) - 1), '0%db' % n))

    def bytes(self):
        t = ''.join(self.text)
        t += '0' * (-len(t) % 8)
        return int('1' + t, 2).to_bytes(len(t) // 8 + 1, 'big')[1:]


def size(v):
    return max(v.bit_length() - 1, 0)


def code(out, v, k, wide):
    """v in up to eight 1 and k bits, or as it is behind nine."""
    if k == 1:
        ones, low, bits = v, 0, 0
    else:
        ones, low = divmod(v, (1 << k) - 1)
        low, bits = (low + 1, k) if low else (0, k - 1)
    if ones > 8:
        out.put(0x1FF, 9)
        out.put(v, wide)
    else:
        out.put((1 << ones) - 1 << 1, ones + 1)
        out.put(low, bits)


def rest(r, out, count, wide, first, quick, longest):
    """Numbers at random, as rest() in tools/audio/alac.omg reads them."""
    loud = min(r.choice([0, 1, 4, 30, 1000, 1 << wide - 2]), (1 << wide - 1) - 1)
    past, one, i, x = first, 0, 0, []
    while len(x) < count:
        x += [0] * r.choice([0, 0, 1, 9, 300]) + [r.randint(-loud, loud) for k in range(r.choice([1, 20, 200]))]
        loud = min(r.choice([loud, loud, loud, 0, 3, 100, 1 << wide - 2]), (1 << wide - 1) - 1)
    x = x[:count]
    while i < count:
        v = 2 * x[i] if x[i] >= 0 else -2 * x[i] - 1
        code(out, v - one, min(size((past >> 9) + 3), longest), wide)
        one = 0
        i += 1
        past = 0xFFFF if v > 0xFFFF else past + v * quick - (past * quick >> 9)
        if past < 128 and i < count:
            n = i
            while n < count and x[n] == 0:
                n += 1
            code(out, n - i, min(7 - size(past) + (past + 16 >> 6), longest), 16)
            one, past, i = 1, 0, n


def element(r, out, two, most, count, depth, first, factor, longest):
    out.put(0, 12)
    told = count != most or r.random() < 0.2
    out.put(told, 1)
    less = r.choice([0, 0, 1, 2, 3])
    if depth == 32:
        less = max(less, 1)
    if less * 8 >= depth or less and depth == 16 and r.random() < 0.8:
        less = 0
    plain = r.random() < 0.1
    out.put(0 if plain else less, 2)
    out.put(plain, 1)
    if told:
        out.put(count, 32)
    lists = 2 if two else 1
    if plain:
        for i in range(count * lists):
            out.put(r.randrange(1 << depth), depth)
        return
    out.put(r.randrange(6), 8)
    out.put(r.choice([0, 0, 1, 2, 4, r.randrange(128)]), 8)
    wide = depth - less * 8 + two
    quicks = []
    for c in range(lists):
        order = min(r.choice([0, 1, 4, 5, 6, 8, 8, 30, 31, r.randrange(32)]), most - 1)
        quick = r.choice([4, 4, r.randrange(1, 8)])
        out.put(r.choice([0, 0, 0, 15]), 4)
        out.put(r.choice([9, 9, r.randrange(1, 16)]), 4)
        out.put(quick, 3)
        out.put(order, 5)
        much = r.choice([10, 1000, 28000])
        for i in range(order):
            out.put(r.randint(-much, much), 16)
        quicks.append(quick * factor // 4)
    for i in range(count * lists):
        out.put(r.getrandbits(8 * less) if less else 0, 8 * less)
    for quick in quicks:
        rest(r, out, count, wide, first, quick, longest)


def box(kind, *parts):
    b = b''.join(parts)
    return struct.pack('>I', len(b) + 8) + kind + b


def many(r, rows, form):
    return struct.pack('>II', 0, len(rows)) + b''.join(struct.pack(form, *row) for row in rows)


def write(r):
    depth = r.choice([16, 16, 20, 24, 32])
    channels = r.choice([1, 2, 2, 3, 4, 5, 6, 7, 8])
    most = r.choice([16, 100, 1000, 4096])
    first, factor, longest = r.choice([(10, 40, 14), (10, 40, 14), (r.randrange(256), r.randrange(1, 80), r.randint(1, 16))])
    rate = r.choice([8000, 44100, 48000, 96000])
    packets = []
    lengths = [most] * r.choice([1, 2, 5]) + [r.randint(1, most)]
    for count in lengths:
        out = Bits()
        for n, kind in enumerate(ELEMENTS[channels]):
            out.put(kind, 3)
            out.put(n, 4)
            element(r, out, kind == 1, most, count, depth, first, factor, longest)
        out.put(7, 3)
        packets.append(out.bytes())
    cookie = struct.pack('>IBBBBBBHIII', most, 0, depth, factor, first, longest, channels, 255, 0, 0, rate)
    entry = box(b'alac', bytes(6), struct.pack('>HIIHHHHI', 1, 0, 0, min(channels, 2), 16, 0, 0, rate << 16 & 0xFFFFFFFF), box(b'alac', bytes(4), cookie))
    # the packets stand in pieces of some each
    pieces, left = [], list(packets)
    while left:
        n = r.randint(1, 3)
        pieces.append(left[:n])
        left = left[n:]
    front = box(b'ftyp', b'M4A ', bytes(4), b'M4A ')
    data, places = b'', []
    for piece in pieces:
        data += bytes(r.choice([0, 0, 5]))
        places.append(len(front) + 8 + len(data))
        data += b''.join(piece)
    total = sum(lengths)
    begins = r.choice([0, 0, r.randrange(total)])
    rows = []
    for i, piece in enumerate(pieces):
        if not rows or rows[-1][1] != len(piece) or r.random() < 0.1:
            rows.append((i + 1, len(piece), 1))
    times = [(len(lengths) - 1, most), (1, lengths[-1])]
    table = box(b'stco', many(r, [(p,) for p in places], '>I')) if r.random() < 0.7 else box(b'co64', many(r, [(p,) for p in places], '>Q'))
    stbl = box(b'stbl', box(b'stsd', struct.pack('>II', 0, 1), entry), box(b'stts', many(r, times, '>II')), box(b'stsc', many(r, rows, '>III')),
               box(b'stsz', struct.pack('>III', 0, 0, len(packets)), b''.join(struct.pack('>I', len(p)) for p in packets)), table)
    minf = box(b'minf', box(b'smhd', bytes(8)), box(b'dinf', box(b'dref', struct.pack('>II', 0, 1), box(b'url ', b'\0\0\0\1'))), stbl)
    mdia = box(b'mdia', box(b'mdhd', struct.pack('>IIIIIHH', 0, 0, 0, rate, total, 0x55C4, 0)), box(b'hdlr', bytes(8), b'soun', bytes(13)), minf)
    edit = box(b'edts', box(b'elst', struct.pack('>IIIiI', 0, 1, total - begins, begins, 0x10000))) if begins else b''
    matrix = struct.pack('>9I', 0x10000, 0, 0, 0, 0x10000, 0, 0, 0, 0x40000000)
    tkhd = box(b'tkhd', struct.pack('>IIIIIIIIHHHH', 7, 0, 0, 1, 0, total, 0, 0, 0, 0, 0x100, 0), matrix, bytes(8))
    mvhd = box(b'mvhd', struct.pack('>IIIIIIH', 0, 0, 0, rate, total, 0x10000, 0x100), bytes(10), matrix, bytes(24), struct.pack('>I', 2))
    return front + box(b'mdat', data) + box(b'moov', mvhd, box(b'trak', tkhd, edit, mdia))


if __name__ == '__main__':
    folder, seed, count = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    os.makedirs(folder, exist_ok=True)
    for i in range(count):
        with open(os.path.join(folder, 'odd-%d-%d.m4a' % (seed, i)), 'wb') as f:
            f.write(write(random.Random(seed * 1000003 + i)))
