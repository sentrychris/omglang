#!/usr/bin/env python3
"""Make Ogg Vorbis files at random that use what the format allows.

    make.py FOLDER SEED COUNT [wild]

Programs that write Vorbis files use a small part of the format: one kind of
floor, residues of kind 1 and 2, books with the same few shapes. These files
have both kinds of floors, all three of residues, books in order, with gaps
and in full, of both kinds of numbers, up to eight channels in several
groups, blocks of any size after each other, packets that end early, streams
beside each other and songs one after the other. What they sound like has no
sense, but every program must give the same.

`wild` adds what is allowed but read in different ways by programs.

../README.md says how to compare them with other programs.
"""
import os, random, struct, sys


class Bits:
    """The lowest bit first."""
    def __init__(self):
        self.all = 0
        self.n = 0

    def put(self, v, n):
        assert 0 <= v < 1 << n or n == 0, (v, n)
        self.all |= v << self.n
        self.n += n

    def bytes(self):
        return self.all.to_bytes((self.n + 7) // 8, 'little')


def width(v):
    return v.bit_length()


# --- books --------------------------------------------------------------------------------------

def tree(r, leaves, deep):
    """Lengths of codes that leave nothing over."""
    if leaves == 1:
        return [1]
    out = [0]
    while len(out) < leaves:
        i = r.randrange(len(out))
        if r.random() < 0.2:
            i = max(range(len(out)), key=lambda k: out[k])
        if out[i] >= deep:
            i = min(range(len(out)), key=lambda k: out[k])
        n = out.pop(i) + 1
        out += [n, n]
    r.shuffle(out)
    return out


def codes(lengths):
    """Every length gets the lowest code that is free."""
    free = [(0, 0)]                       # where it begins, of 2 ** 32; its length
    out = []
    for n in lengths:
        if n == 0:
            out.append(None)
            continue
        fit = min(f for f in free if f[1] <= n)
        free.remove(fit)
        at, have = fit
        while have < n:
            have += 1
            free.append((at + (1 << (32 - have)), have))
        out.append((at >> (32 - n), n))
    return out


def number(v):
    """A number as 32 bits; it must fit."""
    sign = v < 0
    v = abs(v)
    e = 0
    while v != int(v):
        v *= 2
        e -= 1
    v = int(v)
    assert v < 1 << 21
    return (sign << 31) | ((e + 788) << 21) | v


class Book:
    plain = False                 # only what ffmpeg reads

    def __init__(self, r, entries, dim, values=None, least_used=2, limit=None):
        """`values`: (least, step, bits), or None for plain codes. Only the first
        `limit` entries are ever used."""
        self.dim, self.entries = dim, entries
        limit = min(limit or entries, entries)
        way = r.choice(['full', 'gaps', 'order'])
        used = entries if way != 'gaps' else r.randint(min(least_used, entries), entries)
        deep = r.choice([6, 12, 20, 32])
        while used > 1 << deep:
            deep += 1
        lengths = tree(r, used, deep)
        if way == 'gaps':
            lengths += [0] * (entries - used)
            r.shuffle(lengths)
            if not any(lengths[:limit]):
                k = next(i for i, n in enumerate(lengths) if n)
                lengths[0], lengths[k] = lengths[k], lengths[0]
        if way == 'order':
            lengths.sort()
        self.way, self.lengths = way, lengths
        self.codes = codes(lengths)
        self.can = [i for i in range(limit) if lengths[i]]
        self.values = values
        if values:
            self.kind = r.choice([1, 2]) if entries * dim < 3000 and not Book.plain else 1
            self.follow = r.random() < 0.3 and values[3] if len(values) > 3 else 0
            if self.kind == 1:
                many = 1
                while (many + 1) ** dim <= entries:
                    many += 1
            else:
                many = entries * dim
            self.given = [r.randrange(1 << values[2]) for i in range(many)]

    def write(self, out):
        out.put(0x564342, 24)
        out.put(self.dim, 16)
        out.put(self.entries, 24)
        if self.way == 'order':
            out.put(1, 1)
            n = self.lengths[0]
            out.put(n - 1, 5)
            i = 0
            while i < self.entries:
                many = self.lengths.count(n)
                out.put(many, width(self.entries - i))
                i += many
                n += 1
        else:
            out.put(0, 1)
            gaps = self.way == 'gaps'
            out.put(int(gaps), 1)
            for n in self.lengths:
                if gaps:
                    out.put(int(n > 0), 1)
                if n:
                    out.put(n - 1, 5)
        if not self.values:
            out.put(0, 4)
            return
        out.put(self.kind, 4)
        out.put(number(self.values[0]), 32)
        out.put(number(self.values[1]), 32)
        out.put(self.values[2] - 1, 4)
        out.put(int(bool(self.follow)), 1)
        for v in self.given:
            out.put(v, self.values[2])

    def put(self, r, out, which=None):
        """Write a code, by chance or that of an entry."""
        if which is None:
            which = r.choice(self.can)
        code, n = self.codes[which]
        out.put(int(format(code, '0%db' % n)[::-1], 2), n)
        return which


# --- what stands in front -----------------------------------------------------------------------

class Lines:
    """A floor of kind 1."""
    def __init__(self, r, books, half):
        self.r = r
        self.step = r.randint(1, 4)
        self.most = [256, 128, 86, 64][self.step - 1]
        many = r.choice([0, 1, 2, 3, 5, 8, 31])
        classes = r.randint(1, 16)
        self.parts, self.dims = [], [r.randint(1, 8) for i in range(classes)]
        points = 0
        for i in range(many):
            c = r.randrange(classes)
            if points + self.dims[c] <= 63:
                self.parts.append(c)
                points += self.dims[c]
        self.wide = r.randint(max(width(points + 1), 2), 15)
        if r.random() < 0.6:
            self.wide = max(self.wide, width(half - 1))
            self.wide = min(self.wide, max(width(half - 1), width(points + 1)))
        if Book.plain:
            # all points in the block
            self.wide = width(half - 1)
            while points >= half:
                points -= self.dims[self.parts.pop()]
        self.xs = r.sample(range(1, 1 << self.wide), points)
        if r.random() < 0.5:
            self.xs.sort()
        self.subs, self.masters, self.books = [], [], []
        for c in range(max(self.parts, default=-1) + 1):
            sub = r.randrange(4)
            self.subs.append(sub)
            master = None
            if sub:
                master = len(books)
                books.append(Book(r, r.randint(1, 300), r.randint(1, 5)))
            self.masters.append(master)
            mine = []
            for k in range(1 << sub):
                if r.random() < 0.2:
                    mine.append(None)
                else:
                    if len(books) < 200:
                        books.append(Book(r, r.randint(1, 260), r.randint(1, 3), limit=self.most))
                        books[-1].small = self.most
                    fine = [i for i, b in enumerate(books) if getattr(b, 'small', 999) <= self.most]
                    mine.append(r.choice(fine))
            self.books.append(mine)

    def write(self, out):
        out.put(1, 16)
        out.put(len(self.parts), 5)
        for c in self.parts:
            out.put(c, 4)
        for c in range(len(self.subs)):
            out.put(self.dims[c] - 1, 3)
            out.put(self.subs[c], 2)
            if self.subs[c]:
                out.put(self.masters[c], 8)
            for b in self.books[c]:
                out.put(0 if b is None else b + 1, 8)
        out.put(self.step - 1, 2)
        out.put(self.wide, 4)
        for x in self.xs:
            out.put(x, self.wide)

    def packet(self, r, out, books):
        out.put(1, 1)
        wide = width(self.most - 1)
        loud = self.most // 3                # so that it does not become too loud
        out.put(r.randrange(loud), wide)
        out.put(r.randrange(loud), wide)
        for c in self.parts:
            sub, which = self.subs[c], 0
            if sub:
                which = books[self.masters[c]].put(r, out)
            for k in range(self.dims[c]):
                b = self.books[c][which & ((1 << sub) - 1)]
                which >>= sub
                if b is not None:
                    # mostly small steps from where it is
                    can = books[b].can
                    books[b].put(r, out, min(can) if r.random() < 0.7 else r.choice(can[:len(can) // 4 + 1]))


class Smooth:
    """A floor of kind 0."""
    def __init__(self, r, books, rate):
        self.order = r.choice([1, 2, 3, 6, 9, 16, 25])
        self.rate = min(rate, 65535)
        if r.random() < 0.3:
            self.rate = r.randint(4000, 65535)
        self.map = r.choice([32, 100, 256, 1000])
        self.wide = r.randint(1, 12)
        self.most = r.randint(90, 160)
        self.books = []
        for i in range(r.randint(1, 5)):
            self.books.append(len(books))
            dim = r.randint(1, 6)
            # angles that grow, up to pi or so
            each = int(3 * 256 / self.order / 8) / 256 + 1 / 256
            books.append(Book(r, r.randint(1, 60), dim, (0.03125, each, 4, 1)))
            books[-1].follow = 1

    def write(self, out):
        out.put(0, 16)
        out.put(self.order, 8)
        out.put(self.rate, 16)
        out.put(self.map, 16)
        out.put(self.wide, 6)
        out.put(self.most, 8)
        out.put(len(self.books) - 1, 4)
        for b in self.books:
            out.put(b, 8)

    def packet(self, r, out, books):
        most = (1 << self.wide) - 1
        out.put(r.randint(1, max(1, most // 12)), self.wide)
        which = r.randrange(len(self.books))
        out.put(which, width(len(self.books)))
        book = books[self.books[which]]
        for i in range(0, self.order, book.dim):
            book.put(r, out)


class Rest:
    def __init__(self, r, books, half, channels, wild):
        self.kind = r.randrange(3)
        all = half * channels if self.kind == 2 else half
        self.size = r.choice([1, 2, 4, 6, 8, 12, 16, 24, 32, 60, 128])
        if self.kind == 2 and not wild:
            self.size *= channels
        self.first = r.choice([0, 0, r.randrange(all // 2)])
        if self.kind == 2 and not wild:
            self.first -= self.first % channels
        self.last = r.choice([all, all, r.randint(self.first, all), all + r.randrange(1000)])
        if self.kind == 2 and not wild:
            self.last -= self.last % channels
        if Book.plain:
            self.last = min(self.last, all)
        self.classes = r.choice([1, 2, 3, 5, 10, 64])
        dim = r.randint(1, 4)
        while self.classes ** dim > 700:
            dim -= 1
        self.book = len(books)
        all = self.classes ** dim
        books.append(Book(r, all + r.choice([0, 0, 5]), dim, limit=all))
        rounds = r.choice([1, 1, 2, 3, 8])
        self.which = []
        for c in range(self.classes):
            mine = [None] * 8
            for k in range(rounds):
                if r.random() < 0.5:
                    if len(books) < 200:
                        dims = [d for d in (1, 2, 3, 4, 5, 6, 8, 16) if self.size % d == 0]
                        d = r.choice(dims)
                        n = r.choice([1, 2, 9, 27, 81, 200, 625])
                        books.append(Book(r, n, d, (-1.5, r.choice([0.125, 0.25, 0.375]), r.randint(1, 3), 1)))
                        books[-1].part = d
                    fine = [i for i, b in enumerate(books) if self.size % getattr(b, 'part', 99999) == 0]
                    if fine:
                        mine[k] = r.choice(fine)
            self.which.append(mine)

    def write(self, out):
        out.put(self.kind, 16)
        out.put(self.first, 24)
        out.put(self.last, 24)
        out.put(self.size - 1, 24)
        out.put(self.classes - 1, 6)
        out.put(self.book, 8)
        for mine in self.which:
            v = sum(1 << k for k in range(8) if mine[k] is not None)
            out.put(v & 7, 3)
            out.put(int(v > 7), 1)
            if v > 7:
                out.put(v >> 3, 5)
        for mine in self.which:
            for b in mine:
                if b is not None:
                    out.put(b, 8)

    def packet(self, r, out, books, half, loud):
        """`loud`: for each channel of this group whether it has a floor."""
        if self.kind == 2:
            if not any(loud):
                return
            half *= len(loud)
            many = 1
        else:
            many = sum(loud)
        last = min(self.last, half)
        parts = max(0, last - self.first) // self.size
        book = books[self.book]
        classes = [[] for c in range(many)]
        for k in range(8):
            if not any(mine[j] is not None for mine in self.which for j in range(k, 8)) and k:
                break
            if k == 0 and all(b is None for mine in self.which for b in mine):
                break
            for part in range(0, parts, book.dim):
                if k == 0:
                    for c in range(many):
                        e = book.put(r, out)
                        new = []
                        for i in range(book.dim):
                            new.append(e % self.classes)
                            e //= self.classes
                        classes[c] += new[::-1]
                for i in range(part, min(part + book.dim, parts)):
                    for c in range(many):
                        b = self.which[classes[c][i]][k]
                        if b is not None:
                            for j in range(self.size // books[b].dim):
                                books[b].put(r, out)


# --- pages --------------------------------------------------------------------------------------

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


def pages(r, stream, number, packets, places, full, fresh):
    """Pages that hold these packets. After each packet stands the place in
    `places`. `full`: how many bytes a page has about. `fresh`: the numbers of
    packets after which a page must end."""
    out = []
    sizes, body, place, goes_on = [], b'', -1, False
    for i, b in enumerate(packets):
        at = 0
        while True:
            if len(sizes) == 255 or len(body) >= full:
                out.append(page(stream, number, place, sizes, body, goes_on))
                number += 1
                goes_on = at > 0
                sizes, body, place = [], b'', -1
            n = min(255, len(b) - at)
            sizes.append(n)
            body += b[at:at + n]
            at += n
            if n < 255:
                break
        place = places[i]
        if i in fresh:
            out.append((stream, number, place, sizes, body, goes_on))
            out[-1] = page(*out[-1])
            number += 1
            sizes, body, place, goes_on = [], b'', -1, False
    if sizes:
        out.append((stream, number, place, sizes, body, goes_on))
    return out, number


# --- a file -------------------------------------------------------------------------------------

def song(r, wild, same=None):
    """The pages of one song."""
    if not same:
        Book.plain = r.random() < 0.7
    channels, rate = same or (r.choice([1, 1, 2, 2, 2, 3, 4, 5, 6, 7, 8]), r.choice([8000, 22050, 32000, 44100, 44100, 48000, 96000, 12345]))
    short = r.randint(6, 13)
    long = r.randint(short, 13)
    if r.random() < 0.5:
        short, long = r.choice([(8, 11), (7, 9), (9, 11), (6, 13)])
    halves = [1 << (short - 1), 1 << (long - 1)]
    books = []
    if wild:
        books.append(Book(r, 1, 1))
    floors = [Smooth(r, books, rate) if r.random() < 0.25 else Lines(r, books, halves[Book.plain or r.randrange(2)]) for i in range(r.choice([1, 2, 4]))]
    maps, rests = [], []
    for i in range(r.choice([1, 2, 3])):
        parts = r.choice([1, 1, 2, 3, 16])
        part = [r.randrange(parts) for c in range(channels)]
        pairs = []
        if channels > 1 and r.random() < 0.7:
            for k in range(r.choice([1, 1, 2, 5])):
                pairs.append(r.sample(range(channels), 2))
        mine = []
        for k in range(parts):
            many = max(1, part.count(k))
            fine = [j for j, (q, m) in enumerate(rests) if m == many or q.kind != 2]
            if len(rests) < 5 or not fine:
                if len(rests) >= 64:
                    fine = [0]
                else:
                    rests.append((Rest(r, books, halves[not Book.plain and r.randrange(2)], many, wild), many))
                    fine = [len(rests) - 1]
            mine.append((r.randrange(len(floors)), r.choice(fine)))
        maps.append((parts, part, pairs, mine))
    modes = [(r.randrange(2), r.randrange(len(maps))) for i in range(r.choice([1, 2, 2, 3, 62]))]
    if len(books) > 256:
        return song(r, wild, same)
    # the three packets in front
    first = b'\x01vorbis' + struct.pack('<IBIiiiBB', 0, channels, rate, 0, 0, 0, short | long << 4, 1)
    notes = [b'TITLE=Made at random', 'ARTIST=Nobody \u00e4\u4e2d'.encode()]
    second = b'\x03vorbis' + struct.pack('<I', 7) + b'make.py' + struct.pack('<I', len(notes))
    second += b''.join(struct.pack('<I', len(n)) + n for n in notes) + b'\x01'
    out = Bits()
    out.put(len(books) - 1, 8)
    for b in books:
        b.write(out)
    out.put(0, 6)
    out.put(0, 16)
    out.put(len(floors) - 1, 6)
    for f in floors:
        f.write(out)
    out.put(len(rests) - 1, 6)
    for q, many in rests:
        q.write(out)
    out.put(len(maps) - 1, 6)
    for parts, part, pairs, mine in maps:
        out.put(0, 16)
        out.put(int(parts > 1), 1)
        if parts > 1:
            out.put(parts - 1, 4)
        out.put(int(bool(pairs)), 1)
        if pairs:
            out.put(len(pairs) - 1, 8)
            for a, b in pairs:
                out.put(a, width(channels - 1))
                out.put(b, width(channels - 1))
        out.put(0, 2)
        if parts > 1:
            for p in part:
                out.put(p, 4)
        for f, q in mine:
            out.put(0, 8)
            out.put(f, 8)
            out.put(q, 8)
    out.put(len(modes) - 1, 6)
    for is_long, m in modes:
        out.put(is_long, 1)
        out.put(0, 32)
        out.put(m, 8)
    out.put(1, 1)
    third = b'\x05vorbis' + out.bytes()
    # music
    count = r.choice([1, 2, 5, 12, 25])
    if long > 11:
        count = min(count, 8)
    blocks = [r.randrange(len(modes)) for i in range(count)]
    packets, places, now = [], [], 0
    for i, m in enumerate(blocks):
        out = Bits()
        out.put(0, 1)
        out.put(m, width(len(modes) - 1))
        is_long, map = modes[m]
        if is_long:
            out.put(modes[blocks[i - 1]][0] if i else 1, 1)
            out.put(modes[blocks[i + 1]][0] if i + 1 < count else 1, 1)
        parts, part, pairs, mine = maps[map]
        loud = []
        for c in range(channels):
            floor = floors[mine[part[c]][0]]
            if r.random() < 0.1:
                out.put(0, floor.wide if isinstance(floor, Smooth) else 1)
                loud.append(False)
            else:
                floor.packet(r, out, books)
                loud.append(True)
        for a, b in pairs:
            if loud[a] or loud[b]:
                loud[a] = loud[b] = True
        for k in range(parts):
            here = [loud[c] for c in range(channels) if part[c] == k]
            if here:
                rests[mine[k][1]][0].packet(r, out, books, halves[is_long], here)
        b = out.bytes()
        if r.random() < 0.15:
            b = b[:r.randint(min(len(b), 2), len(b))]
        elif r.random() < 0.1:
            b += bytes(r.randrange(20))
        packets.append(b)
        if i:
            now += (halves[modes[blocks[i - 1]][0]] + halves[is_long]) // 2
        places.append(now)
    # where the music begins and ends
    begins = r.choice(['here', 'here', 'later', 'earlier'])
    full = r.choice([1, 300, 4000, 65025])
    fresh = {i for i in range(count) if r.random() < 0.1}
    stream = r.randrange(1 << 32)
    head, number = pages(r, stream, 1, [second, third], [0, 0], r.choice([500, 4000, 65025]), {1})
    head.insert(0, page(stream, 0, 0, [len(first)], first, begins=True))
    if begins == 'later':
        off = r.randrange(1000000)
        places = [p + off for p in places]
    body, number = pages(r, stream, number, packets, places, full, fresh)
    if isinstance(body[-1], tuple):
        s, n, place, sizes, data, goes_on = body[-1]
    else:
        # the last page is empty but for its end
        s, n, place, sizes, data, goes_on = stream, number, places[-1], [], b'', False
        body.append(None)
    before = places[-2] if count > 1 else places[-1]
    if place >= 0 and sizes and len(body) > 1 and begins != 'earlier' and r.random() < 0.5:
        place = r.randint(before, place)              # the end is cut off
    body[-1] = page(s, n, place, sizes, data, goes_on, ends=True)
    if begins == 'earlier' and len(body) > 2:
        # some at the beginning are not to be heard
        most = [struct.unpack('<q', p[6:14])[0] for p in body]
        most = next(m for m in most if m >= 0)
        off = r.randint(0, most)
        for i, p in enumerate(body):
            p = bytearray(p)
            old = struct.unpack('<q', p[6:14])[0]
            if old >= 0:
                p[6:14] = struct.pack('<q', old - off)
                p[22:26] = bytes(4)
                p[22:26] = struct.pack('<I', crc(p))
                body[i] = bytes(p)
    # another stream beside it
    if r.random() < 0.2:
        other = (stream + 1) & 0xFFFFFFFF
        beside = page(other, 0, 0, [8], b'\x80nothing'[:8], begins=True)
        head.insert(r.choice([0, 1]), beside)
        number = 1
        i = r.randrange(3)
        while i <= len(body):
            data = r.randbytes(r.randrange(600))
            sizes = [255] * (len(data) // 255) + [len(data) % 255]
            body.insert(i, page(other, number, i * 77, sizes, data, ends=i + 5 > len(body)))
            number += 1
            i += r.randint(2, 5)
    return b''.join(head + body), (channels, rate)


def write(r, wild):
    data, same = song(r, wild)
    if r.random() < 0.2:
        for i in range(r.randint(1, 4)):
            data += song(r, wild, same)[0]
    return data


if __name__ == '__main__':
    folder, seed, count = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    os.makedirs(folder, exist_ok=True)
    for i in range(count):
        r = random.Random(seed * 1000003 + i)
        with open(os.path.join(folder, 'odd-%d-%d.ogg' % (seed, i)), 'wb') as f:
            f.write(write(r, 'wild' in sys.argv[4:]))
