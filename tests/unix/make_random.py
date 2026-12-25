#!/usr/bin/env python3
"""Compares our make with GNU make on makefiles that chance has written.

    tests/unix/make_random.py OURS [--gnu /usr/bin/make] [--seed N] [--count N] [text|rules]

`text` makes variables and calls of functions inside one another. `rules`
makes files that depend on one another, with patterns, two colons, phony
ones and so on, runs make a few times with different options, and changes
files between the runs. What both print, how they end and which files are
there afterwards has to be the same. Time is counted by the recipes
themselves, so that no two files are equally old by chance.

By hand, not part of the suites: the machine needs GNU make 4.3.
"""
import argparse
import difflib
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile

WORDS = ["a", "b.c", "foo.o", "x/y.c", "dir/", "", ".hid", "a%b", "%", "c.c", "foo.c", "bar.h", "1", "2", "3", "-1x", "a:b", "x=y", "\\", "a\\%b", "..", "/", "//x", "q\\\\%.c"]
PATS = ["%.c", "%.o", "%", "a%", "foo%", "%b", "a", "x/%", "\\%", "%%", "a\\%b", ".c", ""]


def text_makefile(r):
    names = [f"V{i}" for i in range(6)]

    def words(n=4):
        return r.choice([" ", "  ", "\t"]).join(r.choice(WORDS) for _ in range(r.randrange(n)))

    def expr(depth):
        if depth <= 0 or r.random() < 0.2:
            return words() if r.random() < 0.6 else r.choice([f"$({r.choice(names)})", f"${{{r.choice(names)}}}", "$1", "$(1)", "$(2)", "$$", "$(nope)"])
        e = lambda: expr(depth - 1)
        o, c = r.choice([("$(", ")"), ("$(", ")"), ("${", "}")])
        kind = r.randrange(24)
        n = r.choice(names)
        body = [
            lambda: f"subst {r.choice(['a', '.c', 'x', ' ', e()])},{e()},{e()}", lambda: f"patsubst {r.choice(PATS)},{r.choice(PATS)},{e()}",
            lambda: f"strip {e()}", lambda: f"findstring {r.choice(['a', '.c', e()])},{e()}", lambda: f"filter {r.choice(PATS)} {r.choice(PATS)},{e()}",
            lambda: f"filter-out {r.choice(PATS)} {r.choice(PATS)},{e()}", lambda: f"sort {e()}", lambda: f"word {r.randrange(1, 4)},{e()}",
            lambda: f"wordlist {r.randrange(1, 4)},{r.randrange(4)},{e()}", lambda: f"words {e()}", lambda: f"firstword {e()}", lambda: f"lastword {e()}",
            lambda: f"{r.choice(['dir', 'notdir', 'suffix', 'basename'])} {e()}", lambda: f"{r.choice(['addsuffix', 'addprefix', 'join'])} {e()},{e()}",
            lambda: f"if {e()},{e()}" + (f",{e()}" if r.random() < 0.6 else ""), lambda: f"{r.choice(['or', 'and'])} {e()},{e()},{e()}",
            lambda: f"foreach {r.choice(['i', n])},{e()},{r.choice(['$i', '$(i)x', e()])}", lambda: f"call {n},{e()},{e()}",
            lambda: f"{r.choice(['value', 'origin', 'flavor'])} {n}", lambda: f"{n}:{r.choice(PATS)}={r.choice(PATS)}", lambda: f"abspath {e()}",
            lambda: f"eval {r.choice(names)} {r.choice(['=', ':=', '+=', '?='])} {e()}", lambda: f"call {r.choice(['subst', 'word', 'sort', 'patsubst', 'if'])},{e()},{e()},{e()}",
            lambda: f"{n}",
        ][kind]()
        return o + body + c

    out = []
    for i, n in enumerate(names):
        op = r.choice(["=", "=", ":=", "+=", "?=", "::="])
        # only what is further down may be used, so nothing calls itself for ever
        below = names[i + 1:]
        text = expr(3)
        for other in names[: i + 1]:
            text = text.replace(f"({other}", f"({below[0] if below else 'nope'}").replace("{" + other, "{" + (below[0] if below else "nope")).replace(f"call {other}", "call nope")
        text = re.sub(r"eval V\d", "eval W", text)
        out.append(f"{n} {op} {text}")
        if r.random() < 0.2:
            out.append(f"{n} += {words()}")
    for _ in range(12):
        out.append("$(info [" + re.sub(r"eval V\d", "eval W", expr(4)) + "])")
    out.append("all: ; @:")
    return "\n".join(out) + "\n"


def rules_makefile(r):
    files = [f"f{i}" for i in range(r.randrange(4, 10))]
    ext = lambda f: f + r.choice(["", "", ".o", ".x"])
    out = [r.choice(["", ".SECONDARY:\n", ".INTERMEDIATE: f3 f4.o\n", ".DELETE_ON_ERROR:\n", ".SECONDEXPANSION:\n", ".PRECIOUS: %.y\n", ""]) + "V = v\nLINK.o = @echo linking $@ from $^; ../tick $@ \\#"]
    out.append("all: " + " ".join(ext(r.choice(files)) for _ in range(r.randrange(1, 4))))
    sources = set()
    for i, f in enumerate(files):
        later = files[i + 1:]
        deps = [ext(r.choice(later)) for _ in range(r.randrange(4))] if later else []
        order = [ext(r.choice(later))] if later and r.random() < 0.2 else []
        colon = r.choice([":"] * 6 + ["::"])
        name = ext(f)
        right = " ".join(deps) + (" | " + " ".join(order) if order else "")
        recipe = r.choice([
            "\t@echo '$@: $^ ($<) [$?] {$|} $*'; ../tick $@", "\t@echo '$@: $+ [$?] $V'; ../tick $@", "\t@echo 'only said $@'", "\t../tick $@\n\t@echo after $@",
            "\t@../tick $@\n\tfalse", "\t-false\n\t@../tick $@", "", "\t@:", "\t@echo '$@'; ../tick $@; exit 3"])
        if r.random() < 0.15:
            recipe = "\t+" + recipe[1:] if recipe else recipe
        out.append(f"{name}{colon} {right}" + ("\n" + recipe if recipe else ("" if r.random() < 0.7 else " ;")))
        if colon == "::" and r.random() < 0.6:
            out.append(f"{name}:: {ext(r.choice(later)) if later else ''}\n\t@echo 'more $@ [$?]'; ../tick $@")
        if r.random() < 0.2 and later:
            out.append(f"{name}{colon} {ext(r.choice(later))}")
        if r.random() < 0.15:
            out.append(f"{name}: V = for-{name}")
        if r.random() < 0.12:
            out.append(f".PHONY: {name}")
    for _ in range(r.randrange(4)):
        a, b = r.choice([(".o", ".x"), (".o", ".y"), (".y", ".z"), (".x", ".z"), ("", ".z"), (".x", ".y"), (".y", ""), (".o", "")])
        c = r.choice(["", "", "", " %.x", " | f9", " f9"])
        out.insert(r.randrange(1, len(out)), f"%{a}: %{b}{c}\n\t@echo 'pattern $@ from $^ stem $*'; ../tick $@")
    if r.random() < 0.2:
        out.append("%.pp %.qq: %.z\n\t@echo 'both $*'; ../tick $*.pp $*.qq\nf1: f7.pp f7.qq")
    if r.random() < 0.15:
        out.append(".DEFAULT:\n\t@echo 'default $@'; ../tick $@")
    for f in files + ["f9", "f8"]:
        for e in ["", ".o", ".x", ".y", ".z"]:
            if r.random() < 0.22:
                sources.add(f + e)
    text = "\n".join(out) + "\n"
    # Three things that GNU make does and that nobody wants: it adds an empty
    # rule to a file with :: whenever a pattern leads to that file, it removes
    # an .INTERMEDIATE file that was there before, when a rule was looked for
    # first, and $? lacks phony files under .SECONDARY.
    if "::" in text:
        text = re.sub(r"^%.*\n(\t.*\n)*", "", text, flags=re.M)
        text = "MAKEFLAGS += -r\n" + text
    if ".INTERMEDIATE" in text:
        sources -= {"f3", "f4.o"}
    if ".SECONDARY:\n" in text:
        text = re.sub(r"^\.PHONY.*\n", "", text, flags=re.M)
    calls = []
    for _ in range(r.randrange(2, 5)):
        some = sorted(sources) or ["f1"]
        change = r.choice([None, ("touch", r.choice(some)), ("remove", r.choice(files) + r.choice(["", ".o", ".x"])), None])
        opts = r.choice([[], [], [], ["-k"], ["-n"], ["-B"], ["-k", "-i"], ["-t"], ["-q"], ["-W", r.choice(some)], ["-o", r.choice(some)], ["-s"], ["-r"], ["-kn"]])
        goals = r.choice([[], [], [], [ext(r.choice(files))], [ext(r.choice(files)), ext(r.choice(files))]])
        calls.append((change, opts + goals))
    return text, sorted(sources), calls


TICK = """#!/bin/sh
for f; do
read n < ../clock
n=$((n + 1)); echo $n > ../clock
echo "$f $n" > "$f"; touch -d "@$n" "$f"
done
"""


def run_text(make, text, at):
    d = os.path.join(at, "work")
    os.mkdir(d)
    with open(os.path.join(d, "Makefile"), "w") as f:
        f.write(text)
    return [call(make, [], d)]


def call(make, args, d):
    env = {"PATH": "/usr/bin:/bin", "LC_ALL": "C.UTF-8", "HOME": "/", "SHELL": "/bin/sh"}
    try:
        p = subprocess.run([make, *args], cwd=d, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=20)
        # what was only on the way is removed in the order of a hash table
        said = [" ".join(sorted(line.split())) if line.startswith("rm ") else line.rstrip() for line in p.stdout.decode("utf-8", "replace").split("\n")]
        # GNU make says "touch x" twice when a recipe has a line with +
        said = [line for i, line in enumerate(said) if not (line.startswith("touch ") and line in said[:i])]
        return p.returncode, "\n".join(said)
    except subprocess.TimeoutExpired:
        return "too long", ""


def run_rules(make, case, at):
    text, sources, calls = case
    d = os.path.join(at, "work")
    os.mkdir(d)
    with open(os.path.join(at, "tick"), "w") as f:
        f.write(TICK)
    os.chmod(os.path.join(at, "tick"), 0o755)
    clock = 1000000000
    with open(os.path.join(d, "Makefile"), "w") as f:
        f.write(text)
    os.utime(os.path.join(d, "Makefile"), (1, 1))

    def tick(name):
        with open(os.path.join(at, "clock")) as f:
            n = int(f.read()) + 1
        with open(os.path.join(at, "clock"), "w") as f:
            f.write(f"{n}\n")
        with open(os.path.join(d, name), "w") as f:
            f.write(f"{name} {n}\n")
        os.utime(os.path.join(d, name), (n, n))

    with open(os.path.join(at, "clock"), "w") as f:
        f.write(f"{clock}\n")
    for name in sources:
        tick(name)
    out = []
    for change, args in calls:
        if change:
            path = os.path.join(d, change[1])
            if change[0] == "touch":
                tick(change[1])
            elif os.path.exists(path):
                os.remove(path)
        out.append((change, args, *call(make, args, d), sorted(os.listdir(d))))
        if "-t" in args:
            break  # it gives real times
    return out


def main():
    p = argparse.ArgumentParser()
    p.add_argument("ours")
    p.add_argument("kind", nargs="?", default="rules", choices=["text", "rules"])
    p.add_argument("--gnu", default="/usr/bin/make")
    p.add_argument("--seed", type=int, default=1)
    p.add_argument("--count", type=int, default=200)
    p.add_argument("--show", type=int, default=3)
    o = p.parse_args()
    bad = 0
    # both have to be called the same, as they say their own name
    top = tempfile.mkdtemp()
    makes = []
    for name, path in (("gnu", o.gnu), ("ours", o.ours)):
        os.mkdir(os.path.join(top, name))
        makes.append(os.path.join(top, name, "make"))
        shutil.copy(path, makes[-1])
    for seed in range(o.seed, o.seed + o.count):
        r = random.Random(seed)
        case = text_makefile(r) if o.kind == "text" else rules_makefile(r)
        said = []
        for make in makes:
            at = os.path.join(top, "at")
            os.mkdir(at)
            said.append((run_text if o.kind == "text" else run_rules)(make, case, at))
            shutil.rmtree(at)
        if said[0] != said[1]:
            bad += 1
            if bad <= o.show:
                print(f"=== seed {seed}")
                print(case if o.kind == "text" else case[0] + f"# there are: {' '.join(case[1])}")
                for a, b in zip(*said):
                    if a != b:
                        x, y = (["\n".join(str(p) for p in one)] for one in (a, b))
                        print("GNU against ours:", *difflib.unified_diff(x[0].split("\n"), y[0].split("\n"), lineterm="", n=2), sep="\n")
                        break
                    print("same:", a[0], a[1])
    shutil.rmtree(top)
    print(f"{o.count - bad} of {o.count} the same")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
