"""mutate.py SEED FROM TO [LIST]: small mistakes in the files of the decoder, one at a time; which films notice.
Writes to stdout: place, change, films (or NOBODY, NOBUILD, TIME), line. LIST: a file with numbers of mistakes."""
import random, re, subprocess, sys, os, shutil, glob, resource
from concurrent.futures import ThreadPoolExecutor
seed, a0, b0 = map(int, sys.argv[1:4])
R = random.Random(seed)
ROOT = "/tmp/w/h265"
NAMES = ("h265", "h265turn", "h265guess", "h265smooth")
SRC = {x: open(f"/tmp/hevc/pick/old/tools/video/{x}.omg").read() for x in NAMES}
FILMS = os.environ.get("FILMS", "/tmp/hevc/pick/all"); WANTS = os.environ.get("WANTS", "/tmp/hevc/pick/all.txt")
main = open(f"{ROOT}/tests/video/h265/h265_test.omg").read()
WANT = {l.split()[0]: l.split()[1:] for l in open(WANTS)}
films = sorted(WANT)
def places(text):
    out = []
    for i, line in enumerate(text.split("\n")):
        code = line.split("#")[0]
        if line.startswith("proc fail") or "raise" in line or "import" in line: continue
        code = re.sub(r'f?"[^"]*"', lambda m: "_" * len(m[0]), code)
        for m in re.finditer(r"(?<![\w\"])(0x[0-9A-Fa-f_]+|\d+)(?![\w\"])", code): out.append((i, m.start(), m.end(), "n"))
        for m in re.finditer(r" (<=|>=|<|>|==|!=|\+|-|and|or) ", code): out.append((i, m.start() + 1, m.end() - 1, "o"))
        for m in re.finditer(r"(?<=:= )(true|false)\b", code): out.append((i, m.start(), m.end(), "b"))
    return out
P = [(f, *p) for f in SRC for p in places(SRC[f])]
R.shuffle(P)
# the same places in the sources of today
import difflib
NOW = {x: open(f"{ROOT}/tools/video/{x}.omg").read() for x in NAMES}
LINE = {}
for f in NAMES:
    for t, a, b, c, d in difflib.SequenceMatcher(None, SRC[f].split("\n"), NOW[f].split("\n"), False).get_opcodes():
        if t == "equal":
            for n in range(b - a): LINE[f, a + n] = c + n
P = [(p[0], LINE.get((p[0], p[1])), *p[2:]) for p in P]
seen = {p[:4] for p in P}
P += [q for f in NAMES for q in [(f, *p) for p in places(NOW[f])] if q[:4] not in seen]
SRC = NOW
print(len(P), "places", file=sys.stderr)
def limit(): resource.setrlimit(resource.RLIMIT_AS, (3 << 30, 3 << 30))
def run(job):
    k, (f, i, a, b, kind) = job
    d = f"/tmp/hevc/mut/n{seed}.{k}"
    os.makedirs(d + "/tools/video", exist_ok=True); os.makedirs(d + "/tests/video/h265", exist_ok=True)
    shutil.copy(f"{ROOT}/tools/video/h265tables.omg", d + "/tools/video/")
    lines = SRC[f].split("\n"); old = lines[i][a:b]; r = random.Random(seed * 100000 + k)
    if kind == "n":
        v = int(old.replace("_", ""), 0); new = str(r.choice([v + 1, v - 1 if v else 1, v * 2 if v > 1 else v + 1]))
    elif kind == "b": new = "false" if old == "true" else "true"
    else: new = {"<=": "<", ">=": ">", "<": "<=", ">": ">=", "==": "!=", "!=": "==", "+": "-", "-": "+", "and": "or", "or": "and"}[old]
    lines[i] = lines[i][:a] + new + lines[i][b:]
    for g in SRC: open(f"{d}/tools/video/{g}.omg", "w").write("\n".join(lines) if g == f else SRC[g])
    open(d + "/tests/video/h265/t.omg", "w").write(main)
    c = subprocess.run([f"{ROOT}/bin/omg", "--build", d + "/tests/video/h265/t.omg", d + "/t"], capture_output=True, text=True)
    if c.returncode != 0: res = "NOBUILD"
    else:
        try:
            o = subprocess.run([d + "/t", "--sums"] + films, cwd=FILMS, capture_output=True, text=True, timeout=20, preexec_fn=limit)
            got = {l.split()[0]: l.split()[1:] for l in o.stdout.split("\n") if l}
            bad = [x for x in films if got.get(x) != WANT[x]]
            res = " ".join(bad) if bad else "NOBODY"
            if len(got) < len(films): res = "TIME" if len(got) == 0 else " ".join(x for x in films if x in got and got[x] != WANT[x]) or "TIME"
        except subprocess.TimeoutExpired: res = "TIME"
    shutil.rmtree(d, ignore_errors=True)
    return f"{k}\t{f}:{i + 1}\t{old}->{new}\t{res}\t{SRC[f].split(chr(10))[i].strip()}"
jobs = [int(l) for l in open(sys.argv[4])] + list(range(8475, len(P)))
jobs = [k for k in jobs if P[k][1] is not None]
with ThreadPoolExecutor(4) as ex:
    for line in ex.map(run, [(k, P[k]) for k in jobs]): print(line, flush=True)
