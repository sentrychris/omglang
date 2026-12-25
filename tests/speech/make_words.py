#!/usr/bin/env python3
"""Writes words.txt: which words the tests ask for, and how they are said.

    make_words.py cmudict.dict SCOWL-FOLDER > tests/speech/words.txt

tools/speech/make_english.omg says where the two come from.
"""
import os
import random
import re
import sys

COMMON, RARE = [10, 20, 35, 40, 50], [60, 70]        # the sizes of SCOWL's lists


def main():
    said = {}
    with open(sys.argv[1]) as f:
        for line in f:
            parts = line.split("#")[0].split()
            if parts:
                said.setdefault(re.sub(r"\(\d\)$", "", parts[0]), []).append(" ".join(parts[1:]))

    def words(sizes):
        out = set()
        for size in sizes:
            for kind in ("english", "american"):
                path = os.path.join(sys.argv[2], f"{kind}-words.{size}")
                if os.path.exists(path):
                    with open(path, encoding="latin1") as f:
                        out |= {w.strip() for w in f}
        return sorted(w for w in out if w.isascii() and w.isalpha() and w.islower() and w in said)

    r = random.Random(2026)
    common = words(COMMON)
    known = set(common)
    rare = [w for w in words(RARE) if w not in known]
    print("# Words and how the CMU Pronouncing Dictionary says them, made at random:")
    print("# see README.md. `common` ones must be right, of the `rare` ones enough.")
    for kind, all_words in (("common", common), ("rare", rare)):
        for w in sorted(r.sample(all_words, 400)):
            print(f"{kind} {w}: {' | '.join(said[w])}")


main()
