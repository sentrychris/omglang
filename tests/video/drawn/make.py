#!/usr/bin/env python3
"""Writes Matroska files with subtitles that are pictures, made at random, and beside
each what a reader has to find in it.

    make.py FOLDER FROM TO

writes FOLDER/N.mkv and FOLDER/N.txt for N from FROM to TO. Track 1 is a video that nobody
can decode, track 2 has subtitles as Blu-ray has them (PGS), track 3 as DVD (VobSub).
A line of N.txt is a cue: its track, when it begins and ends in microseconds (-1: with the
film), the size of the screen, and for each picture its place, its size and the Adler-32 of
its pixels: blue, green, red and how much each covers, two bytes each, the colours as if
they lay on black. Tracks 2 and 3 are also written as N.sup, and as N.idx with N.sub, where
a second language has the same pictures half a second later. What is in those are "tracks" 4
and 5.
"""
import os
import random
import struct
import sys
import zlib

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mkv"))
from make import element, uint, size_of  # noqa: E402

FAR = -1
# What ffmpeg does in another way, to be switched off for comparing with it: only a part
# of a picture is shown; colours that were not named since 0x80 have those from before, and
# a DVD without any has others; a DVD picture that comes a little later, or has no end; a
# next file on a disc begins with nothing.
CUT = 0.2
UNNAMED = True
LATE = True


def shape(r, w, h, colours):
    """A picture with long rows of one colour and single dots, as numbers of colours."""
    rows = []
    row = [0] * w
    for y in range(h):
        if r.random() < 0.6:
            row = []
            while len(row) < w:
                row += [r.choice(colours)] * r.choice([1, 1, 2, 3, 5, 14, 16, 63, 64, 70, 255, 256, 400])
            row = row[:w]
        rows.append(row)
    return rows


def runs(row):
    out = []
    for v in row:
        if out and out[-1][0] == v:
            out[-1][1] += 1
        else:
            out.append([v, 1])
    return out


def packed(rgb, a):
    r, g, b = rgb
    return b"".join(struct.pack("<H", (c * a + 127) // 255) for c in (b, g, r)) + struct.pack("<H", a)


def fit(v):
    return 0 if v < 0 else 255 if v > 255 else int(v + 0.5)


# --- Blu-ray ---


def bluray_picture(r, rows):
    out = b""
    for row in rows:
        for v, n in runs(row):
            while n:
                k = min(n, 16383)
                if v and k < 4 and r.random() < 0.8:
                    out += bytes([v]) * k
                elif k < 64 and r.random() < 0.9:
                    out += bytes([0, k]) if v == 0 else bytes([0, 0x80 | k, v])
                else:
                    out += bytes([0, 0x40 | k >> 8, k & 255]) if v == 0 else bytes([0, 0xC0 | k >> 8, k & 255, v])
                n -= k
        out += b"\0\0"
    return out


def segment(kind, content):
    return bytes([kind]) + struct.pack(">H", len(content)) + content


def bluray(r):
    """[(when, packet)], and the cues in them."""
    w, h = r.choice([(1920, 1080), (1280, 720), (720, 576), (720, 480)])
    kr, kb = (0.2126, 0.0722) if h > 576 else (0.299, 0.114)
    kg = 1.0 - kr - kb
    packets, cues = [], []
    now = r.randrange(0, 900) * 1000
    pictures, palettes = {}, {}
    number = 0
    for n in range(r.randrange(2, 9)):
        now += r.randrange(1, 3000) * 1000
        # after 0x80 nothing from before is used, and 0x40 is a place to begin in the middle
        begin = n == 0 or r.random() < 0.4
        if begin:
            pictures, palettes = {}, {}
        # 0xC0: the next file on the disc goes on with what is there
        state = r.choice([0x80, 0x80, 0x40]) if begin else r.choice([0, 0, 0, 0xC0]) if LATE else 0
        number += 1
        parts = []
        places = []
        fade = not begin and pictures and r.random() < 0.3
        nothing = not begin and r.random() < 0.3
        if not nothing:
            for p in range(1 if fade else r.choice([1, 1, 2])):
                which = r.randrange(0, 3)
                if which not in palettes or fade or r.random() < 0.5:
                    entries = {}
                    for i in r.sample(range(256), r.choice([3, 5, 40, 256]) if UNNAMED or which in palettes else 256):
                        entries[i] = (r.randrange(16, 236), r.randrange(16, 241), r.randrange(16, 241), r.choice([0, 60, 128, 255, 255, 255]))
                    # what is not named again stays as it was
                    palettes[which] = {**palettes.get(which, {}), **entries}
                    parts.append(segment(0x14, bytes([which, 0]) + b"".join(bytes([i, *e]) for i, e in entries.items())))
            if not fade:
                for o in r.sample(range(5), r.choice([1, 1, 2])):
                    if o not in pictures or r.random() < 0.6:
                        pw, ph = r.randrange(8, r.choice([20, 60, 500])), r.randrange(1, 40)
                        rows = shape(r, pw, ph, [0, 0, *r.sample(range(256), 4)])
                        pictures[o] = rows
                        data = struct.pack(">HH", pw, ph) + bluray_picture(r, rows)
                        data = (len(data)).to_bytes(3, "big") + data
                        cuts = sorted(r.sample(range(8, len(data)), min(r.choice([0, 0, 1, 2]), len(data) - 8)))
                        pieces = [data[a:b] for a, b in zip([0, *cuts], [*cuts, len(data)])]
                        for i, piece in enumerate(pieces):
                            parts.append(segment(0x15, struct.pack(">HB", o, 0) + bytes([(0x80 if i == 0 else 0) | (0x40 if i == len(pieces) - 1 else 0)]) + piece))
            for o in r.sample(sorted(pictures), min(len(pictures), r.choice([1, 1, 2]))):
                pw, ph = len(pictures[o][0]), len(pictures[o])
                part = None
                if r.random() < CUT:
                    pw2, ph2 = r.randrange(1, pw + 1), r.randrange(1, ph + 1)
                    part = (r.randrange(0, pw - pw2 + 1), r.randrange(0, ph - ph2 + 1), pw2, ph2)
                places.append((o, r.randrange(0, w - pw), r.randrange(0, h - ph), part))
        which = r.choice(sorted(palettes))
        head = struct.pack(">HHBHBBBB", w, h, 0x10, number, state, 0x80 if fade else 0, which, len(places))
        for o, x, y, part in places:
            head += struct.pack(">HBBHH", o, 0, 0x80 if part else r.choice([0, 0x40]), x, y)
            if part:
                head += struct.pack(">HHHH", *part)
        windows = segment(0x17, bytes([1, 0]) + struct.pack(">HHHH", 0, 0, w, h))
        packets.append((now, segment(0x16, head) + windows + b"".join(parts) + segment(0x80, b"")))
        if cues and cues[-1][2] == FAR:
            cues[-1][2] = now
        if places:
            table = {}
            for i, (y, v, u, a) in palettes[which].items():
                y, u, v = (y - 16) * 255.0 / 219.0, (u - 128) * 255.0 / 224.0, (v - 128) * 255.0 / 224.0
                table[i] = packed((fit(y + 2.0 * (1.0 - kr) * v), fit(y - 2.0 * kb * (1.0 - kb) / kg * u - 2.0 * kr * (1.0 - kr) / kg * v), fit(y + 2.0 * (1.0 - kb) * u)), a)
            shown = []
            for o, x, y, part in places:
                x0, y0, pw, ph = part or (0, 0, len(pictures[o][0]), len(pictures[o]))
                data = b"".join(table.get(v, bytes(8)) for row in pictures[o][y0:y0 + ph] for v in row[x0:x0 + pw])
                shown.append((x, y, pw, ph, zlib.adler32(data)))
            cues.append([2, now, FAR, w, h, shown])
    return packets, cues


# --- DVD ---


def dvd_field(r, rows):
    bits = []

    def put(v, digits):
        for i in range(digits - 1, -1, -1):
            bits.append(v >> 4 * i & 15)

    for row in rows:
        all_ = runs(row)
        for i, (v, n) in enumerate(all_):
            if i == len(all_) - 1 and r.random() < 0.7:
                put(v, 4)
                continue
            while n:
                k = min(n, 255)
                c = k << 2 | v
                put(c, 1 if k < 4 else 2 if k < 16 else 3 if k < 64 else 4)
                n -= k
        if len(bits) & 1:
            bits.append(0)
    return bytes(a << 4 | b for a, b in zip(bits[::2], bits[1::2]))


def dvd(r):
    w, h = r.choice([(720, 576), (720, 480), (720, 480), (1280, 720)])
    colours = [r.getrandbits(24) for i in range(16)]
    config = "# VobSub\n"
    if (w, h) != (720, 576) or r.random() < 0.5:
        config += f"size: {w}x{h}\n"
    if r.random() < 0.8 or not UNNAMED:
        config += "palette: " + r.choice([", ", ","]).join(format(c, r.choice(["06x", "06X"])) for c in colours) + "\n"
    else:
        colours = [0x000000, 0xFFFFFF, 0x808080, 0xC0C0C0] * 4
    packets, seen = [], []
    now = r.randrange(0, 900) * 1000
    for n in range(r.randrange(2, 7)):
        now += r.randrange(700, 3000) * 1000
        pw, ph = r.randrange(8, r.choice([20, 60, 500])), r.randrange(2, 40)
        rows = shape(r, pw, ph, [0, 1, 2, 3])
        x, y = r.randrange(0, w - pw), r.randrange(0, h - ph)
        a, b = dvd_field(r, rows[::2]), dvd_field(r, rows[1::2])
        four = [r.randrange(16) for i in range(4)]
        covers = [r.choice([0, 0, 7]), *(r.choice([15, 15, 8, 1]) for i in range(3))]
        start = r.choice([0, 0, 0, 10, 50]) if LATE else 0
        stop = r.choice([0, 20, 100, 200]) if LATE else 60
        stop = stop and start + stop
        first = 4 + len(a) + len(b)
        x2, y2 = x + pw - 1, y + ph - 1
        orders = [
            bytes([3, four[3] << 4 | four[2], four[1] << 4 | four[0]]), bytes([4, covers[3] << 4 | covers[2], covers[1] << 4 | covers[0]]),
            bytes([5, x >> 4, (x & 15) << 4 | x2 >> 8, x2 & 255, y >> 4, (y & 15) << 4 | y2 >> 8, y2 & 255]), b"\6" + struct.pack(">HH", 4, 4 + len(a))]
        r.shuffle(orders)
        one = struct.pack(">H", start) + b"%s" + r.choice([b"\1", b"\1", b"\0"]) + b"".join(orders) + b"\xff"
        parts = [one]
        if stop and LATE and r.random() < 0.3:
            # it fades away: covers less and less, at last nothing
            parts.append(struct.pack(">H", stop - 1) + b"%s\4\0\0\xff")
        if stop:
            parts.append(struct.pack(">H", stop) + b"%s\2\xff")
        control = b""
        for i, part in enumerate(parts):
            here = first + len(control)
            control += part.replace(b"%s", struct.pack(">H", here + len(part) if i < len(parts) - 1 else here), 1)
        whole = struct.pack(">HH", first + len(control), first) + a + b + control
        # how long, as Matroska may say it
        long = r.randrange(200, 3000) if LATE and r.random() < 0.5 else 0
        packets.append((now, whole, long))
        table = [packed((c >> 16, c >> 8 & 255, c & 255), 17 * v) for c, v in zip([colours[i] for i in four], covers)]
        data = b"".join(table[v] for row in rows for v in row)
        ticks = [v * 1024 * 100 // 9 for v in (start, stop)]
        seen.append((now, *ticks, long * 1000, [w, h, [(x, y, pw, ph, zlib.adler32(data))]]))
    return config, packets, seen


def dvd_cues(seen, track, shift, longs):
    """What is shown when. Only Matroska says how long, if the picture itself does not."""
    cues = []
    for at, start, stop, long, what in seen:
        begins = at + shift + start
        if cues and (cues[-1][2] == FAR or cues[-1][2] > begins):
            cues[-1][2] = begins
        end = at + shift + stop if stop else at + long if long and longs else FAR
        if end == FAR or end > begins:
            cues.append([track, begins, end, *what])
    return cues


def clock(ms):
    return "-" * (ms < 0) + f"{abs(ms) // 3600000:02}:{abs(ms) // 60000 % 60:02}:{abs(ms) // 1000 % 60:02}:{abs(ms) % 1000:03}"


def as_program(r, packets, stream, out):
    """The same as VobSub keeps them: packets of a DVD, and a text that says where."""
    lines, delay = "", 0
    for at, data, long in packets:
        if r.random() < 0.2:
            more = r.randrange(-90000, 90000)
            if at // 1000 >= delay + more:
                delay += more
                lines += f"delay: {clock(more)}\n"
        lines += f"timestamp: {clock(at // 1000 - delay)}, filepos: {format(len(out), r.choice(['09x', '09X']))}\n"
        while data:
            room = 2048 - 14 - 10
            part, data = data[:room], data[room:]
            pts = b"\x80\x80\x05\x21\0\x01\0\x01" if r.random() < 0.5 else b"\x80\0\0"
            if len(part) + len(pts) > room:
                part, data = part[:room - 8], part[room - 8:] + data
            pes = pts + bytes([0x20 | stream]) + part
            pack = r.choice([b"\0\0\x01\xba\x44\0\x04\0\x04\x01\x01\x89\xc3\xf8", b"\0\0\x01\xba\x44\0\x04\0\x04\x01\x01\x89\xc3\xfb\xff\xff\xff", b"\0\0\x01\xba\x21\0\x01\0\x01\x80\x01\x01"]) + b"\0\0\x01\xbd" + struct.pack(">H", len(pes)) + pes
            left = 2048 - len(pack)
            if left >= 6:
                pack += b"\0\0\x01\xbe" + struct.pack(">H", left - 6) + b"\xff" * (left - 6)
            out += pack
    return out, lines


# --- a film ---


def make(seed):
    r = random.Random(seed)
    one, seen = bluray(r)
    config, two, seen2 = dvd(r)
    cues = seen + dvd_cues(seen2, 3, 0, True) + dvd_cues(seen2, 4, 0, False) + dvd_cues(seen2, 5, 500000, False)
    tracks = b""
    for id_, kind, codec, private in [(1, 1, b"V_NOTHING", b""), (2, 17, b"S_HDMV/PGS", b""), (3, 17, b"S_VOBSUB", config.encode())]:
        e = element("d7", uint(id_, r), r) + element("83", uint(kind, r), r) + element("86", codec, r)
        e += element("22b59c", b"ger" if id_ == 3 else b"eng", r)
        if private:
            e += element("63a2", private, r)
        if kind == 1:
            e += element("e0", element("b0", uint(320, r), r) + element("ba", uint(240, r), r), r)
        tracks += element("ae", e, r)
    data = b""
    for at, id_, p, long in sorted([(at, 2, p, 0) for at, p in one] + [(at, 3, p, long) for at, p, long in two] + [(k * 1000000, 1, b"none", 0) for k in range(20)]):
        if long:
            block = element("a0", element("a1", size_of(id_, r) + b"\0\0\0" + p, r) + element("9b", uint(long, r), r), r)
        else:
            block = element("a3", size_of(id_, r) + b"\0\0\x80" + p, r)
        data += element("1f43b675", element("e7", uint(at // 1000, r), r) + block, r)
    head = element("1a45dfa3", element("4282", b"matroska", r), r)
    film = head + element("18538067", element("1549a966", element("2ad7b1", uint(1000000, r), r), r) + element("1654ae6b", tracks, r) + data, r)
    text = "".join(" ".join(str(v) for v in [t, a, b, w, h, *(v for p in shown for v in p)]) + "\n" for t, a, b, w, h, shown in cues)
    sup = b""
    for at, p in one:
        while p:
            n = 3 + (p[1] << 8 | p[2])
            sup += b"PG" + struct.pack(">II", at * 9 // 100, 0) + p[:n]
            p = p[n:]
    # these files do not say how long
    a, b = r.sample(range(32), 2)
    sub, lines = as_program(r, two, a, b"")
    sub, lines2 = as_program(r, [(at + 500000, p, 0) for at, p, long in two], b, sub)
    return film, text, sup, config + f"id: de, index: {a}\n" + lines + f"\nid: fr, index: {b}\n" + lines2, sub


def main():
    folder, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    for seed in range(first, last + 1):
        film, text, sup, idx, sub = make(seed)
        for end, b in [("mkv", film), ("txt", text.encode()), ("sup", sup), ("idx", idx.encode()), ("sub", sub)]:
            with open(f"{folder}/{seed}.{end}", "wb") as f:
                f.write(b)


if __name__ == "__main__":
    main()
