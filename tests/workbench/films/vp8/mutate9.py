"""mutate.py N SEED: small mistakes in the two files of the decoder, one at a time; which films notice"""
import random, re, subprocess, sys, os, shutil
from concurrent.futures import ThreadPoolExecutor
n, seed = int(sys.argv[1]), int(sys.argv[2])
R = random.Random(seed)
SRC = {f"tools/video/{x}.omg": open(f"/tmp/w/vpx/tools/video/{x}.omg").read() for x in ("vp9", "vp9turn", "vp9guess", "vp9smooth")}
films = [l.split()[0] for l in open(sys.argv[3])]
FOLDER = sys.argv[4]
main = open("/tmp/vpx/v9/work/ivf9.omg").read()
def places(text):
    out = []
    intable = False
    for i, line in enumerate(text.split("\n")):
        code = line.split("#")[0]
        if 'table("' in line: intable = True
        if intable:
            if '")' in line and 'table("' not in line: intable = False
            continue
        if line.startswith("proc fail") or "raise" in line or "import" in line or 'return "' in line: continue
        for m in re.finditer(r"(?<![\w\"])(0x[0-9A-Fa-f]+|\d+)(?![\w\"])", code): out.append((i, m.start(), m.end(), "n"))
        for m in re.finditer(r" (<=|>=|<|>|==|!=|\+|-) ", code): out.append((i, m.start() + 1, m.end() - 1, "o"))
    return out
P = [(f, *p) for f in SRC for p in places(SRC[f])]
print(len(P), 'places', file=sys.stderr)
R.shuffle(P)
def run(job):
    k, (f, i, a, b, kind) = job
    d = f"/tmp/vpx/v9/mut/{k}"
    os.makedirs(d + "/tools/draw", exist_ok=True); os.makedirs(d + "/tools/video", exist_ok=True)
    shutil.copy("/tmp/w/vpx/tools/draw/vp8.omg", d + "/tools/draw/"); shutil.copy("/tmp/w/vpx/tools/video/vp9tables.omg", d + "/tools/video/")
    lines = SRC[f].split("\n"); old = lines[i][a:b]
    r = random.Random(seed * 1000 + k)
    if kind == "n":
        v = int(old, 0); w = r.choice([v + 1, v - 1 if v else 1, v * 2 if v > 1 else v + 1]); new = str(w)
    else:
        new = r.choice({"<=": ["<"], ">=": [">"], "<": ["<="], ">": [">="], "==": ["!="], "!=": ["=="], "+": ["-"], "-": ["+"]}[old])
    lines[i] = lines[i][:a] + new + lines[i][b:]
    for g in SRC: open(f"{d}/{g}", "w").write("\n".join(lines) if g == f else SRC[g])
    open(d + "/ivf.omg", "w").write(main.replace("/tmp/w/vpx/tools", d + "/tools"))
    c = subprocess.run(["/tmp/w/vpx/bin/omg", "--build", d + "/ivf.omg", d + "/ivf"], capture_output=True, text=True)
    res = None
    if c.returncode == 0:
        bad = []
        # each film in a run of its own set: a crash in one must not hide the others
        try:
            o = subprocess.run([d + "/ivf"] + [f"{FOLDER}/{x}" for x in films], capture_output=True, text=True, timeout=20)
            got = {l.split()[0].split("/")[-1]: l.split()[1:] for l in o.stdout.split("\n") if l}
            bad = [x for x in films if got.get(x) != WANT[x]]
        except subprocess.TimeoutExpired: bad = list(films)
        res = bad
    shutil.rmtree(d, ignore_errors=True)
    return k, f, i + 1, SRC[f].split("\n")[i].strip(), old, new, res
WANT = {l.split()[0]: l.split()[1:] for l in open(sys.argv[5])}
with ThreadPoolExecutor(4) as ex:
    for k, f, i, line, old, new, res in ex.map(run, [(k, p) for k, p in enumerate(P)][int(sys.argv[6]):int(sys.argv[6]) + n]):
        print(f"{f.split('/')[2][:-4]}:{i}\t{old}->{new}\t{'NOBUILD' if res is None else ' '.join(res) if res else 'NOBODY'}\t{line}", flush=True)
