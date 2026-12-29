#!/usr/bin/env python3
"""Write random AVIF files that use all sorts of what the format allows.

    python3 make.py FOLDER SEED HOW_MANY

writes FOLDER/SEED.avif and so on. ../heic/make.py makes the files; what is in them comes
from ffmpeg with libaom, with all ways to keep colours, and 8, 10 or 12 bits.
"""

import os
import random
import struct
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "heic"))
import make as heif  # noqa: E402
from make import box, full  # noqa: E402

KINDS = {"gray": (1, 1, 1), "yuv420p": (0, 1, 1), "yuv422p": (0, 1, 0), "yuv444p": (0, 0, 0)}


def picture(r, w, h, kind, bits):
    """The samples of a picture: soft hills, some lines and dots."""
    mono, ssx, ssy = KINDS[kind]
    a, b, c, d = (r.uniform(0.01, 0.3) for _ in range(4))
    at = [r.randrange(60, 200) for _ in range(3)]
    much = [r.randrange(10, 56) for _ in range(3)]
    dots = {(r.randrange(w), r.randrange(h)) for _ in range(w * h // 40)}
    out = []
    for plane in range(1 if mono else 3):
        sx, sy = (ssx, ssy) if plane else (0, 0)
        for y in range(0, h, 1 << sy):
            for x in range(0, w, 1 << sx):
                v = at[plane] + much[plane] * (((x * a + y * b) % 2 - 1) + ((x * c - y * d) % 2 - 1)) / 2
                if plane == 0 and (x, y) in dots:
                    v = 255 - v
                out.append(max(0, min((1 << bits) - 1, int(v * (1 << bits - 8)))))
    return bytes(out) if bits == 8 else struct.pack(f"<{len(out)}H", *out)


def units(data):
    """The parts of a packet: [kind, bytes]."""
    at, out = 0, []
    while at < len(data):
        begin, first = at, data[at]
        at += 2 if first & 4 else 1
        size, shift = 0, 0
        while True:
            v = data[at]
            at += 1
            size |= (v & 127) << shift
            shift += 7
            if v < 128:
                break
        at += size
        out.append([first >> 3 & 15, data[begin:at]])
    return out


def encoded(r, w, h, kind, bits, step, whole):
    pixel = kind + ("" if bits == 8 else f"{bits}le")
    out = subprocess.run(
        ["ffmpeg", "-v", "error", "-f", "rawvideo", "-pix_fmt", pixel, "-s", f"{w}x{h}", "-color_range", "pc" if whole else "tv", "-i", "-"]
        + ["-frames:v", "1", "-c:v", "libaom-av1", "-still-picture", "1", "-cpu-used", "8", "-crf", str(step), "-b:v", "0", "-threads", "1"]
        + ["-color_range", "pc" if whole else "tv", "-f", "obu", "-"],
        input=picture(r, w, h, kind, bits), stdout=subprocess.PIPE, check=True,
    ).stdout  # fmt: skip
    return [u for u in units(out) if u[0] != 2]


def config(first, kind, bits, with_head):
    mono, ssx, ssy = KINDS[kind]
    body = first[2:]
    b = bytes([0x81, body[0] >> 5 << 5 | 31, (bits > 8) << 6 | (bits == 12) << 5 | mono << 4 | ssx << 3 | ssy << 2, 0])
    return box("av1C", b, first if with_head else b"")


class File(heif.File):
    kind, bits, whole = "yuv420p", 8, True

    def coded(self, w, h, kind="yuv420p", bits=None, step=None, props=(), same=None):
        r = self.r
        kind = "gray" if kind == "gray" else self.kind
        settings = same or (r.choice([1, 20, 40, 60]), r.random() < 0.8)
        parts = encoded(r, w, h, kind, self.bits, settings[0], self.whole)
        first = [u for k, u in parts if k == 1][0]
        self.last = settings
        data = b"".join(u for k, u in parts)
        return self.item("av01", data, [(config(first, kind, self.bits, settings[1]), True), self.size(w, h), *props])

    def bytes(self, main):
        out = super().bytes(main)
        at = out.index(b"ftyp")
        end = out.index(b"meta", at)
        return out[:at] + out[at:end].replace(b"heic", b"avif") + out[end:]


def film(seed):
    r = random.Random(seed)
    heif.LONG.clear()
    if r.random() < 0.3:
        heif.LONG.update(k for k in ("ftyp", "meta", "mdat", "iloc", "iinf", "infe", "iref", "dimg", "ipco", "ispe", "av1C", "idat") if r.random() < 0.3)
    f = File(r)
    f.bits = r.choice([8, 8, 8, 10, 12])
    f.kind = r.choice(["yuv420p", "yuv420p", "yuv422p", "yuv444p", "yuv444p", "gray"])
    f.whole = r.random() < 0.6
    what = r.choice(["one", "one", "grid", "grid", "over", "same"])
    colours = []
    if r.random() < 0.8:
        numbers = [1, 2, 5, 6, 9] + ([0, 8] if f.kind == "yuv444p" else [])
        curve = r.choice([(1, 13)] * 6 + [(12, 13), (9, 16), (9, 18)])
        colours = [(box("colr", b"nclx", struct.pack(">HHHB", *curve, r.choice(numbers), 128 if f.whole else 0)), False)]
    elif r.random() < 0.4:
        colours = [(box("colr", r.choice([b"prof", b"rICC"]), heif.profile(r, r.choice([heif.P3, heif.P3, heif.BT2020, heif.SRGB]))), False)]
    alpha = full("auxC", 0, 0, b"urn:mpeg:mpegB:cicp:systems:auxiliary:alpha\0")
    w, h = r.randrange(1, 150), r.randrange(1, 150)

    def clear(of, make, turned):
        """How much of a picture is to be seen, in another one."""
        f.ties.append(("auxl", make([(alpha, True), *turned]), [of]))
        if r.random() < 0.3:
            f.ties.append(("prem", of, [f.ties[-1][1]]))

    if what == "grid":
        cols, rows, tw, th = r.randrange(1, 4), r.randrange(1, 4), r.choice([64, 80, 128]), r.choice([64, 80, 128])
        even = 1 if f.kind == "yuv444p" else 2
        w, h = (r.randrange((n - 1) * t + 2, n * t + 1) // even * even for n, t in ((cols, tw), (rows, th)))
        turned = heif.steps(r, w, h)[0]
        main = f.grid(w, h, tw, th, props=colours + turned)
        how = r.random()
        if how < 0.3:
            clear(main, lambda props: f.grid(w, h, tw, th, kind="gray", props=props), turned)
        elif how < 0.5:  # each tile has its own
            for t in f.ties[0][2]:
                f.ties.append(("auxl", f.coded(tw, th, kind="gray", props=[(alpha, True)]), [t]))
    elif what == "over":
        parts = []
        for _ in range(r.randrange(1, 4)):
            pw, ph = r.randrange(16, 100), r.randrange(16, 100)
            turned = heif.steps(r, pw, ph)[0]
            parts.append(f.coded(pw, ph, props=colours + turned))
            if r.random() < 0.6:
                clear(parts[-1], lambda props: f.coded(pw, ph, kind="gray", props=props), turned)
        data = struct.pack(">BB4H", 0, 0, *(r.randrange(65536) for _ in range(3)), 65535) + struct.pack(">HH", w, h)
        data += b"".join(struct.pack(">hh", r.randrange(-20, w), r.randrange(-20, h)) for _ in parts)
        main = f.item("iovl", data, [f.size(w, h), *colours])
        f.ties.append(("dimg", main, parts))
    elif what == "same":
        turned, nw, nh = heif.steps(r, w, h)
        one = f.coded(w, h, props=colours + turned)
        main = f.item("iden", b"", [f.size(nw, nh), *heif.steps(r, nw, nh)[0]])
        f.ties.append(("dimg", main, [one]))
    else:
        turned = heif.steps(r, w, h)[0]
        main = f.coded(w, h, props=colours + turned)
        if r.random() < 0.4:
            clear(main, lambda props: f.coded(w, h, kind="gray", props=props), turned)
    if r.random() < 0.3:
        s = f.coded(max(16, w // 4), max(16, h // 4), props=colours)
        f.ties.append(("thmb", s, [main]))
    if r.random() < 0.3:
        f.ties.append(("cdsc", f.item("Exif", heif.camera(r), []), [main]))
    return f.bytes(main)


if __name__ == "__main__":
    folder, first, many = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    for seed in range(first, first + many):
        with open(f"{folder}/{seed}.avif", "wb") as out:
            out.write(film(seed))
