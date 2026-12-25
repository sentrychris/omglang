#!/usr/bin/env python3
"""Makes up calls of the commands in tools/unix and compares them with GNU's.

    tests/unix/compare.py OURS COMMAND [SEED [COUNT [SHOW]]]

OURS is the directory with our programs, built for instance with

    for f in tools/unix/*.omg; do bin/omg --build $f OURS/$(basename $f .omg); done

COMMAND is one of those below ("words" are dates in words, for date -d). Both
get the same files and the same arguments, and have to print the same, leave
the same files behind and end with the same exit status. What goes to stderr
is not compared. The first SHOW differences are shown whole. UNIX_SYSTEM is a
directory with programs to compare with, when they are not in /usr/bin.

A difference is not always a mistake of ours: README.md in tools/unix lists
those that are meant. The same SEED makes up the same calls again.
"""

import hashlib
import os
import random
import shutil
import stat
import subprocess
import sys
import tempfile
import time

rnd = random.Random()
pick = rnd.choice
NOW = int(time.time())
ENV = {"PATH": "/usr/bin:/bin", "LC_ALL": "C.UTF-8", "TZ": "UTC", "HOME": "/tmp"}
ZONES = ["UTC", "Europe/Berlin", "America/New_York", "Asia/Kolkata", "Australia/Lord_Howe", "America/St_Johns"]


class Call:
    """One call: its arguments, the files it finds (None is a directory), its input and its environment."""

    def __init__(self, args, files=None, stdin=b"", env=None, tree=None):
        self.args = args
        self.files = files or {}
        self.stdin = stdin
        self.env = env or {}
        self.tree = tree  # a function that makes more in the directory
        self.sort = False  # the order of the lines is up to the system


def chance(p):
    return rnd.random() < p


def word(letters, most):
    return "".join(pick(letters) for _ in range(rnd.randint(0, most)))


def text(lines=12, letters="ab  \tAB01-.é", width=8, end="\n"):
    """Some lines, of which the last may be open."""
    made = [word(letters, width) for _ in range(rnd.randint(0, lines))]
    return (end.join(made) + (end if made and chance(0.85) else "")).encode()


def files(count=3, **how):
    return {f"f{i}": text(**how) for i in range(count)}


def some(letters, p=0.25):
    """Each of these options with the probability p."""
    return ["-" + c for c in letters if chance(p)]


def raw(most):
    return bytes(rnd.randrange(256) for _ in range(rnd.randint(0, most)))


# === lines and columns ========================================================


def head(signs=("", "-")):
    zeros = chance(0.1)
    kind = rnd.random()
    if kind < 0.1:
        return Call([f"-{rnd.randint(0, 9)}{pick(['', 'c'])}", *rnd.sample(["f0", "-"], rnd.randint(0, 1))], files(lines=30), text(30))
    args = []
    if kind < 0.6:
        args = ["-n", pick(signs) + str(rnd.randint(0, 30))]
    elif kind < 0.9:
        args = ["-c", pick(signs) + str(rnd.randint(0, 100))]
    args += some("qv", 0.2) + (["-z"] if zeros else [])
    args += rnd.sample(["f0", "f1", "f2", "-", "nofile"], rnd.randint(0, 3))
    return Call(args, files(lines=30, end="\0" if zeros else "\n"), text(30))


def tail():
    return head(("", "-", "+"))


def uniq():
    kind = rnd.random()
    if kind < 0.2:
        args = [pick(["--group", "--group=prepend", "--group=append", "--group=both", "--group=separate"])]
    elif kind < 0.4:
        args = [pick(["-D", "--all-repeated=prepend", "--all-repeated=separate", "--all-repeated=none"])]
    else:
        args = some("cdu", 0.3)
    args += some("i", 0.3)
    for option in "fsw":
        if chance(0.2):
            args += ["-" + option, str(rnd.randint(0, 4))]
    args += pick([[], ["-"], ["f0"], ["f0", "out"]])
    return Call(args, files(1, letters=pick(["ab", "aA b", "ab 1é"]), width=pick([1, 3, 6]), lines=20), text(20, "ab ", 2))


def wc():
    made = files(3, letters="ab \t\r\f\v\x01é\u00a0\u2003\u3000漢\u200b", width=20)
    if chance(0.3):
        made["f0"] = raw(200)
    args = some("clmwL", 0.3)
    if chance(0.2):
        args += ["--total=" + pick(["auto", "always", "only", "never"])]
    return Call(args + rnd.sample(["f0", "f1", "f2", "-", "nofile", "."], rnd.randint(0, 4)), made, text(30))


def sort():
    def key():
        def order():
            return "".join(rnd.sample("bdfginrhMV", pick([0, 0, 1, 1, 2])))

        out = str(rnd.randint(1, 3)) + (f".{rnd.randint(1, 3)}" if chance(0.3) else "") + order()
        if chance(0.6):
            out += f",{rnd.randint(1, 3)}" + (f".{rnd.randint(0, 3)}" if chance(0.3) else "") + order()
        return ["-k", out]

    zeros = chance(0.05)
    letters = pick(["ab \t", "aAbB_-. ", "0123 -.", "01.5KMG -", "ab1 2,", "é~.a1-0", "ab:c"])
    how = {"letters": letters, "width": pick([3, 8, 12]), "lines": 20, "end": "\0" if zeros else "\n"}
    made = files(3, **how)
    odd = [
        ["jan", "FEB", " mar x", "Dec", "foo", "", "may 3", "MAYBE"],
        ["1e3", "-1E2", "nan", "inf", "-inf", "0x10", "1e-3", ".5", "5.", "abc", "", "+7", "--1", "-nan", "1e", "0x"],
        ["a-1.10", "a-1.9", "a-1.9.tar.gz", ".a", ".", "..", "", "a1b", "a01b", "a1~", "a1", "a", "a0", "b.txt", "b.txt~", "b_1", "B1"],
    ]
    if chance(0.3):
        some_of = pick(odd)
        made["f0"] = "\n".join(pick(some_of) for _ in range(12)).encode() + b"\n"
    args = some("bdfghinrMV", 0.08) + some("usmcC", 0.08) + (["-z"] if zeros else [])
    for _ in range(pick([0, 0, 1, 1, 2, 3])):
        args += key()
    if chance(0.25):
        args += ["-t", pick([":", " ", "a", ",", "-"])]
    if "-c" in args or "-C" in args:
        args += [pick(["f0", "f1"])]
    else:
        args += rnd.sample(["f0", "f1", "f2", "-"], rnd.randint(0, 3))
    if chance(0.05):
        args += ["-o", "f0"]
    return Call(args, made, text(**how))


def cut():
    zeros = chance(0.05)
    kind = pick("bcfff")
    ranges = []
    for _ in range(rnd.randint(1, 3)):
        low = rnd.randint(1, 7)
        high = rnd.randint(low, 9)
        ranges.append(pick([f"{low}", f"{low}-", f"-{high}", f"{low}-{high}"]))
    args = ["-" + kind, pick([",", " "]).join(ranges)]
    if kind == "f":
        args += ["-d", pick([":", "a", " ", ","])] if chance(0.8) else []
        args += some("s", 0.3)
    args += ["--complement"] if chance(0.2) else []
    args += ["--output-delimiter=" + pick(["+", "::", "ab", ""])] if chance(0.2) else []
    args += ["-z"] if zeros else []
    args += pick([[], ["f0"], ["f0", "f1"], ["-", "f1"], ["nofile", "f1"]])
    # -c counts characters here, and bytes in GNU's
    letters = pick(["ab:", "a\t b,", "a:"] + (["é:a"] if kind != "c" else []))
    return Call(args, files(2, letters=letters, width=14, lines=6, end="\0" if zeros else "\n"), text(5, "a:\t ", 9))


def tr():
    parts = ["a", "b", "ab", "a-c", "A-C", "0-9", "\\n", "\\t", "\\\\", "\\061", "[:lower:]", "[:upper:]", "[:digit:]"]
    parts += ["[:space:]", "[:alnum:]", "[:punct:]", "[=a=]", "x", "-", "[b*3]", "[c*]", "[a*010]", "!-/", "[", "]", "[:"]

    def letters():
        return "".join(pick(parts) for _ in range(rnd.randint(1, 3)))

    kind = rnd.random()
    if kind < 0.2:
        cases = ["[:lower:]", "[:upper:]", "a-z", "A-Z"]
        args = [pick(cases), pick(cases)]
    elif kind < 0.6:
        args = some("cs") + some("t", 0.15) + [letters(), letters()]
    elif kind < 0.7:
        args = some("c", 0.4) + ["-ds", letters(), letters()]
    else:
        args = some("c", 0.3) + [pick(["-d", "-s"]), letters()]
    return Call(args, {}, text(8, "abcABC019 \t!-/[]:*=\\xyz", 14))


# === two files ================================================================


def cmp():
    one = pick([text(30), raw(60)])
    two = bytearray(one)
    for _ in range(pick([0, 0, 1, 1, 2, 9])):
        if two:
            two[rnd.randrange(len(two))] = rnd.randrange(256)
    if chance(0.3):
        two = two[: rnd.randint(0, len(two))]
    args = some("bls", 0.3)
    args += ["-n", str(rnd.randint(0, 70))] if chance(0.2) else []
    args += ["-i", pick(["%d", "%d:2", "%d:0"]) % rnd.randint(0, 9)] if chance(0.2) else []
    args += pick([["f0", "f1"], ["f0", "f1"], ["f0"], ["f0", "-"], ["-", "f1"], ["f0", "nofile"], ["f0", "f1", "3", "2"]])
    return Call(args, {"f0": one, "f1": bytes(two)}, bytes(two))


def diff():
    letters = pick(["ab", "abc", "a b\t", "aA b"])
    width = pick([1, 1, 2, 3, 12])
    old = [word(letters, width) for _ in range(rnd.randint(0, pick([5, 30, 30, 150])))]
    new = list(old)
    for _ in range(rnd.randint(0, 8)):
        kind = rnd.random()
        at = rnd.randint(0, len(new))
        if kind < 0.35:
            new[at:at] = [word(letters, width) for _ in range(rnd.randint(1, 3))]
        elif kind < 0.7:
            del new[at : at + rnd.randint(1, 3)]
        elif new:
            at = min(at, len(new) - 1)
            new[at] = pick([word(letters, width), new[at] + " ", " " + new[at], new[at].upper(), new[at] + "\r"])
    args = pick([[], [], ["-u"], ["-U0"], ["-U1"], ["-c"], ["-C1"], ["-e"], ["-n"], ["-y"], ["-y", "-W", str(pick([20, 40, 41, 79]))]])
    args = args + some("bwiBEZ", 0.08) + some("d", 0.1) + some("sqT", 0.04)
    args += ["-I", pick(["^a", "b$", "^$"])] if chance(0.08) else []
    args += ["--strip-trailing-cr"] if chance(0.05) else []

    def whole(lines):
        return ("\n".join(lines) + ("\n" if lines and chance(0.93) else "")).encode()

    made = {"f0": whole(old), "f1": whole(new)}
    return Call([*args, "--label", "x", "--label", "y", "f0", pick(["f1", "f1", "f1", "-"])], made, made["f1"])


def changed(lines, letters, width, most):
    """The same lines after a few changes."""
    new = list(lines)
    for _ in range(rnd.randint(0, most)):
        at = rnd.randint(0, len(new))
        kind = rnd.random()
        if kind < 0.35:
            new[at:at] = [word(letters, width) for _ in range(rnd.randint(1, 4))]
        elif kind < 0.7:
            del new[at : at + rnd.randint(1, 4)]
        elif new:
            new[min(at, len(new) - 1)] = word(letters, width)
    return new


def patch():
    """What GNU's diff has found between two files, for a file that may have
    changed since. Rejected parts are always written as diff -u does, and with
    the mark for a missing newline, which GNU's leaves out."""
    files_, text = {}, b""
    kept = chance(0.5)
    form = pick([["-u"], ["-u"], ["-u"], ["-U1"], ["-U0"], ["-c"], ["-C1"], []])
    names = ["f"] if chance(0.75) else ["f", "g"]
    for name in names:
        letters, width = pick(["ab", "abc", "a b\t", "abcdefgh"]), pick([1, 2, 6])
        old = [word(letters, width) for _ in range(rnd.randint(0, pick([5, 20, 40, 100])))]
        new = changed(old, letters, width, 6)

        def whole(lines):
            return ("\n".join(lines) + ("\n" if lines and (kept or chance(0.85)) else "")).encode()

        with tempfile.TemporaryDirectory() as at:
            for n, content in enumerate([whole(old), whole(new)]):
                with open(f"{at}/{n}", "wb") as f:
                    f.write(content)
            labels = ["--label", f"a/{name}", "--label", f"b/{name}"] if form else []
            made = subprocess.run(["/usr/bin/diff", *form, *labels, f"{at}/0", f"{at}/1"], capture_output=True).stdout
        text += (f"Index: {name}\n".encode() if chance(0.3) or not form else b"") + (b"some words\n" if chance(0.2) else b"") + made
        base = pick([old, old, new, changed(old, letters, width, 3), changed(new, letters, width, 1)])
        files_[name] = whole(base)
    if form and chance(0.04):
        text = text.replace(b"\n", b"\r\n")
    if chance(0.05):
        files_.pop("f")
    files_["out"] = b"what was there\n"
    args = pick([[], [], ["-p1"], ["-p0"]]) + some("RNftlbEs", 0.1)
    args += pick([[], [], [], ["-F", str(rnd.randint(0, 4))], ["-r", "left"], ["-o", "out"], ["--dry-run"], ["-z", ".old"], ["--no-backup-if-mismatch"]])
    args += [] if kept and form else ["-r", "-"]
    args += ["--reject-format=unified"] if form in ([], ["-c"], ["-C1"]) else []
    if len(names) == 1 and "f" in files_ and chance(0.4):
        args.append("f")
    if chance(0.3):
        return Call([*args, "-i", "p"], {**files_, "p": text})
    return Call(args, files_, text)


# === sed and awk ==============================================================


def regex(extended):
    def atom():
        plain = ["a", "b", "x", " ", ".", "é", "[ab]", "[^a]", "[a-c]", "[[:space:]]", "\\w", "\\s", "1", "\\."]
        kind = rnd.random()
        if kind < 0.12:
            inner = regex(extended)
            return f"({inner})" if extended else f"\\({inner}\\)"
        return pick(plain)

    out = ""
    for _ in range(pick([0, 1, 1, 2, 2, 3])):
        many = ["*", "+", "?", "{2}", "{1,2}"] if extended else ["*", "\\+", "\\?", "\\{2\\}", "\\{1,2\\}"]
        out += atom() + (pick(many) if chance(0.25) else "")
    out = ("^" if chance(0.12) else "") + out + ("$" if chance(0.12) else "")
    if chance(0.07):
        out += ("|" if extended else "\\|") + atom()
    return out


def sed():
    extended = chance(0.4)
    labels = pick([[], [], [], ["a"], ["a", "end"]])

    def pattern():
        return regex(extended).replace("/", "\\/")

    def address(second=False):
        kind = rnd.random()
        if second and kind < 0.2:
            return pick("+~") + str(rnd.randint(0, 4))
        if kind < 0.5:
            return str(rnd.randint(1, 9))
        if kind < 0.6:
            return "$"
        if kind < 0.7 and not second:
            return f"{rnd.randint(0, 4)}~{rnd.randint(0, 4)}"
        return "/" + (pattern() or "a") + "/" + pick(["", "", "", "I", "M"])

    def command(depth):
        """A command and what has to stand behind it."""
        begin = ""
        if chance(0.55):
            begin = address() + (pick([",", " , "]) + address(True) if chance(0.35) else "")
        begin += pick(["!", "! "]) if chance(0.12) else ""
        kind = rnd.random()
        if kind < 0.4:
            found = pattern()
            parts = ["X", "&", "[&]", "\\n", "\\t", "", "-", "\\L", "\\U", "\\u", "\\l", "\\E", "é", "\\&", "\\x41"]
            parts += ["\\1"] * 4 if "(" in found.replace("\\\\", "") else []
            made = "".join(pick(parts) for _ in range(rnd.randint(0, 4)))
            how = pick(["", "", "g", "g", "p", "2", "2g", "3", "I", "gI", "w out", "M", "Mg", "gp"])
            return f"{begin}s/{found}/{made}/{how}", "\n" if "w" in how else pick([";", "\n"])
        if kind < 0.7:
            return begin + pick("pddnNNDDPgGhHx=lzF"), pick([";", "\n", " ;"])
        if kind < 0.76:
            return begin + pick("aic") + pick(["foo", " foo", "\\\nfoo", "\\\n  foo\\\nbar", "\\  foo", "  a\\tb"]), "\n"
        if kind < 0.8:
            return f"{begin}y/{''.join(rnd.sample('abxé1 A', 3))}/{''.join(pick('xyzQ é') for _ in 'abc')}/", ";"
        if kind < 0.84:
            return (begin if "," not in begin else "2") + pick(["q", "Q", "q5", "Q3"]), ";"
        if kind < 0.88:
            return begin + pick(["r f1", "r nofile", "R f1", "w out", "W out2", "w /dev/stdout"]), "\n"
        if kind < 0.93 and depth < 2:
            return begin + "{" + "".join(c + end for c, end in (command(depth + 1) for _ in range(rnd.randint(0, 3)))) + "}", ";"
        return begin + (pick("btT") + pick(labels + [""]) if labels else "l 5"), "\n"

    script = [c + end for c, end in (command(0) for _ in range(rnd.randint(1, 5)))]
    # labels stand behind what jumps to them, so that no loop is endless
    script += [f":{label}\n" for label in labels]
    zeros = chance(0.05)
    args = some("n", 0.3) + (["-E"] if extended else []) + some("s", 0.1) + (["-z"] if zeros else [])
    args += [pick(["-i", "-i.bak", "-ibak_*"])] if chance(0.15) else []
    made = files(2, letters=pick(["ab ", "abx1 é", "aAbB .", "a\tb/"]), width=10, lines=8, end="\0" if zeros else "\n")
    return Call([*args, "-e", "".join(script), *pick([["f0"], ["f0", "f1"], ["f0", "f1"]])], made)


def awk():
    def number():
        return pick(["0", "1", "2", "3", "7", "10", "1.5", "-1", "0.1", "1e3", "100000", "3.0"])

    def string():
        return pick(['""', '"a"', '"b"', '"ab"', '"10"', '"9"', '"1e1"', '"abc"', '" 3 "', '"A"', '"3x"', '"é"'])

    def place():
        return pick(["x", "y", "$1", "$2", "$NF", "$0", "arr[1]", 'arr["a"]', "arr[$1]", "NF"])

    def value(depth):
        kind = rnd.random()
        if depth <= 0 or kind < 0.3:
            return pick([number, string, place, lambda: pick(["NR", "NF", "FNR", "$1", "$2", "$3", "length()"])])()
        a, b = value(depth - 1), value(depth - 1)
        if kind < 0.5:
            return f"({a} {pick(['+', '-', '*', '%', '^', ''])} {b})"
        if kind < 0.65:
            return f"({a} {pick(['<', '<=', '==', '!=', '>', '&&', '||', '~'])} {b})"
        if kind < 0.7:
            return f"({a} ? {b} : {value(depth - 1)})"
        if kind < 0.75:
            return f"({a} ~ /{regex(True)}/)"
        return pick(
            [
                f"substr({a}, {number()}, {number()})",
                f"index({a}, {b})",
                f"length({a})",
                f"toupper({a})",
                f"int({a})",
                f"split({a}, arr, /{regex(True)}/)",
                f"match({a}, /{regex(True)}/)",
                f"gsub(/{regex(True)}/, {string()}, x)",
                f'sprintf("%{pick(["", "-", "0", "+"])}{pick(["", "5"])}{pick(["", ".2"])}{pick("dsgexo")}", {a})',
                f"f({a}, {b})",
            ]
        )

    def action(depth):
        kind = rnd.random()
        if depth <= 0 or kind < 0.4:
            return pick(
                [
                    f"print {value(1)}, {value(1)}",
                    "print",
                    f"{place()} {pick(['=', '=', '+=', '*='])} {value(2)}",
                    f"arr[{value(1)}] = {value(1)}",
                    f"delete arr[{value(1)}]",
                    f"sub(/{regex(True)}/, {string()})",
                    f'printf "%s|%5s|%d\\n", {value(1)}, {value(1)}, {value(1)}',
                    "x++",
                ]
            )
        if kind < 0.6:
            return f"if ({value(1)}) {{ {action(depth - 1)} }} else {{ {action(depth - 1)} }}"
        if kind < 0.7:
            return f"for (i = 0; i < {pick('234')}; i++) {{ {action(depth - 1)} }}"
        if kind < 0.8:
            return 'PROCINFO["sorted_in"] = "@ind_str_asc"; for (k in arr) print k, arr[k]'
        if kind < 0.87:
            return pick(["next", "exit 3", "getline", "NF = 2", "$0 = x", 'OFS = "-"', 'FS = "a"', 'print "o" > "out"'])
        return f"{action(depth - 1)}; {action(depth - 1)}"

    rules = []
    for _ in range(rnd.randint(1, 3)):
        when = pick(["BEGIN", "END", "", "", "NR == 2", "NR==1,NR==3", f"/{regex(True)}/", value(1)])
        does = action(2)
        rules.append(f"{when} {{ {does.replace('next', 'exit') if when in ('BEGIN', 'END') else does} }}")
    rules.append("function f(a, b) { " + pick(["return a b", "return a + b", "if (a > b) return a; return b"]) + " }")
    args = [pick(["-F,", "-Fa", "-F[ab]", "-F|", "-F\\t"])] if chance(0.25) else []
    args += ["-v", pick(["x=5", "OFS=:", "RS=", "RS=a", "x=3x"])] if chance(0.1) else []
    made = files(2, letters=pick(["ab  ", "ab 1", "0123. ", "ab,1 \t", "a ,"]), width=12, lines=6)
    return Call([*args, "\n".join(rules), *pick([["f0"], ["f0", "f1"], ["f0", "x=3", "f1"], ["-"]])], made, text(6, "ab 12"))


# === dates ====================================================================


def date():
    form = ""
    for _ in range(rnd.randint(1, 4)):
        flag = pick(["", "", "", "", "-", "_", "0", "^", "#"])
        form += "%" + flag + pick(["", "", "", "3", "5", "12"]) + pick("aAbBcCdeFgGhHIjklmMnNpPqrRsStTuUVwWxXyYzZ")
    form += pick(["%:z", "%::z", "%:::z", "%Q", "%", "%Ey", "%%x", "%8z"]) if chance(0.3) else ""
    moment = f"@{rnd.randint(-3 * 10**9, 8 * 10**9)}.{rnd.randint(0, 999):03d}"
    return Call(["-d", moment, "+" + form], env={"TZ": pick(ZONES)})


def words():
    def n(low, high):
        return rnd.randint(low, high)

    months = ["jan", "February", "Mar", "apr", "May", "june", "JUL", "Aug.", "sept", "Oct", "november", "Dec"]
    units = ["year", "month", "months", "week", "weeks", "day", "days", "hour", "hours", "min", "minutes", "sec", "fortnight"]

    def day():
        year = pick([str(n(1971, 2100)), f"{n(0, 99):02}"])
        return pick(
            [
                f"{n(1971, 2100)}-{n(1, 12):02}-{n(1, 29):02}",
                f"{n(1, 12)}/{n(1, 28)}/{year}",
                f"{n(1971, 2100)}/{n(1, 12)}/{n(1, 28)}",
                f"{n(1, 30)} {pick(months)} {year}",
                f"{pick(months)} {n(1, 30)}",
                f"{pick(months)} {n(1, 30)}, {year}",
                f"{n(1, 30)}-{pick(months)}-{year}",
                f"{n(1971, 2100)}{n(1, 12):02}{n(1, 28):02}",
                f"{n(1971, 2100)}-{n(1, 12):02}-{n(1, 28):02}T{n(0, 23):02}:{n(0, 59):02}",
            ]
        )

    def item():
        kind = rnd.random()
        if kind < 0.3:
            return day()
        if kind < 0.5:
            clock = f"{n(0, 23):02}:{n(0, 59):02}"
            half = f"{n(1, 12)}:{n(0, 59):02} {pick(['am', 'PM', 'a.m.'])}"
            return pick([clock, f"{clock}:{n(0, 59):02}", half, f"{n(1, 12)}pm", f"{clock}:07.25", clock.replace(":", "")])
        if kind < 0.6:
            return pick(["UTC", "Z", "EST", "CET", "+0100", "-05:00", "UTC+2", "GMT-3", "JST", "EST DST", "-0330"])
        if kind < 0.72:
            return pick(["", "", "next ", "last ", "this ", "third "]) + pick(["mon", "Tuesday", "wed", "thurs", "Fri", "SUNDAY"])
        if kind < 0.95:
            return (
                pick([f"{n(0, 40)} ", f"+{n(0, 40)} ", f"-{n(0, 40)} ", "next ", "last ", "fifth ", ""])
                + pick(units)
                + pick(["", "", " ago"])
            )
        return pick(["tomorrow", "yesterday", "today", "now", "(x)", "foo", "2001", "12"])

    phrase = " ".join(item() for _ in range(pick([1, 1, 2, 2, 2, 3])))
    if chance(0.05):
        phrase = f'TZ="{pick(ZONES)}" {phrase}'
    return Call(["-d", phrase, "+%F %T %z"], env={"TZ": pick(ZONES[:4])})


# === files ====================================================================

NAMES = ["a", "b", "c.c", "x.o", "A", "a b", "é", ".h", "ab", "it's", "B.c"]


def forest(links=True, pipes=True):
    """What makes a tree called t, the same one every time, and the names in it."""
    plan = []

    def grow(at, depth):
        for name in rnd.sample(NAMES, rnd.randint(0 if depth else 2, 6)):
            path = f"{at}/{name}"
            kind = rnd.random()
            age = pick([0, 30, 59, 61, 3600, 86399, 86401, 2 * 86400 + 5, 30 * 86400])
            if kind < 0.35 and depth < 3:
                plan.append((path, "dir", pick([0o755, 0o700, 0o1777, 0o2755]), age))
                grow(path, depth + 1)
            elif kind < 0.5 and links:
                plan.append((path, "link", pick(["a", "../a", "nope", ".", "..", "../b/c.c", "x.o", name]), age))
            elif kind < 0.54 and pipes:
                plan.append((path, "pipe", 0o644, age))
            else:
                mode = pick([0o644, 0o755, 0o600, 0o4755, 0o400, 0o664, 0o1644, 0o000])
                plan.append((path, pick([0, 0, 1, 3, 511, 512, 513, 1024, 5000, 20000]), mode, age))

    grow("t", 0)

    def make(at):
        os.mkdir(f"{at}/t")
        for path, kind, how, _ in plan:
            path = f"{at}/{path}"
            if kind == "dir":
                os.mkdir(path)
            elif kind == "link":
                os.symlink(how, path)
            elif kind == "pipe":
                os.mkfifo(path)
            else:
                with open(path, "wb") as f:
                    f.write(b"x" * kind)
        # from below, or a folder would get a new time from what is made in it
        for path, kind, how, age in reversed([("t", "dir", 0o755, 7000), *plan]):
            if kind not in ("link", "dir"):
                os.chmod(f"{at}/{path}", how)
            os.utime(f"{at}/{path}", (NOW - age, NOW - age), follow_symlinks=False)
            if kind == "dir":
                os.chmod(f"{at}/{path}", how)

    return make, [path for path, *_ in plan] or ["t"]


def find():
    def name():
        return pick(["*", "a*", "*.c", "?", "[ab]*", "*b", ".*", "[!a]*", "a?b", "A", "*.[co]", "\\*", "é"])

    def count(most):
        return pick(["", "+", "-"]) + str(rnd.randint(0, most))

    def test(depth):
        kind = rnd.random()
        if kind < 0.1:
            return ["!", *test(depth + 1)]
        if kind < 0.2 and depth < 2:
            return ["(", *tests(depth + 1), ")"]
        return pick(
            [
                [pick(["-name", "-iname"]), name()],
                [pick(["-path", "-ipath"]), pick(["*/a/*", "./a*", "*b", "*/[ab]*", "t/*"])],
                ["-type", pick(["f", "d", "l", "p", "f,d", "l,f"])],
                ["-xtype", pick("fdlp")],
                ["-size", count(5) + pick(["", "c", "k", "w", "b"])],
                ["-empty"],
                ["-perm", pick(["644", "-644", "/222", "u+x", "-u+x", "/u+s", "-g+w,o+r", "a=r", "0", "-0", "/0", "1777"])],
                [pick(["-mtime", "-mmin"]), pick(["", "+", "-"]) + str(pick([0, 1, 2, 3, 29, 1440, 30]))],
                ["-links", count(3)],
                [pick(["-regex", "-iregex"]), pick([".*a", ".*/[ab]", ".*\\(a\\|b\\)", ".*/a+", ".*\\.c", "t/.*b"])],
                ["-lname", name()],
                ["-prune"],
                [pick(["-true", "-false"])],
            ]
        )

    def tests(depth):
        out = test(depth)
        for _ in range(rnd.randint(0, 2)):
            out += pick([[], [], ["-a"], ["-o"], ["-o"]]) + test(depth)
        return out

    args = pick([[], [], [], ["-L"], ["-H"], ["-P"]]) + pick([["t"], ["t"], ["t"], ["t/"], ["./t"], ["t", "nofile"]])
    args += ["-maxdepth", str(rnd.randint(0, 3))] if chance(0.2) else []
    args += ["-mindepth", str(rnd.randint(0, 3))] if chance(0.2) else []
    args += ["-depth"] if chance(0.1) else []
    args += tests(0)
    if chance(0.4):
        args += pick([[], [], ["-o"]]) + pick(
            [
                ["-print"],
                ["-printf", pick(["%p %s\\n", "%f|%h|%P|%H\\n", "%d %y %Y %l\\n", "%m %M %n\\n", "%Tc %TH:%TM\\n", "%-10f|%10s\\n"])],
                ["-exec", "echo", "X", "{}", "y{}z", ";"],
                ["-exec", "printf", "%s\\n", "{}", "+"],
                ["-execdir", "echo", "{}", ";"],
                ["-exec", "false", "{}", pick(";+")],
                ["-fprint", "out"],
                ["-delete"],
            ]
        )
    call = Call(args)
    call.tree = forest()[0]
    call.sort = True
    return call


def du():
    # which of two names of a file is counted, and links that lead around,
    # are up to the order in a folder: there are none here
    make, names = forest(links=False)
    args = []
    for _ in range(rnd.randint(0, 4)):
        args += pick([["-a"], ["-b"], ["-c"], ["-h"], ["--si"], ["-k"], ["-m"], ["-l"], ["-S"], ["-L"], ["-x"], ["-BM"], ["-B", "10"]])
        args += pick([[], ["--inodes"], ["-d", str(rnd.randint(0, 3))], ["-t", pick(["5000", "-5000", "10K"])], ["--time=ctime"][:0]])
        args += pick([[], [], ["--exclude=" + pick(["a", "*/a", "t/a", ".*", "é", "[ab]*"])], ["--time", "--time-style=+%s"]])
    args += pick([[], ["t"], ["t"], [pick(names)], [pick(names), "t"], ["t", pick(names)], ["nofile", "t"], ["t/", "t/."]])
    call = Call(args)
    call.tree = make
    call.sort = True
    return call


def stat_():
    make, names = forest()
    form = ""
    for _ in range(rnd.randint(1, 4)):
        flags = pick(["", "", "", "-", "0", "#", "-0", "+"]) + pick(["", "", "5", "12"]) + pick(["", "", "", ".2", ".5"])
        form += pick(["", " ", "|", "x"]) + "%" + flags + pick(list("aAbBdDfFghinNosrRtTuUGm") + ["Hd", "Ld", "%"])
        form += pick(["\\n", "\\t", "\\x41", "\\101", "\\\\"]) if chance(0.2) else ""
    args = [pick(["-c", "--printf="])]
    args = ["-c", form] if args == ["-c"] else ["--printf=" + form]
    args += (["-L"] if chance(0.2) else []) + rnd.sample([*names, "/dev/null", "nofile", "/etc/passwd", "/"], min(3, len(names)))
    # numbers of files are new every time
    call = Call([a.replace("i", "h") if a == form else a.replace("%i", "%h") for a in args])
    call.tree = make
    return call


def df():
    fields = ["source", "fstype", "itotal", "ipcent", "size", "pcent", "file", "target"]
    args = []
    for _ in range(rnd.randint(0, 3)):
        args += pick([["-a"], ["-h"], ["-H"], ["-k"], ["-l"], ["-P"], ["-T"], ["-BM"], ["-BMB"], ["-B1000"], ["--total"]])
        args += pick([[], ["-t", pick(["ext4", "tmpfs", "proc"])], ["-x", pick(["ext4", "tmpfs"])]])
    if chance(0.3):
        args += ["--output=" + ",".join(rnd.sample(fields, rnd.randint(1, 5)))]
    return Call(args + rnd.sample(["/", "/dev", "/dev/null", "/proc", "/etc/passwd", "/tmp", "nofile", ""], rnd.randint(0, 3)))


def chmod():
    make, names = forest()

    def change():
        out = "".join(pick("ugoa") for _ in range(pick([0, 0, 1, 1, 2])))
        for _ in range(pick([1, 1, 1, 2])):
            out += pick("+-=") + pick(["".join(pick("rwxXst") for _ in range(rnd.randint(0, 3))), pick("ugo"), "%o" % rnd.randrange(512)])
        return out

    mode = "%0*o" % (pick([1, 3, 4, 5]), rnd.randrange(0o10000)) if chance(0.3) else ",".join(change() for _ in range(pick([1, 1, 2, 3])))
    args = some("R", 0.4) + pick([[], ["-v"], ["-c"], ["-f"], ["-vf"]]) + [mode]
    call = Call(args + rnd.sample([*names, "t", "nofile"], rnd.randint(1, min(3, len(names)))))
    call.tree = make
    call.sort = True
    return call


def chown(owners=("0", "root", "root:root", "daemon:", "1:1", ":bin", ":", "", "lp:7", "70000", "+5:+7", "foo", "1:", "daemon.bin")):
    make, names = forest()
    args = []
    for _ in range(rnd.randint(0, 3)):
        args += pick([["-R"], ["-R"], ["-v"], ["-c"], ["-f"], ["-h"], ["-H"], ["-L"], ["-P"], ["--dereference"]])
    call = Call([*args, pick(owners), *rnd.sample([*names, "t", "nofile"], rnd.randint(1, min(3, len(names))))])
    call.tree = make
    call.sort = True
    return call


def chgrp():
    return chown(("0", "bin", "root", "", "7", "foo", "1:2", "70001"))


# === commands that start others ===============================================


def env():
    args = []
    for _ in range(rnd.randint(0, 3)):
        args += pick([["-i"], ["-"], ["-u", "A"], ["-uB"], ["--unset=HOME"], ["-0"], ["-u", "NO"], ["-C", "/tmp"], ["--chdir=/nowhere"]])
    if chance(0.3):
        parts = ["a", "b ", '"', "'", "\\n", "\\_", "\\c", "${A}", "${NO}", "$A", " ", "X=1 ", "#", "printf ", "%s\\n ", '\\"', "-i "]
        args += ["-S", "".join(pick(parts) for _ in range(rnd.randint(1, 9)))]
    args += [pick(["A=2", "C=3", "B=", "C=x=y", "PATH=/nowhere"]) for _ in range(rnd.randint(0, 2))]
    args += pick([[], [], ["printf", "[%s]", "a", "b c"], ["sh", "-c", 'echo "$A-$B-$C"; exit 3'], ["nosuchcommand"], ["/etc/passwd"]])
    call = Call(args, env={"A": "1", "B": "b c"})
    call.sort = True
    return call


def xargs():
    given = ""
    for _ in range(rnd.randint(0, 8)):
        given += pick(["a", "bb", "c d", '"q r"', "'s  t'", "\\ x", "\\\\", "é", "END", "{}", "-n", '""', "0", "a\\\nb"])
        given += pick([" ", "\n", "\n", "\t", "  ", " \n", "\n\n", "\n ", ""])
    given += pick(['"open', "'", '"a\nb"', "\\"]) if chance(0.05) else ""
    args = pick([[], [], ["-n", str(rnd.randint(1, 4))], ["-L", str(rnd.randint(1, 3))], ["-I{}"], ["-i"], ["-n2", "-L1"]])
    args = args + pick(
        [[], [], [], ["-0"], ["-d", pick([",", "\\n", "a", "\\x20"])], ["-r"], ["-s", str(rnd.randint(10, 40))], ["-x"], ["-t"]]
    )
    command = pick(
        [
            [],
            ["echo"],
            ["printf", "<%s>\\n", "{}", "X{}Y"],
            ["sh", "-c", 'echo "$# $*"', "sh"],
            ["sh", "-c", "exit 1"],
            ["sh", "-c", "exit 255"],
            ["sh", "-c", "kill -9 $$"],
            ["nosuch"],
            ["/etc/passwd"],
        ]
    )
    return Call(args + command, stdin=(given.replace("\n", "\0") if chance(0.2) else given).encode())


# === comparing ================================================================

def in_order(lines=10, letters="abcAB1 ", width=4, p=0.85, end="\n"):
    """Lines that are sorted by their bytes, mostly."""
    made = [word(letters, width) for _ in range(rnd.randint(0, lines))]
    if chance(p):
        made.sort(key=lambda s: s.encode())
    return (end.join(made) + (end if made and chance(0.9) else "")).encode()


def two(first, second, stdin=b""):
    """Two files, one of which may be standard input."""
    if chance(0.15):
        return ["-", "f2"], {"f2": second}, first
    return ["f1", "f2"], {"f1": first, "f2": second}, stdin


def comm():
    zero = chance(0.1)
    end = "\0" if zero else "\n"
    names, files_, stdin = two(in_order(end=end), in_order(end=end))
    args = some("123") + (["-z"] if zero else [])
    if chance(0.2):
        args.append(pick(["--total", "--check-order", "--nocheck-order", "--output-delimiter=::", "--output-delimiter="]))
    return Call([*args, *names], files_, stdin)


def table(rows=8, sign=" ", p=0.9):
    """Lines with words, sorted by the first one."""
    made = []
    for _ in range(rnd.randint(0, rows)):
        made.append(sign.join(word("abAB1", 2) or ("x" if sign == " " else "") for _ in range(rnd.randint(1, 4))))
    if chance(p):
        made.sort(key=lambda s: s.split(sign)[0].encode())
    if sign == " " and chance(0.3):
        made = [m.replace(" ", pick(["  ", " \t"])) for m in made]
    return ("\n".join(made) + ("\n" if made and chance(0.9) else "")).encode()


def join():
    sign = pick([" ", " ", ",", ":"])
    names, files_, stdin = two(table(sign=sign), table(sign=sign))
    args = [] if sign == " " else ["-t", sign]
    for option in ["-a", "-v"]:
        if chance(0.25):
            args += [option, pick("12")]
    if chance(0.2):
        args.append("-i")
    if chance(0.2):
        args += ["-e", pick(["-", "none", ""])]
    if chance(0.2):
        args += pick([["-1", "2"], ["-2", "2"], ["-j", "2"], ["-1", "3", "-2", "1"]])
    if chance(0.35):
        args += ["-o", pick(["auto", "0", "1.1,2.1", "0,1.2,2.2", "2.4 0", "1.3,1.3,0"])]
    if chance(0.15):
        args.append(pick(["--header", "--check-order", "--nocheck-order"]))
    return Call([*args, *names], files_, stdin)


def paste():
    names = [pick(["a", "b", "c", "-"]) for _ in range(rnd.randint(0, 4))]
    args = some("s") + some("z", 0.1)
    if chance(0.5):
        args += ["-d", pick([",", ",;", "\\t", "\\n", "\\0", "ab\\0c", "\\\\", "", "x\\,"])]
    return Call([*args, *names], {n: text(5) for n in "abc"}, text(7))


def nl():
    lines = [pick(["a", "b c", "", "", " ", "\\:\\:\\:", "\\:\\:", "\\:", "x1", "::", "é"]) for _ in range(rnd.randint(0, 14))]
    args = []
    for option, values in {
        "-b": ["a", "t", "n", "pa", "p^[bx]", "p\\(1\\|c\\)"],
        "-h": ["a", "t", "n"],
        "-f": ["a", "t", "n"],
        "-d": ["::", ":", "", "ab"],
        "-i": ["1", "2", "10", "-3", "0"],
        "-l": ["1", "2", "3"],
        "-n": ["ln", "rn", "rz"],
        "-s": [":", "", " | ", "é"],
        "-v": ["0", "1", "-5", "99", "12345678"],
        "-w": ["1", "3", "10"],
    }.items():
        if chance(0.18):
            args += [option, pick(values)]
    args += some("p", 0.2)
    body = ("\n".join(lines) + ("\n" if lines and chance(0.9) else "")).encode()
    return Call(args, {}, body) if chance(0.5) else Call([*args, "f", "g"], {"f": body, "g": text(4)})


def tac():
    args = some("b")
    body = [text(), b"a::b::c", b"::a::::b::", b":::", b"", b"\n\n", b"aXbXXc"]
    if chance(0.5):
        args += ["-s", pick(["::", "X", "a", "\n\n", "b", ":"])]
    return Call([*args, *pick([[], ["f"], ["f", "g"]])], {"f": pick(body), "g": pick(body)}, pick(body))


def rev():
    return Call(pick([[], ["f"], ["f", "g"]]), {"f": text(), "g": text()}, text())


def fold():
    letters = "ab  \tAB01-." + ("\b\r" if chance(0.2) else "")
    args = some("bs", 0.4)
    if chance(0.8):
        args += pick([["-w", str(rnd.randint(1, 20))], [f"-{rnd.randint(1, 20)}"]])
    return Call([*args, *pick([[], ["f"], ["f", "g"]])], {n: text(4, letters, 40) for n in "fg"}, text(4, letters, 40))


STOPS = ["1", "4", "3", "2,5", "2,5,9", "4 8 13", "3,/4", "3,+4", "/5", "5,3", "0", "x", "2,3,4,5"]


def expand():
    letters = "ab  \t\t" + ("\b" if chance(0.1) else "")
    args = some("i")
    if chance(0.6):
        args += ["-t", pick(STOPS)]
    elif chance(0.2):
        args.append(pick(["-4", "-3,7"]))
    return Call([*args, *pick([[], ["f"], ["f", "g"]])], {n: text(5, letters, 20) for n in "fg"}, text(5, letters, 20))


def unexpand():
    letters = "ab     \t" + ("\b" if chance(0.1) else "")
    args = some("a", 0.4)
    if chance(0.5):
        args += ["-t", pick(STOPS)]
    if chance(0.1):
        args.append("--first-only")
    return Call([*args, *pick([[], ["f"], ["f", "g"]])], {n: text(5, letters, 24) for n in "fg"}, text(5, letters, 24))


def split():
    many = chance(0.15)
    body = text(700 if many else 30, "ab \t1", 4 if many else 12)
    way = pick(["-l", "-b", "-C", "-n", ""])
    args = []
    if way == "-l":
        args = [way, str(rnd.randint(1, 5))] if not many else [way, "1"]
    elif way == "-n":
        args = [way, pick(["", "", "l/", "r/"]) + pick(["", "", "1/", "2/"]) + str(rnd.randint(1, 30 if chance(0.2) else 5))]
    elif way:
        args = [way, pick(["1", "3", "10", "17", "1K", "1kB", "1b"])] if len(body) < 300 else [way, pick(["50", "100", "1K"])]
    args += some("dxe", 0.15)
    if chance(0.2):
        args += ["-a", pick(["1", "2", "3"])]
    if chance(0.15):
        args.append("--additional-suffix=.txt")
    if chance(0.1):
        # not a: GNU's names are then odd, x0a, x0e, x10
        args.append(pick(["--numeric-suffixes=5", "--hex-suffixes=5", *([] if way == "-n" else ["--numeric-suffixes=98"])]))
    if chance(0.1):
        args += ["-t", pick(["a", "\\0", " "])]
    if chance(0.1):
        args.append("--filter=cat > got.$FILE")
    if chance(0.2):
        args.append("--verbose")
    names = pick([[], ["-"], ["f"], ["f", "part-"], ["-", "y"]])
    return Call([*args, *names], {"f": body}, body)


def od():
    body = bytes(rnd.choice([0, 0, 0, 65, 98, 10, 9, 32, 127, 128, 200, 255, rnd.randint(0, 255)]) for _ in range(rnd.choice([0, 1, 5, 16, 17, 40, 70])))
    if chance(0.3):
        body = body[:16] * 4 + body
    args = []
    for _ in range(rnd.choice([0, 1, 1, 1, 2, 3])):
        if chance(0.5):
            args += ["-t", "".join(pick(["a", "c", "d1", "d2", "d4", "d8", "o1", "o2", "o4", "o8", "u1", "u2", "u4", "u8", "x1", "x2", "x4", "x8", "f4", "f8", "fF", "fD", "x", "dC", "xL", "uS", "d"]) + ("z" if chance(0.2) else "") for _ in range(rnd.choice([1, 1, 2])))]
        else:
            args.append("-" + pick("abcdfilosx"))
    if chance(0.4):
        args += ["-A", pick("doxn")]
    if chance(0.2):
        args += ["-j", pick(["1", "3", "0x10", "010", "20", "1b"])]
    if chance(0.2):
        args += ["-N", pick(["0", "1", "7", "16", "0x20", "100"])]
    if chance(0.2):
        args += [pick(["-w8", "-w24", "-w32", "-w", "-w3", "-w1", "-w16"])]
    if chance(0.1):
        args.append(pick(["--endian=big", "--endian=little"]))
    if chance(0.1):
        args += [pick(["-S2", "-S", "-S4"])]
    args += some("v", 0.2)
    return Call([*args, *pick([[], ["f"], ["f", "g"]])], {"f": body, "g": b"abc\0\1defghij\0"}, body)


def strings():
    def noise():
        return b"".join(pick([b"\0", b"\1\2", b"\xff", b"abc", b"hello", b"\t", b" x ", b"\n", b"longer text", b"\x7f"]) for _ in range(rnd.randint(0, 12)))

    args = []
    if chance(0.5):
        args += pick([["-n", "3"], ["-6"], ["-n", "1"], ["-n12"]])
    if chance(0.5):
        args += ["-t", pick("dox")]
    if chance(0.2):
        args.append("-f")
    if chance(0.2):
        args.append("-a")
    return Call([*args, *pick([["f"], ["f", "g"]])], {"f": noise(), "g": noise()})


def base64():
    body = rnd.randbytes(rnd.choice([0, 1, 2, 3, 4, 5, 57, 58, 100, 300]))
    if chance(0.5):
        args = pick([[], ["-w", "0"], ["-w", "10"], ["-w", "1"], ["-w76"]])
        return Call([*args, *pick([[], ["f"]])], {"f": body}, body)
    letters = "ABab01+/="
    coded = pick(["", "YQ==", "YWI=", "YWJj", "YWJjZA==", "YWJj\nZA==\n", "YQ==YQ==", "YQ", "YQ=", "Y", "Y===", "YR==", "=", "!YWJj", "YW Jj", "YWJjZ", "".join(rnd.choices(letters, k=rnd.randint(1, 12)))])
    return Call(["-d", *some("i", 0.3)], {}, coded.encode())


def base32():
    body = rnd.randbytes(rnd.choice([0, 1, 2, 3, 4, 5, 6, 50, 100]))
    if chance(0.5):
        return Call([*pick([[], ["-w", "0"], ["-w", "10"]]), *pick([[], ["f"]])], {"f": body}, body)
    coded = pick(["", "ME======", "MFRA====", "MFRGG===", "MFRGGZA=", "MFRGGZDF", "MFRGGZDFMY======", "ME", "ME=====", "M=======", "mfrgg===", "MF======", "1", "ME======\nME======"])
    return Call(["-d", *some("i", 0.3)], {}, coded.encode())


def tsort():
    # without circles: whose words come first there is GNU's own choice
    words_ = [str(n) for n in range(rnd.randint(1, 9))]
    pairs = []
    for _ in range(rnd.randint(0, 12)):
        a, b = sorted(rnd.choices(words_, k=2))
        pairs.append(f"{a}{pick([' ', '  ', chr(10), chr(9)])}{b}")
    body = pick([" ", "\n"]).join(pairs) + pick(["", "\n", "\n x" if chance(0.2) else ""])
    return Call(pick([[], ["f"], ["-"]]), {"f": body.encode()}, body.encode())


def expr():
    def value():
        return pick(["0", "1", "-3", "12", "007", "99999999999999999999", "", "abc", "ab1", "-", "+5", "a b", "é", "-0"])

    def some_of(depth):
        if depth == 0 or chance(0.3):
            return [value()]
        kind = rnd.random()
        if kind < 0.65:
            return [*some_of(depth - 1), pick(["+", "-", "*", "/", "%", "<", "<=", "=", "==", "!=", ">", ">=", "|", "&"]), *some_of(depth - 1)]
        if kind < 0.75:
            return ["(", *some_of(depth - 1), ")"]
        if kind < 0.87:
            return [value(), ":", pick(["a", ".*", "[a-z]*", "\\(.\\)", "a\\(.*\\)", "\\(b\\)*", "x*", "b", "^a", "\\([0-9]*\\)", "a\\|ab"])]
        return pick([["length", value()], ["index", value(), pick(["b", "1a", "é", ""])], ["substr", value(), pick(["1", "2", "0", "x"]), pick(["1", "2", "9", "-1"])], ["match", value(), "[a-z]*"], ["+", pick(["length", "(", "a"])]])

    args = some_of(rnd.randint(0, 3))
    if chance(0.05):
        args = args[:-1]
    if chance(0.05):
        args.insert(rnd.randint(0, len(args)), pick(["(", ")", "1", "+"]))
    if args and args[0] in ["-", "--", "--help", "--version"]:
        args = ["1"]
    return Call(args, {})


def printf():
    form = "".join(pick(["%s", "%d", "%5d", "%-5s|", "%05d", "%x", "%o", "%X", "%c", "%%", "\\n", "\\t", "a", " ", "%.2f", "%e", "%g", "%b", "%.3s", "%i", "%u", "\\101", "%+d", "%#x"]) for _ in range(rnd.randint(1, 5)))
    values = [pick(["1", "-5", "abc", "", "0x1f", "010", "3.5", "a\\nb", "'a", "42", "1e3"]) for _ in range(rnd.randint(0, 5))]
    return Call([form, *values], {})


def test():
    names = ["f", "empty", "d", "missing", "", "/dev/null", "/tmp"]
    one = lambda: [pick(["-e", "-f", "-d", "-s", "-r", "-w", "-x", "-c", "-b", "-p", "-S", "-L", "-h", "-k", "-u", "-g", "-O", "-G"]), pick(names)]
    two = lambda: [pick(["1", "02", "-1", " 3 ", "a", ""]), pick(["=", "!=", "-eq", "-ne", "-lt", "-gt", "-ge", "-le"]), pick(["1", "2", "-1", "a", ""])]
    three = lambda: [pick(names), pick(["-ef", "-ef"]), pick(names)]
    simple = lambda: pick([one, one, two, two, three, lambda: ["-n", pick(["", "a"])], lambda: ["-z", pick(["", "a"])], lambda: [pick(["", "a"])]])()
    args = simple() if chance(0.95) else [pick(["-n", "!", "("])]
    if chance(0.25):
        args = ["!", *args]
    if chance(0.2):
        args = [*args, pick(["-a", "-o"]), *simple()]
    return Call(args, {"f": b"abc", "empty": b"", "d": None})


def sums(kind="sha256", name=None):
    names = ["f", "g", "missing", "d", "-", "a b", "back\\slash", "new\nline"]
    contents = {n: rnd.randbytes(rnd.choice([0, 3, 55, 56, 64, 100, 111, 112, 200])) for n in names if n not in ["missing", "d", "-"]}
    cksum = name == "cksum"
    if chance(0.5):
        args = [pick(["-z", "--tag", "--untagged"] if cksum else ["-b", "-t", "--tag", "-z"])] if chance(0.5) else []
        return Call([*args, *rnd.sample(names, rnd.randint(0, 4))], {**contents, "d": None}, b"typed")
    lines = []
    for _ in range(rnd.randint(1, 5)):
        n = pick(names)
        sum_ = getattr(hashlib, kind)(contents.get(n, b"typed") if chance(0.8) else b"other").hexdigest()
        if chance(0.1):
            sum_ = sum_.upper()
        shown = n.replace("\\", "\\\\").replace("\n", "\\n")
        front = "\\" if shown != n else ""
        lines.append(front + (f"{kind.upper()} ({shown}) = {sum_}" if chance(0.4) else f"{sum_}{pick(['  ', ' *', '  ', '  ', ' '])}{shown}"))
        if chance(0.2):
            lines.append(pick(["", "# note", "nonsense", sum_, sum_ + " ", sum_[1:] + "  f", f"{kind.upper()} (f) {sum_}", "  " + lines[-1], f"{kind.upper()}(f)= {sum_}"]))
    body = "\n".join(lines) + pick(["\n", ""])
    if chance(0.1):
        body = body.replace("\n", "\r\n")
    args = ["-c", *[o for o in ["-w", "--quiet", "--status", "--strict", "--ignore-missing"] if chance(0.2)]]
    return Call([*args, *pick([["list"], [], ["list", "list"]])], {**contents, "d": None, "list": body.encode()}, body.encode())


def md5sum():
    return sums("md5")


def csplit():
    lines = rnd.randint(0, 25)
    body = "".join(f"{pick(['a', 'b', 'c', ''])}{i}\n" for i in range(1, lines + 1)).encode()
    if chance(0.1):
        body = body[:-1]
    args = some("ksz", 0.25)
    if chance(0.15):
        args += ["-f", pick(["p", "one-"])]
    if chance(0.15):
        args += ["-n", pick(["1", "3", "5"])]
    if chance(0.2):
        args += ["-b", pick(["%d", "%03x-", "%-4da", "%#o", "%.3d.txt", "%5.2X", "%%%u%%", "%#x", "%", "x", "%s", "%d%d"])]
    if chance(0.25):
        args.append("--suppress-matched")
    places = []
    at = 0
    for _ in range(rnd.randint(1, 4)):
        if chance(0.4):
            at += rnd.randint(1, 9)
            places.append(str(at))
        else:
            sign = pick("///%")
            places.append(sign + pick(["a", "b", "1", "^c", "5$", "a*1", "x"]) + sign + pick(["", "", "", "+1", "+3", "-1", "-2", "2"]))
        if chance(0.25):
            places.append(pick(["{*}", "{0}", "{1}", "{2}", "{4}"]))
    return Call([*args, pick(["f", "f", "-"]), *places], {"f": body}, body)


def fmt():
    def one():
        w = word("abcdeAB", 9) or "a"
        return pick(["", "", "", "", "", "(", "'"]) + w + pick(["", "", "", "", "", "", ".", ",", "!", ".)", ";", '."', "-"])

    lines = []
    sign = pick(["", "", "# ", "> ", " * "])
    for _ in range(rnd.randint(1, 5)):
        first = pick([0, 0, 2, 4, 8])
        other = pick([first, first, first, 0, 2, 3])
        for n in range(rnd.randint(1, 6)):
            blank = (" " * (first if n == 0 else other)).replace(" " * 8, pick(["\t", " " * 8]))
            words = pick([" ", " ", " ", "  ", "\t"]).join(one() for _ in range(rnd.randint(1, 14)))
            lines.append((sign if chance(0.95) else "") + blank + words + pick(["", "", "", " "]))
        if chance(0.7):
            lines.append(pick(["", "", sign, sign.strip(), "  "]))
    if chance(0.05):
        lines = [" ".join(one() for _ in range(2500))]
    body = "\n".join(lines) + ("\n" if chance(0.95) else "")
    args = some("cstu", 0.15)
    if chance(0.4):
        args += pick([["-w", str(rnd.randint(1, 90))], ["-w", "40"], ["-w", "2500"]])
    elif chance(0.2):
        args.insert(0, pick(["-30", "-60"]))
    if chance(0.15):
        args += ["-g", str(rnd.randint(1, 60))]
    if sign and chance(0.7):
        args += ["-p", pick([sign, sign, sign.strip(), " " + sign, "#"])]
    return Call([*args, *pick([[], ["f"], ["f", "-"]])], {"f": body.encode()}, body.encode())


def column():
    args = []
    body = text(12, "ab c\t,:é", 14)
    if chance(0.6):
        args.append("-t")
        if chance(0.4):
            args += ["-s", pick([",", ":", ",:", " ", "\t"])]
        if chance(0.3):
            args += ["-o", pick([" | ", "", ",", "é"])]
        names = []
        if chance(0.3):
            names = rnd.sample(["ONE", "TWO", "C", "D"], rnd.randint(1, 4))
            args += ["-N", ",".join(names)]
        if chance(0.2):
            args += ["-l", str(rnd.randint(1, 4))]
        if chance(0.3):
            args += ["-R", ",".join(pick(["1", "2", "3", "-1", "0"] + names) for _ in range(rnd.randint(1, 2)))]
        if chance(0.2):
            args += ["-H", ",".join(pick(["1", "2", "-"] + names) for _ in range(rnd.randint(1, 2)))]
        if chance(0.2):
            args += ["-O", ",".join(rnd.sample(["1", "2", "3"], rnd.randint(1, 3)))]
        if chance(0.2):
            args.append("-d")
        if chance(0.2):
            args.append("-J")
    else:
        if chance(0.6):
            args += ["-c", str(rnd.randint(1, 90))]
        if chance(0.4):
            args.append("-x")
    if chance(0.3):
        args.append("-L")
    return Call(args, {"f": body}, body) if chance(0.5) else Call(args + ["f"], {"f": body}, b"")


def bc():
    lib = chance(0.3)

    def number():
        return pick([str(rnd.randint(0, 12)), str(rnd.randint(0, 10 ** rnd.randint(1, 40))), f"{rnd.randint(0, 999)}.{rnd.randint(0, 10 ** rnd.randint(1, 12))}", f".{rnd.randint(0, 999)}", "0", "00.10", "FF", "A.8"])

    def value(depth):
        r = rnd.random()
        if depth <= 0 or r < 0.25:
            return number()
        if r < 0.45:
            return pick(["a", "b", "x1", "v[0]", "v[a>1]", "scale", ".", "last", "ibase", "obase"])
        if r < 0.8:
            sign = pick(["+", "-", "*", "/", "%", "+", "-", "*", "==", "<", ">=", "!=", "&&", "||"])
            return f"{value(depth - 1)}{sign}{value(depth - 1)}"
        if r < 0.86:
            return f"({value(depth - 1)})^{pick(['0', '1', '2', '3', '7', '-1', '-2'])}"
        if r < 0.92:
            return f"{pick(['length', 'scale', 'sqrt', 'f'] + (['s', 'c', 'a', 'e'] if lib and depth == 1 else []))}({number()})"
        return pick([f"-{value(depth - 1)}", f"({value(depth - 1)})", "a++", "--b", f"!{value(depth - 1)}", f"g({value(depth - 1)},v[])"])

    def statement(depth):
        r = rnd.random()
        if r < 0.45 or depth <= 0:
            return value(3)
        if r < 0.6:
            return f"{pick(['a', 'b', 'x1', 'v[1]', 'v[2]'])}{pick(['=', '=', '+=', '-=', '*=', '/='])}{value(2)}"
        if r < 0.66:
            return f"scale={rnd.randint(0, 30)}"
        if r < 0.69:
            return pick(["obase=16", "obase=2", "obase=10", "obase=100", "obase=7", "ibase=16", "ibase=A", "ibase=2", "obase=A"])
        if r < 0.76:
            return f"if({value(1)}) {statement(depth - 1)}" + (f" else {statement(depth - 1)}" if chance(0.4) else "")
        if r < 0.82:
            return f"for(i=0;i<{rnd.randint(0, 5)};i++) {statement(depth - 1)}"
        if r < 0.88:
            return "{" + ";".join(statement(depth - 1) for _ in range(rnd.randint(1, 3))) + "}"
        if r < 0.94:
            return f'print "a\\t",{value(1)},"\\n"'
        return pick(['"text"', "b=5;while(b>0){b-=2;if(b==1)break;b}", "1/0", "sqrt(-1)", "h(1)", "f()", "f(1,2)", "c"])

    lines = ["define f(x){auto a;a=x*2;if(a>9)return a;return(x)}", "define g(n,v[]){\nauto i,s\nfor(i=0;i<3;i++){\ns+=v[i]\nv[i]=n}\nreturn s\n}"]
    lines += [";".join(statement(2) for _ in range(rnd.randint(1, 2))) for _ in range(rnd.randint(1, 8))]
    return Call(["-l"] if lib else [], {}, ("\n".join(lines) + "\n").encode())


def ed():
    n = rnd.randint(0, 12)
    body = "".join(f"{pick(['a', 'b', 'ab', 'x y', 'aab', ''])}{i}{pick(['', '', 'a', '.', chr(9) + 'b', 'é'])}\n" for i in range(1, n + 1))

    def expression():
        return pick(["a", "b", "[0-9]", "^a", "$", "a*b", "1", "x", "\\(a\\)\\(.\\)", "[^a]", "zz", "", "."])

    def one():
        base = pick(["1", "2", "3", "5", "8", ".", "$", "", "0", "/" + expression() + "/", "?" + expression() + "?", "'a", "'b"])
        return base + pick(["", "", "", "+", "-", "+1", "-2", "+3", " 1"])

    def addresses():
        r = rnd.random()
        if r < 0.3:
            return ""
        if r < 0.6:
            return one()
        if r < 0.9:
            return one() + pick([",", ",", ";"]) + one()
        return pick([",", ";", "%", ",,", one() + ",", "," + one(), ";" + one(), "1,2," + one()])

    def substitute():
        sign = pick(["/", "/", ",", "|"])
        to = pick(["X", "&&", "", "%", "<\\1>", "\\&", "a\\\nb", "-"])
        return f"s{sign}{expression()}{sign}{to}" + pick([sign, sign + "g", sign + "2", sign + "p", sign + "gp", sign + "n", ""])

    def lines():
        return "".join(pick(["new", "a", "ab 1", "", "zz"]) + "\n" for _ in range(rnd.randint(0, 3))) + "."

    def command(depth):
        r = rnd.random()
        end = pick(["", "", "", "p", "n", "l"])
        if r < 0.2:
            return addresses() + pick(["p", "n", "l", "p", "", "="])
        if r < 0.4:
            return addresses() + pick(["d", "j", "d", "ka", "kb", "y", "x"]) + end
        if r < 0.5:
            return addresses() + pick(["m", "t"]) + pick([one(), "0", "$", ""]) + end
        if r < 0.6:
            return addresses() + pick(["a", "i", "c"]) + end + "\n" + lines()
        if r < 0.78:
            return addresses() + substitute()
        if r < 0.82:
            return "s" + pick(["", "g", "p", "2", "gp"])
        if r < 0.88:
            return "u"
        if r < 0.93 and depth:
            return addresses() + pick(["g", "v"]) + f"/{expression()}/" + "\\\n".join(pick(["p", "d", "s/a/Q/", "s/b/&&/p", "m0", "t.", ".,+1p", "j", "-p", "a\\\nnew\\\n.", "ka", "n", "="]) for _ in range(rnd.randint(1, 2)))
        return pick(["w", "w new", "1,2w new", "r other", "r none", "e other", "E other", "f", "f name", "q", "h", "H", "3z2", "z3", "wq", "zz", "ed", "f\nh", "W new", "2r other", "0r other", "# note", "w !cat", "r !echo hi", "!echo %", "!!"])

    script = "\n".join(command(1) for _ in range(rnd.randint(1, 12)))
    if chance(0.8):
        script += "\n,n\nQ"
    args = (["-s"] if chance(0.4) else []) + (["-v"] if chance(0.1) else []) + [pick(["f", "f", "f", "f", "none"])]
    return Call(args, {"f": body.encode(), "other": b"one\ntwo\n"}, (script + "\n").encode())


def pr():
    names = ["one", "two", "three"][: rnd.randint(1, 3)]
    files = {}
    signs = pick(["ab \t", "ab  ", "abcdefgh ", "a\tb", "ab c", "abcdefgh ijkl\f"])
    for name in names:
        lines = ["".join(pick(signs) for _ in range(rnd.randint(0, pick([5, 12, 40, 90])))) for _ in range(rnd.randint(0, pick([3, 12, 40, 150])))]
        files[name] = ("\n".join(lines) + ("\n" if lines and chance(0.95) else "")).encode()
    args = ["-D", "WHEN"]
    if chance(0.5):
        args += pick([["-l", str(rnd.randint(1, 30))], ["-l", str(rnd.randint(11, 30))], ["-t"], ["-t"], ["-T"], ["-t", "-l", "7"]])
    kind = rnd.random()
    if kind < 0.35:
        args += [f"-{rnd.randint(1, 5)}"] + some("a", 0.3)
    elif kind < 0.55:
        args += ["-m"]
    for text, often in ("-d", 0.1), ("-n", 0.25), ("-F", 0.1), ("-f", 0.05), ("-J", 0.06), ("-r", 0.05), ("-v", 0.05), ("-c", 0.05):
        if chance(often):
            args.append(text if text != "-n" else pick(["-n", "-n", "-n3", "-n:", "-n:2", "-n.7", "-n6"]))
    if chance(0.12):
        args.append(pick(["-e", "-e4", "-ea3", "-ea"]))
    if chance(0.12) and "\t" not in signs:
        args.append(pick(["-i", "-i4", "-i.", "-i.3"]))
    if chance(0.2):
        args.append(pick(["-s", "-s:", "-s|", "-S", "-S:", "-S, ", "-S | "]))
    if chance(0.2):
        args += pick([["-w", str(rnd.randint(45, 90))], ["-W", str(rnd.randint(45, 90))]])
    if chance(0.1):
        args += ["-o", str(rnd.randint(0, 12))]
    if chance(0.1):
        args += ["-h", pick(["", "A heading", "x" * 60])]
    if chance(0.1):
        args.append(pick(["+1", "+2", "+1:1", "+2:3", "+9"]))
    if chance(0.05):
        args += ["-N", str(rnd.randint(0, 2000))]
    # GNU's pr loses count of the columns when tabs of a text meet its own
    if any(a[:2] in ("-n", "-J", "-s", "-S", "-i") for a in args):
        files = {name: body.replace(b"\t", b"") for name, body in files.items()}
    return Call(args + names, files)


def dd():
    body = pick([rnd.randbytes(rnd.randint(0, 3000)), text(40, "abAB \t", 14), bytes(rnd.randint(0, 2000))])
    args = []
    if chance(0.7):
        args.append("if=f")
    if chance(0.5):
        args.append(pick(["of=out", "of=new", "of=out"]))
    if chance(0.4):
        args.append(f"bs={pick(['1', '7', '100', '512', '1k', '2x3', '1kB', '3w', '1b'])}")
    if chance(0.3):
        args += [f"ibs={rnd.randint(1, 300)}", f"obs={rnd.randint(1, 300)}"]
    small = pick(["", "", "B"])
    if chance(0.3):
        args.append(f"count={rnd.randint(0, 9)}{small}")
    if chance(0.3):
        args.append(f"skip={rnd.randint(0, 6)}{pick(['', '', 'B'])}")
    if chance(0.3) and "of=out" in args:
        # not in bytes: GNU's empties the file when that is less than a block
        args.append(f"seek={rnd.randint(0, 6)}")
    conv = rnd.sample(["lcase", "ucase", "swab", "sync", "noerror", "notrunc", "nocreat", "excl", "sparse", "block", "unblock", "ascii", "ebcdic", "ibm"], pick([0, 0, 1, 1, 2, 3]))
    if conv:
        args.append("conv=" + ",".join(conv))
    if chance(0.3) or "block" in conv or "unblock" in conv or "ascii" in conv:
        args.append(f"cbs={rnd.randint(1, 20)}")
    if chance(0.1):
        args.append(pick(["iflag=fullblock", "iflag=count_bytes,skip_bytes", "oflag=append", "status=none", "bs=0", "count=x", "foo=1"]))
    return Call(args, {"f": body, "out": text(12)}, body)


def sha1sum():
    return sums("sha1")


def sha224sum():
    return sums("sha224")


def sha256sum():
    return sums("sha256")


def sha384sum():
    return sums("sha384")


def sha512sum():
    return sums("sha512")


def cksum():
    kind = pick(["md5", "sha1", "sha256", "sha512"])
    if chance(0.6):
        call = sums(kind, "cksum")
        if "-c" not in call.args or chance(0.5):
            call.args = ["-a", kind, *call.args]
        return call
    args = pick([[], ["-a", "crc"], ["-a", "bsd"], ["-a", "sysv"]])
    return Call([*args, *rnd.sample(["f", "g", "-", "missing"], rnd.randint(0, 3))], {n: rnd.randbytes(rnd.randint(0, 3000)) for n in "fg"}, b"typed")


COMMANDS = {
    f.__name__.rstrip("_"): f
    for f in [
        *(head, tail, uniq, wc, sort, cut, tr, cmp, diff, sed, awk, date, words, find, du, df),
        *(stat_, chmod, chown, chgrp, env, xargs),
        *(comm, join, paste, split, csplit, fmt, pr, dd, column, bc, ed, nl, tac, rev, fold, expand, unexpand),
        *(od, strings, base64, base32, tsort, expr, printf, test, patch),
        *(md5sum, sha1sum, sha224sum, sha256sum, sha384sum, sha512sum, cksum),
    ]
}
PROGRAMS = {"words": "date", "awk": "awk"}
SYSTEM = {"awk": "gawk"}


def run(program, call):
    """Exit status, output and what is in the directory afterwards; and stderr."""
    at = tempfile.mkdtemp(prefix="compare")
    try:
        for name, content in call.files.items():
            if content is None:
                os.mkdir(f"{at}/{name}")
                continue
            with open(f"{at}/{name}", "wb") as f:
                f.write(content)
        if call.tree:
            call.tree(at)
        try:
            done = subprocess.run([program, *call.args], input=call.stdin, capture_output=True, cwd=at, env={**ENV, **call.env}, timeout=5)
        except subprocess.TimeoutExpired:
            return ("it does not end", b"", {}), b""
        left = {}
        for folder, dirs, names in os.walk(at):
            for name in dirs + names:
                path = f"{folder}/{name}"
                about = os.lstat(path)
                content = b""
                if stat.S_ISREG(about.st_mode) and not call.tree:
                    with open(path, "rb") as f:
                        content = f.read()
                left[path[len(at) + 1 :]] = (oct(about.st_mode), about.st_uid, about.st_gid, content)
        out = done.stdout
        if call.sort:
            out = b"\n".join(sorted(out.split(b"\n")))
        return (done.returncode, out, left), done.stderr
    finally:
        subprocess.run(["chmod", "-R", "u+rwx", at], stderr=subprocess.DEVNULL)
        shutil.rmtree(at)


def main():
    if len(sys.argv) < 3 or sys.argv[2] not in COMMANDS:
        sys.exit(f"{__doc__}\ncommands: {' '.join(COMMANDS)}")
    ours, command = sys.argv[1:3]
    seed, count, show = [int(a) for a in sys.argv[3:6]] + [1, 300, 3][len(sys.argv) - 3 :]
    rnd.seed(seed)
    name = PROGRAMS.get(command, command)
    different = 0
    for i in range(count):
        call = COMMANDS[command]()
        both = [f"{os.environ.get('UNIX_SYSTEM', '/usr/bin')}/{SYSTEM.get(name, name)}", os.path.abspath(f"{ours}/{name}")]
        # what depends on the time gets a second chance
        for _ in range(2):
            (one, said), (two, says) = (run(program, call) for program in both)
            if one == two:
                break
        else:
            different += 1
            if different <= show:
                print(f"--- {i}: {name} {call.args}")
                print(f"  files {call.files}\n  input {call.stdin}\n  environment {call.env}")
                print(f"  GNU  {one[0]} {one[1]}\n       {said}\n  ours {two[0]} {two[1]}\n       {says}")
                for path in sorted({*one[2], *two[2]}):
                    if one[2].get(path) != two[2].get(path):
                        print(f"  {path}: {one[2].get(path)} and {two[2].get(path)}")
    print(f"{command}, seed {seed}: {count} calls, {different} differ")


if __name__ == "__main__":
    main()
