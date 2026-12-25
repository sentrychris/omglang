#!/usr/bin/env python3
"""Writes web fonts (WOFF and WOFF2) to test tools/draw/woff.omg with.

    python3 tests/draw/woff/make.py FOLDER              the files of the tests
    python3 tests/draw/woff/make.py FOLDER SEED COUNT   fonts at random

Beside each NAME.woff and NAME.woff2 there is the plain font it was made
from, up to the first dash of NAME: small-usual.woff2 is small.ttf.

The usual writers of WOFF2 always choose the shortest way to write a number.
Readers have to know the others too, so the writer in here chooses at random
among all that the standard (https://www.w3.org/TR/WOFF2/) allows. What it
writes is read again with fontTools and compared. Needs the packages
"fonttools" and "brotli" from PyPI.
"""

import io
import os
import random
import struct
import sys

import brotli
from fontTools import subset
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTCollection, TTFont
from fontTools.ttLib.tables import ttProgram
from fontTools.ttLib.woff2 import WOFF2FlavorData, woff2KnownTags

HERE = os.path.dirname(os.path.abspath(__file__))
R = random.Random()


# --- a writer of WOFF2 that knows all the ways -------------------------------------


def table_of_ways():
    """For each of the 128 ways to write a point: bits of x and y, what is
    added to each, and their signs (0: there is none, so it is 0)."""
    out = [(0, 8, 0, 256 * (k // 2), 0, 1 if k & 1 else -1) for k in range(10)]
    out += [(8, 0, 256 * (k // 2), 0, 1 if k & 1 else -1, 0) for k in range(10)]
    signs = [(-1, -1), (1, -1), (-1, 1), (1, 1)]
    for bits, xs, ys in [(4, [1, 17, 33, 49], [1, 17, 33, 49]), (8, [1, 257, 513], [1, 257, 513]), (12, [0], [0]), (16, [0], [0])]:
        out += [(bits, bits, x, y, *s) for x in xs for y in ys for s in signs]
    assert len(out) == 128
    return out


WAYS = table_of_ways()


def point(dx, dy):
    fits = []
    for k, (bx, by, ax, ay, sx, sy) in enumerate(WAYS):
        x, y = abs(dx) - ax, abs(dy) - ay
        if not (0 <= x < 1 << bx and 0 <= y < 1 << by) or dx * sx < 0 or dy * sy < 0:
            continue
        if dx and not sx or dy and not sy:
            continue
        fits.append((k, ((x << by) | y).to_bytes((bx + by) // 8, "big")))
    return R.choice(fits)


def short(v):
    fits = [b"\xfd" + struct.pack(">H", v)]
    if v < 253:
        fits += [bytes([v])] * 3
    if 253 <= v < 509:
        fits.append(bytes([255, v - 253]))
    if 506 <= v < 762:
        fits.append(bytes([254, v - 506]))
    return R.choice(fits)


def long(v):
    out = [v & 127]
    while v > 127:
        v >>= 7
        out.insert(0, v & 127 | 128)
    return bytes(out)


def outlines(font):
    """The table glyf, written the other way."""
    glyf = font["glyf"]
    names = font.getGlyphOrder()
    curves, counts, ways, points, parts, boxes, programs = (bytearray() for _ in range(7))
    has_box, overlaps = bytearray((len(names) + 31) // 32 * 4), bytearray((len(names) + 7) // 8)
    for g, name in enumerate(names):
        x = glyf[name]
        x.expand(glyf)
        curves += struct.pack(">h", x.numberOfContours)
        if x.numberOfContours == 0:
            continue
        box = [x.xMin, x.yMin, x.xMax, x.yMax]
        code = x.program.getBytecode() if hasattr(x, "program") else None
        if x.numberOfContours > 0:
            last = -1
            for end in x.endPtsOfContours:
                counts += short(end - last)
                last = end
            before = (0, 0)
            for (px, py), flag in zip(x.coordinates, x.flags):
                k, more = point(px - before[0], py - before[1])
                ways.append(k | (0 if flag & 1 else 128))
                points += more
                before = (px, py)
            if x.flags[0] & 0x40:
                overlaps[g >> 3] |= 128 >> (g & 7)
            xs, ys = zip(*x.coordinates)
            said = box != [min(xs), min(ys), max(xs), max(ys)] or R.random() < 0.2
        else:
            said = True
            data = x.compile(glyf)[10:]
            parts += data[: len(data) - (2 + len(code) if code is not None else 0)]
        if code is not None:
            points += short(len(code))
            programs += code
        if said:
            has_box[g >> 3] |= 128 >> (g & 7)
            boxes += struct.pack(">4h", *box)
    boxes = has_box + boxes
    streams = [curves, counts, ways, points, parts, boxes, programs]
    head = struct.pack(">HHHH", 0, any(overlaps), len(names), font["head"].indexToLocFormat)
    head += struct.pack(">7I", *map(len, streams))
    return head + b"".join(streams) + (overlaps if any(overlaps) else b"")


def widths(font):
    """The table hmtx with less in it, or None if nothing can be left out."""
    many = font["hhea"].numberOfHMetrics
    names, glyf = font.getGlyphOrder(), font["glyf"]
    fits = [(font["hmtx"][n][1] == getattr(glyf[n], "xMin", 0)) for n in names]
    can = [k for k in (1, 2, 3) if (not k & 1 or all(fits[:many])) and (not k & 2 or all(fits[many:]))]
    if not can:
        return None
    k = R.choice(can)
    out = bytes([k]) + b"".join(struct.pack(">H", font["hmtx"][n][0]) for n in names[:many])
    for bit, some in (1, names[:many]), (2, names[many:]):
        if not k & bit:
            out += b"".join(struct.pack(">h", font["hmtx"][n][1]) for n in some)
    return out


def web(fonts, usual=False):
    """One font, or a collection, as WOFF2."""
    entries, data, own = [], [], []            # entries: [tag, version, length, length as written or None]
    seen = {}
    for font in fonts:
        order = [t for t in font.reader.keys() if t not in ("glyf", "loca")]
        R.shuffle(order)
        if "glyf" in font.reader.keys():
            at = R.randrange(len(order) + 1)
            order[at:at] = ["glyf", "loca"]
            if len(fonts) == 1:
                order.remove("loca")
                order.insert(R.randint(at + 1, len(order)), "loca")
        changed = usual or R.random() < 0.8
        mine = []
        pair = ()
        for tag in order:
            raw = font.reader[tag]
            key = (tag, raw, font.reader["glyf"] if tag == "loca" else 0)
            if key not in seen:
                seen[key] = len(entries)
                version, new = 3 if tag in ("glyf", "loca") else 0, None
                if tag == "glyf" and changed:
                    version, new = 0, outlines(font)
                elif tag == "loca" and changed:
                    version, new = 0, b""
                elif tag == "hmtx" and len(fonts) == 1 and "glyf" in order and (usual or R.random() < 0.8):
                    new = widths(font)
                    version = 1 if new is not None else 0
                entries.append((tag, version, len(raw), None if new is None else len(new)))
                data.append(raw if new is None else new)
            mine.append(seen[key])
        own.append((struct.unpack(">I", font.sfntVersion.encode("latin-1"))[0], mine))
    table = b""
    for tag, version, size, written in entries:
        known = woff2KnownTags.index(tag) if tag in woff2KnownTags and R.random() < 0.8 else 63
        table += bytes([version << 6 | known]) + (tag.encode("latin-1") if known == 63 else b"") + long(size)
        table += b"" if written is None else long(written)
    kind = own[0][0]
    if len(fonts) > 1:
        kind = 0x74746366
        table += struct.pack(">I", 0x00010000) + short(len(fonts))
        for flavor, mine in own:
            table += short(len(mine)) + struct.pack(">I", flavor) + b"".join(map(short, mine))
    packed = brotli.compress(b"".join(data), mode=brotli.MODE_FONT)
    size = 48 + len(table) + len(packed)
    plain = sum(12 + 16 * len(f[1]) for f in own) + sum((e[2] + 3) // 4 * 4 for e in entries)
    plain += 12 + 4 * len(own) if len(own) > 1 else 0
    pad = -size % 4
    head = struct.pack(">4sIIHHIIHHIIIII", b"wOF2", kind, size + pad, len(entries), 0, plain, len(packed), 1, 0, 0, 0, 0, 0, 0)
    return head + table + packed + bytes(pad)


# --- fonts --------------------------------------------------------------------------


def small(source, text):
    options = subset.Options(layout_features=["kern"], hinting=True, notdef_outline=True, glyph_names=False, name_IDs=[1, 2])
    font = subset.load_font(source, options)
    font.recalcTimestamp = False
    s = subset.Subsetter(options)
    s.populate(text=text)
    s.subset(font)
    return font


def steps(size):
    """How far the next point is: small, large, and straight up or across."""
    k = R.random()
    far = R.choice([15, 64, 300, 800, 1300, size])
    x, y = R.randint(-far, far), R.randint(-far, far)
    return (0, y) if k < 0.2 else (x, 0) if k < 0.4 else (0, 0) if k < 0.42 else (x, y)


def odd():
    """A font of which every glyph is noise."""
    count = R.randint(4, 40)
    names = [".notdef"] + [f"g{i}" for i in range(1, count)]
    glyphs = {}
    size = R.choice([1300, 1300, 4000, 30000])
    for i, name in enumerate(names):
        pen = TTGlyphPen(glyphs)
        kind = R.random()
        done = [n for n in glyphs if glyphs[n].numberOfContours > 0]
        if kind < 0.1:
            pass
        elif kind < 0.25 and done:
            for _ in range(R.randint(1, 3)):
                scale = R.choice([(1, 0, 0, 1), (0.5, 0, 0, 0.5), (0.5, 0, 0, 1.25), (0.5, 0.25, -0.25, 0.75)])
                pen.addComponent(R.choice(done), (*scale, *steps(R.choice([100, 1300]))))
        else:
            for _ in range(R.choice([1, 2, 3, 9])):
                x, y, points = 0, 0, []
                for _ in range(R.choice([1, 3, 4, 12, 60, 254, 300, 507, 800]) if R.random() < 0.3 else R.randint(1, 20)):
                    dx, dy = steps(size)
                    if abs(x + dx) < 16000 and abs(y + dy) < 16000:
                        x, y = x + dx, y + dy
                    points.append((x, y))
                # as qCurveTo and closePath would leave it
                pen.points += points
                pen.types += [int(R.random() < 0.6) for _ in points]
                pen.endPts.append(len(pen.points) - 1)
        glyph = pen.glyph()
        if glyph.numberOfContours != 0 and R.random() < 0.3:
            glyph.program = ttProgram.Program()
            glyph.program.fromBytecode(bytes(R.choice([1, 5, 252, 253, 400, 600, 900])))
        if glyph.numberOfContours > 0 and R.random() < 0.2:
            glyph.flags[0] |= 0x40
        glyphs[name] = glyph
    b = FontBuilder(1000, isTTF=True)
    b.font.recalcTimestamp = False
    b.font["head"].created = b.font["head"].modified = 3_800_000_000
    b.setupGlyphOrder(names)
    b.setupCharacterMap({0x40 + i: n for i, n in enumerate(names) if i})
    b.setupGlyf(glyphs)
    how = R.random()
    same = R.randrange(count) if R.random() < 0.6 else count
    metrics = {}
    for i, n in enumerate(names):
        left = getattr(b.font["glyf"][n], "xMin", 0)
        if how < 0.3 or how < 0.5 and i < same or 0.5 < how < 0.7 and i >= same:
            left += R.randint(-5, 5)
        metrics[n] = (R.randint(0, 2000) if i < same else 777, left)
    b.setupHorizontalMetrics(metrics)
    b.setupHorizontalHeader(ascent=800, descent=-200)
    b.setupPost(keepGlyphNames=False)
    return b.font


def saved(font):
    """The font as a file, and read from it again without another change."""
    out = io.BytesIO()
    font.save(out)
    return out.getvalue(), TTFont(io.BytesIO(out.getvalue()), recalcBBoxes=False, recalcTimestamp=False)


def collection(fonts):
    c = TTCollection()
    c.fonts = fonts
    out = io.BytesIO()
    c.save(out, shareTables=True)
    return out.getvalue(), TTCollection(io.BytesIO(out.getvalue()), recalcBBoxes=False, recalcTimestamp=False).fonts


def through_fonttools(font, kind, tables=("glyf", "loca", "hmtx")):
    again = saved(font)[1]
    again.flavor = kind
    if kind == "woff2":
        again.flavorData = WOFF2FlavorData(transformedTables=tables)
    out = io.BytesIO()
    again.save(out, reorderTables=None)
    return out.getvalue()


def main():
    folder = sys.argv[1]

    def write(name, data):
        with open(os.path.join(folder, name), "wb") as f:
            f.write(data)

    if len(sys.argv) > 3:
        R.seed(int(sys.argv[2]))
        for i in range(int(sys.argv[3])):
            name = f"r{sys.argv[2]}x{i}"
            if i % 5 == 4:
                one = saved(odd())[1]
                plain, fonts = collection([one, R.choice([one, saved(odd())[1]]), saved(odd())[1]])
            else:
                plain, font = saved(odd())
                fonts = [font]
                write(name + "-packed.woff", through_fonttools(font, "woff"))
            write(name + ".ttf", plain)
            write(name + "-any.woff2", web(fonts))
        return

    R.seed(1)
    fonts = os.path.join(HERE, "../../../tools/draw/fonts")
    plain, one = saved(small(os.path.join(fonts, "Inter-Regular.ttf"), "OMGomgAV .é"))
    write("small.ttf", plain)
    write("small-usual.woff", through_fonttools(one, "woff"))
    write("small-usual.woff2", through_fonttools(one, "woff2"))
    write("small-plain.woff2", through_fonttools(one, "woff2", ()))
    write("small-any.woff2", web([one], usual=True))
    R.seed(22)
    plain, font = saved(odd())
    write("odd.ttf", plain)
    write("odd-any.woff2", web([font], usual=True))
    plain, both = collection([one, saved(small(os.path.join(fonts, "Inter-Regular.ttf"), "xyz"))[1], one])
    write("three.ttc", plain)
    write("three-any.woff2", web(both, usual=True))


if __name__ == "__main__":
    main()
