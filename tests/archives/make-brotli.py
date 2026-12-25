#!/usr/bin/env python3
"""Writes Brotli streams that no usual program writes, to compare
tools/lib/brotli.omg with the reference program.

    python3 tests/archives/make-brotli.py FOLDER                 the files of the tests
    python3 tests/archives/make-brotli.py FOLDER SEED HOW_MANY   as many more
    packed_test FOLDER --brotli                                  reads them

An encoder uses a part of what the format (RFC 7932) allows. These
streams use the rest too: codes, block types, maps, distances and forms
of the dictionary's words are chosen at random, so what is in them is
noise. list.txt says for each one how many bytes that is and their
CRC-32, checked with the reference program. Needs the package "brotli"
from PyPI.
"""

import base64
import json
import os
import random
import re
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
R = random.Random()

MANY = [0, 0, 0, 0, 10, 10, 11, 11, 10, 10, 10, 10, 10, 9, 9, 8, 7, 7, 8, 7, 7, 6, 6, 5, 5]
INSERT = [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (5, 0), (6, 1), (8, 1), (10, 2), (14, 2), (18, 3), (26, 3),
          (34, 4), (50, 4), (66, 5), (98, 5), (130, 6), (194, 7), (322, 8), (578, 9), (1090, 10), (2114, 12),
          (6210, 14), (22594, 24)]
COPY = [(2, 0), (3, 0), (4, 0), (5, 0), (6, 0), (7, 0), (8, 0), (9, 0), (10, 1), (12, 1), (14, 2), (18, 2),
        (22, 3), (30, 3), (38, 4), (54, 4), (70, 5), (102, 5), (134, 6), (198, 7), (326, 8), (582, 9),
        (1094, 10), (2118, 24)]
GROUPS = [(0, 0), (0, 8), (0, 0), (0, 8), (8, 0), (8, 8), (0, 16), (16, 0), (8, 16), (16, 8), (16, 16)]
BLOCKS = [(1, 2), (5, 2), (9, 2), (13, 2), (17, 3), (25, 3), (33, 3), (41, 3), (49, 4), (65, 4), (81, 4),
          (97, 4), (113, 5), (145, 5), (177, 5), (209, 5), (241, 6), (305, 6), (369, 7), (497, 8), (753, 9),
          (1265, 10), (2289, 11), (4337, 12), (8433, 13), (16625, 24)]


def ours(name, start, end):
    with open(os.path.join(HERE, "../../tools/lib", name), encoding="utf-8") as f:
        text = f.read()
    return text[text.index(start) + len(start) :].split(end)[0]


def forms():
    """What may be done to a word: from the list in brotli.omg."""
    text = ours("brotli.omg", "alloc FORMS := [", "\n]\n")
    out = [(json.loads(a).encode(), int(change), json.loads(b).encode())
           for a, change, b in re.findall(r'\[("(?:[^"\\]|\\.)*"), (-?\d+), ("(?:[^"\\]|\\.)*")\]', text)]
    assert len(out) == 121
    return out


def dictionary():
    text = ours("brotli_words.omg", "alloc WORDS := [", "]")
    out = zlib.decompress(base64.b64decode("".join(re.findall('"(.*?)"', text))), -15)
    assert zlib.crc32(out) == 0x5136CB04
    return out


class Writer:
    def __init__(self):
        self.value, self.size = 0, 0

    def bits(self, n, value):
        assert 0 <= value < 1 << n or n == value == 0, (n, value)
        self.value |= value << self.size
        self.size += n

    def align(self):
        self.size = (self.size + 7) // 8 * 8

    def bytes(self):
        return self.value.to_bytes((self.size + 7) // 8, "little")

    def count(self, n):
        """A number from 1 to 256."""
        if n == 1:
            return self.bits(1, 0)
        k = (n - 1).bit_length() - 1
        self.bits(1, 1)
        self.bits(3, k)
        self.bits(k, n - 1 - (1 << k))


# --- Huffman codes: {symbol: (its bits, turned round; how many)} ---------------


def codes(lengths):
    out, code = {}, 0
    for n in range(1, 16):
        for s, l in enumerate(lengths):
            if l == n:
                out[s] = (int(format(code, f"0{n}b")[::-1], 2), n)
                code += 1
        code <<= 1
    return out


def tree(leaves, deepest):
    out = [0]
    while len(out) < leaves:
        i = R.randrange(len(out))
        if R.random() < 0.5 and max(out) < deepest:
            i = out.index(max(out))
        if out[i] < deepest:
            d = out.pop(i)
            out += [d + 1, d + 1]
    return out


ORDER = [1, 2, 3, 4, 0, 5, 17, 6, 16, 7, 8, 9, 10, 11, 12, 13, 14, 15]
FIRST = [(0, 2), (7, 4), (3, 3), (2, 2), (1, 2), (15, 4)]


def repeats(count, bits):
    """The extra bits of the signs that repeat something `count` times."""
    least = 3
    if count < least + (1 << bits):
        return [count - least]
    # count = ((before - 2) << bits) + 3 + extra
    extra = (count - 3) % (1 << bits)
    return repeats((count - 3 - extra >> bits) + 2, bits) + [extra]


def put_code(o, size, symbols):
    """Write a random code for some of `size` symbols, and return it."""
    symbols = list(symbols)
    R.shuffle(symbols)
    if len(symbols) <= 4 and (len(symbols) == 1 or R.random() < 0.7):
        o.bits(2, 1)
        o.bits(2, len(symbols) - 1)
        for s in symbols:
            o.bits((size - 1).bit_length(), s)
        if len(symbols) == 1:
            return {symbols[0]: (0, 0)}
        how = [[1, 1], [1, 2, 2], [2, 2, 2, 2]][len(symbols) - 2]
        if len(symbols) == 4:
            other = R.randrange(2)
            o.bits(1, other)
            how = [1, 2, 3, 3] if other else how
        lengths = [0] * size
        for s, n in zip(symbols, how):
            lengths[s] = n
        return codes(lengths)
    lengths = [0] * size
    if R.random() < 0.15 and size == 256:
        lengths, symbols = [8] * 256, range(256)
    else:
        for s, n in zip(symbols, tree(len(symbols), 15)):
            lengths[s] = n
    signs, i, last = [], 0, 8
    while i <= max(symbols):
        run = 1
        while i + run <= max(symbols) and lengths[i + run] == lengths[i]:
            run += 1
        # not twice the same sign in a row, but for one repeat that takes several
        before = signs[-1][0] if signs else 0
        if lengths[i] == 0 and run >= 3 and before != 17 and R.random() < 0.95:
            run = R.choice([run, R.randint(3, run)])
            signs += [(17, 3, x) for x in repeats(run, 3)]
        elif lengths[i] == last and run >= 3 and before != 16 and R.random() < 0.8:
            run = R.choice([run, R.randint(3, run)])
            signs += [(16, 2, x) for x in repeats(run, 2)]
        else:
            run = 1
            last = lengths[i] or last
            signs.append((lengths[i], 0, 0))
        i += run
    kinds = sorted({s[0] for s in signs})
    second = [0] * 18
    for s, d in zip(kinds, [R.randint(1, 5)] if len(kinds) == 1 else tree(len(kinds), 5)):
        second[s] = d
    if len(kinds) == 1:
        many = 18
    else:
        many = max(ORDER.index(s) for s in kinds) + 1
    skip = 0
    if second[1] == second[2] == 0:
        skip = R.choice([0, 2, 3 if second[3] == 0 else 2])
    o.bits(2, skip)
    for s in ORDER[skip:many]:
        o.bits(FIRST[second[s]][1], FIRST[second[s]][0])
    code = codes(second) if len(kinds) > 1 else {kinds[0]: (0, 0)}
    for s, n, more in signs:
        o.bits(code[s][1], code[s][0])
        o.bits(n, more)
    return codes(lengths)


def some_of(size, most=60):
    return R.sample(range(size), min(R.choice([1, 2, 3, 4, 5, 12, most]), size))


# --- a piece of a stream ----------------------------------------------------------


class Kind:
    """Literals, commands or distances, and which code they have now."""

    def __init__(self, o):
        self.o, self.now, self.before, self.left = o, 0, 1, 1 << 24
        self.many = R.choice([1, 1, 2, 3, R.randint(4, 20)])
        o.count(self.many)
        if self.many > 1:
            self.types = put_code(o, self.many + 2, some_of(self.many + 2))
            self.counts = put_code(o, 26, R.sample(range(12), R.randint(1, 5)))
            self.length()

    def length(self):
        s = R.choice(sorted(self.counts))
        least, n = BLOCKS[s]
        self.o.bits(self.counts[s][1], self.counts[s][0])
        more = R.getrandbits(n)
        self.o.bits(n, more)
        self.left = least + more

    def step(self):
        """To be called before each symbol."""
        if self.left == 0:
            s = R.choice(sorted(self.types))
            self.o.bits(self.types[s][1], self.types[s][0])
            new = self.before if s == 0 else (self.now + 1) % self.many if s == 1 else s - 2
            self.before, self.now = self.now, new
            self.length()
        self.left -= 1


def put_map(o, size):
    many = R.choice([1, 2, 3, R.randint(4, 12)])
    o.count(many)
    if many == 1:
        return [0] * size, 1
    runs = R.choice([0, 0, 1, 3, 6, 16])
    o.bits(1, runs > 0)
    if runs:
        o.bits(4, runs - 1)
    values, i = [], 0
    while i < size:
        k = R.randrange(many)
        length = min(R.choice([1, 1, 2, 5, 30]), size - i)
        values += [k] * length
        i += length
    recent, signs, code_values = list(range(256)), [], values
    back = R.random() < 0.5
    if back:
        code_values = []
        for v in values:
            code_values.append(recent.index(v))
            recent.insert(0, recent.pop(recent.index(v)))
    i = 0
    while i < size:
        run = 0
        while i + run < size and code_values[i + run] == 0:
            run += 1
        if run >= 2 and runs and R.random() < 0.9:
            k = min(run.bit_length() - 1, runs)
            run = min(run, (2 << k) - 1)
            signs.append((k, k, run - (1 << k)))
            i += run
        else:
            v = code_values[i]
            signs.append((v + runs if v else 0, 0, 0))
            i += 1
    code = put_code(o, many + runs, {s[0] for s in signs})
    for s, n, more in signs:
        o.bits(code[s][1], code[s][0])
        o.bits(n, more)
    o.bits(1, back)
    return values, many


def upper(w, i):
    """Make the letter at i a capital one, more or less. Returns where the
    next one is."""
    if w[i] < 192:
        if 97 <= w[i] <= 122:
            w[i] ^= 32
        return i + 1
    far, change = (1, 32) if w[i] < 224 else (2, 5)
    if i + far < len(w):
        w[i + far] ^= change
    return i + far + 1


def cases(way, one, two):
    """Which of 64 cases the two bytes before a literal are: RFC 7932, 7.1."""
    if way == 0:
        return one & 63
    if way == 1:
        return one >> 2
    if way == 2:
        return LAST[one] | OTHER[two]
    return SIGN[one] << 3 | SIGN[two]


LAST = [int(c, 16) * 4 for c in (
    "00000000011001000000000000000000" "2343353467338393" "bbbbbbbbbb886a73"
    "3cdddcdddcdddddcdddddcddddd63733" "3efffefffefffffefffffefffff63730")] + [0, 1] * 32 + [2, 3] * 32
OTHER = [0] * 33 + [1] * 15 + [2] * 10 + [1] * 7 + [2] * 26 + [1] * 6 + [3] * 26 + [1] * 4 + [0] * 97 + [2] * 32
SIGN = [0] + [1] * 15 + [2] * 48 + [3] * 64 + [4] * 64 + [5] * 48 + [6] * 15 + [7]


class Stream:
    def __init__(self, window, forms_, words):
        self.o, self.out, self.ring, self.forms, self.words = Writer(), bytearray(), [4, 11, 15, 16], forms_, words
        self.window = (1 << window) - 16

    def piece(self, commands):
        """Commands with codes of their own. Its length comes first and is
        known last, so it is written to the side."""
        side = Writer()
        literals, inserts, distances = Kind(side), Kind(side), Kind(side)
        low = R.randrange(4)
        direct = R.choice([0, 0, R.randrange(16)]) << low
        side.bits(2, low)
        side.bits(4, direct >> low)
        ways = [R.randrange(4) for _ in range(literals.many)]
        for way in ways:
            side.bits(2, way)
        which, many = put_map(side, 64 * literals.many)
        near, near_many = put_map(side, 4 * distances.many)
        literal_codes = [put_code(side, 256, some_of(256)) for _ in range(many)]
        # one command at least that needs nothing before it
        command_codes = [put_code(side, 704, {*some_of(704), R.choice([130, 131, 200])}) for _ in range(inserts.many)]
        size = 16 + direct + (48 << low)
        distance_codes = [put_code(side, size, some_of(size)) for _ in range(near_many)]
        start = len(self.out)
        out = self.out

        def put(code, s):
            side.bits(code[s][1], code[s][0])

        for _ in range(commands):
            inserts.step()
            code = command_codes[inserts.now]
            for s in R.choices(sorted(code), k=20) + [130, 131, 200]:
                if s not in code:
                    continue
                i, c = GROUPS[s >> 6]
                (add, n), (copy, n2) = INSERT[i + (s >> 3 & 7)], COPY[c + (s & 7)]
                if add > 700 or copy > 700:
                    continue
                more, more2 = R.getrandbits(n), R.getrandbits(n2)
                add, copy = add + more, copy + more2
                if s < 128:
                    # the same distance again: is it still one to copy from?
                    at = min(len(out) + add, self.window)
                    if self.ring[0] > at and self.word(copy, self.ring[0] - at - 1) is None:
                        continue
                break
            else:
                break
            put(code, s)
            side.bits(n, more)
            side.bits(n2, more2)
            for _ in range(add):
                literals.step()
                one, two = [0, 0, *out[-2:]][:-3:-1]
                code = literal_codes[which[literals.now * 64 + cases(ways[literals.now], one, two)]]
                c = R.choice(sorted(code))
                put(code, c)
                out.append(c)
            before = len(out)
            at = min(before, self.window)
            if s < 128:
                self.copy(copy, self.ring[0], at)
                continue
            distances.step()
            code = distance_codes[near[distances.now * 4 + min(copy, 5) - 2]]
            for s in R.choices(sorted(code), k=30):
                n = 0
                more = 0
                if s < 4:
                    back = self.ring[s]
                elif s < 16:
                    k = (s - 4) % 6
                    back = self.ring[s >= 10] + (k // 2 + 1) * (1 if k & 1 else -1)
                elif s < 16 + direct:
                    back = s - 15
                else:
                    k = s - 16 - direct
                    n = 1 + (k >> low + 1)
                    top = ((2 + (k >> low & 1)) << n) - 4
                    more = R.getrandbits(n)
                    # often a word: they begin where there is nothing any more
                    if R.random() < 0.7 and 4 <= copy <= 24:
                        want = at + 1 + R.randrange(121 << MANY[copy])
                        w = (want - direct - 1 - (k & (1 << low) - 1) >> low) - top
                        if 0 <= w < 1 << n:
                            more = w
                    back = (top + more << low) + (k & (1 << low) - 1) + direct + 1
                if back <= 0:
                    continue
                if back <= at and s:
                    self.ring = [back] + self.ring[:3]
                if back <= at or self.word(copy, back - at - 1) is not None:
                    break
            else:
                return self.finish(side, start, False)
            put(code, s)
            side.bits(n, more)
            self.copy(copy, back, at)
        # A reader stops where the length says, before a word that is empty.
        return self.finish(side, start, len(out) > before)

    def copy(self, n, back, at):
        if back > at:
            self.out += self.word(n, back - at - 1)
        else:
            for _ in range(n):
                self.out.append(self.out[-back])

    def word(self, n, number):
        """A word of the dictionary, or None if there is none."""
        if n < 4 or n > 24 or number >> MANY[n] > 120:
            return None
        front, change, back = self.forms[number >> MANY[n]]
        at = sum(k << MANY[k] for k in range(4, n)) + (number & (1 << MANY[n]) - 1) * n
        w = bytearray(self.words[at : at + n])
        if change < 0:
            w = w[-change:]
        elif change > 10:
            w = w[: max(n - change + 10, 0)]
        elif change == 1:
            upper(w, 0)
        elif change == 2:
            i = 0
            while i < n:
                i = upper(w, i)
        return front + w + back

    def finish(self, side, start, whole):
        """Write the piece with its length before it, unless it is empty
        or ends in the middle of a command."""
        size = len(self.out) - start
        if not whole or size == 0:
            return False
        o = self.o
        o.bits(1, 0)
        nibbles = max(4, (size - 1).bit_length() + 3 >> 2)
        o.bits(2, nibbles - 4)
        o.bits(4 * nibbles, size - 1)
        o.bits(1, 0)
        o.bits(side.size, side.value)
        return True

    def plain(self):
        """Bytes as they are."""
        data = R.randbytes(R.randint(1, 300))
        self.o.bits(1, 0)
        self.o.bits(2, 0)
        self.o.bits(16, len(data) - 1)
        self.o.bits(1, 1)
        self.o.align()
        for b in data:
            self.o.bits(8, b)
        self.out += data

    def note(self):
        """Something for others."""
        data = R.randbytes(R.choice([0, 1, 20, 256, 257, 700]))
        self.o.bits(1, 0)
        self.o.bits(2, 3)
        self.o.bits(1, 0)
        n = (len(data) - 1).bit_length() + 7 >> 3 if len(data) > 1 else len(data)
        self.o.bits(2, n)
        if n:
            self.o.bits(8 * n, len(data) - 1)
        self.o.align()
        for b in data:
            self.o.bits(8, b)


WINDOWS = {10: (0x21, 7), 11: (0x31, 7), 12: (0x41, 7), 13: (0x51, 7), 14: (0x61, 7), 15: (0x71, 7), 16: (0, 1),
           17: (1, 7), 18: (3, 4), 19: (5, 4), 20: (7, 4), 21: (9, 4), 22: (11, 4), 23: (13, 4), 24: (15, 4)}


def stream(forms_, words):
    window = R.choice(sorted(WINDOWS))
    s = Stream(window, forms_, words)
    s.o.bits(WINDOWS[window][1], WINDOWS[window][0])
    for _ in range(R.randint(1, 4)):
        kind = R.random()
        if kind < 0.15:
            s.plain()
        elif kind < 0.3:
            s.note()
        else:
            keep = (len(s.out), s.ring)
            for _ in range(20):
                if s.piece(R.randint(1, 60)):
                    break
                del s.out[keep[0] :]
                s.ring = keep[1]
    s.o.bits(2, 3)
    return s.o.bytes(), bytes(s.out)


def every_form(forms_, words):
    """One word in each of the forms, three times: two lengths of its
    own, and a short one, of which some forms leave little."""
    s = Stream(24, forms_, words)
    o = s.o
    o.bits(4, 15)
    todo = []
    for i in range(363):
        n = 4 if i % 3 == 0 else 5 + i % 20
        number = (i % 121 << MANY[n]) + R.randrange(1 << MANY[n])
        c = max(k for k in range(24) if COPY[k][0] <= n)
        back = len(s.out) + number + 1
        s.out += s.word(n, number)
        k = (back + 3).bit_length() - 2
        # back = ((2 + half) << k) - 4 + more + 1
        half = back + 3 >> k & 1
        todo.append(((128 if c < 8 else 192) + c % 8, COPY[c][1], n - COPY[c][0], 16 + 2 * (k - 1) + half, k,
                     back + 3 - (2 + half << k)))
    o.bits(1, 0)
    o.bits(2, 0)
    o.bits(16, len(s.out) - 1)
    o.bits(1, 0)
    o.bits(3 + 6 + 2 + 2, 0)
    put_code(o, 256, [0])
    commands = put_code(o, 704, {t[0] for t in todo})
    distances = put_code(o, 64, {t[3] for t in todo})
    for command, n, more, distance, n2, more2 in todo:
        o.bits(*reversed(commands[command]))
        o.bits(n, more)
        o.bits(*reversed(distances[distance]))
        o.bits(n2, more2)
    o.bits(2, 3)
    return o.bytes(), bytes(s.out)


USUAL = """<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>Fonts for the web</title>
<link rel="stylesheet" type="text/css" href="style.css"></head>
<body><div class="content"><h1>Fonts for the web</h1>
<p>A page can bring its own fonts. They are packed, because the time that it
takes until the first text can be read is what most people notice, and the
fonts are often larger than the text. This is what the pages of the world are
written in: words that come again and again, in English or in <span
lang="es">otros idiomas, como el espa\u00f1ol</span>, and names of tags that
always are the same.</p></div></body></html>
"""

# Small ones that together go through all of the reader, of about 2,800.
CHOSEN = [(4, 390), (2, 119), (1, 513), (4, 575), (1, 0), (2, 539), (2, 554)]


def result(packed):
    """How many bytes are in it and their CRC-32, or -1 and 0 if it is
    damaged. What follows its end is left alone."""
    import brotli

    d, data = brotli.Decompressor(), b""
    try:
        for i in range(len(packed)):
            data += d.process(packed[i : i + 1])
            if d.is_finished():
                return f"{len(data)} {zlib.crc32(data):08x}"
    except brotli.error:
        pass
    return "-1 00000000"


def tests(folder, forms_, words):
    import brotli

    files = {"empty.br": brotli.compress(b""), "usual.br": brotli.compress(USUAL.encode())}
    for seed, i in CHOSEN:
        R.seed(f"{seed} {i}")
        files[f"odd-{seed}-{i}.br"] = stream(forms_, words)[0]
    R.seed("forms")
    files["forms.br"] = every_form(forms_, words)[0]
    with open(os.path.join(folder, "list.txt"), "w", encoding="ascii", newline="\n") as f:
        for name, packed in files.items():
            with open(os.path.join(folder, name), "wb") as out:
                out.write(packed)
            print(name, result(packed), file=f)
    # The same with one wrong bit, or cut off (bit 8), and what the reference
    # program makes of that.
    with open(os.path.join(folder, "damaged.txt"), "w", encoding="ascii", newline="\n") as f:
        for name in sorted(files)[1:]:
            packed = files[name]
            for _ in range(60):
                at, bit = R.randrange(R.choice([len(packed), min(len(packed), 60)])), R.randrange(9)
                broken = bytearray(packed)
                if bit == 8:
                    broken = broken[:at]
                else:
                    broken[at] ^= 1 << bit
                print(name, at, bit, result(bytes(broken)), file=f)


def main():
    import brotli

    folder = sys.argv[1]
    forms_, words = forms(), dictionary()
    os.makedirs(folder, exist_ok=True)
    if len(sys.argv) == 2:
        return tests(folder, forms_, words)
    seed, many = int(sys.argv[2]), int(sys.argv[3])
    with open(os.path.join(folder, "list.txt"), "w", encoding="ascii", newline="\n") as list_file:
        for i in range(many + 1):
            R.seed(f"{seed} {i}")
            name = f"odd-{seed}-{i}.br" if i < many else f"forms-{seed}.br"
            packed, data = stream(forms_, words) if i < many else every_form(forms_, words)
            with open(os.path.join(folder, name), "wb") as f:
                f.write(packed)
            assert brotli.decompress(packed) == data
            print(name, len(data), format(zlib.crc32(data), "08x"), file=list_file)


if __name__ == "__main__":
    main()
