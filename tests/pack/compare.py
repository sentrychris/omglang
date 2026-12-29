"""Compares std/deflate, std/zlib, std/gzip and std/zstd with zlib and with libzstd.

    python3 -I compare.py PROGRAM FOLDER SEED COUNT

PROGRAM is pack.omg, built; its first lines say how it is asked. COUNT jobs of each kind are made up
from SEED. Prints "fine: ..." for each kind, or the first job that went wrong, which is kept in FOLDER.
"""

import ctypes
import os
import random
import shutil
import struct
import subprocess
import sys
import zlib

PROGRAM, FOLDER, SEED, COUNT = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
R = random.Random(SEED)
ANY = 0xFFFFFFFF
PACK, UNPACK, PACKER, UNPACKER, SINGLE, SEND, RECEIVE = range(7)
ZSTD = 3
WBITS = [-15, 15, 31]                 # what zlib calls the three modules

HERE = os.path.dirname(os.path.abspath(__file__))
TEXTS = [open(os.path.join(HERE, *name), "rb").read() for name in (
    ("..", "..", "src", "compiler.omg"), ("..", "..", "CHANGELOG.md"), ("..", "..", "bin", "omg"),
    ("..", "conformance", "stdlib_time.expected"))]


def made_up(n):
    """n bytes of some kind."""
    kind = R.randrange(10)
    if kind == 0:
        return R.randbytes(n)
    if kind == 1:
        return bytes([R.randrange(256)]) * n
    if kind == 2:
        few = R.randrange(1, 9)
        return bytes(R.randrange(few) for _ in range(min(n, 9000)))
    if kind == 3:
        words = [R.randbytes(R.randrange(1, 20)) for _ in range(R.randrange(1, 30))]
        out = b""
        while len(out) < n:
            out += R.choice(words)
        return out[:n]
    if kind == 4:
        part = R.randbytes(R.randrange(1, 40))
        return (part * (n // len(part) + 1))[:n]
    if kind == 5:
        return bytes(int(R.expovariate(0.1)) & 255 for _ in range(min(n, 30000)))
    if kind == 6:                      # copies from far back
        first = out = R.randbytes(min(n, R.randrange(1, 40000)))
        while len(out) < n:
            at = R.randrange(len(first))
            out += first[at:at + R.randrange(3, 600)] + R.randbytes(R.randrange(3))
        return out[:n]
    text = R.choice(TEXTS)
    at = R.randrange(max(1, len(text) - n))
    return text[at:at + n]


def some_size():
    return R.randrange(R.choice((300, 300, 300, 6000, 6000, 6000, 70000, 400000)))


def damaged(b):
    """b cut short, or with some bits that are wrong."""
    if R.random() < 0.4:
        b = b[:R.choice((20, 100, 1000))]
    if R.random() < 0.25 or not b:
        return b[:R.randrange(len(b) + 1)]
    out = bytearray(b)
    for _ in range(R.choice((1, 1, 1, 2, 8))):
        out[R.randrange(min(len(out), R.choice((12, 60, 200, 1 << 30))))] ^= 1 << R.randrange(8)
    return bytes(out)


def ask(jobs):
    """The answers to (what, module, level, most, data): [(right, bytes, numbers)]."""
    asked, said = os.path.join(FOLDER, "jobs"), os.path.join(FOLDER, "answers")
    with open(asked, "wb") as f:
        for what, module, level, most, data in jobs:
            f.write(struct.pack("<BBBIII", what, module, level, most, R.getrandbits(31), len(data)) + data)
    subprocess.run([PROGRAM, asked, said], check=True)
    b, at, out = open(said, "rb").read(), 0, []
    while at < len(b):
        right, n = struct.unpack_from("<BI", b, at)
        text = b[at + 5:at + 5 + n]
        at += 5 + n
        many, = struct.unpack_from("<I", b, at)
        out.append((right == 1, text, struct.unpack_from("<%dI" % many, b, at + 4)))
        at += 4 + 4 * many
    if len(out) != len(jobs):
        raise SystemExit("%d answers to %d questions" % (len(out), len(jobs)))
    return out


def wrong(why, job, answer):
    with open(os.path.join(FOLDER, "wrong"), "wb") as f:
        f.write(job[4])
    raise SystemExit("WRONG: %s: %s, %d bytes: %r" % (why, job[:4], len(job[4]), answer[1][:80]))


# --- zlib ---------------------------------------------------------------------------------------

def zlib_pack(module, data):
    z = zlib.compressobj(R.randrange(10), zlib.DEFLATED, WBITS[module], R.choice((1, 8, 9)), R.choice((0, 0, 0, 1, 2, 3, 4)))
    out, at = b"", 0
    while at < len(data) and at < 300000:
        n = R.choice((1, 50, 3000, 100000))
        out += z.compress(data[at:at + n])
        at += n
        if R.random() < 0.2:
            out += z.flush(R.choice((zlib.Z_SYNC_FLUSH, zlib.Z_FULL_FLUSH, zlib.Z_PARTIAL_FLUSH, zlib.Z_BLOCK)))
    return out + z.compress(data[at:]) + z.flush()


def zlib_unpack(module, b, whole=True):
    """(is it right, the bytes). With several gzip files and zeros behind them, as gzip has it."""
    out = b""
    try:
        while True:
            z = zlib.decompressobj(WBITS[module])
            out += z.decompress(b)
            if not whole:
                return True, out
            if not z.eof:
                return False, b""
            b = z.unused_data
            if module == 2:
                b = b.lstrip(b"\0")
                if b[:3] == b"\x1f\x8b\x08":
                    continue
            return b == b"", out
    except zlib.error:
        return False, b""


# --- libzstd --------------------------------------------------------------------------------------

class Buffer(ctypes.Structure):
    _fields_ = [("at", ctypes.c_void_p), ("size", ctypes.c_size_t), ("pos", ctypes.c_size_t)]


class Zstd:
    def __init__(self):
        lib = self.lib = ctypes.CDLL("libzstd.so.1")
        size, pointer, buffer = ctypes.c_size_t, ctypes.c_void_p, ctypes.POINTER(Buffer)
        for name, result, arguments in (
                ("createCCtx", pointer, []), ("createDCtx", pointer, []), ("isError", ctypes.c_uint, [size]),
                ("CCtx_setParameter", size, [pointer, ctypes.c_int, ctypes.c_int]), ("CCtx_reset", size, [pointer, ctypes.c_int]),
                ("CCtx_setPledgedSrcSize", size, [pointer, ctypes.c_ulonglong]), ("DCtx_reset", size, [pointer, ctypes.c_int]),
                ("compressStream2", size, [pointer, buffer, buffer, ctypes.c_int]), ("decompressStream", size, [pointer, buffer, buffer])):
            call = getattr(lib, "ZSTD_" + name)
            call.restype, call.argtypes = result, arguments
            setattr(self, name, call)
        self.packer, self.unpacker = self.createCCtx(), self.createDCtx()
        self.room = ctypes.create_string_buffer(1 << 24)

    def pack(self, data):
        self.CCtx_reset(self.packer, 3)
        level = R.choice((-5, -1, 1, 2, 3, 3, 3, 4, 5, 6, 7, 8, 9, 12, 15, 17, 19, 20))
        if len(data) > 100000:
            level = min(level, 5)
        settings = {100: level, 200: R.randrange(2), 201: R.randrange(2)}
        if R.random() < 0.5:
            settings[101] = R.randrange(10, 24)         # how far back
        if R.random() < 0.3:
            settings[107] = R.randrange(1, 10)          # how it looks
        if R.random() < 0.2:
            settings[105] = R.randrange(3, 8)           # the shortest copy
        for name, value in settings.items():
            self.CCtx_setParameter(self.packer, name, value)
        if R.random() < 0.6:
            self.CCtx_setPledgedSrcSize(self.packer, len(data))
        out, at = b"", 0
        while at < len(data) and at < 300000 and R.random() < 0.95:
            n = R.choice((1, 50, 3000, 100000))
            out += self.step(data[at:at + n], 1 if R.random() < 0.2 else 0)
            at += n
        return out + self.step(data[at:], 2)

    def step(self, data, how):
        source = ctypes.create_string_buffer(data, len(data) + 1)
        given = Buffer(ctypes.addressof(source), len(data), 0)
        taken = Buffer(ctypes.addressof(self.room), len(self.room), 0)
        while True:
            left = self.compressStream2(self.packer, ctypes.byref(taken), ctypes.byref(given), how)
            if self.isError(left):
                raise SystemExit("libzstd does not pack this")
            if given.pos == given.size and (left == 0 or how == 0):
                return ctypes.string_at(self.room, taken.pos)

    def unpack(self, b):
        """(is it right and whole, the bytes so far, is it only too short)"""
        self.DCtx_reset(self.unpacker, 1)
        source = ctypes.create_string_buffer(b, len(b) + 1)
        given = Buffer(ctypes.addressof(source), len(b), 0)
        taken = Buffer(ctypes.addressof(self.room), len(self.room), 0)
        while True:
            before = taken.pos, given.pos
            left = self.decompressStream(self.unpacker, ctypes.byref(taken), ctypes.byref(given))
            if self.isError(left):
                return False, b"", False
            if (given.pos == len(b) and left == 0) or (taken.pos, given.pos) == before:
                return left == 0 and len(b) > 0, ctypes.string_at(self.room, taken.pos), left != 0


def note():
    """What is for other programs."""
    n = R.choice((0, 1, 5, 300, 5000))
    return struct.pack("<II", 0x184D2A50 + R.randrange(16), n) + R.randbytes(n)


# --- all of it ------------------------------------------------------------------------------------

def both_ways(name, modules, pack, unpack, levels):
    """`unpack` gives (is it right, the bytes, may it be too short)."""
    asked = harmed = still = stricter = 0
    while asked < COUNT:
        jobs, wanted = [], []

        def job(what, module, level, most, data, *want):
            jobs.append((what, module, level, most, data))
            wanted.append(want)

        for _ in range(40):
            module = R.choice(modules)
            data = made_up(some_size())
            level = R.choice(levels)
            if level > 9 and len(data) > 50000:
                level = 3
            job(PACK, module, level, ANY, data, "packed", data)
            job(PACKER, module, level, ANY, data, "packed", data)
            b = pack(module, data)
            if module > 1 and R.random() < 0.3:
                more = made_up(R.randrange(3000))
                b += (bytes(R.randrange(3)) if module == 2 else note() * R.randrange(2)) + pack(module, more)
                data += more
                if module == ZSTD:
                    b = note() * R.randrange(2) + b + note() * R.randrange(2)
            job(UNPACK, module, 0, len(data), b, "right", data)
            job(UNPACKER, module, 0, R.choice((len(data), ANY)), b, "right", data)
            if len(b) < 3000:
                job(SINGLE, module, 0, len(data), b, "right", data)
            if data:
                job(UNPACK, module, 0, len(data) - 1, b, "too much", data)
                job(UNPACKER, module, 0, len(data) - 1, b, "too much", data)
            for _ in range(4):
                bad = damaged(b)
                want = unpack(module, bad)
                job(UNPACK, module, 0, ANY, bad, "damaged", want)
                job(SINGLE if len(bad) < 1500 else UNPACKER, module, 0, ANY, bad, "damaged", want)
        for one, (kind, want), answer in zip(jobs, wanted, ask(jobs)):
            right, out, numbers = answer
            asked += 1
            if kind == "packed":
                if not right or unpack(one[1], out)[:2] != (True, want):
                    wrong("packed, and other bytes come out", one, answer)
                for added, size in zip(numbers[::2], numbers[1::2]):
                    if unpack(one[1], out[:size], False)[1] != want[:added]:
                        wrong("after a flush not everything comes out", one, answer)
            elif kind == "right":
                if not right or out != want or (numbers and numbers[0] != 0):
                    wrong("other bytes come out", one, answer)
            elif kind == "too much":
                if right or b"more than" not in out:
                    wrong("more than the limit", one, answer)
            else:
                harmed += 1
                if right and numbers and numbers[0] != 0:
                    right = False                       # something is left
                if right and (not want[0] or out != want[1]):
                    wrong("damaged, and taken only here", one, answer)
                if want[0] and not right:
                    # libzstd does not look at everything that RFC 8878 wants to be checked
                    stricter += 1
                    if one[1] != ZSTD:
                        wrong("refused only here", one, answer)
                still += right
    if stricter * 20 > harmed:
        raise SystemExit("WRONG: %s: %d of %d are refused only here" % (name, stricter, harmed))
    print("fine: %s: %d jobs, %d of them with damaged data" % (name, asked, harmed) + (", %d refused only here" % stricter if stricter else ""))


def every_size(name, modules, unpack, levels):
    jobs = []
    for n in range(301):
        for module in modules:
            for level in levels:
                jobs.append((PACK, module, level, ANY, R.choice((made_up(n), TEXTS[1][n * 7:n * 8])) if n else b""))
    for one, answer in zip(jobs, ask(jobs)):
        if not answer[0] or unpack(one[1], answer[1])[:2] != (True, one[4]):
            wrong("packed, and other bytes come out", one, answer)
    print("fine: %s: every size up to 300 at every level, %d jobs" % (name, len(jobs)))


def large(name, modules, pack, unpack, levels):
    """Megabytes, there and back."""
    jobs, data = [], TEXTS[2] + TEXTS[0]
    for module in modules:
        for level in levels:
            jobs.append((R.choice((PACK, PACKER)), module, level, ANY, data))
        jobs.append((R.choice((UNPACK, UNPACKER)), module, 0, len(data), pack(module, data)))
    for one, answer in zip(jobs, ask(jobs)):
        if not answer[0] or (answer[1] != data if one[0] in (UNPACK, UNPACKER) else unpack(one[1], answer[1])[1] != data):
            wrong("other bytes come out", one, answer)
    print("fine: %s: %d jobs of %d MB" % (name, len(jobs), len(data) >> 20))


def command(name, module):
    """The program of that name, when it is installed."""
    if not shutil.which(name):
        print("skipped: there is no command %s here" % name)
        return
    for data in [b"", b"a", made_up(3000), TEXTS[1], TEXTS[2]]:
        jobs = [(PACK, module, level, ANY, data) for level in (1, 6)] + [(PACKER, module, 3, ANY, data)]
        packed = [answer[1] for answer in ask(jobs)]
        # several files after each other are one
        for b, want in [(b, data) for b in packed] + [(b"".join(packed), data * 3)]:
            if subprocess.run([name, "-dc"], input=b, stdout=subprocess.PIPE).stdout != want:
                raise SystemExit("WRONG: %s unpacks other bytes" % name)
        for level in ("-1", "-9"):
            b = subprocess.run([name, "-c", level], input=data, stdout=subprocess.PIPE, check=True).stdout
            for one in ((UNPACK, module, 0, len(data), b), (UNPACKER, module, 0, len(data) * 2, b + b)):
                answer = ask([one])[0]
                if not answer[0] or answer[1] != data * (one[0] == UNPACKER and 2 or 1):
                    wrong("other bytes come out", one, answer)
    print("fine: the command %s" % name)


def pieces(b):
    out, at = [], 0
    while at < len(b):
        n, = struct.unpack_from("<I", b, at)
        out.append(b[at + 4:at + 4 + n])
        at += 4 + n
    return out


def joined(messages):
    return b"".join(struct.pack("<I", len(m)) + m for m in messages)


def sockets():
    """Messages as in RFC 7692, each packed by itself."""
    tail, jobs, wanted = b"\0\0\xff\xff", [], []
    for _ in range(COUNT // 20):
        messages = [made_up(R.randrange(R.choice((3, 100, 5000)))) for _ in range(R.randrange(1, 12))]
        if R.random() < 0.3:
            messages.append(messages[0])
        bits, alone = R.randrange(9, 16), R.random() < 0.3
        jobs.append((SEND, 0, R.randrange(1, 10) | (128 if alone else 0), 1 << bits, joined(messages)))
        wanted.append((messages, bits, alone))
        sent, z = [], zlib.compressobj(R.randrange(10), zlib.DEFLATED, -bits)
        for m in messages:
            if alone:
                z = zlib.compressobj(R.randrange(10), zlib.DEFLATED, -bits)
            sent.append((z.compress(m) + z.flush(zlib.Z_SYNC_FLUSH))[:-4])
            if alone and R.random() < 0.3:              # it may end the stream, too: RFC 7692, 7.2.3.4
                z = zlib.compressobj(6, zlib.DEFLATED, -bits)
                sent[-1] = z.compress(m) + z.flush() + b"\0"
        longest = max(map(len, messages))
        jobs.append((RECEIVE, 0, 0, longest, joined(sent)))
        wanted.append((messages, 0, 0))
        if longest:
            jobs.append((RECEIVE, 0, 0, longest - 1, joined(sent)))
            wanted.append((None, 0, 0))
    for one, (messages, bits, alone), answer in zip(jobs, wanted, ask(jobs)):
        if messages is None:
            if answer[0] or b"more than" not in answer[1]:
                wrong("a message that is too long", one, answer)
            continue
        got = pieces(answer[1])
        if one[0] == SEND and answer[0]:
            z = zlib.decompressobj(-bits)
            for i, b in enumerate(got):
                if alone:
                    z = zlib.decompressobj(-bits)
                got[i] = z.decompress(b + tail)
        if not answer[0] or got != messages:
            wrong("other messages come out", one, answer)
    print("fine: messages of WebSockets: %d jobs" % len(jobs))


def zlib_any(module, b, whole=True):
    return zlib_unpack(module, b, whole) + (False,)


both_ways("zlib", [0, 1, 2], zlib_pack, zlib_any, range(1, 10))
every_size("zlib", [0, 1, 2], zlib_any, range(1, 10))
large("zlib", [0, 1, 2], zlib_pack, zlib_any, [1, 6])
sockets()
command("gzip", 2)
try:
    z = Zstd()
except (OSError, AttributeError):
    print("skipped: there is no libzstd here")
else:
    both_ways("libzstd", [ZSTD], lambda module, data: z.pack(data), lambda module, b, whole=True: z.unpack(b), [1, 2, 3, 3, 4, 5, 6, 7, 8, 9, 12, 15, 19])
    every_size("libzstd", [ZSTD], lambda module, b, whole=True: z.unpack(b), range(1, 20))
    large("libzstd", [ZSTD], lambda module, data: z.pack(data), lambda module, b: z.unpack(b), [1, 3, 5])
command("zstd", ZSTD)
