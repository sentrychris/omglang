#!/usr/bin/env python3
"""Types random keys into vim and into tools/vi, and compares what comes out.

    tests/vi/compare.py KEYS [SEED [COUNT [LENGTH [SHOW]]]]

KEYS is ./keys built from tests/vi/keys.omg. COUNT texts of a few lines are
made up, each with up to LENGTH commands. vim says how the text ends, and those
that end in another way here are printed as lines of cases.txt, the shortest
first and at most SHOW. The same SEED makes up the same ones again. LENGTH 1
finds most mistakes, and what it finds is easy to understand.

    KINDS="motion operator" tests/vi/compare.py ...     only these commands

A difference is not always a mistake of ours: README.md in tools/vi says what
is different on purpose, and vim forgets the wanted column in some places.
"""

import json
import os
import random
import subprocess
import sys
import tempfile

ESC, CTRL_V = "\x1b", "\x16"
WORDS = ["foo", "bar", "a", "x1", "if", "(a", "b)", "{", "}", "[x]", '"str"', "'q'", "foo.bar", "x,y", "--", "end.", "Hello!", "é", "中文", "42", "-7", "0x1f",
         "<b>", "</b>", "/*", "*/", "(", "))", '"a b"', "_id", "naïve"]
PATTERNS = ["a", "b", "o", "foo", "^", "$", "x*", "[a-c]", "\\w\\+", "\\<", "\\(.\\)\\(.\\)", "\\s\\+", "^\\s*", "é", ".", "", "\\n", "o\\n", "a\\|b", "\\d", "\\S\\+$", ".*"]
OTHERS = ["", "x", "&&", "\\1", "\\2\\1", "[&]", "\\r", "a\\rb", "\\u&", "\\U&\\E!", "\\t", "é", "\\0\\0", "\\&"]

rnd = random.Random()
pick = rnd.choice


def chance(p):
    return rnd.random() < p


def count():
    return pick([""] * 6 + ["2", "3", "4", "10"])


def register():
    return pick([""] * 8 + ['"a', '"b', '"A', '"_'])


def typed(more=()):
    return "".join(pick(["new", "x", " ", "foo", "é", "(", "1", ".", *more]) for _ in range(rnd.randint(0, 4)))


def thing():
    return count() + pick("ia") + pick("wwWpp(b{B[<\"'`t")


def motion():
    kind = rnd.random()
    if kind < 0.62:
        return count() + pick(list("hjklwbeWBE0^$wbejk") + ["gg", "G", "ge", "gE", "g_", "-", "+", "_", " ", "\b", "\r"])
    if kind < 0.74:
        return count() + pick("fFtT") + pick("abf(x. {,o1é)")
    if kind < 0.8:
        return count() + pick(";,")
    if kind < 0.94:
        return count() + pick("{}()") if chance(0.7) else "%"
    return pick(["/foo\r", "/a\r", "/b./e\r", "/^ /+1\r", "?a\r", "/o$/-1\r", "n", "N", "*", "#"])


def operator():
    op = pick(["d", "d", "c", "y", "y", ">", "<", "g~", "gu", "gU"])
    kind = rnd.random()
    if kind < 0.2:
        what = count() + {"g~": "~", "gu": "u", "gU": "U"}.get(op, op)
    elif kind < 0.5:
        what = thing()
    else:
        what = pick([""] * 12 + ["v", "V", CTRL_V]) + motion()
    return register() + count() + op + what + (typed() + ESC if op == "c" else "")


def simple():
    key = pick(["x", "x", "X", "D", "C", "s", "S", "Y", "p", "p", "P", "P", "J", "gJ", "r", "~", "gp", "gP", "dd", "yy"])
    out = register() + (pick(["", "2"]) if "J" in key else count()) + key
    if key in "CsS":
        return out + typed() + ESC
    return out + pick(["z", "é", "\r", " ", ESC]) if key == "r" else out


def insert():
    if chance(0.1):
        return count() + "R" + typed(["\r"]) + ESC
    return count() + pick(["i", "a", "I", "A", "o", "O", "gI"]) + typed(["\r", "\x17", "\x08"]) + ESC


def selection():
    how = pick(["v", "V", "v", CTRL_V, CTRL_V])
    out = how + "".join(pick([motion(), motion(), "o", thing()]) for _ in range(rnd.randint(0, 3)))
    act = pick(list("dxycsuU~J><pP") + ["D", "X", "Y", "C", "S", "R", "gJ", "rz"] + (["Iab" + ESC, "Aab" + ESC] if out.count(CTRL_V) and "i" not in out and "a" not in out else []))
    return out + register() + act + (typed() + ESC if act in "csCSR" else "")


def again():
    return pick([count() + "u", "u", "\x12", ".", ".", "3.", "U", "qa" + motion() + simple() + "q", "@a", "2@a", "ma", "'a", "`a", "''", "``", "d'a", "`]", "'<", "\x01", "5\x18"])


def address():
    return pick(["1", "2", "3", ".", "$", "+1", "-1", "'<", "/a/", "?b?", "+", "-", ".+2", "$-1"])


def lines():
    # Two that are the wrong way round are a mistake here, and vim turns them when nobody can be asked.
    return pick(["", "", address(), address(), "%", "%", "1,.", ".,$", ".,+1", "-1,.", "2,3", "-1,$-1", ".;+1"])


def command():
    swap = "s/" + pick(PATTERNS) + "/" + pick(OTHERS) + "/" + pick(["", "", "g", "g", "gi", " 2"])
    body = pick([swap, swap, swap, "d", "d 2", "y", "pu", "pu!", "j", "j!", "m0", "m$", "m" + address(), "t0", "t.", "t" + address(), ">", "<", ">>", "norm Ax", "norm x", "le", "ri 20", "ce 30",
                 "sor", "sor!", "sor u", "k a", swap + "\r:" + lines() + "&&"])
    if chance(0.15) and "\r" not in body:
        return ":" + lines() + pick(["g", "v"]) + "/" + pick(PATTERNS) + "/" + body + "\r"
    return ":" + lines() + body + "\r"


KINDS = {"motion": motion, "operator": operator, "simple": simple, "insert": insert, "selection": selection, "again": again, "command": command}

VIM = r"""
set nocp encoding=utf-8 nomore viminfo= noswapfile nojoinspaces backspace=indent,eol,start comments=
let out = []
func One(c)
  enew!
  set undolevels=-1
  call setline(1, a:c.lines)
  set undolevels=1000
  for r in split('0123456789-ab', '\zs')
    call setreg(r, [])
  endfor
  delmarks!
  delmarks 0-9A-Z.^<>[]"
  let @/ = ''
  call cursor(a:c.at[0], a:c.at[1] + 1)
  normal! m'
  call setcharsearch({'char': ''})
  silent! call feedkeys(a:c.keys, 'tx')
  if mode() !=# 'n'
    exe "normal! \<Esc>"
  endif
  let p = getpos('.')
  call add(g:out, [getline(1, '$'), p[1], p[2] - 1])
endfunc
for c in json_decode(readfile($CASES)[0])
  try
    call One(c)
  catch
    call add(out, [])
  endtry
endfor
call writefile([json_encode(out)], $RESULT)
qa!
"""


def line():
    if chance(0.13):
        return ""
    out = pick(["", "", "", "  ", "\t", "    "]) + "".join(pick(WORDS) + pick([" ", " ", " ", "  ", "\t", ""]) for _ in range(pick([1, 2, 3, 4, 6])))
    return out.rstrip() if chance(0.7) else out


def written(text):
    """As in cases.txt."""
    out = ""
    for c in text:
        out += {"\n": "\\n", "\r": "\\r", "\t": "\\t", "\\": "\\\\", ESC: "\\e"}.get(c) or (f"\\x{ord(c):02x}" if ord(c) < 32 or not out and c in "#!" else c)
    return out


def marked(rows, row, at):
    rows = [r.encode() for r in rows]
    rows[row - 1] = rows[row - 1][:at] + b"|" + rows[row - 1][at:]
    return written(b"\n".join(rows).decode(errors="replace"))


def main():
    ours, seed, many, longest, most = (sys.argv[1:] + ["1", "1000", "1", "10"][len(sys.argv) - 2:])[:5]
    rnd.seed(int(seed))
    kinds = [KINDS[k] for k in os.environ.get("KINDS", " ".join(KINDS)).split()]
    cases = []
    for _ in range(int(many)):
        rows = [line() for _ in range(rnd.randint(1, 7))]
        row = rnd.randrange(len(rows))
        at = len(rows[row][:rnd.randrange(max(1, len(rows[row])))].encode())
        keys = "".join(pick(kinds)() for _ in range(rnd.randint(1, int(longest))))
        # What is put in was copied before: vim has no way to forget a register.
        keys = ('"ayw' if '"a' in keys or '"A' in keys else "") + ('"byy' if '"b' in keys else "") + "yw" + keys
        cases.append({"lines": rows, "at": [row + 1, at], "keys": keys})
    with tempfile.TemporaryDirectory() as folder:
        for name, text in [("cases", json.dumps(cases)), ("judge.vim", VIM)]:
            with open(f"{folder}/{name}", "w", encoding="utf-8") as f:
                f.write(text)
        subprocess.run(["vim", "-u", "NONE", "-N", "-i", "NONE", "-n", "-es", "-S", f"{folder}/judge.vim"], stdin=subprocess.DEVNULL, timeout=60,
                       env={**os.environ, "CASES": f"{folder}/cases", "RESULT": f"{folder}/result"}, check=False)
        with open(f"{folder}/result", encoding="utf-8") as f:
            ends = json.load(f)
    table = []
    for case, end in zip(cases, ends):
        # Nobody needs to see that both make a text of a million signs.
        if end and sum(len(r) for r in end[0]) < 20000:
            table.append("\t".join([written(case["keys"]), marked(case["lines"], *case["at"]), marked(*end)]))
    said = subprocess.run([ours], input="\n".join(table) + "\n", capture_output=True, text=True, timeout=60, check=False)
    rows = said.stdout.split("\n")
    wrong = sorted((rows[i:i + 2] for i in range(len(rows)) if rows[i].count("\t") >= 2), key=lambda two: len(two[0]))
    for two in wrong[:int(most)]:
        print("\n".join(two))
    print(f"{len(wrong)} of {len(table)} are different{said.stderr and ', and it ended with ' + said.stderr}")


main()
