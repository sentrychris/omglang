"""Writes MP3 files at random that use everything the format allows.

    python3 make.py FOLDER SEED COUNT [FRAMES] [wild]

An encoder uses a small part of what a decoder has to know: LAME writes
no places between left and right, no mixed blocks and few of the codes.
Here everything that a frame can say is drawn at random, and the numbers
of the music too. It sounds like a broken radio, but it is a valid file,
and every decoder has to make the same sound of it, give or take the last
bit. README.md in the folder above says how to compare.

A long block may only be followed by a short one after one that leads over
to it. With `wild` they come in any order: the standard says what that
sounds like, but only mpg123 and this decoder do it, others save time by
relying on the order.

The codes are read from tools/audio/mp3.omg. If one of them were wrong,
the other decoders would not understand the files.
"""
import os
import random
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = open(os.path.join(HERE, '../../../tools/audio/mp3.omg')).read()


def table(name):
    start = SOURCE.index('\nalloc %s := ' % name) + len(name) + 11
    end, open_ones = start, 0
    while end == start or open_ones:
        open_ones += SOURCE[end] in '[{'
        open_ones -= SOURCE[end] in ']}'
        end += 1
    return eval(re.sub(r'"([^"]*)"', lambda m: repr(m.group(1).replace('\n', '')), SOURCE[start:end]))


CODES, BOOK, MORE, LONG, SHORT = [table(n) for n in ('CODES', 'BOOK', 'MORE', 'LONG', 'SHORT')]
RATE, LONG_OF, SHORT_OF, BITS, BITS_LOW = [table(n) for n in ('RATE', 'LONG_OF', 'SHORT_OF', 'BITS', 'BITS_LOW')]
LOW_BITS, HIGH_BITS, GROUPS = [table(n) for n in ('LOW_BITS', 'HIGH_BITS', 'GROUPS')]
FOURS = re.search(r'\nalloc FOURS := "([0-9a-f]*)"', SOURCE).group(1)


def codes_of(text):
    """{(first, second): (code, how many bits)}"""
    out, code = {}, 0
    for i in range(0, len(text), 3):
        n = ord(text[i]) - 96
        out[int(text[i + 1], 16), int(text[i + 2], 16)] = code >> (24 - n), n
        code += 1 << (24 - n)
    return out


PAIRS = {book: codes_of(text) for book, text in CODES.items()}
FOUR = [{}, {i: (15 - i, 4) for i in range(16)}]
for i in range(64):
    n, v = int(FOURS[2 * i], 16), int(FOURS[2 * i + 1], 16)
    FOUR[0][v] = i >> (6 - n), n


class Bits:
    def __init__(self):
        self.text = []

    def put(self, value, count):
        assert 0 <= value < 1 << count or count == 0
        if count:
            self.text.append(format(value, '0%db' % count))

    def __len__(self):
        return sum(map(len, self.text))

    def bytes(self):
        text = ''.join(self.text)
        text += '0' * (-len(text) % 8)
        return bytes(int(text[i:i + 8], 2) for i in range(0, len(text), 8))


def widths(version, rate, kind, mixed):
    long = LONG[LONG_OF[version][rate]]
    three = [v for v in SHORT[SHORT_OF[version][rate]] for _ in range(3)]
    if kind != 2:
        return long, 22
    if not mixed:
        return three, 0
    n = 8 if version == 3 else 6
    return long[:n] + three[9:], n


def granule(r, version, rate, kind, mixed, beside, keep, limit):
    """One channel: (what the head says, the bits). keep: the groups of steps
    that are not written, or None. beside: the steps are places."""
    side, main = Bits(), Bits()
    short = kind == 2
    wide, longs = widths(version, rate, kind, mixed)
    # the steps
    if version == 3:
        packed = r.randrange(14 if beside else 16)
        sizes = [LOW_BITS[packed]] * 2 + [HIGH_BITS[packed]] * 2
        counts = [6, 5, 5, 5] if not short else [17, 0, 18, 0] if mixed else [18, 0, 18, 0]
        for group, (n, count) in enumerate(zip(sizes, counts)):
            if keep and keep >> (3 - group) & 1:
                continue
            for _ in range(count):
                main.put(r.randrange(1 << n), n)
    else:
        packed = r.randrange(512)
        p, which = packed, 0
        if beside:
            p >>= 1
            if p < 180:
                sizes, which = [p // 36, p % 36 // 6, p % 6, 0], 3
            elif p < 244:
                p -= 180
                sizes, which = [p >> 4, p >> 2 & 3, p & 3, 0], 4
            else:
                p -= 244
                sizes, which = [p // 3, p % 3, 0, 0], 5
        elif p < 400:
            sizes = [(p >> 4) // 5, (p >> 4) % 5, p >> 2 & 3, p & 3]
        elif p < 500:
            p -= 400
            sizes, which = [(p >> 2) // 5, (p >> 2) % 5, p & 3, 0], 1
        else:
            p -= 500
            sizes, which = [p // 3, p % 3, 0, 0], 2
        for n, count in zip(sizes, GROUPS[which][0 if not short else 2 if mixed else 1]):
            for _ in range(count):
                main.put(r.randrange(1 << n), n)
    # where the codes change
    bounds = [0]
    for w in LONG[LONG_OF[version][rate]]:
        bounds.append(bounds[-1] + w)
    one, two = r.randrange(16), r.randrange(8)
    if kind:
        first = (72 if wide[-1] == 26 and (wide[0] in (8, 12)) else 36) if short else bounds[8]
        second = 576
    else:
        first = bounds[min(one + 1, 22)]
        second = bounds[min(one + two + 2, 22)]
    top = r.choice([0, r.randrange(289), r.randrange(100), 288])
    big, books, loudest = 0, [], 1
    limit -= 60
    for region in range(3):
        book = r.choice([b for b in range(32) if b not in (4, 14)])
        books.append(book)
        end = min([first, second, 576][region], 2 * top)
        while 2 * big < end and len(main) < limit:
            if BOOK[book] == '':
                a = b = 0
            else:
                pairs = PAIRS[BOOK[book]]
                a, b = r.choice(list(pairs)) if r.random() < 0.7 else (r.randrange(2), r.randrange(2))
                main.put(*pairs[a, b])
                for v in (a, b):
                    if v == 15 and MORE[book]:
                        more = r.randrange(1 << r.randrange(MORE[book] + 1))
                        main.put(more, MORE[book])
                        loudest = max(loudest, 15 + more)
                    if v:
                        main.put(r.randrange(2), 1)
                        loudest = max(loudest, v)
            big += 1
    four = r.randrange(2)
    if len(main) < limit:
        for _ in range(r.randrange((576 - 2 * big) // 4 + 1)):
            if len(main) >= limit:
                break
            v = r.randrange(16)
            main.put(*FOUR[four][v])
            for k in range(4):
                if v >> (3 - k) & 1:
                    main.put(r.randrange(2), 1)
    # loud enough to be heard, and not much louder than the numbers go
    quiet = 0
    while 2 ** (quiet / 4) < loudest ** (4 / 3):
        quiet += 1
    gain = 210 - quiet - r.randrange(4, 28)
    side.put(len(main), 12)
    side.put(big, 9)
    side.put(gain, 8)
    side.put(packed, 4 if version == 3 else 9)
    side.put(1 if kind else 0, 1)
    if kind:
        side.put(kind, 2)
        side.put(mixed, 1)
        side.put(books[0], 5)
        side.put(books[1], 5)
        for _ in range(3):
            side.put(r.choice([0, 0, 1, 2, r.randrange(8)]), 3)
    else:
        for b in books:
            side.put(b, 5)
        side.put(one, 4)
        side.put(two, 3)
    if version == 3:
        side.put(r.randrange(2), 1)
    side.put(r.randrange(2), 1)
    side.put(four, 1)
    return side, main


def write(r, frames, wild):
    version = r.choice([3, 3, 2, 0])
    rate = r.randrange(3)
    mono = r.random() < 0.3
    channels = 1 if mono else 2
    extra = r.random() < 0.3        # with a checksum, which nobody looks at here
    free = r.random() < 0.15
    tag = r.random()
    each = 144000 if version == 3 else 72000
    speeds = BITS if version == 3 else BITS_LOW
    about = (17 if mono else 32) if version == 3 else (9 if mono else 17)
    most = 511 if version == 3 else 255
    if free:
        size = r.randrange(200, 1440 if version == 3 else 1200)
    kinds = [(0, False)] * channels
    area = bytearray()              # what the frames have besides their heads
    heads, rooms = [], []
    spare = 0                       # bytes at the end of it that are still free
    way = 3 if mono else r.choice([0, 1, 1, 2])
    rights = r.randrange(4) << 2 | r.choice([0, 0, 1, 3])
    for _ in range(frames):
        hint = r.randrange(4) if way == 1 else 0
        begin = min(spare, most, r.choice([spare, spare, r.randrange(spare + 1)]))
        granules = 2 if version == 3 else 1
        room = ((size if free else each * speeds[14] // RATE[version][rate]) - 44) * 8
        share = min(4095, room // (granules * channels))
        keeps = [r.randrange(16) if version == 3 and r.random() < 0.5 else 0 for _ in range(channels)]
        side, main = Bits(), Bits()
        side.put(begin, 9 if version == 3 else 8)
        side.put(0, (5 if mono else 3) if version == 3 else channels)
        parts, long_before = [], [False] * channels
        for g in range(granules):
            for c in range(channels):
                last, mixed = kinds[c]
                if last in (0, 3):
                    mixed = r.random() < 0.4
                follow = [[0, 0, 1], [2], [2, 3], [0, 1]][last] if not wild else [0, 0, 1, 2, 2, 3]
                kinds[c] = r.choice(follow), mixed if not wild else r.random() < 0.4
            if way == 1:
                kinds = [kinds[0]] * channels
            for c in range(channels):
                kind, mixed = kinds[c]
                if rate == 2 and version == 0 and kind == 2:
                    mixed = False        # decoders do not agree what this is
                if g == 1 and (kind == 2 or not long_before[c]):
                    keeps[c] = 0
                long_before[c] = kind != 2
                parts.append((g, c, kind, mixed and kind != 0))
        if version == 3:
            for keep in keeps:
                side.put(keep, 4)
        for g, c, kind, mixed in parts:
            a, b = granule(r, version, rate, kind, mixed, c == 1 and hint & 1 == 1, keeps[c] if g else 0, share)
            side.text += a.text
            main.text += b.text
        body = main.bytes()
        # a frame that has room for it
        if free:
            speed, pad = 0, r.randrange(2)
            whole = size + pad
        else:
            fits = [s for s in range(1, 15)
                    if each * speeds[s] // RATE[version][rate] - 6 - about + begin >= len(body)]
            speed = r.choice(fits[:3]) if fits else 14
            pad = r.randrange(2)
            whole = each * speeds[speed] // RATE[version][rate] + pad
        room = whole - 4 - 2 * extra - about
        assert room >= 0 and begin + room >= len(body), (begin, room, len(body))
        start = len(area) - begin
        area += bytes(r.randrange(256) for _ in range(room))
        area[start:start + len(body)] = body
        spare = len(area) - start - len(body)
        head = bytes([0xFF, 0xE0 | version << 3 | 2 | (not extra), speed << 4 | rate << 2 | pad << 1 | r.randrange(2),
                      way << 6 | hint << 4 | rights])
        heads.append(head + (bytes(2) if extra else b'') + side.bytes().ljust(about, b'\0'))
        rooms.append(room)
    out, at = bytearray(), 0
    for head, room in zip(heads, rooms):
        out += head + area[at:at + room]
        at += room
    if tag < 0.2:
        out = b'ID3\x04\0\0\0\0\x01\x05' + bytes(133) + out
    if tag > 0.9:
        out += b'TAG' + bytes(125)
    return bytes(out)


if __name__ == '__main__':
    folder, seed, count = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    frames = int(sys.argv[4]) if len(sys.argv) > 4 else 8
    wild = len(sys.argv) > 5
    os.makedirs(folder, exist_ok=True)
    for i in range(count):
        name = 'odd-%d-%d.mp3' % (seed, i)
        open(os.path.join(folder, name), 'wb').write(write(random.Random(seed * 1000003 + i), frames, wild))
