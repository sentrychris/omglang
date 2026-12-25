#!/usr/bin/env python3
"""Writes GIF pictures of every kind, to compare tools/draw/image.omg with
what the standard says.

    python3 tests/draw/gif/make.py FOLDER SEED HOW_MANY [SIZE]
    draw_test FOLDER --pictures FOLDER/list.txt

Tables of colours, a clear one, the order of the rows, when the packer
starts afresh and how it cuts its strings are chosen at random. list.txt
says for each one how large it is and the CRC-32 of the pixels of its first
frame (red, green, blue, alpha), which are worked out here. Needs nothing
but Python.
"""

import os
import random
import struct
import sys
import zlib

R = random.Random()


def packed(numbers, least):
    """LZW, with strings that are now and then shorter than they could be."""
    clear = 1 << least
    out, word, n = bytearray(), 0, 0
    size = least + 1
    known, following = {}, clear + 2
    codes = []

    def put(code):
        nonlocal word, n
        word |= code << n
        n += size
        while n >= 8:
            out.append(word & 255)
            word >>= 8
            n -= 8

    if R.random() < 0.9:                # most decoders do without the first one
        put(clear)
    often = R.choice([0, 0, 0.01, 0.1])
    lazy = R.choice([0, 0, 0.1, 0.5])
    late = R.random() < 0.3             # go on with a full table
    i = 0
    before = None                       # the string before, which gets a number with the next letter
    while i < len(numbers):
        s = (numbers[i],)
        while i + len(s) < len(numbers) and s + (numbers[i + len(s)],) in known and R.random() >= lazy:
            s += (numbers[i + len(s)],)
        # the string that is made just now: the one before and its own first letter
        if before is not None and following < 4096:
            new = before + (s[0],)
            if len(s) == len(before) and numbers[i:i + len(new)] == list(new) and new not in known and R.random() < 0.8:
                s = new                 # it can be used at once
        code = s[0] if len(s) == 1 else known.get(s, following)
        put(code)
        codes.append(code)
        if before is not None and following < 4096:
            # two can be the same string when the packer was lazy: either will do
            known.setdefault(before + (s[0],), following)
            following += 1
            if following == 1 << size and size < 12:
                size += 1
        i += len(s)
        before = s
        if R.random() < often or following == 4096 and not late:
            put(clear)
            size = least + 1
            known, following, before = {}, clear + 2, None
    if R.random() < 0.9:
        put(clear + 1)
    if n:
        out.append(word & 255)
    data = bytes([least])
    while out:
        k = R.choice([255, 255, R.randint(1, 255)])
        data += bytes([len(out[:k])]) + out[:k]
        out = out[k:]
    return data + b"\0"


def colours(n):
    return [bytes(R.randrange(256) for _ in range(3)) for _ in range(n)]


def gif(w, h):
    """The file and its pixels."""
    bits = R.randint(1, 8)
    ours = colours(1 << bits)
    shared = R.random() < 0.6
    where = R.random() < 0.3 and w > 2 and h > 2
    left, top, fw, fh = 0, 0, w, h
    if where:
        left, top = R.randrange(w), R.randrange(h)
        fw, fh = R.randint(1, w - left), R.randint(1, h - top)
    woven = R.random() < 0.4
    clear = R.randrange(1 << bits) if R.random() < 0.5 else None
    some = R.sample(range(1 << bits), R.randint(1, min(1 << bits, R.choice([2, 5, 256]))))
    numbers = []
    while len(numbers) < fw * fh:
        numbers += [R.choice(some)] * R.choice([1, 1, 1, 2, 5, 30])
    numbers = numbers[:fw * fh]

    out = [R.choice([b"GIF87a", b"GIF89a"]) if clear is None else b"GIF89a"]
    # A second table that is not used, when the frame brings its own.
    first = ours if shared else colours(1 << R.randint(1, 8)) if R.random() < 0.5 else None
    size = len(first).bit_length() - 2 if first else 0
    out.append(struct.pack("<HHBBB", w, h, (0x80 if first else 0) | R.randrange(8) << 4 | size, R.randrange(256), 0))
    if first:
        out += first
    if out[0] == b"GIF89a":
        if R.random() < 0.3:
            out.append(b"\x21\xfe\x05hello\0")
        if clear is not None or R.random() < 0.3:
            out.append(struct.pack("<BBBBHBB", 0x21, 0xF9, 4, R.randrange(4) << 2 | (clear is not None), R.randrange(50),
                                   clear or 0, 0))
        if R.random() < 0.2:
            out.append(b"\x21\xff\x0bNETSCAPE2.0\x03\x01\0\0\0")
    out.append(struct.pack("<BHHHHB", 0x2C, left, top, fw, fh, (0 if shared else 0x80 | bits - 1) | woven << 6))
    if not shared:
        out += ours
    rows = [numbers[y * fw:y * fw + fw] for y in range(fh)]
    if woven:
        rows = rows[0::8] + rows[4::8] + rows[2::4] + rows[1::2]
    out.append(packed([v for row in rows for v in row], max(2, bits) if R.random() < 0.8 else R.randint(max(2, bits), 8)))
    out.append(b"\x3b")

    pixels = bytearray(w * h * 4)
    for i, v in enumerate(numbers):
        if v != clear:
            at = ((top + i // fw) * w + left + i % fw) * 4
            pixels[at:at + 4] = ours[v] + b"\xff"
    return b"".join(out), bytes(pixels)


def main():
    folder, seed, many = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    size = int(sys.argv[4]) if len(sys.argv) > 4 else 40
    R.seed(seed)
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "list.txt"), "w", encoding="ascii", newline="\n") as list_file:
        for i in range(many):
            w, h = R.randint(1, size), R.randint(1, size)
            data, pixels = gif(w, h)
            name = f"odd-{seed}-{i}.gif"
            with open(os.path.join(folder, name), "wb") as f:
                f.write(data)
            print(name, w, h, format(zlib.crc32(pixels), "08x"), file=list_file)


if __name__ == "__main__":
    main()
