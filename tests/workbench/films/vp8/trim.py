"""trim.py OUT FILE...: cut off the bytes of each tile that nothing reads"""
import os, struct, subprocess, sys
out = sys.argv[1]
def pictures(b):
    mark = b[-1]
    if mark & 0xE0 == 0xC0:
        many, wide = (mark & 7) + 1, (mark >> 3 & 3) + 1
        at = len(b) - 2 - many * wide
        if at >= 0 and b[at] == mark:
            sizes = [int.from_bytes(b[at + 1 + k * wide : at + 1 + (k + 1) * wide], "little") for k in range(many)]
            res, p = [], 0
            for z in sizes: res.append(b[p : p + z]); p += z
            return res, wide, mark
    return [b], 0, 0
for path in sys.argv[2:]:
    said = subprocess.run(["/tmp/vpx/v9/trim/ivf9", path], capture_output=True, text=True).stdout.split("\n")
    lines = [l.split() for l in said if l[:2] in ("P ", "T ")]
    data = open(path, "rb").read()
    head = data[:32]; at = 32; new = bytearray(head); k = 0; ok = True
    while at + 12 <= len(data):
        size, stamp = struct.unpack_from("<IQ", data, at)
        packet = data[at + 12 : at + 12 + size]; at += 12 + size
        parts, wide, mark = pictures(packet)
        done = []
        for part in parts:
            if not part: done.append(part); continue
            assert lines[k][0] == "P" and int(lines[k][1]) == len(part), (path, lines[k], len(part)); k += 1
            tiles = []
            while k < len(lines) and lines[k][0] == "T": tiles.append(tuple(map(int, lines[k][1:]))); k += 1
            if not tiles: done.append(part); continue
            first = tiles[0][0] - (4 if len(tiles) > 1 else 0)
            res = bytearray(part[:first])
            for i, (start, long, used) in enumerate(tiles):
                keep = min(long, max(1, (used + 7) // 8 + 1))
                if i < len(tiles) - 1: res += struct.pack(">I", keep)
                res += part[start : start + keep]
            if len(parts) == 1 and res[-1] & 0xE0 == 0xC0: res += b"\0"
            done.append(bytes(res))
        if wide:
            p = b"".join(done) + bytes([mark]) + b"".join(len(d).to_bytes(wide, "little") for d in done) + bytes([mark])
        else: p = done[0]
        new += struct.pack("<IQ", len(p), stamp) + p
    open(os.path.join(out, os.path.basename(path)), "wb").write(new)
