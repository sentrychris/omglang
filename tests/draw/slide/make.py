#!/usr/bin/env python3
"""Fonts with a sliding weight whose letters are noise, for draw_test.omg.

    python3 tests/draw/slide/make.py FOLDER                # the three of the tests
    python3 tests/draw/slide/make.py FOLDER SEED COUNT     # so many others

odd.ttf and bare.ttf keep their changes in gvar, cubic.otf keeps them in the
letters themselves (CFF2), and bare.ttf has no list of widths (HVAR). The tables gvar, HVAR, MVAR and avar are written here, not
by fontTools, because a font may write the same thing in many ways and
fontTools always takes the shortest: points named in runs of one or two bytes,
shared or not, distances of one, two or four bytes, changes that begin or end
somewhere in the middle. Not here: regions that make no sense, such as one that
begins behind its peak. fontTools passes over that axis, as the standard says and
as slide.omg does; HarfBuzz does not always.

Beside each font a text says what HarfBuzz makes of it at some places among its
looks:

    @ AAAA=12.5 BBBB=-3        a place
    g curves box area width    each letter
    = up down gap              its lines
    s character letter         the letter that is taken for a character
    k character character by   how much closer two of them stand

Needs fontTools and uharfbuzz from PyPI.
"""
import io
import os
import random
import struct
import sys

import uharfbuzz as hb
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.areaPen import AreaPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.misc.psCharStrings import T2CharString
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables import otTables
from fontTools.ttLib.tables.DefaultTable import DefaultTable
from fontTools.varLib import builder

R = random.Random()
AXES = [("AAAA", -10, 0, 100), ("BBBB", 0, 40, 60), ("CCCC", 5, 5, 9)]
COUNT = 24


def u16(*v):
    return b"".join(struct.pack(">H", x & 0xFFFF) for x in v)


def u32(*v):
    return b"".join(struct.pack(">I", x & 0xFFFFFFFF) for x in v)


def part(v):
    return u16(round(v * 16384))


# --- regions among the looks -------------------------------------------------------


def region():
    """[from, peak, to] for each axis, and whether that is the usual form"""
    out = []
    plain = R.random() < 0.6
    for _ in AXES:
        peak = R.choice([0, 0, 1, -1, 1, 0.5, -0.5, R.uniform(-1, 1)])
        peak = round(peak * 16384) / 16384
        start, end = min(peak, 0), max(peak, 0)
        if not plain:
            start = round(R.uniform(-1 if peak < 0 else 0, peak) * 16384) / 16384
            end = round(R.uniform(peak, 1 if peak > 0 else 0) * 16384) / 16384
        out.append((start, peak, end))
    if all(p == 0 for _, p, _ in out):
        return region()
    return out, plain


# --- how points move (gvar) ---------------------------------------------------------


def numbers(points):
    n = len(points)
    out = bytes([n]) if n < 128 and R.random() < 0.8 else bytes([0x80 | n >> 8, n & 255])
    at = last = 0
    while at < n:
        run = R.randint(1, min(128, n - at))
        steps = []
        for p in points[at : at + run]:
            steps.append(p - last)
            last = p
        wide = max(steps) > 255 or R.random() < 0.3
        out += bytes([run - 1 | (0x80 if wide else 0)]) + (u16(*steps) if wide else bytes(steps))
        at += run
    return out


def distances(v):
    out, at = b"", 0
    while at < len(v):
        run = v[at : at + R.randint(1, 64)]
        if v[at] == 0 and R.random() < 0.7:
            k = 1
            while k < len(run) and run[k] == 0:
                k += 1
            out += bytes([0x80 | k - 1])
            at += k
            continue
        least = max(map(abs, run))
        size = R.choice([s for s, most in ((1, 127), (2, 32767), (4, 1 << 31)) if least <= most])
        out += bytes([{1: 0, 2: 0x40, 4: 0xC0}[size] | len(run) - 1])
        out += b"".join(x.to_bytes(size, "big", signed=True) for x in run)
        at += len(run)
    return out


def moves(points, shared):
    """How the points of one glyph move; there are four more for its edges."""
    n = points + 4
    if R.random() < 0.15:
        return b""

    def some():
        return sorted(R.sample(range(n), R.randint(1, n)))

    common = R.choice([None, "all", some()])
    heads = data = b""
    many = R.randint(1, 6)
    for _ in range(many):
        flags, extra = 0, b""
        where, plain = region()
        usual = [i for i, s in enumerate(shared) if plain and R.random() < 0.7]
        if usual:
            flags = R.choice(usual)
        else:
            flags |= 0x8000
            extra += b"".join(part(p) for _, p, _ in where)
        if not plain:
            flags |= 0x4000
            extra += b"".join(part(s) for s, _, _ in where) + b"".join(part(e) for _, _, e in where)
        body = b""
        if common is None or R.random() < 0.4:
            flags |= 0x2000
            mine = "all" if R.random() < 0.3 else some()
            body += b"\0" if mine == "all" else numbers(mine)
        else:
            mine = common
        k = n if mine == "all" else len(mine)
        big = R.choice([20, 100, 300])
        for _ in range(2):
            body += distances([R.choice([0, R.randint(-big, big), R.randint(-big, big)]) for _ in range(k)])
        body += bytes(R.randint(0, 2))          # nobody says that all of it is used
        heads += u16(len(body), flags) + extra
        data += body
    if common is not None:
        data = (b"\0" if common == "all" else numbers(common)) + data
        many |= 0x8000
    return u16(many, 4 + len(heads)) + heads + data


def gvar(points):
    shared = [region()[0] for _ in range(4)]
    each = [moves(n, shared) for n in points]
    each = [e + bytes(len(e) % 2) for e in each]
    wide = R.random() < 0.5
    places, at = [], 0
    for e in each + [b""]:
        places.append(at)
        at += len(e)
    places = u32(*places) if wide else u16(*[p // 2 for p in places])
    looks = b"".join(part(p) for s in shared for _, p, _ in s)
    first = 20 + len(places)
    return (u16(1, 0, len(AXES), len(shared)) + u32(first) + u16(len(points), 1 if wide else 0)
            + u32(first + len(looks)) + places + looks + b"".join(each))


# --- other numbers (HVAR, MVAR) --------------------------------------------------------


def store(rows, most=300):
    """Numbers that change by up to `most`. rows: how many each table has."""
    regions = [region()[0] for _ in range(5)]
    listed = u16(len(AXES), len(regions)) + b"".join(part(v) for r in regions for a in r for v in a)
    tables = []
    for many in rows:
        used = R.sample(range(5), R.randint(1, 5))
        long, wide = R.random() < 0.3, R.randint(0, len(used))
        sizes = [(4 if long else 2) if i < wide else (2 if long else 1) for i in range(len(used))]
        out = u16(many, wide | (0x8000 if long else 0), len(used), *used)
        for _ in range(many):
            for s in sizes:
                out += R.randint(*((-128, 127) if s == 1 else (-most, most))).to_bytes(s, "big", signed=True)
        tables.append(out)
    head = 8 + 4 * len(tables)
    places, at = [], head + len(listed)
    for t in tables:
        places.append(at)
        at += len(t)
    return u16(1) + u32(head) + u16(len(tables)) + u32(*places) + listed + b"".join(tables)


def widths(count):
    if R.random() < 0.3:                        # no list: row g of the first table
        return u16(1, 0) + u32(20, 0, 0, 0) + store([count])
    rows = [R.randint(1, 9) for _ in range(3)]
    many = R.choice([count, count, count // 2])  # the last one counts for the others
    bits, size, long = R.randint(4, 12), 0, R.random() < 0.3
    size = R.randint((bits + 2 + 7) // 8, 4)
    listed = bytes([long, size - 1 << 4 | bits - 1]) + (u32(many) if long else u16(many))
    for _ in range(many):
        t = R.randrange(3)
        listed += (t << bits | R.randrange(rows[t])).to_bytes(size, "big")
    return u16(1, 0) + u32(20 + len(listed), 20, 0, 0) + listed + store(rows)


def lines():
    tags = sorted(R.sample([b"hasc", b"hdsc", b"hlgp", b"undo", b"xhgt"], R.randint(1, 5)))
    extra = R.choice([0, 0, 2])                 # records may grow
    out = u16(1, 0, 0, 8 + extra, len(tags), 12 + len(tags) * (8 + extra))
    for i, t in enumerate(tags):
        out += t + u16(0, i) + bytes(extra)
    return out + store([len(tags)], 128)


def way():
    """avar: another way from the usual look to the ends"""
    out = u16(1, 0, 0, len(AXES))
    for _ in AXES:
        inner = sorted(R.sample(range(1, 16384), R.randint(0, 3)))
        to = sorted(R.sample(range(1, 16384), len(inner)))
        pairs = [(-16384, -16384), (0, 0), *zip(inner, to), (16384, 16384)]
        if R.random() < 0.5:
            pairs.insert(1, (-R.randint(1, 16383), -R.randint(1, 16383)))
        if R.random() < 0.2:
            pairs = []
        out += u16(len(pairs), *[x for p in pairs for x in p])
    return out


# --- the fonts -----------------------------------------------------------------------------


def curve(pen):
    n = R.randint(3, 9)
    points = [(R.randint(-200, 900), R.randint(-300, 800)) for _ in range(n)]
    if R.random() < 0.2:
        points[1] = (points[0][0], points[1][1])   # the same number twice
    if R.random() < 0.15:
        pen.qCurveTo(*points, None)
    else:
        pen.moveTo(points[0])
        at = 1
        while at < n:
            k = R.randint(1, min(4, n - at))
            pen.qCurveTo(*points[at : at + k])
            at += k
    pen.closePath()


def features():
    a, b, c = AXES
    return f"""
languagesystem DFLT dflt;
languagesystem latn dflt;
conditionset one {{ AAAA {R.randint(10, 60)} 100; }} one;
conditionset two {{ BBBB 0 {R.randint(5, 35)}; CCCC 5 {R.randint(6, 8)}; }} two;
variation rvrn one {{ sub [g3 g4 g5] by [g13 g14 g15]; sub g6 by g2; }} rvrn;
variation rvrn two {{ sub [g3 g7 g9] by [g17 g18 g20]; }} rvrn;
@L = [g1 g2 g3]; @M = [g7 g8 g17];
feature kern {{
  pos g1 g4 (AAAA=-10:{R.randint(-90, 9)} AAAA=0:{R.randint(-90, 9)} AAAA=100:{R.randint(-90, 9)});
  pos g1 g5 {R.randint(-90, 9)};
  pos g2 <0 0 (AAAA=0:{R.randint(-90, 9)} AAAA=100:{R.randint(-90, 9)}) 0> g6 <0 0 0 0>;
  pos @L @M (AAAA=0:{R.randint(-90, 9)} AAAA=100:{R.randint(-90, 9)} BBBB=60:{R.randint(-90, 9)});
}} kern;
"""


def font(cubic):
    b = FontBuilder(1000, isTTF=not cubic)
    b.font.recalcTimestamp = b.font.recalcBBoxes = False
    b.font["head"].created = b.font["head"].modified = 3_800_000_000
    names = [".notdef"] + [f"g{i}" for i in range(1, COUNT)]
    b.setupGlyphOrder(names)
    b.setupCharacterMap({0x40 + i: n for i, n in enumerate(names) if i})
    b.setupHorizontalMetrics({n: (R.randint(200, 900), 0) for n in names})
    b.setupHorizontalHeader(ascent=800, descent=-200, lineGap=90)
    b.setupNameTable({"familyName": "Odd", "styleName": "Regular"})
    b.setupOS2(version=4, sTypoAscender=800, sTypoDescender=-200, sTypoLineGap=90, usWinAscent=800, usWinDescent=200, fsSelection=0xC0)
    b.setupPost(keepGlyphNames=False)
    b.setupFvar([(t, lo, mid, hi, t) for t, lo, mid, hi in AXES], [])
    if cubic:
        cubics(b, names)
    else:
        glyphs, points = {}, []
        for i, n in enumerate(names):
            pen = TTGlyphPen(glyphs)
            if i > 3 and R.random() < 0.25:      # made of others
                k = R.randint(1, 3)
                for _ in range(k):
                    t = [1, 0, 0, 1] if R.random() < 0.5 else [round(R.uniform(-1.5, 1.5) * 16384) / 16384 for _ in range(4)]
                    pen.addComponent(names[R.randint(1, i - 1)], (*t, R.randint(-300, 300), R.randint(-300, 300)))
            else:
                for _ in range(R.choice([0, 1, 1, 2, 3])):
                    curve(pen)
                k = None
            glyphs[n] = pen.glyph()
            points.append(k if k is not None else len(getattr(glyphs[n], "coordinates", [])))
        b.setupGlyf(glyphs, calcGlyphBounds=True)
        # the left edge is where the outline begins, as in nearly all fonts
        for n in names:
            b.font["hmtx"].metrics[n] = (b.font["hmtx"].metrics[n][0], getattr(b.font["glyf"][n], "xMin", 0))
        add(b, "gvar", gvar(points))
    b.addOpenTypeFeatures(features())
    if cubic or R.random() < 0.7:
        add(b, "HVAR", widths(COUNT))
    if R.random() < 0.8:
        add(b, "MVAR", lines())
    if R.random() < 0.8:
        add(b, "avar", way())
    out = io.BytesIO()
    b.font.save(out)
    return out.getvalue()


def add(b, name, data):
    b.font[name] = DefaultTable(name)
    b.font[name].data = data


def cubics(b, names):
    """Letters as programs, in which any number can change."""
    regions = [region()[0] for _ in range(4)]
    tables = [R.sample(range(4), R.randint(1, 4)) for _ in range(2)]

    def program():
        out, which = [], 0
        if R.random() < 0.4:
            which = R.randrange(2)
            out += [which, "vsindex"]

        def do(op, n):
            at = 0
            while at < n:
                k = R.randint(1, n - at)
                out.extend(R.randint(-300, 300) for _ in range(k))
                if R.random() < 0.6:
                    out.extend(R.choice([0, R.randint(-90, 90), R.randint(-900, 900) / 8]) for _ in range(k * len(tables[which])))
                    out.extend([k, "blend"])
                at += k
            out.append(op)

        for _ in range(R.choice([0, 1, 2, 3])):
            do("rmoveto", 2)
            for _ in range(R.randint(2, 5)):
                do(*R.choice([("rlineto", 2 * R.randint(1, 5)), ("hlineto", R.randint(1, 5)), ("vlineto", 3), ("rrcurveto", 6 * R.randint(1, 2)),
                              ("hhcurveto", R.choice([4, 5, 8])), ("vvcurveto", R.choice([4, 5])), ("hvcurveto", R.choice([4, 5, 8, 9])),
                              ("vhcurveto", R.choice([4, 5])), ("rcurveline", 8), ("rlinecurve", 8)]))
        return out

    b.setupCFF2({n: T2CharString(program=program()) for n in names}, regions=[{a[0]: r for a, r in zip(AXES, x) if r[1]} for x in regions])
    s = b.font["CFF2"].cff.topDictIndex[0].VarStore.otVarStore
    s.VarData = [builder.buildVarData(t, [], optimize=False) for t in tables]
    s.VarDataCount = len(tables)


# --- what they look like ----------------------------------------------------------------------


def look(data, places):
    t = TTFont(io.BytesIO(data))
    chars = sorted(t.getBestCmap())
    out = []
    for place in places:
        out.append("@ " + " ".join(f"{k}={v}" for k, v in place.items()))
        face = hb.Font(hb.Face(data))
        face.scale = (64000, 64000)
        face.set_variations(place)
        for g in range(COUNT):
            pen, box, area = RecordingPen(), BoundsPen(None), AreaPen(None)
            face.draw_glyph_with_pen(g, pen)
            pen.replay(box)
            pen.replay(area)
            # curves of a single point draw nothing
            curves = sum(1 for (op, _), (after, _) in zip(pen.value, pen.value[1:]) if op == "moveTo" and after != "closePath")
            told = " ".join(f"{v:.2f}" for v in (*(v / 64 for v in box.bounds), area.value / 4096)) if curves else ""
            out.append(" ".join(f"{g} {curves} {told} {face.get_glyph_h_advance(g) / 64:.2f}".split()))
        e = face.get_font_extents("ltr")
        out.append(f"= {e.ascender / 64:.2f} {e.descender / 64:.2f} {e.line_gap / 64:.2f}")

        def shape(text, kern):
            buffer = hb.Buffer()
            buffer.add_str(text)
            buffer.guess_segment_properties()
            hb.shape(face, buffer, {"kern": kern})
            return [i.codepoint for i in buffer.glyph_infos], buffer.glyph_positions[0].x_advance / 64

        for c in chars:
            g = shape(chr(c), False)[0][0]
            if g != t.getGlyphID(t.getBestCmap()[c]):
                out.append(f"s {c} {g}")
        for c in chars[:10]:
            for d in chars[:20]:
                by = shape(chr(c) + chr(d), True)[1] - shape(chr(c) + chr(d), False)[1]
                if by:
                    out.append(f"k {c} {d} {by:.2f}")
    return "\n".join(out) + "\n"


def places():
    out = [{}]
    for _ in range(3):
        out.append({t: R.choice([lo, hi, round(R.uniform(lo, hi), 2), round(R.uniform(lo, hi), 2)]) for t, lo, _, hi in AXES if R.random() < 0.8})
    return out


def main():
    folder = sys.argv[1]

    def write(name, seed, cubic):
        R.seed(seed)
        data = font(cubic)
        name += ".otf" if cubic else ".ttf"
        with open(os.path.join(folder, name), "wb") as f:
            f.write(data)
        with open(os.path.join(folder, name + ".txt"), "w", newline="\n") as f:
            f.write(look(data, places()))

    if len(sys.argv) > 3:
        for i in range(int(sys.argv[3])):
            write(f"s{sys.argv[2]}x{i}", f"{sys.argv[2]} {i}", i % 3 == 2)
        return
    # these three reach every branch of slide.omg that sound fonts can reach
    write("odd", "1 0", False)
    write("bare", "1 58", False)
    write("cubic", "1 11", True)


if __name__ == "__main__":
    main()
