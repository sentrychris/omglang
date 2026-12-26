#!/usr/bin/env python3
"""Write random HEIC files that use all sorts of what the format allows.

    python3 make.py FOLDER SEED HOW_MANY

writes FOLDER/SEED.heic and so on: grids of tiles, frames, turns and mirrors in any
order, alpha, small copies, parts that lie on each other, and the many ways to say where
in the file the bytes are. The pictures themselves are written by ffmpeg with x265.
"""

import random
import struct
import subprocess
import sys


LONG = set()  # boxes whose size is written with 64 bits, in this file


def box(name, *parts):
    data = b"".join(parts)
    if name in LONG:
        return struct.pack(">I", 1) + name.encode() + struct.pack(">Q", len(data) + 16) + data
    return struct.pack(">I", len(data) + 8) + name.encode() + data


def full(name, version, flags, *parts):
    return box(name, struct.pack(">I", version << 24 | flags), *parts)


def picture(r, w, h, kind):
    """The samples of a picture: soft hills, some lines and dots."""
    a, b, c, d = (r.uniform(0.01, 0.3) for _ in range(4))
    at = [r.randrange(60, 200) for _ in range(3)]
    much = [r.randrange(10, 56) for _ in range(3)]
    dots = {(r.randrange(w), r.randrange(h)) for _ in range(w * h // 40)}
    out = []
    for plane in range(1 if kind == "gray" else 3):
        step = 2 if plane else 1
        for y in range(0, h, step):
            for x in range(0, w, step):
                v = at[plane] + much[plane] * (((x * a + y * b) % 2 - 1) + ((x * c - y * d) % 2 - 1)) / 2
                if plane == 0 and (x, y) in dots:
                    v = 255 - v
                out.append(max(0, min(255, int(v))))
    return bytes(out)


def encoded(samples, w, h, kind, bits, step, more, quiet):
    pixel = kind if bits == 8 else {"gray": "gray", "yuv420p": "yuv420p"}[kind] + f"{bits}le"
    out = subprocess.run(
        ["ffmpeg", "-v", "error", "-f", "rawvideo", "-pix_fmt", kind, "-s", f"{w}x{h}", "-i", "-", "-pix_fmt", pixel]
        + ["-frames:v", "1", "-c:v", "libx265", "-x265-params", f"log-level=none:qp={step}:keyint=1:info=0{more}", "-f", "hevc", "-"],
        input=samples, stdout=subprocess.PIPE, check=True,
    ).stdout  # fmt: skip
    units = [u.rstrip(b"\0") for u in out.replace(b"\0\0\0\1", b"\0\0\1").split(b"\0\0\1") if u]
    heads = [u for u in units if u[0] >> 1 in (32, 33, 34)]
    rest = [u for u in units if u[0] >> 1 < 32]
    if quiet:
        heads = [silent(u) if u[0] >> 1 == 33 else u for u in heads]
    return heads, rest


def silent(sps):
    """The head of a picture without its words on the range of the numbers. ffmpeg always
    writes them, and cameras do not."""
    plain = sps.replace(b"\0\0\3", b"\0\0")
    bits = "".join(f"{b:08b}" for b in plain).rstrip("0")
    at = 16 + 8 + 96  # behind the profile

    def number():
        nonlocal at
        n = bits.index("1", at) - at
        at += 2 * n + 1
        return int(bits[at - n - 1 : at], 2) - 1

    for _ in range(4):
        number()
    at += 1
    if bits[at - 1] == "1":
        for _ in range(4):
            number()
    for _ in range(3):
        number()
    at += 1
    for _ in range(3 + 6):
        number()
    assert bits[at] == "0"  # no weights
    assert bits[at + 3] == "0"  # no samples as they are
    at += 4
    assert number() == 0  # no pictures to guess from
    if bits[at + 3 : at + 12] == "100110110":
        return sps  # it uses the whole range
    assert bits[at] == "0" and bits[at + 3 : at + 12] == "100110100", bits[at:]
    bits = bits[: at + 6] + "0" + bits[at + 12 :]
    bits += "0" * (-len(bits) % 8)
    out = b""
    for i in range(0, len(bits), 8):
        b = int(bits[i : i + 8], 2)
        out += (b"\3" if out[-2:] == b"\0\0" and b < 4 else b"") + bytes([b])
    return out


def config(heads, bits, kind):
    arrays = b""
    for t in (32, 33, 34):
        mine = [u for u in heads if u[0] >> 1 == t]
        arrays += struct.pack(">BH", 0x80 | t, len(mine)) + b"".join(struct.pack(">H", len(u)) + u for u in mine)
    fixed = bytes([1, 3, 0x70, 0, 0, 0, 0x90, 0, 0, 0, 0, 0, 90, 0xF0, 0, 0xFC, 0xFC | (kind != "gray"), 0xF8 | bits - 8, 0xF8 | bits - 8, 0, 0, 0x0F])
    return box("hvcC", fixed, bytes([3]), arrays)


class File:
    def __init__(self, r):
        self.r = r
        self.items = []  # [id, kind, data, [(property, needed)], main]
        self.ties = []
        self.quiet = r.random() < 0.5
        self.next = r.choice([1, 1, 7, 300, 40000, 70000, 3 << 30])

    def item(self, kind, data, props):
        self.next += self.r.randrange(1, 4)
        self.items.append([self.next, kind, data, props])
        return self.next

    def size(self, w, h):
        return (full("ispe", 0, 0, struct.pack(">II", w, h)), False)

    def coded(self, w, h, kind="yuv420p", bits=8, step=None, props=(), same=None):
        r = self.r
        more = ":no-sao=1" if r.random() < 0.3 else ""
        more += ":ctu=16:min-cu-size=8" if r.random() < 0.3 or min(w, h) < 33 else ""
        settings = same or (r.randrange(8, 34) if step is None else step, more, self.quiet)
        heads, rest = encoded(picture(r, w, h, kind), w, h, kind, bits, *settings)
        data = b"".join(struct.pack(">I", len(u)) + u for u in rest)
        self.last = settings
        return self.item("hvc1", data, [(config(heads, bits, kind), True), self.size(w, h), *props])

    def grid(self, w, h, tw, th, kind="yuv420p", bits=8, props=()):
        cols, rows = -(-w // tw), -(-h // th)
        ids, same = [], None
        for _ in range(cols * rows):
            ids.append(self.coded(tw, th, kind, bits, same=same))
            same = self.last
        large = self.r.random() < 0.3
        data = struct.pack(">BBBB", 0, large, rows - 1, cols - 1) + struct.pack(">II" if large else ">HH", w, h)
        g = self.item("grid", data, [self.size(w, h), *props])
        self.ties.append(("dimg", g, ids))
        return g

    def bytes(self, main):
        r = self.r
        brands = [b"heic", b"mif1"] + ([b"miaf"] if r.random() < 0.5 else [])
        start = box("ftyp", b"heic", b"\0\0\0\0", b"".join(brands))
        # Numbers of items have 16 bits or 32, as each list says for itself.
        large = max(i[0] for i in self.items) > 65535

        def wide():
            return large or r.random() < 0.3

        version = 2 if large else r.randrange(3)
        listed = b""
        for i in self.items:
            w = wide()
            listed += full("infe", 3 if w else 2, 0, struct.pack(">IH" if w else ">HH", i[0], 0), i[1].encode(), b"\0")
        w = r.random() < 0.3
        iinf = full("iinf", int(w), 0, struct.pack(">I" if w else ">H", len(self.items)), listed)
        w = wide()
        pitm = full("pitm", int(w), 0, struct.pack(">I" if w else ">H", main))
        ids, numbers = ">I" if wide() else ">H", r.random() < 0.3
        props, uses = [], b""
        for i in sorted(self.items):
            line = b""
            for p, needed in i[3]:
                if p not in props or r.random() < 0.2:
                    props.append(p)
                no = props.index(p) + 1
                line += struct.pack(">H", needed << 15 | no) if numbers else bytes([needed << 7 | no])
            uses += struct.pack(ids + "B", i[0], len(i[3])) + line
        assert len(props) < 128
        iprp = box("iprp", box("ipco", *props), full("ipma", int(ids == ">I"), int(numbers), struct.pack(">I", len(self.items)), uses))
        w = wide()
        ties = (box(k, struct.pack(">IH" if w else ">HH", a, len(b)), *(struct.pack(">I" if w else ">H", x) for x in b)) for k, a, b in self.ties)
        iref = full("iref", int(w), 0, *ties) if self.ties else b""
        # Where the bytes are: some inside of the list, some behind it, in one piece or in several
        size_base = r.choice([0, 4, 8])
        size_at = r.choice([4, 8])
        size_long = r.choice([4, 4, 8])
        size_no = r.choice([0, 0, 4, 8]) if version else 0
        fmt = {0: "", 4: "I", 8: "Q"}
        inside = version > 0 and r.random() < 0.7
        idat, places = b"", {}
        for i in self.items:
            if inside and i[1] != "hvc1" and r.random() < 0.8:
                places[i[0]] = (1, [(len(idat), len(i[2]))])
                idat += i[2]
        behind, at = b"", 0
        for i in r.sample(self.items, len(self.items)):
            if i[0] in places:
                continue
            pieces, left = [], i[2]
            while left:
                n = len(left) if r.random() < 0.7 else r.randrange(1, len(left) + 1)
                behind += bytes(r.randrange(4))
                pieces.append((len(behind), n))
                behind += left[:n]
                left = left[n:]
            places[i[0]] = (0, pieces)

        def meta(base):
            out = struct.pack(">BB", size_at << 4 | size_long, size_base << 4 | size_no)
            out += struct.pack(">H" if version < 2 else ">I", len(self.items))
            for i in self.items:
                how, pieces = places[i[0]]
                own = base if how == 0 else 0
                b = own if size_base else 0
                out += struct.pack(">H" if version < 2 else ">I", i[0])
                if version:
                    out += struct.pack(">H", how)
                out += struct.pack(">H", 0) + struct.pack(">" + fmt[size_base], *([b] if size_base else [])) + struct.pack(">H", len(pieces))
                for p, n in pieces:
                    out += bytes(size_no) + struct.pack(">" + fmt[size_at] + fmt[size_long], p + own - b, n)
            parts = [pitm, full("iloc", version, 0, out), iinf, iprp, iref] + ([box("idat", idat)] if idat else [])
            handler = full("hdlr", 0, 0, bytes(4), b"pict", bytes(13))
            order.sort(key=lambda k: k)
            return full("meta", 0, 0, handler, *(parts[k] for k in mixed if k < len(parts)))

        order = list(range(6))
        mixed = r.sample(order, 6)
        base = len(start) + len(meta(0)) + (16 if "mdat" in LONG else 8)
        last = box("mdat", behind)
        if r.random() < 0.3 and "mdat" not in LONG:
            last = bytes(4) + last[4:]  # it goes on to the end of the file
        return start + meta(base) + last


def camera(r):
    """What a camera writes, a TIFF file: its name, when it was, and that it was held upside
    down, which a HEIF file must not be turned by."""
    small = r.random() < 0.5
    e = "<" if small else ">"
    name, date = b"OMG Phone 1\0", b"2026:12:24 18:30:00\0"
    head = (b"II*\0" if small else b"MM\0*") + struct.pack(e + "I", 8)
    at = 8 + 2 + 3 * 12 + 4
    out = struct.pack(e + "H", 3) + struct.pack(e + "HHII", 0x0110, 2, len(name), at)
    out += struct.pack(e + "HHIHH", 0x0112, 3, 1, 3, 0) + struct.pack(e + "HHII", 0x0132, 2, len(date), at + len(name))
    before = r.choice([b"", b"Exif\0\0"])
    return struct.pack(">I", len(before)) + before + head + out + bytes(4) + name + date


def profile(r, primaries):
    """As much of an ICC profile as says which colours it is for, in any order."""
    all = r.sample(list(zip([b"rXYZ", b"gXYZ", b"bXYZ", b"wtpt"], primaries)), 4)
    tags = b"".join(k + struct.pack(">II", 180 + 20 * i, 20) for i, (k, _) in enumerate(all))
    body = b"".join(b"XYZ " + struct.pack(">4i", 0, *(round(v * 65536) for v in x)) for _, x in all)
    size = 132 + len(tags) + len(body)
    return struct.pack(">I", size) + bytes(8) + b"mntrRGB XYZ " + bytes(104) + struct.pack(">I", 4) + tags + body


SRGB = [(0.4361, 0.2225, 0.0139), (0.3851, 0.7169, 0.0971), (0.1431, 0.0606, 0.7139), (0.9642, 1, 0.8249)]
BT2020 = [(0.6734, 0.2790, -0.0019), (0.1656, 0.6753, 0.0299), (0.1251, 0.0456, 0.7969), (0.9642, 1, 0.8249)]
P3 = [(0.5151, 0.2412, -0.0011), (0.2920, 0.6922, 0.0419), (0.1571, 0.0666, 0.7841), (0.9642, 1, 0.8249)]


def steps(r, w, h):
    """What is to be done with a picture, each once at most, in any order: [(property, needed)], and its
    size then."""
    out = []
    for what in r.sample(range(3), r.choice([0, 1, 1, 2, 3])):
        if what == 0:
            turn = r.randrange(4)
            out.append((box("irot", bytes([turn])), True))
            if turn & 1:
                w, h = h, w
        elif what == 1:
            out.append((box("imir", bytes([r.randrange(2)])), True))
        elif w > 8 and h > 8:
            nw, nh = r.randrange(w // 2, w + 1), r.randrange(h // 2, h + 1)
            x, y = r.randrange(w - nw + 1), r.randrange(h - nh + 1)
            by = r.choice([1, 1, 3])
            # how far the middle of the frame is from the middle of the picture
            dx, dy = 2 * x + nw - w, 2 * y + nh - h
            out.append((box("clap", struct.pack(">8i", nw * by, by, nh * by, by, dx, 2, dy, 2)), True))
            w, h = nw, nh
    return out, w, h


def film(seed):
    r = random.Random(seed)
    LONG.clear()
    if r.random() < 0.3:
        LONG.update(k for k in ("ftyp", "meta", "mdat", "iloc", "iinf", "infe", "iref", "dimg", "ipco", "ispe", "hvcC", "idat") if r.random() < 0.3)
    f = File(r)
    bits = r.choice([8, 8, 10])
    what = r.choice(["one", "one", "grid", "grid", "grid", "over", "same"])
    colours = []
    if r.random() < 0.7:
        colours = [(box("colr", b"nclx", struct.pack(">HHHB", *r.choice([(1, 13)] * 4 + [(12, 13), (9, 16), (9, 18)]), r.choice([1, 2, 5, 6, 9]), r.choice([0, 128]))), False)]
    elif r.random() < 0.4:
        colours = [(box("colr", r.choice([b"prof", b"rICC"]), profile(r, r.choice([P3, P3, BT2020, SRGB]))), False)]
    w, h = r.randrange(16, 150) // 2 * 2, r.randrange(16, 150) // 2 * 2
    if what == "grid":
        tw, th = (r.choice([64, 80, 128]) for _ in range(2))
        w, h = max(w, 64), max(h, 64)
        w, h = r.randrange(w, w + 200), r.randrange(h, h + 100)
        turned = steps(r, w, h)[0]
        main = f.grid(w, h, tw, th, bits=bits, props=colours + turned)
    elif what == "over":
        parts = []
        for _ in range(r.randrange(1, 4)):
            pw, ph = r.randrange(16, 100) // 2 * 2, r.randrange(16, 100) // 2 * 2
            turned = steps(r, pw, ph)[0]
            parts.append(f.coded(pw, ph, props=colours + turned))
            if r.random() < 0.6:
                a = f.coded(pw, ph, kind="gray", props=[(full("auxC", 0, 0, b"urn:mpeg:hevc:2015:auxid:1\0"), True), *turned])
                f.ties.append(("auxl", a, [parts[-1]]))
        large = r.random() < 0.3
        data = struct.pack(">BB4H", 0, large, *(r.randrange(65536) for _ in range(3)), 65535) + struct.pack(">II" if large else ">HH", w, h)
        data += b"".join(struct.pack(">ii" if large else ">hh", r.randrange(-20, w), r.randrange(-20, h)) for _ in parts)
        main = f.item("iovl", data, [f.size(w, h), *colours])
        f.ties.append(("dimg", main, parts))
    elif what == "same":
        turned, nw, nh = steps(r, w, h)
        one = f.coded(w, h, bits=bits, props=colours + turned)
        main = f.item("iden", b"", [f.size(nw, nh), *steps(r, nw, nh)[0]])
        f.ties.append(("dimg", main, [one]))
    else:
        turned = steps(r, w, h)[0]
        main = f.coded(w, h, bits=bits, props=colours + turned)
    if what in ("one", "grid") and r.random() < 0.4:
        a = f.coded(w + w % 2, h + h % 2, kind="gray", bits=bits, props=[(full("auxC", 0, 0, b"urn:mpeg:hevc:2015:auxid:1\0"), True), *turned])
        f.ties.append(("auxl", a, [main]))
    if r.random() < 0.3:
        s = f.coded(max(16, w // 8 * 2), max(16, h // 8 * 2), props=colours)
        f.ties.append(("thmb", s, [main]))
    if r.random() < 0.3:
        f.ties.append(("cdsc", f.item("Exif", camera(r), []), [main]))
    return f.bytes(main)


if __name__ == "__main__":
    folder, first, many = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    for seed in range(first, first + many):
        with open(f"{folder}/{seed}.heic", "wb") as out:
            out.write(film(seed))
