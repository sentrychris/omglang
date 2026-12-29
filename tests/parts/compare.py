#!/usr/bin/env python3
# Made-up XML through the reader of tools/lib/xml.omg and through Expat, which has to say
# the same. By hand:
#
#     bin/omg --build tests/parts/parts_test.omg /tmp/parts_test
#     python3 tests/parts/compare.py /tmp/parts_test [SEED [ROUNDS]]
#
# Differences that are meant: we take some documents that Expat refuses (names with odd
# letters, an attribute twice, "&nbsp;", "]]>" in a text), and none that it takes, but those
# with entities of their own.
import random
import re
import subprocess
import sys
import tempfile
import xml.parsers.expat

ADDRESSES = {"urn:a": "a", "urn:b": "b"}


def name(full):
    address, _, bare = full.rpartition(" ")
    return bare if not address else (ADDRESSES[address] + ":" + bare if address in ADDRESSES else "?" + bare)


def theirs(text):
    out, said = [], []

    def quoted(s):
        return ",".join(str(ord(c)) for c in s)

    def flush():
        if said:
            out.append("T " + quoted("".join(said)))
            said.clear()

    def start(n, notes):
        flush()
        out.append("S " + name(n))
        for i in range(0, len(notes), 2):
            out.append(f"A {name(notes[i])} {quoted(notes[i + 1])}")

    def end(n):
        flush()
        out.append("E " + name(n))

    p = xml.parsers.expat.ParserCreate("UTF-8", " ")
    p.ordered_attributes = True
    p.StartElementHandler, p.EndElementHandler, p.CharacterDataHandler = start, end, said.append
    try:
        p.Parse(text.encode(), True)
    except xml.parsers.expat.ExpatError as e:
        return out, str(e)
    return out, ""


class Maker:
    def __init__(self, r):
        self.r = r

    def words(self):
        r = self.r
        return "".join(r.choice(["a", " ", "é", "漢", "😀", "&amp;", "&lt;", "&#65;", "&#x1F600;", "\n", "\r\n", "\r", "\t", ">", "'", '"', "x y"]) for _ in range(r.randrange(5)))

    def value(self):
        q = self.r.choice("'\"")
        return q + self.words().replace(q, "") + q

    def element(self, deep, known):
        r = self.r
        notes = []
        known = dict(known)
        if r.random() < 0.3:
            prefix = r.choice(["", "p", "q"])
            address = r.choice(["urn:a", "urn:b", "urn:c"])
            known[prefix] = address
            notes.append(f"xmlns{':' if prefix else ''}{prefix}{r.choice(['=', ' = '])}'{address}'")
        for n in r.sample(["i", "j", "k"], r.randrange(3)):
            p = r.choice([""] + [k + ":" for k in known if k])
            notes.append(f"{p}{n}={self.value()}")
        r.shuffle(notes)
        n = r.choice([""] + [k + ":" for k in known if k]) + r.choice(["a", "b", "long-name", "x.y"])
        head = n + "".join(r.choice([" ", "\n", "  "]) + x for x in notes) + r.choice(["", " "])
        kids = [] if deep > 5 else [self.inner(deep, known) for _ in range(r.randrange(5))]
        if not kids and r.random() < 0.7:
            return f"<{head}/>"
        return f"<{head}>{''.join(kids)}</{n}{r.choice(['', ' '])}>"

    def inner(self, deep, known):
        r = self.r.random()
        if r < 0.5:
            return self.element(deep + 1, known)
        if r < 0.8:
            return self.words()
        return self.r.choice(["<!-- <no> & -->", "<![CDATA[<&\r\n>]]>", "<?do it?>", "<![CDATA[]]>"])

    def document(self):
        return self.r.choice(["", "<?xml version='1.0'?>\n", "<!DOCTYPE a>", "<!-- x -->"]) + self.element(0, {}) + self.r.choice(["", "\n", "<!-- y -->"])


def main():
    program, seed, rounds = sys.argv[1], int((sys.argv + ["1"])[2]), int((sys.argv + ["1", "2000"])[3 if len(sys.argv) > 3 else -1])
    path = tempfile.mkstemp()[1]
    same = refused = lenient = 0
    for i in range(rounds):
        r = random.Random(f"{seed}/{i}")
        text = Maker(r).document()
        if r.random() < 0.3:
            at = r.randrange(len(text))
            text = text[:at] + r.choice(["", "<", ">", "&", "/", "'", " ", "="]) + text[at + r.randrange(2):]
        said, wrong = theirs(text)
        with open(path, "wb") as f:
            f.write(text.encode())
        ours = subprocess.run([program, "--events", path], capture_output=True).stdout.decode().split("\n")[:-1]
        ours = [re.sub(r"^([SEA]) \?\w+:", r"\1 ?", line) for line in ours]    # of an unknown address we keep the prefix
        end = ours.pop() if ours else "crashed"
        if wrong:
            if end == "wrong":
                refused += 1
            elif end == "fine":
                lenient += 1
            else:
                sys.exit(f"{seed}/{i}: {end}\n{text!r}")
        elif end != "fine" or ours != said:
            at = next((k for k in range(max(len(ours), len(said))) if ours[k:k + 1] != said[k:k + 1]), -1)
            sys.exit(f"{seed}/{i}: differs at {at}: {ours[at:at + 1]} and not {said[at:at + 1]}, {end}\n{text!r}")
        else:
            same += 1
    print(f"{rounds} documents: {same} read the same, {refused} refused by both, {lenient} that only Expat refuses")


main()
