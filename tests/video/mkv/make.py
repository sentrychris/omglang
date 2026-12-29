#!/usr/bin/env python3
"""Writes Matroska files at random that use what the format allows, and beside
each what a reader has to find in it.

    make.py FOLDER FROM TO

writes FOLDER/N.mkv and FOLDER/N.txt for N from FROM to TO. A line of N.txt is a
packet: its track, its time in microseconds, how long it is, whether it is a
key, its bytes and their Adler-32. The packets hold nothing that can be
decoded, only bytes at random. Before them stands a line for each chapter that a
player shows: "chapter", its time and its names.
"""
import random, struct, sys, zlib


def size_of(n, r, unknown=False):
    """A size, sometimes in more bytes than it takes."""
    length = 1
    while n >= (1 << 7 * length) - 1:
        length += 1
    if r.random() < 0.3:
        length = r.randint(length, 8)
    if unknown:
        n = (1 << 7 * length) - 1
    return ((1 << 7 * length) | n).to_bytes(length, "big")


def element(what, content, r, unknown=False):
    head = bytes.fromhex(what)
    return head + size_of(len(content), r, unknown) + content


def uint(n, r):
    b = n.to_bytes(max(1, (n.bit_length() + 7) // 8), "big")
    return b"\0" * min(r.choice([0, 0, 0, 1, 8]), 8 - len(b)) + b


def sint(n):
    size = 1
    while not -(1 << 8 * size - 1) <= n < 1 << 8 * size - 1:
        size += 1
    return n.to_bytes(size, "big", signed=True)


def filler(r):
    return element("ec", bytes(r.randint(0, 40)), r) if r.random() < 0.15 else b""


def lacing(parts, how, r):
    """Several packets in one block, in the way `how`."""
    out = bytes([len(parts) - 1])
    if how == 1:
        for p in parts[:-1]:
            out += b"\xff" * (len(p) // 255) + bytes([len(p) % 255])
    elif how == 3:
        out += size_of(len(parts[0]), r)
        for a, b in zip(parts[:-2], parts[1:-1]):
            d = len(b) - len(a)
            n = 1
            while not -((1 << 7 * n - 1) - 1) <= d <= (1 << 7 * n - 1) - 1:
                n += 1
            out += ((1 << 7 * n) | d + (1 << 7 * n - 1) - 1).to_bytes(n, "big")
    return out + b"".join(parts)


def chapters(r):
    """Chapters of all sorts, as an element, and what a player shows of them."""
    editions = []
    for e in range(r.choice([1, 1, 2, 3])):
        found = []

        def atoms(many, deep, shown):
            out = []
            for i in range(many):
                at = r.choice([0, r.randrange(1 << 20), r.randrange(1 << 34), r.randrange(1 << 43)])
                parts = [element("73c4", uint(r.getrandbits(60), r), r), element("91", uint(at, r), r)]
                if r.random() < 0.5:
                    parts.append(element("92", uint(at + 1000, r), r))
                seen = shown
                if r.random() < 0.2:
                    hide = r.randrange(2)
                    parts.append(element("98", uint(hide, r), r))
                    seen = seen and not hide
                if r.random() < 0.2:
                    on = r.randrange(2)
                    parts.append(element("4598", uint(on, r), r))
                    seen = seen and on
                names = []
                for n in range(r.choice([0, 1, 1, 1, 2, 3])):
                    name = "".join(r.choice("abc ÄÖ森😀") for k in range(r.randrange(1, 12)))
                    language = "eng"
                    show = [element("85", name.encode() + b"\0" * r.choice([0, 0, 3]), r)]
                    if r.random() < 0.7:
                        language = r.choice(["ger", "fre", "und"])
                        show.append(element("437c", language.encode(), r))
                    if r.random() < 0.3:
                        language = r.choice(["de-AT", "fr", "zh-Hant"])
                        show.append(element("437d", language.encode(), r))
                    r.shuffle(show)
                    parts.append(element("80", b"".join(show), r))
                    names.append(f"{language}={name}")
                if seen:
                    found.append((at // 1000, names))
                inside = atoms(r.randrange(1, 4), deep + 1, seen) if deep < 2 and r.random() < 0.2 else []
                # the names stay in their order
                k = r.randrange(len(parts) + 1)
                out.append(element("b6", b"".join(parts[:k] + inside + parts[k:]) + filler(r), r))
            return out

        body = atoms(r.randrange(0, 9), 0, True)
        hidden, usual = r.random() < 0.2, r.random() < 0.3
        body += [element("45bd", uint(int(hidden), r), r)] if hidden or r.random() < 0.3 else []
        body += [element("45db", uint(int(usual), r), r)] if usual or r.random() < 0.3 else []
        editions.append((element("45b9", b"".join(body), r), [] if hidden else found, usual))
    seen = [e for e in editions if e[1]]
    best = next((e[1] for e in seen if e[2]), seen[0][1] if seen else [])
    want, before = [], -1
    for at, names in sorted(best, key=lambda c: c[0]):
        if at != before:
            want.append(" ".join(["chapter", str(at), *names]) + "\n")
        before = at
    return element("1043a770", b"".join(e[0] for e in editions) + filler(r), r), "".join(want)


def make(seed):
    r = random.Random(seed)
    unit = r.choice([1000000, 1000000, 1000000, 100000, 20833])
    tracks = []
    for i in range(r.randint(1, 4)):
        kind = 1 if i == 0 and r.random() < 0.8 else r.choice([2, 2, 17, 1])
        t = {"id": r.choice([i + 1, i + 1, 100 + i, 5000 + i]), "kind": kind, "late": 0, "each": 0, "front": b"", "packed": False}
        if kind == 2 and r.random() < 0.4:
            t["late"] = r.randint(1, 9000000)
        if r.random() < 0.6:
            t["each"] = r.randint(1000000, 50000000)
        if r.random() < 0.3:
            if r.random() < 0.5:
                t["front"] = r.randbytes(r.randint(1, 4))
            else:
                t["packed"] = True
        tracks.append(t)

    entries = b""
    for t in tracks:
        e = [element("d7", uint(t["id"], r), r), element("83", uint(t["kind"], r), r),
             element("86", {1: b"V_VP8", 2: b"A_OPUS", 17: b"S_TEXT/UTF8"}[t["kind"]] + b"\0" * r.choice([0, 3]), r), element("73c5", uint(r.getrandbits(60), r), r)]
        if t["each"]:
            e.append(element("23e383", uint(t["each"], r), r))
        if t["late"]:
            e.append(element("56aa", uint(t["late"], r), r))
        if t["front"] or t["packed"]:
            way = element("4254", uint(0 if t["packed"] else 3, r), r)
            if t["front"]:
                way += element("4255", t["front"], r)
            e.append(element("6d80", element("6240", element("5034", way, r), r), r))
        if t["kind"] == 1:
            e.append(element("e0", element("b0", uint(320, r), r) + element("ba", uint(240, r), r), r))
        r.shuffle(e)
        entries += element("ae", b"".join(e) + filler(r), r)

    info = [element("2ad7b1", uint(unit, r), r)]
    if r.random() < 0.7:
        info.append(element("4489", struct.pack(">d", 1e9 / unit * 7) if r.random() < 0.5 else struct.pack(">f", 1e9 / unit * 7), r))
    r.shuffle(info)

    want = []
    clusters = []
    now = 0
    for c in range(r.randint(1, 12)):
        now += r.randint(0, 20000)
        body = filler(r)
        if r.random() < 0.2:
            body = element("bf", r.randbytes(4), r) + body
        body += element("e7", uint(now, r), r)
        has_key = False
        for k in range(r.randint(0, 12)):
            t = r.choice(tracks)
            after = r.randint(-300 if now > 300 else 0, 32767)
            how = r.choice([0, 0, 0, 1, 2, 3])
            many = 1 if how == 0 else r.randint(1, 9)
            size = r.randint(0, 700)
            parts = [r.randbytes(size if how == 2 else r.choice([0, r.randint(0, 90), r.randint(0, 2000)])) for i in range(many)]
            stored = [zlib.compress(p, r.randint(0, 9)) if t["packed"] else p for p in parts]
            if how == 2 and len(set(map(len, stored))) > 1:
                how = 3
            if many == 1 and how == 3:
                how = 0                 # nobody agrees on what the sizes of one packet are
            key = r.random() < 0.4
            group = r.random() < 0.4
            data = size_of(t["id"], r) + struct.pack(">h", after)
            data += bytes([how << 1 | (128 if key and not group else 0) | r.choice([0, 8])])
            data += lacing(stored, how, r) if how else stored[0]
            long = 0
            skip = 0
            if group:
                g = [element("a1", data, r)]
                if r.random() < 0.6:
                    long = r.randint(1, 3000)
                    g.append(element("9b", uint(long, r), r))
                if not key:
                    g.append(element("fb", sint(-r.randint(1, 500)), r))
                if r.random() < 0.2:
                    skip = r.randint(1000, 90000000)
                    g.append(element("75a2", sint(skip), r))
                r.shuffle(g)
                body += element("a0", b"".join(g) + filler(r), r)
            else:
                body += element("a3", data, r)
            when = (now + after) * unit // 1000 - t["late"] // 1000
            long = long * unit // 1000
            if long and many > 1:
                long //= many
            long = long or t["each"] // 1000
            for i, p in enumerate(parts):
                p = t["front"] + p
                want.append((t["id"], when + i * long, long, int(key), len(p), zlib.adler32(p), skip // 1000 if i == many - 1 else 0))
            if key and t["kind"] == 1:
                has_key = True
            body += filler(r)
        clusters.append((body, now, has_key, r.random() < 0.3))

    # the whole; places are counted from the first element of the segment
    front = filler(r) + element("1549a966", b"".join(info), r) + element("1654ae6b", entries, r) + filler(r)
    # chapters stand in front of the packets, or behind them, and then the front says where
    c = random.Random(f"chapters {seed}")
    marks, shown = chapters(c) if c.random() < 0.8 else (b"", "")
    behind = marks and c.random() < 0.4
    if behind:
        pointer = lambda at: b"\x11\x4d\x9b\x74\x95\x4d\xbb\x92\x53\xab\x84\x10\x43\xa7\x70\x53\xac\x88" + at.to_bytes(8, "big")
        front += pointer(0)
    else:
        front += marks
    data = b""
    cues = b""
    for body, time, key, unknown in clusters:
        if key:
            cues += element("bb", element("b3", uint(time, r), r) + element("b7", element("f7", uint(tracks[0]["id"], r), r) +
                    element("f1", uint(len(front) + len(data), r), r), r), r)
        data += element("1f43b675", body, r, unknown)
    if r.random() < 0.5:
        data += element("1c53bb6b", cues, r) + element("1254c367", b"", r)
    if behind:
        front = front[:-8] + (len(front) + len(data)).to_bytes(8, "big")
        data += marks
    head = element("4286", b"\1", r) + element("4282", r.choice([b"matroska", b"webm"]), r) + element("4287", b"\4", r) + element("4285", b"\2", r)
    whole = element("1a45dfa3", head, r) + element("18538067", front + data, r, r.random() < 0.3)
    return whole, shown + "".join("%d %d %d %d %d %d %d\n" % p for p in want)


def main():
    folder, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    for seed in range(first, last + 1):
        data, want = make(seed)
        open(f"{folder}/{seed}.mkv", "wb").write(data)
        open(f"{folder}/{seed}.txt", "w", encoding="utf-8", newline="\n").write(want)


if __name__ == "__main__":
    main()
