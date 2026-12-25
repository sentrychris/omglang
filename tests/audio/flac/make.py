"""Writes FLAC files at random that use everything the format allows.

    python3 make.py FOLDER SEED COUNT

Beside each NAME.flac comes NAME.raw: the sound as 16-bit numbers, little
end first, as a player with one or two loudspeakers has it. Files with
more than two channels have the numbers of all of them in it, because how
to mix them is not a matter of the format. `flac -d` agrees with the
numbers before they are made shorter: see README.md in the folder above.
"""
import os
import random
import struct
import sys


class Bits:
    def __init__(self):
        self.text = []

    def put(self, value, count):
        if count:
            self.text.append(format(value & ((1 << count) - 1), '0%db' % count))

    def zeros(self, count):
        self.text.append('0' * count + '1')

    def bytes(self):
        text = ''.join(self.text)
        text += '0' * (-len(text) % 8)
        return int('1' + text, 2).to_bytes(len(text) // 8 + 1, 'big')[1:]


def crc(data, poly, size):
    v = 0
    for b in data:
        v ^= b << (size - 8)
        for _ in range(8):
            v = v << 1 ^ (poly if v >> (size - 1) & 1 else 0)
            v &= (1 << size) - 1
    return v


def utf8(n):
    if n < 0x80:
        return bytes([n])
    more = 1
    while n >= 1 << (6 * more + 6 - more):
        more += 1
    first = 0xFF << (7 - more) & 0xFF
    return bytes([first | n >> 6 * more] + [0x80 | n >> 6 * k & 63 for k in range(more - 1, -1, -1)])


def residual(r, out, values, order, count):
    orders = [o for o in range(9) if count % (1 << o) == 0 and count >> o >= max(order, 1)]
    order_of_parts = r.choice(orders)
    wide = r.randrange(2)
    out.put(wide, 2)
    out.put(order_of_parts, 4)
    each, at = count >> order_of_parts, 0
    for part in range(1 << order_of_parts):
        n = each - (order if part == 0 else 0)
        some = values[at:at + n]
        at += n
        code = [2 * v if v >= 0 else -2 * v - 1 for v in some]
        most = max(code, default=0)
        size = 4 + wide
        if r.random() < 0.15 and most < 1 << 31:
            # plain numbers
            bits = max((max(v, -v - 1).bit_length() + 1 for v in some), default=0)
            if not any(some) and r.random() < 0.5:
                bits = 0
            out.put(-1, size)
            out.put(bits, 5)
            if bits < 32:
                for v in some:
                    out.put(v, bits)
                continue
            out.text.pop(), out.text.pop()
        mean = sum(code) // max(n, 1)
        k = max(0, mean.bit_length() - r.choice([0, 1, 1, 2]))
        k = max(k, most.bit_length() - 10)     # or a single number takes a page
        k = min(k, (1 << size) - 2)
        out.put(k, size)
        for v in code:
            out.zeros(v >> k)
            out.put(v, k)


def subframe(r, out, x, depth):
    count = len(x)                   # flac 1.4.3 wants more numbers than a rule looks back at
    out.put(0, 1)
    wasted = 0
    if any(x):
        while all(v >> wasted & 1 == 0 for v in x):
            wasted += 1
        wasted = r.choice([0, wasted]) if wasted < depth else 0
    x = [v >> wasted for v in x]
    depth -= wasted
    kinds = ['verbatim'] * 1 + ['fixed'] * 4 + ['foretold'] * 6
    kind = 'constant' if len(set(x)) == 1 and r.random() < 0.8 else r.choice(kinds)

    def head(code):
        out.put(code, 6)
        out.put(wasted > 0, 1)
        if wasted:
            out.zeros(wasted - 1)
    if kind == 'constant':
        head(0)
        out.put(x[0], depth)
        return
    if kind == 'fixed':
        order = r.randrange(min(5, count))
        rule = [[], [1], [2, -1], [3, -3, 1], [4, -6, 4, -1]][order]
        rest = [x[i] - sum(f * x[i - 1 - k] for k, f in enumerate(rule)) for i in range(order, count)]
        if all(abs(v) < 1 << 30 for v in rest):
            head(8 + order)
            for v in x[:order]:
                out.put(v, depth)
            residual(r, out, rest, order, count)
            return
    if kind == 'foretold' and count > 1:
        order = min(count - 1, r.choice([r.randrange(1, 33), r.randrange(1, 13), 32]))
        size = r.randrange(2, 16)
        shift = r.randrange(0, 16)
        top = (1 << (size - 1)) - 1
        rule = [r.choice([0, 1, -1, r.randint(-top - 1, top)]) for _ in range(order)]
        if r.random() < 0.8:
            # one that is of some use: the last number again, or a line
            good = [1] if order < 2 or r.random() < 0.5 else [2, -1]
            shift = max(0, min(size - 3, 15))
            rule = [r.randrange(-1, 2) if r.random() < 0.2 else 0 for _ in range(order)]
            for k, f in enumerate(good):
                rule[k] = max(-top - 1, min(top, f << shift))
        rest = [x[i] - (sum(f * x[i - 1 - k] for k, f in enumerate(rule)) >> shift) for i in range(order, count)]
        if all(abs(v) < 1 << 30 for v in rest):
            head(31 + order)
            for v in x[:order]:
                out.put(v, depth)
            out.put(size - 1, 4)
            out.put(shift, 5)
            for f in rule:
                out.put(f, size)
            residual(r, out, rest, order, count)
            return
    head(1)
    for v in x:
        out.put(v, depth)


def music(r, count, depth):
    top = (1 << (depth - 1)) - 1
    kind = r.randrange(6)
    if kind == 0:
        return [r.choice([0, 0, top, -top - 1, r.randint(-top - 1, top)])] * count
    if kind == 1:
        return [r.randint(-top - 1, top) for _ in range(count)]
    step, v, out = max(1, top >> r.randrange(2, 12)), 0, []
    hole = r.randrange(4) if kind == 2 else 0
    slope = 0
    for _ in range(count):
        slope = slope * 3 // 4 + r.randint(-step, step)
        v = max(-top - 1, min(top, v + slope))
        out.append(v >> hole << hole)
    return out


def write(r):
    depth = r.choice([16, 16, 16, 24, 24, 8, 12, 20, 32, r.randrange(4, 33)])
    channels = r.choice([1, 2, 2, 2, 2, r.randrange(1, 9)])
    rate = r.choice([44100, 48000, 96000, 8000, 22050, 192000, 11025, 37800, 655350, 12345, r.randrange(1, 655351)])
    varies = r.random() < 0.3
    size = r.choice([16, 192, 576, 1152, 256, 512, 1024, 100, r.randrange(16, 1500)])
    blocks = r.randrange(3, 9)
    at, frames, sound = 0, b'', [[] for _ in range(channels)]
    places = []
    for i in range(blocks):
        count = r.randrange(16, size + 1) if varies else size
        if i == blocks - 1:
            count = r.randrange(1, size + 1)
        way = channels - 1
        if channels == 2:
            way = r.choice([1, 8, 9, 10])
        x = [music(r, count, depth) for _ in range(channels)]
        if channels == 2 and r.random() < 0.7:
            # two that are alike
            top = (1 << (depth - 1)) - 1
            x[1] = [max(-top - 1, min(top, v + r.randint(-3, 3))) for v in x[0]]
        head = bytearray([0xFF, 0xF8 | varies])
        sizes = {192: 1, 576: 2, 1152: 3, 2304: 4, 4608: 5, 256: 8, 512: 9, 1024: 10}
        a = sizes[count] if count in sizes and r.random() < 0.8 else 6 if count <= 256 and r.random() < 0.8 else 7
        rates = {88200: 1, 176400: 2, 192000: 3, 8000: 4, 16000: 5, 22050: 6, 24000: 7, 32000: 8, 44100: 9, 48000: 10, 96000: 11}
        ways = [0]
        if rate in rates:
            ways.append(rates[rate])
        if rate % 1000 == 0 and rate < 256000:
            ways.append(12)
        if rate < 65536:
            ways.append(13)
        if rate % 10 == 0:
            ways.append(14)
        b = r.choice(ways)
        depths = {8: 1, 12: 2, 16: 4, 20: 5, 24: 6, 32: 7}
        d = depths[depth] if depth in depths and r.random() < 0.8 else 0
        head += bytes([a << 4 | b, way << 4 | d << 1])
        head += utf8(at if varies else i)
        if a in (6, 7):
            head += (count - 1).to_bytes(a - 5, 'big')
        if b == 12:
            head.append(rate // 1000)
        if b in (13, 14):
            head += (rate // (1 if b == 13 else 10)).to_bytes(2, 'big')
        head.append(crc(head, 0x07, 8))
        out = Bits()
        y = x
        if way == 8:
            y = [x[0], [p - q for p, q in zip(*x)]]
        elif way == 9:
            y = [[p - q for p, q in zip(*x)], x[1]]
        elif way == 10:
            y = [[(p + q) >> 1 for p, q in zip(*x)], [p - q for p, q in zip(*x)]]
        for c, v in enumerate(y):
            subframe(r, out, v, depth + (1 if way in (8, 10) and c == 1 or way == 9 and c == 0 else 0))
        frame = bytes(head) + out.bytes()
        places.append((at, len(frames), count))
        frames += frame + crc(frame, 0x8005, 16).to_bytes(2, 'big')
        for c in range(channels):
            sound[c] += x[c]
        at += count
    told = 0 if r.random() < 0.15 else at
    info = struct.pack('>HH', 16 if varies else size, size) + bytes(6)
    info += (rate << 44 | (channels - 1) << 41 | (depth - 1) << 36 | told).to_bytes(8, 'big') + bytes(16)
    parts = [(0, info)]
    if r.random() < 0.5:
        parts.append((3, b''.join(struct.pack('>QQH', *p) for p in places) + b'\xff' * 8 + bytes(10)))
    if r.random() < 0.5:
        parts.insert(r.randrange(1, len(parts) + 1), (1, bytes(r.randrange(200))))
    out = b'fLaC'
    for i, (kind, data) in enumerate(parts):
        out += bytes([kind | (128 if i == len(parts) - 1 else 0)]) + len(data).to_bytes(3, 'big') + data
    pcm = []
    for i in range(at):
        for c in range(channels):
            v = sound[c][i]
            pcm.append(v >> (depth - 16) if depth > 16 else v << (16 - depth))
    return out + frames, struct.pack('<%dh' % len(pcm), *pcm)


if __name__ == '__main__':
    folder, seed, count = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    os.makedirs(folder, exist_ok=True)
    for i in range(count):
        name = os.path.join(folder, 'odd-%d-%d' % (seed, i))
        data, pcm = write(random.Random(seed * 1000003 + i))
        open(name + '.flac', 'wb').write(data)
        open(name + '.raw', 'wb').write(pcm)
