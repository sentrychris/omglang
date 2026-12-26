#!/usr/bin/env python3
"""Build the maker of random H.265 films, and run it.

    python3 make.py FOLDER SEED HOW_MANY [LARGEST SIDE] [BITS] [BITS OF COLOURS, 0: BLACK AND WHITE] [MOST PICTURES]

writes FOLDER/SEED.h265 and so on. writer.omg says how: it takes the place of what
reads bits in a copy of the decoder.
"""

import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))


def procs(text):
    """The top-level procs of a file: name to text."""
    found = {}
    for m in re.finditer(r"^proc (\w+)\(.*\n", text, re.M):
        end = m.end()
        if m[0].count("{") > m[0].count("}"):
            end = text.index("\n}\n", end - 1) + 3
        found[m[1]] = text[m.start() : end]
    return found


def joined():
    decoder = open(os.path.join(ROOT, "tools/video/h265.omg")).read()
    writer = open(os.path.join(HERE, "writer.omg")).read()
    numbers = open(os.path.join(HERE, "numbers.omg")).read()
    writer = writer.replace("PLAIN_NUMBERS\n", numbers.split("\n", 1)[1] if numbers.startswith(";;;omg") else numbers)
    decoder = re.sub(r'import "(?!\.\./)', f'import "{ROOT}/tools/video/', decoder)
    old, new = procs(decoder), procs(writer)
    for name in new:
        if name in old:
            decoder = decoder.replace(old[name], "")
    return decoder + writer


def main():
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "make.omg")
        with open(path, "w") as f:
            f.write(joined())
        omg = os.environ.get("OMG", os.path.join(ROOT, "bin/omg"))
        sys.exit(subprocess.run([omg, path, *sys.argv[1:]]).returncode)


if __name__ == "__main__":
    main()
