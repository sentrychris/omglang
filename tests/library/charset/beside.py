"""beside.py TELL FOLDER: the character sets of std/charset beside those of Python. TELL is tell.omg, built.

Python has no table of its own for some sets of the web, and an older edition of others. What is known to differ stands in KNOWN,
with the reason; anything else is printed.
"""
import random
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

SETS = {f"iso-8859-{i}": f"iso-8859-{i}" for i in (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15, 16)}
SETS |= {f"windows-{i}": f"cp{i}" for i in range(1250, 1259)} | {"windows-874": "cp874"}
SETS |= {f"cp{i}": f"cp{i}" for i in (437, 737, 775, 850, 852, 855, 857, 858, 860, 861, 862, 863, 865, 866, 869)}
SETS |= {"koi8-r": "koi8-r", "koi8-u": "koi8-u", "macintosh": "mac_roman", "mac-cyrillic": "mac_cyrillic", "ascii": "ascii"}
SETS |= {n: n for n in ("utf-8", "utf-16", "utf-16le", "utf-16be", "utf-32", "utf-32le", "utf-32be")}
WIDE = {"shift_jis": "cp932", "euc-jp": "euc_jp", "gbk": "gbk", "gb18030": "gb18030", "big5": "cp950", "euc-kr": "cp949", "iso-2022-jp": "iso2022_jp"}
SETS |= WIDE

# The Belarusian letter that Windows and the web have there, and a point of Hebrew that Windows got later.
KNOWN = {"koi8-u": {"ae", "be"}, "windows-1255": {"ca"}}
# Signs that Unicode has twice: Windows and the web took the other one.
KNOWN["euc-jp"] = {"a1c1", "a1c2", "a1dd", "a1f1", "a1f2", "a2cc"}
# Single bytes that mean nothing, and that Python gives numbers for private use.
KNOWN["shift_jis"] = {"80", "a0", "fd", "fe", "ff"}
# The edition of 2022 has characters in place of numbers for private use.
KNOWN["gb18030"] = {f"a6{x}" for x in "d9 da db dc dd de df ec ed f3".split()} | {f"fe{x}" for x in "59 61 66 67 6d 7e 90 a0".split()} | {"a3a0", "a8bc"}
# Two rows that every maker filled in another way: here as Taiwan's ETEN and the web have them.
BIG5_ROWS = [*range(0xC6A1, 0xC8FF), 0xF9FE]

tell, folder = sys.argv[1:]


def ask(*args):
    return subprocess.run([tell, *args], capture_output=True, text=True, encoding="utf-8").stdout.strip("\r\n").splitlines()


def text(b, name):
    try:
        return " ".join(f"{ord(c):x}" for c in b.decode(name))
    except UnicodeDecodeError:
        return None


def one(name):
    python, wrong = SETS[name], []
    known = KNOWN.get(name, set())
    if not name.startswith("utf-") and name != "iso-2022-jp":
        got = dict(line.split(" ", 1) for line in ask("pairs", name))
        for i in range(256):
            b = bytes([i])
            if name not in WIDE and b.hex() not in known and got.get(b.hex()) != text(b, python):
                wrong.append(f"{name}: byte {b.hex()} is {got.get(b.hex())}, for Python {text(b, python)}")
        for i in range(0x8000, 0x10000) if name in WIDE else []:
            h, want = f"{i:04x}", text(i.to_bytes(2), python)
            if h in got and want and got[h] != want and h not in known and not (name == "big5" and i in BIG5_ROWS):
                wrong.append(f"{name}: {h} is {got[h]}, for Python {want}")
        # what is written is read again as the same
        for line in ask("back", name, "196608" if name in WIDE else "12288"):
            c, b = line.split(" ")
            private = 0xE000 <= int(c, 16) < 0xF900
            if len(b) <= 4 and got.get(b) != c and not private and not (name in ("shift_jis", "euc-jp") and int(c, 16) in (0xA2, 0xA3, 0xAC, 0x2014, 0x2016, 0x2212, 0x301C)):
                wrong.append(f"{name}: {c} is written as {b}, which is {got.get(b)}")
    # random texts, and random bytes
    r = random.Random(name)
    lines = []
    for _ in range(800):
        if r.random() < .5 or name == "iso-2022-jp":     # Python lets every byte through there
            t = "".join(r.choice(["a", " ", "é", "ö", "я", "λ", "漢", "字", "か", "カ", "가", "€", "😀", "\n", "\0"]) for _ in range(r.randint(0, 12)))
            b = t.encode(python, "ignore")
            if name == "utf-16" or name == "utf-32":
                b = b.replace(b"\0\0\0\0", b"") if r.random() < .5 else b
        else:
            b = bytes(r.choice([r.randrange(256), r.randrange(0x80, 0x100), 0x61, 0, 0x1B]) for _ in range(r.randint(1, 10)))
        if not b or name in WIDE and text(b, python) is None:
            continue                         # where one of the two knows more characters than the other
        lines.append(b)
    path = f"{folder}/{name}.hex"
    open(path, "w").write("\n".join(b.hex() for b in lines) + "\n")
    strict, lost = ask("read", name, path), ask("lost", name, path)
    if len(strict) != len(lines):
        return [f"{name}: {len(strict)} answers to {len(lines)} questions"]
    for b, s, l in zip(lines, strict, lost):
        if any(b[i:i + n].hex() in known for i in range(len(b)) for n in (1, 2)) or name == "big5" and any(int.from_bytes(b[i:i + 2]) in BIG5_ROWS for i in range(len(b))):
            continue
        mark = "﻿" if name.startswith("utf-") else ""
        try:
            want = "=" + b.decode(python).removeprefix(mark).encode().hex()
        except UnicodeDecodeError:
            want = "!"
        if s != want:
            wrong.append(f"{name}: {b.hex()} is {s}, for Python {want}")
        # the others count what belongs to one mistake in ways of their own
        if name not in WIDE and not name.startswith("utf-") or name == "utf-8":
            want = "=" + b.decode(python, "replace").removeprefix(mark).encode().hex()
            if l != want:
                wrong.append(f"{name}: {b.hex()} with mistakes is {l}, for Python {want}")
    return wrong


with ThreadPoolExecutor(4) as pool:
    wrong = [line for lines in pool.map(one, SETS) for line in lines]
for line in wrong[:20]:
    print(line)
print(f"{len(SETS)} sets, {len(wrong)} wrong")
