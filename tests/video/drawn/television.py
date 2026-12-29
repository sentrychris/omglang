#!/usr/bin/env python3
"""Writes Matroska files with subtitles as television has them (DVB, ETSI EN 300 743), made
at random, and beside each what a reader has to find in it.

    television.py FOLDER FROM TO

writes FOLDER/N.mkv and FOLDER/N.txt for N from FROM to TO. Track 1 is a video that nobody
can decode, track 2 has the subtitles. The lines of N.txt are those of make.py.
"""
import importlib.util
import os
import random
import struct
import sys
import zlib

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mkv"))
from make import element, uint, size_of  # noqa: E402

spec = importlib.util.spec_from_file_location("discs", os.path.join(os.path.dirname(os.path.abspath(__file__)), "make.py"))
discs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(discs)
runs, packed, fit, shape = discs.runs, discs.packed, discs.fit, discs.shape

FAR = -1
# What ffmpeg does in another way, to be switched off for comparing with it: rows packed as in
# PNG files; tables of colours for both fields that are only in the first; the colour 1 that
# changes nothing, behind which ffmpeg goes on in the wrong place; objects that are not sent
# again or that no region has; regions that are said again without a new version; pages
# without an end, and packets without an end mark; a colour in two bytes at the end of a
# segment, which ffmpeg leaves out.
OWN = os.environ.get("FFMPEG") is None


# --- what is there from the beginning ---


def first_colours():
    few = [bytes(8), packed((255, 255, 255), 255), packed((0, 0, 0), 255), packed((128, 128, 128), 255)]
    some, many = [], []
    for i in range(16):
        some.append(packed([(i >> k & 1) * (255 if i < 8 else 128) for k in range(3)], 255) if i else bytes(8))
    for i in range(256):
        low, high = [i >> k & 1 for k in range(3)], [i >> k & 1 for k in range(4, 7)]
        if i < 8:
            many.append(packed([255 * v for v in low], 64) if i else bytes(8))
        elif i & 0x88 == 0x00:
            many.append(packed([85 * a + 170 * b for a, b in zip(low, high)], 255))
        elif i & 0x88 == 0x08:
            many.append(packed([85 * a + 170 * b for a, b in zip(low, high)], 128))
        elif i & 0x88 == 0x80:
            many.append(packed([(85 * a + 170 * b) // 2 + 128 for a, b in zip(low, high)], 255))
        else:
            many.append(packed([(85 * a + 170 * b) // 2 for a, b in zip(low, high)], 255))
    return [few, some, many]


def seen(y, cr, cb, t):
    if y == 0:
        return bytes(8)
    kr, kb = 0.299, 0.114
    kg = 1.0 - kr - kb
    y, u, v = (y - 16) * 255.0 / 219.0, (cb - 128) * 255.0 / 224.0, (cr - 128) * 255.0 / 224.0
    return packed((fit(y + 2.0 * (1.0 - kr) * v), fit(y - 2.0 * kb * (1.0 - kb) / kg * u - 2.0 * kr * (1.0 - kr) / kg * v), fit(y + 2.0 * (1.0 - kb) * u)), 255 - t)


# --- rows of pixels ---


class Bits:
    def __init__(self):
        self.s = ""

    def put(self, v, n):
        self.s += format(v, f"0{n}b")

    def bytes(self):
        s = self.s + "0" * (-len(self.s) % 8)
        return bytes(int(s[i:i + 8], 2) for i in range(0, len(s), 8))


def string(r, bits, row):
    """A part of a row, with 2, 4 or 8 bits for a pixel that is not repeated."""
    out = Bits()
    for v, n in runs(row):
        while n:
            if v and r.random() < 0.2:
                out.put(v, bits)
                n -= 1
                continue
            if bits == 2:
                ways = [(3, 10, "001", 3), (12, 27, "000010", 4), (29, 284, "000011", 8)]
                if v == 0:
                    ways += [(1, 1, "0001", 0), (2, 2, "000001", 0)]
            elif bits == 4:
                ways = [(4, 7, "000010", 2), (9, 24, "00001110", 4), (25, 280, "00001111", 8)]
                if v == 0:
                    ways += [(1, 1, "00001100", 0), (2, 2, "00001101", 0), (3, 9, "00000", 3)]
            else:
                ways = [(3, 127, "000000001", 7)] if v else [(1, 127, "000000000", 7)]
            ways = [w for w in ways if w[0] <= n]
            if not ways:
                out.put(v, bits)
                n -= 1
                continue
            least, most, front, size = r.choice(ways) if r.random() < 0.3 else ways[-1]
            k = min(n, most)
            out.s += front
            if size:
                out.put(k if bits == 8 else k - (2 if front == "00000" else least), size)
                if not (front == "00000" or bits == 8 and v == 0):
                    out.put(v, bits)
            n -= k
    if bits == 2:
        out.s += "000000"
    else:
        out.put(0, 8 if bits == 4 else 16)
    return bytes([{2: 0x10, 4: 0x11, 8: 0x12}[bits]]) + out.bytes()


def field(r, rows, depth, maps, keep):
    """The rows of one field, and what they are on the canvas. Parts of few colours are packed with fewer bits."""
    out, seen_ = b"", []
    for row in rows:
        real = []
        cuts = sorted(r.sample(range(1, len(row)), min(len(row) - 1, r.choice([0, 0, 1, 2]))))
        for a, b in zip([0, *cuts], [*cuts, len(row)]):
            part = row[a:b]
            size = r.choice([s for s in (2, 4, 8) if s <= depth])
            if size == depth:
                out += string(r, size, part)
                real += part
                continue
            key = (size, depth)
            if r.random() < 0.4 or (not OWN and key not in maps):
                table = [r.randrange(1 << depth) for i in range(1 << size)]
                maps[key] = table
                if key == (2, 4):
                    out += bytes([0x20, table[0] << 4 | table[1], table[2] << 4 | table[3]])
                else:
                    out += bytes([0x21 if size == 2 else 0x22, *table])
            table = maps.get(key) or {(2, 4): [0, 7, 8, 15], (2, 8): [0, 0x77, 0x88, 0xFF], (4, 8): [17 * i for i in range(16)]}[key]
            part = [v % (1 << size) for v in part]
            out += string(r, size, part)
            real += [table[v] for v in part]
        out += b"\xf0"
        seen_.append(real)
    return out, seen_


def png_rows(r, rows):
    out, above = b"", [0] * len(rows[0])
    for row in rows:
        way = r.randrange(5)
        out += bytes([way])
        left = corner = 0
        for v, up in zip(row, above):
            if way == 4:
                a, b, c = abs(up - corner), abs(left - corner), abs(left + up - 2 * corner)
                guess = left if a <= b and a <= c else up if b <= c else corner
            else:
                guess = [0, left, up, (left + up) // 2][way]
            out += bytes([v - guess & 255])
            left, corner = v, up
        above = row
    return out


def object_(r, id_, version, depth):
    """A segment, and its rows on the canvas; -1: what is there stays."""
    w, h = r.randrange(1, r.choice([20, 60, 300])), r.randrange(2, 30)
    keep = OWN and r.random() < 0.3
    colours = [0, 1, *(r.randrange(1 << depth) for i in range(4))]
    rows = shape(r, w, h, colours)
    head = struct.pack(">HB", id_, version << 4)
    if OWN and r.random() < 0.2:
        data = zlib.compress(png_rows(r, rows), r.choice([0, 1, 9]))
        if len(data) < 60000:
            body = head[:2] + bytes([version << 4 | 8 | keep << 1]) + struct.pack(">HHH", w, h, len(data)) + data
            return body, [[-1 if keep and v == 1 else v for v in row] for row in rows]
    maps = {}
    top, one = field(r, rows[::2], depth, maps, keep)
    if h % 2 == 0 and r.random() < 0.2:
        bottom, two = b"", one
    else:
        if not OWN:
            maps = {}
        bottom, two = field(r, rows[1::2], depth, maps, keep)
    real = [None] * h
    real[::2], real[1::2] = one, two
    body = head[:2] + bytes([version << 4 | keep << 1]) + struct.pack(">HH", len(top), len(bottom)) + top + bottom
    if len(body) % 2 and r.random() < 0.8:
        body += b"\0"
    return body, [[-1 if keep and v == 1 else v for v in row] for row in real]


# --- pages ---


def television(r):
    """[(when, packet)], the numbers of the two pages, and the cues in them."""
    w, h, window = 720, 576, None
    if r.random() < 0.6:
        w, h = r.choice([(1920, 1080), (1280, 720), (720, 576)])
        if w > 720 and r.random() < 0.5:
            window = (r.randrange(0, w - 719), r.randrange(0, h - 575))
    room = (720, 576) if window else (w, h)
    own, shared = r.sample(range(1, 2000), 2)
    if r.random() < 0.5:
        shared = own

    def segment(kind, content, page=own):
        return bytes([0x0F, kind]) + struct.pack(">HH", page, len(content)) + content

    packets, cues = [], []
    now = r.randrange(0, 900) * 1000
    regions, objects, families = {}, {}, {}
    versions = {}

    def next_of(what):
        versions[what] = (versions.get(what, r.randrange(16)) + 1) % 16
        return versions[what]

    for n in range(r.randrange(2, 9)):
        now += r.randrange(1, 4000) * 1000
        state = 2 if n == 0 else r.choice([0, 0, 0, 0, 1, 2])
        parts = []
        if state:
            regions, objects, families = {}, {}, {}
        dds = (window or (w, h) != (720, 576)) and (state or r.random() < 0.2)
        # regions that begin, or are drawn on
        changed = set()
        if state:
            y = r.randrange(0, 100)
            for id_ in r.sample(range(256), r.choice([1, 1, 2, 3])):
                rw, rh, depth = r.randrange(8, r.choice([20, 60, 500, room[0]])), r.randrange(2, 60), r.choice([2, 4, 4, 8])
                regions[id_] = {"w": rw, "h": rh, "depth": depth, "family": r.randrange(4), "fill": r.randrange(1 << depth), "px": None,
                                "x": r.randrange(0, room[0] - rw + 1), "y": y}
                changed.add(id_)
                y += rh + r.randrange(0, 60)
        else:
            changed = {id_ for id_ in regions if r.random() < 0.5}
        fresh = {}
        for id_ in sorted(changed):
            g = regions[id_]
            fill = g["px"] is None or r.random() < 0.5
            if fill:
                say = g["px"] is not None or r.random() < 0.7
                g["fill"] = r.randrange(1 << g["depth"]) if g["px"] is not None else g["fill"]
                g["px"] = [[g["fill"]] * g["w"] for y in range(g["h"])]
            else:
                say = False
            codes = {2: (0, 0, g["fill"]), 4: (0, g["fill"], 0), 8: (g["fill"], 0, 0)}[g["depth"]]
            level = {2: 1, 4: 2, 8: 3}[g["depth"]]
            body = struct.pack(">BBHHBBBB", id_, next_of(("r", id_)) << 4 | say << 3 | 7, g["w"], g["h"], level << 5 | level << 2 | 3, g["family"], codes[0], codes[1] << 4 | codes[2] << 2 | 3)
            top = 0
            places = []
            for k in range(r.choice([0, 1, 1, 2, 3])):
                again = [o for o, (d, _) in {**objects, **fresh}.items() if d == g["depth"] and (OWN or o in fresh)]
                if again and r.random() < 0.3:
                    o = r.choice(again)
                else:
                    o = r.choice([o for o in range(60000, 60200) if o not in fresh and o not in objects])
                    data, rows = object_(r, o, next_of(("o", o)), g["depth"])
                    if len(data) > 60000:
                        continue
                    fresh[o] = (g["depth"], (data, rows))
                rows = {**objects, **fresh}[o][1][1]
                # beside each other they may not lie on each other
                if top + (0 if OWN else len(rows)) >= g["h"] or not OWN and len(rows[0]) >= g["w"]:
                    if not OWN and all(o != p[0] for q in regions.values() for p in q.get("places", []) + places):
                        fresh.pop(o, None)
                    continue
                x = r.randrange(0, g["w"]) if OWN else r.randrange(0, g["w"] - len(rows[0]))
                kind = r.choice([0, 0, 0, 1, 2])
                body += struct.pack(">HHH", o, kind << 14 | x, 0xF000 | top) + (b"\1\2" if kind else b"")
                places.append((o, x, top))
                top += len(rows) + r.randrange(0, 4)
            g["places"] = places
            parts.append(segment(0x11, body))
            if OWN and r.random() < 0.1:
                # the same once more changes nothing
                parts.append(segment(0x11, body))
        # one of those that are there changes in its place
        for o in sorted(objects):
            if o not in fresh and OWN and r.random() < 0.1:
                depth, (data, rows) = objects[o]
                for t in range(20):
                    data2, rows2 = object_(r, o, next_of(("o", o)), depth)
                    if (len(rows2), len(rows2[0])) == (len(rows), len(rows[0])):
                        fresh[o] = (depth, (data2, rows2))
                        break
        for f in r.sample(range(4), r.choice([0, 1, 1, 2, 4])):
            body = bytes([f, next_of(("c", f)) << 4])
            tables = [t[:] for t in families.get(f, FIRST)]
            many = r.choice([1, 3, 20])
            for i in range(many):
                which = r.randrange(3)
                e = r.randrange([4, 16, 256][which])
                flags = 0x80 >> which
                if r.random() < 0.7 or not OWN and i == many - 1:
                    c = (r.choice([0, *range(16, 236)]), r.randrange(16, 241), r.randrange(16, 241), r.choice([0, 0, 0, 100, 255]))
                    body += bytes([e, flags | 1, *c])
                else:
                    v = r.getrandbits(16)
                    c = (v >> 8 & 0xFC, (v >> 6 & 15) << 4, (v >> 2 & 15) << 4, (v & 3) << 6)
                    body += bytes([e, flags]) + struct.pack(">H", v)
                tables[which][e] = seen(*c)
            families[f] = tables
            parts.append(segment(0x12, body, r.choice([own, shared])))
        order = list(fresh)
        r.shuffle(order)
        for o in order:
            parts.append(segment(0x13, fresh[o][1][0], r.choice([own, shared])))
        objects.update(fresh)
        for id_, g in regions.items():
            for o, x, y in g.get("places", []):
                if id_ in changed or o in fresh:
                    for j, row in enumerate(objects[o][1][1]):
                        for i, v in enumerate(row):
                            if v >= 0 and y + j < g["h"] and x + i < g["w"]:
                                g["px"][y + j][x + i] = v
        # the page: some or all of them, now and then in another place
        long = r.choice([0, 1, 2, 5, 30, 255] if OWN else [5, 30, 255])
        there = [id_ for id_ in regions if r.random() < 0.8]
        page = bytes([long, next_of("page") << 4 | state << 2 | 3])
        for id_ in there:
            page += bytes([id_, 0xFF]) + struct.pack(">HH", regions[id_]["x"], regions[id_]["y"])
        front = b""
        if dds:
            front = segment(0x14, bytes([next_of("dds") << 4 | (8 if window else 0)]) + struct.pack(">HH", w - 1, h - 1)
                            + (struct.pack(">HHHH", window[0], window[0] + 719, window[1], window[1] + 575) if window else b""))
        # what belongs to others, and what nobody knows
        for i in range(r.choice([0, 0, 1, 2])):
            other = r.choice([p for p in range(1, 2010) if p not in (own, shared)])
            parts.insert(r.randrange(len(parts) + 1), r.choice([
                segment(0x10, page, other), segment(0x12, bytes([0, 0, 1, 0xE1, 100, 100, 100, 0, 1, 0x41, 9, 9, 9, 9]), other), segment(r.choice([0x15, 0x16, 0x40]), r.randbytes(20)), *([p.replace(struct.pack(">H", own), struct.pack(">H", other), 1) for p in parts[:1] if p[2:4] == struct.pack(">H", own)])]))
        page = front + segment(0x10, page)
        if OWN and parts and r.random() < 0.15:
            k = r.randrange(len(parts) + 1)
            packets.append((now, page + b"".join(parts[:k])))
            packets.append((now, b"".join(parts[k:]) + segment(0x80, b"", shared)))
        else:
            packets.append((now, page + b"".join(parts) + (segment(0x80, b"", shared) if not OWN or r.random() < 0.8 else b"")))
        if cues and (cues[-1][2] == FAR or cues[-1][2] > now):
            cues[-1][2] = now
        if there:
            shown = []
            for id_ in there:
                g = regions[id_]
                table = families.get(g["family"], FIRST)[{2: 0, 4: 1, 8: 2}[g["depth"]]]
                data = b"".join(table[v] for row in g["px"] for v in row)
                x, y = window or (0, 0)
                shown.append((x + g["x"], y + g["y"], g["w"], g["h"], zlib.adler32(data)))
            cues.append([2, now, now + long * 1000000 if long else FAR, w, h, shown])
    return packets, (own, shared), cues


FIRST = first_colours()


def make(seed):
    r = random.Random(seed)
    packets, pages, cues = television(r)
    tracks = b""
    for id_, kind, codec, private in [(1, 1, b"V_NOTHING", b""), (2, 17, b"S_DVBSUB", struct.pack(">HHB", *pages, 0x10))]:
        e = element("d7", uint(id_, r), r) + element("83", uint(kind, r), r) + element("86", codec, r)
        if private:
            e += element("63a2", private, r)
        if kind == 1:
            e += element("e0", element("b0", uint(320, r), r) + element("ba", uint(240, r), r), r)
        tracks += element("ae", e, r)
    data = b""
    for at, id_, p in sorted([(at, 2, p) for at, p in packets] + [(k * 1000000, 1, b"none") for k in range(20)], key=lambda p: p[:2]):
        data += element("1f43b675", element("e7", uint(at // 1000, r), r) + element("a3", size_of(id_, r) + b"\0\0\x80" + p, r), r)
    head = element("1a45dfa3", element("4282", b"matroska", r), r)
    film = head + element("18538067", element("1549a966", element("2ad7b1", uint(1000000, r), r), r) + element("1654ae6b", tracks, r) + data, r)
    return film, "".join(" ".join(str(v) for v in [t, a, b, w, h, *(v for p in shown for v in p)]) + "\n" for t, a, b, w, h, shown in cues)


def main():
    folder, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    for seed in range(first, last + 1):
        film, text = make(seed)
        for end, b in [("mkv", film), ("txt", text.encode())]:
            with open(f"{folder}/{seed}.{end}", "wb") as f:
                f.write(b)


if __name__ == "__main__":
    main()
