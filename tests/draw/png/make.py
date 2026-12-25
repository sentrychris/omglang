#!/usr/bin/env python3
"""Writes PNG pictures of every kind, to compare tools/draw/image.omg with
what the standard says.

    python3 tests/draw/png/make.py FOLDER SEED HOW_MANY [SIZE]
    draw_test FOLDER --pictures FOLDER/list.txt

Kinds of pixels, depths, filters, passes, a colour that is clear, how the
rows are packed and cut into chunks are chosen at random. list.txt says for
each one how large it is and the CRC-32 of its pixels (red, green, blue,
alpha). They are worked out here, as it takes only a few lines: of 16 bits
the first 8 are kept, as Chromium does it. Needs nothing but Python.
"""

import os
import random
import struct
import sys
import zlib

R = random.Random()

DEPTHS = {0: [1, 2, 4, 8, 16], 2: [8, 16], 3: [1, 2, 4, 8], 4: [8, 16], 6: [8, 16]}
CHANNELS = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}
PASSES = [(0, 0, 8, 8), (4, 0, 8, 8), (0, 4, 4, 8), (2, 0, 4, 4), (0, 2, 2, 4), (1, 0, 2, 2), (0, 1, 1, 2)]


def chunk(name, data):
    return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))


def filtered(row, above, bpp):
    """A row with one of the five filters, at random."""
    kind = R.randrange(5)
    out = bytearray([kind])
    for i, v in enumerate(row):
        a = row[i - bpp] if i >= bpp else 0
        b = above[i]
        c = above[i - bpp] if i >= bpp else 0
        p = a + b - c
        near = min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))[2]
        out.append(v - [0, a, b, (a + b) // 2, near][kind] & 255)
    return bytes(out)


def packed(data):
    """In a zlib stream, by one of the ways to pack."""
    way = R.choice([zlib.Z_DEFAULT_STRATEGY, zlib.Z_FIXED, zlib.Z_HUFFMAN_ONLY, zlib.Z_RLE, zlib.Z_FILTERED])
    z = zlib.compressobj(R.randint(0, 9), zlib.DEFLATED, R.randint(9, 15), R.randint(1, 9), way)
    out = b""
    at = 0
    while at < len(data):
        n = R.choice([len(data), R.randint(1, 200)])
        out += z.compress(data[at:at + n])
        if R.random() < 0.3:
            out += z.flush(R.choice([zlib.Z_SYNC_FLUSH, zlib.Z_FULL_FLUSH]))
        at += n
    return out + z.flush()


def png(w, h):
    """The file and its pixels."""
    kind = R.choice(list(DEPTHS))
    depth = R.choice(DEPTHS[kind])
    many = CHANNELS[kind]
    most = (1 << depth) - 1
    colours = [[R.randrange(256) for _ in range(3)] for _ in range(R.randint(1, most + 1))] if kind == 3 else []
    if R.random() < 0.5:
        some = [[R.randint(0, most) for _ in range(many)] for _ in range(R.randint(1, 5))]
    else:
        some = None
    if kind == 3:
        some = [[R.randrange(len(colours))] for _ in range(6)]
    samples = [[(R.choice(some) if some else [R.randint(0, most) for _ in range(many)]) for _ in range(w)] for _ in range(h)]
    clear = None
    if kind == 3 and R.random() < 0.6:
        clear = [R.randrange(256) for _ in range(R.randint(1, len(colours)))]
    elif kind in (0, 2) and R.random() < 0.6:
        clear = R.choice(R.choice(samples))
        if depth == 16 and R.random() < 0.3:          # nearly the same colour is not the same
            samples[0][0] = [clear[0] ^ 1] + clear[1:]

    lace = R.random() < 0.5
    raw = b""
    bits = many * depth
    for x0, y0, dx, dy in PASSES if lace else [(0, 0, 1, 1)]:
        columns = range(x0, w, dx)
        if not columns:
            continue
        above = bytes((len(columns) * bits + 7) // 8)
        for y in range(y0, h, dy):
            n = 0
            for x in columns:
                for v in samples[y][x]:
                    n = n << depth | v
            row = (n << -len(columns) * bits % 8).to_bytes(len(above), "big")
            raw += filtered(row, above, (bits + 7) // 8)
            above = row

    out = [b"\x89PNG\r\n\x1a\n", chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, depth, kind, 0, 0, lace))]
    if R.random() < 0.3:
        out.append(chunk(b"tEXt", b"Comment\0IDAT"))
    if kind == 3:
        out.append(chunk(b"PLTE", b"".join(bytes(c) for c in colours)))
    elif kind in (2, 6) and R.random() < 0.2:
        out.append(chunk(b"PLTE", bytes(range(30))))        # only a hint for screens with few colours
    if clear is not None:
        out.append(chunk(b"tRNS", bytes(clear) if kind == 3 else b"".join(struct.pack(">H", v) for v in clear)))
    data = packed(raw)
    while data:
        n = R.choice([len(data), R.randint(0, 40), 1])
        out.append(chunk(b"IDAT", data[:n]))
        data = data[n:]
    if R.random() < 0.3:
        out.append(chunk(b"tIME", bytes(7)))
    out.append(chunk(b"IEND", b""))

    pixels = bytearray()
    for row in samples:
        for s in row:
            alpha = 255
            if kind == 3:
                pixels += bytes(colours[s[0]])
                alpha = clear[s[0]] if clear and s[0] < len(clear) else 255
            else:
                eight = [v >> 8 if depth == 16 else v * 255 // most for v in s]
                if kind in (4, 6):
                    alpha = eight.pop()
                elif s == clear:
                    alpha = 0
                pixels += bytes(eight * 3 if len(eight) == 1 else eight)
            pixels.append(alpha)
    return b"".join(out), bytes(pixels)


def main():
    folder, seed, many = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    size = int(sys.argv[4]) if len(sys.argv) > 4 else 40
    R.seed(seed)
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "list.txt"), "w", encoding="ascii", newline="\n") as list_file:
        for i in range(many):
            w, h = R.randint(1, size), R.randint(1, size)
            data, pixels = png(w, h)
            name = f"odd-{seed}-{i}.png"
            with open(os.path.join(folder, name), "wb") as f:
                f.write(data)
            print(name, w, h, format(zlib.crc32(pixels), "08x"), file=list_file)


if __name__ == "__main__":
    main()
