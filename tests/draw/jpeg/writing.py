#!/usr/bin/env python3
"""What libjpeg writes, to compare tools/draw/jpeg_write.omg with it.

    python3 tests/draw/jpeg/writing.py SEED HOW_MANY [SIZE] > FILE
    draw_test FOLDER --written FILE

Each line has the size of a picture, which of the pictures below it is, a
quality, whether the colours are stored smaller, and the CRC-32 of what
libjpeg-turbo writes from the first scan on. What stands before that are
the tables, which programs write in different orders. Needs Pillow.
"""

import io
import random
import sys
import zlib


def picture(w, h, kind):
    """The same as made_up() in draw_test.omg."""
    out = bytearray()
    n = kind
    for y in range(h):
        for x in range(w):
            if kind % 3 == 0:
                out += bytes([(x * 7 + y * 3) & 255, x * y // 5 & 255, (x ^ y) * 5 & 255])
            elif kind % 3 == 1:
                n = (n * 1103515245 + 12345) & 0x7FFFFFFF
                out += bytes([n >> 8 & 255, n >> 15 & 255, n >> 22 & 255])
            else:
                out += bytes([(x // 5 + y // 7 + kind) % 2 * 255, x // 9 * 40 & 255, 255 - y & 255])
    return bytes(out)


def main():
    from PIL import Image

    r = random.Random(int(sys.argv[1]))
    size = int(sys.argv[3]) if len(sys.argv) > 3 else 50
    for _ in range(int(sys.argv[2])):
        w, h, kind = r.randint(1, size), r.randint(1, size), r.randint(0, 99)
        quality, small = r.choice([1, 100, r.randint(1, 100)]), r.randint(0, 1)
        out = io.BytesIO()
        Image.frombytes("RGB", (w, h), picture(w, h, kind)).save(out, "JPEG", quality=quality, subsampling=2 if small else 0)
        data = out.getvalue()
        print(w, h, kind, quality, small, format(zlib.crc32(data[data.index(b"\xff\xda"):]), "08x"))


if __name__ == "__main__":
    main()
