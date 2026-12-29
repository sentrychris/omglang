# The other side of exchange.omg, with Python's sqlite3. The commands are the same.

import random
import sqlite3
import struct
import sys


def say(v):
    if v is None:
        return "null"
    if isinstance(v, int):
        return "int %d" % v
    if isinstance(v, float):
        return "float %d" % struct.unpack("<q", struct.pack("<d", v))
    if isinstance(v, str):
        return "text " + v.encode().hex()
    return "blob " + v.hex()


COLUMNS = "a, b INTEGER, c REAL, d TEXT, e NUMERIC, f BLOB"


def some_value(rng):
    kind = rng.randrange(9)
    if kind == 0:
        return None
    if kind == 1:
        return rng.randrange(-(1 << 63), 1 << 63)
    if kind == 2:
        return rng.randrange(-1000, 1000)
    if kind == 3:
        v = struct.unpack("<d", rng.randbytes(8))[0]
        return v if v == v else 1.5
    if kind == 4:
        return rng.randrange(-1000, 1000) / 8
    if kind == 5:
        return rng.randbytes(rng.randrange(40))
    if kind == 6:
        return str(rng.randrange(100000)) + rng.choice([" ", "", ".5", "e3", "x"])
    if kind == 7:
        return rng.choice(["", b""])
    out = []
    for _ in range(rng.randrange(30)):
        c = rng.randrange(rng.choice([128, 0x800, 0x10000, 0x110000]))
        out.append(chr(0 if 0xD800 <= c < 0xE000 else c))
    return "".join(out)


def write(path, seed, count):
    rng = random.Random(seed)
    db = sqlite3.connect(path)
    db.execute("CREATE TABLE t (id INTEGER PRIMARY KEY, %s)" % COLUMNS)
    for i in range(1, count + 1):
        v = some_value(rng)
        print(i, say(v))
        db.execute("INSERT INTO t VALUES (?, ?, ?, ?, ?, ?, ?)", (i, v, v, v, v, v, v))
    db.commit()
    db.close()


def read(path):
    db = sqlite3.connect(path)
    db.row_factory = sqlite3.Row
    for row in db.execute("SELECT * FROM t ORDER BY id"):
        for name in row.keys():
            print(row["id"], name, say(row[name]))
    db.close()


def add(path, count):
    db = sqlite3.connect(path, timeout=60, isolation_level=None)
    for _ in range(count):
        db.execute("BEGIN IMMEDIATE")
        last = db.execute("SELECT max(n) FROM numbers").fetchone()[0] or 0
        db.execute("INSERT INTO numbers VALUES (?, ?)", (last + 1, "python"))
        db.execute("COMMIT")
    db.close()


if __name__ == "__main__":
    command, path = sys.argv[1:3]
    {"write": write, "read": read, "add": add}[command](path, *map(int, sys.argv[3:]))
