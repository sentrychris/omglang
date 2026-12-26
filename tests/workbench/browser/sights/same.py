# same.py A B: like cmp, but numbers may differ by 0.15; prints "... line N"
import sys, re
a, b = (open(p, errors="replace").read().split("\n") for p in sys.argv[1:3])
num = re.compile(r"-?\d+(?:\.\d+)?")
def same(x, y):
    if x == y: return True
    if num.sub("#", x) != num.sub("#", y): return False
    return all(abs(float(p) - float(q)) <= 0.15 + 0.0005 * abs(float(p)) * 0 for p, q in zip(num.findall(x), num.findall(y)))
for i in range(max(len(a), len(b))):
    x, y = (l[i] if i < len(l) else None for l in (a, b))
    if x is None or y is None or not same(x, y): print("differ line %d" % (i + 1)); sys.exit(1)
