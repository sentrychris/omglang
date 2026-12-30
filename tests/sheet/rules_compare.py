#!/usr/bin/env python3
# Are looks that depend on values the same in LibreOffice? Books at random (rules_beside.omg) are
# given to it as .ods and as .xlsx files, and the colours behind the cells in the web page that
# it makes of each are compared with ours:
#
#     python3 tests/sheet/rules_compare.py FOLDER [SEED [BOOKS]]
#
# It needs soffice, so the suite does not run it.
import os, subprocess, sys
from html.parser import HTMLParser

here = os.path.dirname(os.path.abspath(__file__))
work = os.path.abspath(sys.argv[1])
seed = int(sys.argv[2]) if len(sys.argv) > 2 else 1
books = int(sys.argv[3]) if len(sys.argv) > 3 else 20

class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.table, self.cells = -1, {}
    def handle_starttag(self, tag, notes):
        notes = dict(notes)
        if tag == "table": self.table += 1; self.row = -1
        elif tag == "tr": self.row += 1; self.column = 0
        elif tag == "td":
            if self.table == 0: self.cells[self.row, self.column] = (notes.get("bgcolor") or "").lstrip("#").lower()
            self.column += 1

def near(a, b):
    return a == b or bool(a and b) and all(abs(int(a[i:i + 2], 16) - int(b[i:i + 2], 16)) <= 1 for i in (0, 2, 4))

os.makedirs(work, exist_ok=True)
omg = os.environ.get("OMG", here + "/../../bin/omg")
subprocess.run([omg, here + "/rules_beside.omg", work, str(seed), str(books)], check=True)
cells = wrong = 0
for kind in ["ods", "xlsx"]:
    subprocess.run(["soffice", "--headless", "--convert-to", "html", "--outdir", f"{work}/{kind}"] + [f"{work}/{n}.{kind}" for n in range(seed, seed + books)], check=True, capture_output=True)
    for n in range(seed, seed + books):
        page = Page()
        page.feed(open(f"{work}/{kind}/{n}.html", encoding="utf-8").read())
        for line in open(f"{work}/{n}.txt", encoding="utf-8"):
            row, column, ours, value = line.rstrip("\n").split(" ", 3)
            theirs = page.cells.get((int(row), int(column)))
            if theirs is None: continue
            cells += 1
            if not near(ours.replace("-", ""), theirs):
                wrong += 1
                if wrong <= 25: print(f"{n}.{kind} row {row} column {column}: {ours}, there {theirs or '-'}: {value[:400]}")
print(f"{cells - wrong} of {cells} cells have the same colour")
sys.exit(1 if wrong else 0)
