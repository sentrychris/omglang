#!/usr/bin/env python3
"""Writes fonts with outlines in the CFF format to test tools/draw/cff.omg.

    python3 tests/draw/cff/make.py FOLDER              the files of the tests
    python3 tests/draw/cff/make.py FOLDER SEED COUNT   as many others

A letter in such a font is a small program. The letters in here are noise,
but use every command there is, subroutines in subroutines, and sums in the
place of numbers. Beside each NAME.otf there is NAME.txt: for each glyph the
number of its curves, the box around it and its area, as FreeType has them.
FreeType rounds every point to a whole number, so fonts with other numbers
in them (their names end in "f") can be compared only roughly.
Needs the packages "fonttools" and "freetype-py" from PyPI.
"""

import io
import os
import random
import struct
import sys

import freetype
from fontTools.fontBuilder import FontBuilder
from fontTools.ttLib import newTable
from fontTools.ttLib.tables.DefaultTable import DefaultTable

R = random.Random()

OPS = {
    "hstem": 1, "vstem": 3, "vmoveto": 4, "rlineto": 5, "hlineto": 6, "vlineto": 7, "rrcurveto": 8, "callsubr": 10,
    "return": 11, "endchar": 14, "hstemhm": 18, "hintmask": 19, "cntrmask": 20, "rmoveto": 21, "hmoveto": 22,
    "vstemhm": 23, "rcurveline": 24, "rlinecurve": 25, "vvcurveto": 26, "hhcurveto": 27, "callgsubr": 29,
    "vhcurveto": 30, "hvcurveto": 31, "and": 1203, "or": 1204, "not": 1205, "abs": 1209, "add": 1210, "sub": 1211,
    "div": 1212, "neg": 1214, "eq": 1215, "drop": 1218, "put": 1220, "get": 1221, "ifelse": 1222, "mul": 1224,
    "sqrt": 1226, "dup": 1227, "exch": 1228, "index": 1229, "roll": 1230, "hflex": 1234, "flex": 1235,
    "hflex1": 1236, "flex1": 1237,
}


# --- the parts of the file ------------------------------------------------------------


def number(v, real=False):
    """A number in a letter's program, or in the settings of the font."""
    if v != int(v):
        if real:
            text = f"{v:.9g}".replace("e-0", "e-")
            digits = [{".": 10, "-": 14, "e": 11}.get(c) if not c.isdigit() else int(c) for c in text.replace("e-", "E")
                      if c != "E"] if "e" not in text else None
            if digits is None:
                a, b = text.split("e-")
                digits = [10 if c == "." else 14 if c == "-" else int(c) for c in a] + [12] + [int(c) for c in b]
            digits.append(15)
            if len(digits) % 2:
                digits.append(15)
            return bytes([30]) + bytes(a << 4 | b for a, b in zip(digits[::2], digits[1::2]))
        return b"\xff" + struct.pack(">i", round(v * 65536))
    v = int(v)
    usual = real or R.random() < 0.95       # there is a longer way too
    if usual and -107 <= v <= 107:
        return bytes([v + 139])
    if usual and 108 <= v <= 1131:
        return bytes([247 + (v - 108 >> 8), v - 108 & 255])
    if usual and -1131 <= v <= -108:
        return bytes([251 + (-v - 108 >> 8), -v - 108 & 255])
    if -32768 <= v <= 32767:
        return b"\x1c" + struct.pack(">h", v)
    assert real
    return b"\x1d" + struct.pack(">i", v)


def program(tokens):
    out = b""
    for t in tokens:
        if isinstance(t, bytes):
            out += t
        elif isinstance(t, str):
            k = OPS[t]
            out += bytes([k]) if k < 100 else bytes([12, k - 1200])
        else:
            out += number(t)
    return out


def index(things, least=0):
    if not things:
        return b"\0\0"
    ends = [1]
    for t in things:
        ends.append(ends[-1] + len(t))
    size = max(least or R.randint(1, 4), (ends[-1].bit_length() + 7) // 8)
    return struct.pack(">HB", len(things), size) + b"".join(e.to_bytes(size, "big") for e in ends) + b"".join(things)


def settings(pairs, places=()):
    """`places` are written with a fixed length, so that the size of all is
    known before they are."""
    out = b""
    for k, values in pairs:
        for v in values:
            out += b"\x1d" + struct.pack(">i", v) if k in places else number(v, True)
        out += bytes([k]) if k < 100 else bytes([12, k - 1200])
    return out


# --- programs ---------------------------------------------------------------------------


parts = False            # whether numbers that are not whole are used


def some(size=300):
    k = R.random()
    v = R.randint(-size, size) if k < 0.5 else R.randint(-60, 60)
    return v + R.randrange(65536) / 65536 if parts and k > 0.9 else v


def calculated(v, first):
    """Commands that leave the number v on the stack. `first`: there is
    nothing else on it. FreeType 2.13.2 turns the lowest numbers with "roll"
    and not the highest, which is the same only then."""
    a = R.randint(-200, 200)
    ways = [
        [v - a, a, "add"], [v + a, a, "sub"], [-v, "neg"], [v, a, "drop"], [v * 2, 0.5, "mul"], [v * 4, 4, "div"],
        [a, v, "exch", "drop"], [v, 5, "put", 5, "get"], [v, a, 3, 7, "ifelse"], [a, v, 7, 3, "ifelse"], [v, "dup", "drop"],
        [v, a, 1, "index", "exch", "drop", "exch", "drop"], [v, 0, "not", "mul"], [v, 3, 0, "or", "mul"],
        [v, 3, 9, "and", "mul"], [v, 4, "sqrt", 2, "div", "mul"], [v, 8, 8, "eq", "mul"],
    ]
    if first:
        ways += [[a, v, 2, 1, "roll", "drop"], [a, v, 7, 3, 2, "roll", "drop", "drop"],
                 [v, a, 7, 3, -1, "roll", "exch", "drop", "exch", "drop"]] * 2
    if v >= 0:
        ways.append([-v, "abs"])
    return R.choice(ways)


def letter(sums, size):
    """The program of one letter, without its end."""
    out = []

    def do(op, *numbers):
        for i, v in enumerate(numbers):
            # rarely, for each needs some room on the stack
            if sums and len(numbers) < 30 and R.random() < 0.1:
                out.extend(calculated(v, i == 0))
            else:
                out.append(v)
        out.append(op)

    first = [some()] if R.random() < 0.5 else []        # the width
    hints = 0
    masks = R.random() < 0.4
    if R.random() < 0.6:
        n = R.randint(1, 5)
        do("hstemhm" if masks else "hstem", *first, *[abs(int(some(50))) + 1 for _ in range(2 * n)])
        first = []
        hints += n
        n = R.randint(0, 9)
        if n:
            stems = [abs(int(some(50))) + 1 for _ in range(2 * n)]
            hints += n
            if masks:
                if R.random() < 0.5:
                    out += stems
                else:
                    do("vstemhm", *stems)
                if R.random() < 0.3:
                    out += ["cntrmask", R.randbytes((hints + 7) // 8)]
            else:
                do("vstem", *stems)
        if masks:
            out += ["hintmask", R.randbytes((hints + 7) // 8)]
    masks = masks and hints > 0

    def s():
        return some(size)

    for _ in range(R.randint(1, 4)):
        k = R.randrange(3)
        do(["rmoveto", "hmoveto", "vmoveto"][k], *first, *[s() for _ in range(2 if k == 0 else 1)])
        first = []
        for _ in range(R.randint(1, 7)):
            n = R.choice([1, 1, 2, 3, 5])
            k = R.randrange(16)
            if k == 0:
                do("rlineto", *[s() for _ in range(2 * n)])
            elif k == 1:
                do(R.choice(["hlineto", "vlineto"]), *[s() for _ in range(n)])
            elif k <= 3:
                do("rrcurveto", *[s() for _ in range(6 * n)])
            elif k <= 5:
                do(R.choice(["hhcurveto", "vvcurveto"]), *[s() for _ in range(4 * n + R.randrange(2))])
            elif k <= 8:
                do(R.choice(["hvcurveto", "vhcurveto"]), *[s() for _ in range(4 * n + R.randrange(2))])
            elif k == 9:
                do("rcurveline", *[s() for _ in range(6 * n + 2)])
            elif k == 10:
                do("rlinecurve", *[s() for _ in range(2 * n + 6)])
            elif k == 11:
                do("hflex", *[s() for _ in range(7)])
            elif k == 12:
                do("flex", *[s() for _ in range(12)], 50)
            elif k == 13:
                do("hflex1", *[s() for _ in range(9)])
            elif k == 14:
                do("flex1", *[s() for _ in range(11)])
            elif masks:
                out += ["hintmask", R.randbytes((hints + 7) // 8)]
    return out


def bias(many):
    return 107 if many < 1240 else 1131 if many < 33900 else 32768


def shortened(tokens, own, shared, offsets, depth=0):
    """Put parts of a program into subroutines. They may begin and end
    between any two of its tokens, but not between a mask and its command."""
    out = list(tokens)
    for _ in range(R.randint(0, 3)):
        if len(out) < 6:
            break
        i = R.randrange(len(out) - 2)
        j = R.randint(i + 1, min(len(out), i + 40))
        if isinstance(out[i], bytes) or j < len(out) and isinstance(out[j], bytes):
            continue
        part = out[i:j]
        if depth < 6:
            part = shortened(part, own, shared, offsets, depth + 1)
        k = R.randrange(2)
        out[i:j] = [len([own, shared][k]) - offsets[k], ["callsubr", "callgsubr"][k]]
        [own, shared][k].append(program(part + ["return"]))
    return out


STANDARD = {"space": 1, "a": 66, "e": 70, "grave": 124, "acute": 125, "dieresis": 131}


def cff(count, sums, size, several, accents):
    """The table. `several`: how many kinds of letters it has, 0 if it is not
    made for that."""
    kinds = max(several, 1)
    many = [R.choice([107, 107, 1131]) for _ in range(kinds + 1)]
    # the offset depends on how many there are in the end: they are filled up
    own, shared = [[] for _ in range(kinds)], []
    of = [min(R.randrange(kinds) if i % 3 == 0 else i * kinds // count, kinds - 1) for i in range(count)]
    letters = []
    names = [0, 66, 125, 70, 131] + list(range(391, 391 + count))
    for g in range(count):
        tokens = letter(sums and g > 4, size if g > 4 else 100)
        if accents and g > 4 and R.random() < 0.2:
            tokens = ([some()] if R.random() < 0.5 else []) + [int(some(200)), int(some(200)), R.choice([97, 101]), R.choice([194, 200])]
        else:
            tokens = shortened(tokens, own[of[g]], shared, (many[of[g]], many[-1]))
        if R.random() < 0.1 and not isinstance(tokens[-1], int):
            own[of[g]].append(program(["endchar"]))
            tokens += [len(own[of[g]]) - 1 - many[of[g]], "callsubr"]
        else:
            tokens.append("endchar")
        letters.append(program(tokens))
    for things, n in zip([*own, shared], many):
        if n == 1131:
            things += [program(["return"])] * (1240 - len(things) + R.randrange(5))
    programs = index(letters)

    way = R.randrange(3)
    names = names[:count]
    if several:
        names = list(range(count))
    if way == 0:
        charset = b"\0" + b"".join(struct.pack(">H", n) for n in names[1:])
    else:
        runs = []
        for n in names[1:]:
            if runs and n == runs[-1][0] + runs[-1][1] + 1 and runs[-1][1] < 255:
                runs[-1][1] += 1
            else:
                runs.append([n, 0])
        charset = bytes([way]) + b"".join(struct.pack(">HB" if way == 1 else ">HH", *r) for r in runs)

    # where things are depends only on how long they are
    private = []
    for subs in own:
        head = [(20, [500]), (21, [R.randint(0, 600)])]
        # the subroutines follow at once
        length = len(settings(head + [(19, [0])], (19,)))
        private.append((settings(head + [(19, [length])], (19,)), index(subs)))
    begin = b"\1\0\4\2" + index([b"Odd"])
    strings = index([b"Adobe", b"Identity"] + [f"g{i}".encode() for i in range(count)])
    shared = index(shared)
    which = b""

    def matrix(v):
        return [(1207, [v, 0, 0, v, 0, 0])] if v else []

    unit = R.choice([0, 0.001])

    def top(places):
        if several:
            return settings([(1230, [391, 392, 0]), *matrix(unit), (15, places[:1]), (17, places[1:2]), (1236, places[2:3]), (1237, places[3:4])],
                            (15, 17, 1236, 1237))
        return settings([*matrix(unit), (15, places[:1]), (17, places[1:2]), (18, places[2:4])], (15, 17, 18))

    size = len(begin) + len(index([top([0] * 4)], 2)) + len(strings) + len(shared)
    places = [size, size + len(charset)]
    rest = charset + programs
    if several:
        if R.random() < 0.5:
            which = b"\0" + bytes(of)
        else:
            runs = [(g, k) for g, k in enumerate(of) if g == 0 or of[g - 1] != k]
            which = b"\3" + struct.pack(">H", len(runs)) + b"".join(struct.pack(">HB", *r) for r in runs) + struct.pack(">H", count)
        at = size + len(rest) + len(which)
        dicts = []
        for p, subs in private:
            dicts.append(settings([*matrix(R.choice([1, 2] if unit else [0, 0.001, 0.002])), (18, [len(p), at])], (18,)))
            at += len(p) + len(subs)
        places.append(at)
        places.append(size + len(rest))
        rest += which + b"".join(p + subs for p, subs in private) + index(dicts)
    else:
        places += [len(private[0][0]), size + len(rest)]
        rest += private[0][0] + private[0][1]
    out = begin + index([top(places)], 2) + strings + shared
    assert len(out) == size, (len(out), size)
    return out + rest


def font(count, **how):
    b = FontBuilder(1000, isTTF=False)
    b.font.sfntVersion = "OTTO"
    b.font.recalcTimestamp = False
    b.font["head"].created = b.font["head"].modified = 3_800_000_000
    names = [".notdef"] + [f"g{i}" for i in range(1, count)]
    b.setupGlyphOrder(names)
    b.setupCharacterMap({0x40 + i: n for i, n in enumerate(names) if i})
    table = DefaultTable("CFF ")
    table.data = cff(count, **how)
    b.font["maxp"] = newTable("maxp")
    b.font["maxp"].tableVersion, b.font["maxp"].numGlyphs = 0x5000, count
    b.font["maxp"].recalc = lambda font: None
    b.font["hmtx"] = newTable("hmtx")
    b.font["hmtx"].metrics = {n: (500, 0) for n in names}
    b.setupHorizontalHeader(ascent=800, descent=-200)
    b.font["hhea"].recalc = lambda font: None
    b.setupPost(keepGlyphNames=False)
    b.font["CFF "] = table
    b.font.recalcBBoxes = False
    out = io.BytesIO()
    b.font.save(out)
    return out.getvalue()


def look(data, count):
    """What FreeType makes of it."""
    face = freetype.Face(io.BytesIO(data))
    face.set_char_size(1000 * 64)              # one unit is 64 of its units
    out = []
    for g in range(count):
        try:
            face.load_glyph(g, freetype.FT_LOAD_NO_HINTING | freetype.FT_LOAD_NO_BITMAP)
        except freetype.FT_Exception as e:
            out.append(f"{g} -1 {e}".replace("\n", " "))
            continue
        o = face.glyph.outline
        area, curves, start = 0.0, 0, 0
        xs, ys = [], []

        def cubic(p0, p1, p2, p3):
            nonlocal area
            for a, b, c, d, to in zip(p0, p1, p2, p3, (xs, ys)):
                # the end, and where it turns: a quadratic equation
                to.append(d)
                i, j, k = d - 3 * c + 3 * b - a, 2 * (c - 2 * b + a), b - a
                if abs(i) < 1e-9:
                    turns = [-k / j] if j else []
                else:
                    root = j * j - 4 * i * k
                    turns = [(-j + s * root**0.5) / (2 * i) for s in (1, -1)] if root >= 0 else []
                for t in turns:
                    if 0 < t < 1:
                        to.append((1 - t) ** 3 * a + 3 * t * (1 - t) ** 2 * b + 3 * t * t * (1 - t) * c + t**3 * d)
            # exactly: the integral of x dy
            (x0, y0), (x1, y1), (x2, y2), (x3, y3) = p0, p1, p2, p3
            area += (x0 * (-10 * y0 + 6 * y1 + 3 * y2 + y3) + x1 * (-6 * y0 + 3 * y2 + 3 * y3)
                     + x2 * (-3 * y0 - 3 * y1 + 6 * y3) + x3 * (-y0 - 3 * y1 - 6 * y2 + 10 * y3)) / 20

        points = [(x / 64, y / 64) for x, y in o.points]
        for end in o.contours:
            p, tags = points[start : end + 1], [t & 3 for t in o.tags[start : end + 1]]
            start = end + 1
            if len(p) < 2:
                continue
            curves += 1
            xs.append(p[0][0])
            ys.append(p[0][1])
            i, n = 0, len(p)
            while i < n:
                if tags[(i + 1) % n] == 2:
                    cubic(p[i], p[(i + 1) % n], p[(i + 2) % n], p[(i + 3) % n])
                    i += 3
                else:
                    (x0, y0), (x1, y1) = p[i], p[(i + 1) % n]
                    xs.append(x1)
                    ys.append(y1)
                    area += (x0 + x1) * (y1 - y0) / 2
                    i += 1
        if curves:
            out.append(f"{g} {curves} " + " ".join(f"{v:.2f}" for v in (min(xs), min(ys), max(xs), max(ys), area)))
        else:
            out.append(f"{g} 0")
    return "\n".join(out) + "\n"


def main():
    folder = sys.argv[1]

    def write(name, count, **how):
        data = font(count, **how)
        with open(os.path.join(folder, name + ".otf"), "wb") as f:
            f.write(data)
        with open(os.path.join(folder, name + ".txt"), "w", newline="\n") as f:
            f.write(look(data, count))

    global parts
    if len(sys.argv) > 3:
        for i in range(int(sys.argv[3])):
            R.seed(f"{sys.argv[2]} {i}")
            several = R.choice([0, 0, 1, 3, 9])
            parts = i % 4 == 3
            write(f"c{sys.argv[2]}x{i}" + "f" * parts, 60, sums=R.random() < 0.5, size=R.choice([100, 300, 1000]), several=several,
                  accents=not several and R.random() < 0.5)
        return
    R.seed(3)
    write("odd", 40, sums=True, size=300, several=0, accents=True)
    R.seed(25)
    write("several", 20, sums=False, size=300, several=3, accents=False)


if __name__ == "__main__":
    main()
