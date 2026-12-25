#!/usr/bin/env python3
"""Make Opus files at random that use what the format allows.

    make.py FOLDER SEED COUNT [small]

Whatever bytes stand in an Opus packet, they mean some sound. So the packets
hold random bytes behind a first byte that says what they are, and use every
way there is: speech, music and both, all lengths and widths, changes from one
to the other, one to 48 frames, frames of equal or different length, frames
that are missing, bytes that fill up. Around them: one to eight channels in
several streams, streams nobody hears, louder and softer, songs one after the
other, a beginning and an end that are cut off. `small` makes shorter ones.

../README.md says how to compare them with other programs.
"""
import os, random, struct, sys


def crc(b):
    v = 0
    for x in b:
        v ^= x << 24
        for k in range(8):
            v = ((v << 1) ^ 0x04C11DB7 if v >> 31 else v << 1) & 0xFFFFFFFF
    return v


def page(stream, number, place, sizes, body, goes_on=False, begins=False, ends=False):
    b = bytearray(b'OggS\0' + bytes([goes_on | begins << 1 | ends << 2]))
    b += struct.pack('<qIII', place, stream, number, 0) + bytes([len(sizes)]) + bytes(sizes) + body
    b[22:26] = struct.pack('<I', crc(b))
    return bytes(b)


def pages(stream, number, packets, places, full, fresh):
    """Pages that hold these packets; the last one ends the stream. After each
    packet stands the place in `places`. `full`: how many bytes a page has
    about. `fresh`: packets after which a page must end."""
    out = []
    sizes, body, place, goes_on = [], b'', -1, False
    for i, b in enumerate(packets):
        at = 0
        while True:
            if len(sizes) == 255 or len(body) >= full and sizes:
                out.append((stream, number + len(out), place, sizes, body, goes_on))
                goes_on = at > 0
                sizes, body, place = [], b'', -1
            n = min(255, len(b) - at)
            sizes.append(n)
            body += b[at:at + n]
            at += n
            if n < 255:
                break
        place = places[i]
        if i in fresh or i == len(packets) - 1:
            out.append((stream, number + len(out), place, sizes, body, goes_on))
            sizes, body, place, goes_on = [], b'', -1, False
    return out


def length(kind):
    """How many moments a frame has, 48,000 a second."""
    if kind < 12:
        return [480, 960, 1920, 2880][kind & 3]
    if kind < 16:
        return [480, 960][kind & 1]
    return [120, 240, 480, 960][kind & 3]


def size_of(n):
    return bytes([n]) if n < 252 else bytes([252 + (n & 3), (n - (252 + (n & 3))) >> 2])


def packet(r, kind, two, count, inner, most):
    """`count` frames of random bytes. `inner`: with the length of the last
    one, as every stream but the last needs it."""
    frames = [r.randbytes(0 if r.random() < 0.05 else r.choice([1, 2, 5, 20, 60, 200, r.randrange(1, 1276)]) % (most + 1)) for i in range(count)]
    if count > 1 and r.random() < 0.5:
        frames = [r.randbytes(len(frames[0])) for f in frames]
    same = len({len(f) for f in frames}) == 1
    way = 3
    if count == 1 and r.random() < 0.9:
        way = 0
    elif count == 2 and r.random() < 0.7:
        way = 1 if same else 2
    b = bytes([kind << 3 | two << 2 | way])
    pad = b''
    told = frames[:-1]
    if way == 3:
        fill = r.choice([0, 0, 0, 1, 2, 100, 254, 255, 256, 700])
        vbr = not same or r.random() < 0.3
        b += bytes([vbr << 7 | (fill > 0) << 6 | count])
        if fill:
            fill -= 1
            while fill >= 255:
                b += b'\xff'
                fill -= 254 + 1
                pad += bytes(254)
            b += bytes([fill])
            pad += bytes(fill)
        if not vbr:
            told = []
    elif way < 2:
        told = []
    if inner:
        told = told + [frames[-1]]
    return b + b''.join(size_of(len(f)) for f in told) + b''.join(frames) + pad


def song(r, small, same=None):
    channels = same or r.choice([1, 1, 2, 2, 2, 3, 4, 5, 6, 7, 8])
    family = 1 if channels > 2 or r.random() < 0.15 else 0
    streams, pairs = 1, channels - 1
    places = list(range(channels))
    if family:
        streams = r.randint(1, channels)
        pairs = r.randint(max(0, channels - streams), streams) if channels <= 2 * streams else streams
        places = [r.choice([255] + list(range(streams + pairs))) if r.random() < 0.1 else c % (streams + pairs) for c in range(channels)]
        r.shuffle(places)
    before = r.choice([0, 120, 312, 312, 312, 3840, r.randrange(6000)])
    gain = r.choice([0, 0, 0, -2000, 700, r.randint(-3000, 1000)])
    head = b'OpusHead' + struct.pack('<BBHIhB', 1, channels, before, r.choice([0, 8000, 44100, 48000]), gain, family)
    if family:
        head += bytes([streams, pairs] + places)
    notes = [b'TITLE=Made at random', 'ARTIST=Nobody \u00e4\u4e2d'.encode()]
    second = b'OpusTags' + struct.pack('<I', 7) + b'make.py' + struct.pack('<I', len(notes))
    second += b''.join(struct.pack('<I', len(n)) + n for n in notes) + bytes(r.choice([0, 0, 50, 3000]))
    # music
    kinds = r.choice([range(0, 12), range(12, 16), range(16, 32), range(32), [r.randrange(32)]])
    stay = r.random() < 0.5
    most = r.choice([30, 60, 200] if small else [1275, 1275, 60])
    packets, ends, now = [], [], 0
    kind, two = r.choice(kinds), r.randrange(2)
    total = before + r.choice([300, 2000, 5000] if small else [300, 5000, 20000, 40000])
    while now < total:
        if not stay or r.random() < 0.1:
            kind, two = r.choice(kinds), r.randrange(2)
        long = length(kind)
        count = r.choice([1, 1, 1, 2, 2, 3, 5760 // long])
        if count * long > 5760:
            count = 1
        b = b''
        for s in range(streams):
            k = kind
            if s:
                k = r.choice([k for k in range(32) if length(k) == long])
            b += packet(r, k, r.randrange(2) if s else two, count, s + 1 < streams, most)
        packets.append(b)
        now += count * long
        ends.append(now)
    stream = r.randrange(1 << 32)
    begins = r.choice([0, 0, r.randrange(1 << 40)])
    full = r.choice([1, 300, 4000, 65025])
    front = pages(stream, 1, [second], [0], r.choice([500, 65025]), set())
    fresh = {i for i in range(len(packets)) if r.random() < 0.1}
    body = pages(stream, 1 + len(front), packets, [begins + e for e in ends], full, fresh)
    # the end is cut off
    old = [p[2] for p in body[:-1] if p[2] >= 0]
    least = max([begins + before] + old[-1:])
    s, n, place, sizes, data, goes_on = body[-1]
    if r.random() < 0.5 and least <= place:
        body[-1] = (s, n, r.randint(least, place), sizes, data, goes_on)
    out = page(stream, 0, 0, [len(head)], head, begins=True)
    out += b''.join(page(*p) for p in front) + b''.join(page(*p) for p in body[:-1])
    return out + page(*body[-1], ends=True), channels


def write(r, small):
    data, channels = song(r, small)
    if r.random() < 0.2:
        for i in range(r.randint(1, 4)):
            data += song(r, small, channels)[0]
    return data


if __name__ == '__main__':
    folder, seed, count = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    os.makedirs(folder, exist_ok=True)
    for i in range(count):
        r = random.Random(seed * 1000003 + i)
        with open(os.path.join(folder, 'odd-%d-%d.opus' % (seed, i)), 'wb') as f:
            f.write(write(r, 'small' in sys.argv[4:]))
