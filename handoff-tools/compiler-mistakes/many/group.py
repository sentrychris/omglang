# group.py SEED DIR: random files that import each other, and a list of programs of them, for omg --build --many.
# Nothing that is printed depends on the order of files that do not import each other.
import random, sys, os
seed, D = int(sys.argv[1]), sys.argv[2]
R = random.Random(seed); os.makedirs(D, exist_ok=True)
NL, NP = R.randint(2, 7), R.randint(2, 5)
KINDS = ['ValueError', 'TypeError', 'KeyError', 'IndexError', 'MyError']
class F: pass
files = []
def ex(f, vs, d=2):
    # an Int
    if d <= 0 or R.random() < .25: return R.choice(vs) if vs and R.random() < .7 else str(R.randint(-9, 99))
    k = R.randint(0, 13); e = lambda: ex(f, vs, d - 1)
    if k < 4: return f"({e()} {R.choice(['+', '-', '*'])} {e()}) % 9973"
    if k == 4: return f"({e()} < {e()} ? {e()} : {e()})"
    if k == 5 and f.procs: n, a = R.choice(f.procs); return f"{n}({', '.join(e() for _ in range(a))})"
    if k in (6, 7) and f.imp:
        al, o = R.choice(f.imp)
        if o.procs: n, a = R.choice(o.procs); return f"{al}.{n}({', '.join(e() for _ in range(a))})"
    if k == 8 and f.imp:
        al, o = R.choice(f.imp)
        if o.consts: return f"{al}.{R.choice(o.consts)}"
    if k == 9 and f.consts: return R.choice(f.consts)
    if k == 10: return f"length([q for q in {R.randint(0, 3)}..{R.randint(3, 9)} if q % 2 == {R.randint(0, 1)}])"
    if k in (11, 12):
        c = [(al + '.' + n, o) for al, o in f.imp for n in o.classes] + [(n, f) for n in f.classes]
        if c: n, o = R.choice(c); return f"{n}({e()}).{R.choice(['get()', 'twice(' + e() + ')', 'x', 'up().get()'])}"
    return f"int(f\"{{{R.choice(vs) if vs else 3}}}\") // 3" if R.random() < .2 else ex(f, vs, d - 1)
def ind(t, n=1): return '\n'.join('    ' * n + l if l else l for l in t.split('\n'))
def stmts(f, vs, d, inproc, inloop=False, n=None):
    out = []; vs = list(vs)
    for _ in range(n or R.randint(1, 4)):
        k = R.randint(0, 13); f.u += 1; v = f"v{f.u}"
        if k < 3: out.append(f"alloc {v} := {ex(f, vs)}"); vs.append(v)
        elif k == 3 and [x for x in vs if x[0] == 'v']: x = R.choice([x for x in vs if x[0] == 'v']); out.append(f"{x} := {ex(f, vs)}")
        elif k == 4 and d: out.append(f"if {ex(f, vs, 1)} > {ex(f, vs, 1)} {{\n{ind(stmts(f, vs, d-1, inproc, inloop))}\n}}" + (f" else {{\n{ind(stmts(f, vs, d-1, inproc, inloop))}\n}}" if R.random() < .5 else ''))
        elif k == 5 and d: out.append(f"for {v} in 0..{R.randint(1, 5)} {{\n{ind(stmts(f, vs + [v.replace('v', 'i')] if 0 else vs + ['0 + ' + v], d-1, inproc, True))}\n}}")
        elif k == 6 and d: out.append(f"try {{\n{ind(stmts(f, vs, d-1, inproc, inloop))}\n}} except e{f.u} {{\n    {f.note}(\"e{f.u}\", length(\"{v}\"))\n}}" + (f" finally {{\n{ind(stmts(f, vs, 0, False))}\n}}" if R.random() < .4 else ''))
        elif k == 7 and inproc: out.append(f"if {ex(f, vs, 1)} == {ex(f, vs, 1)} {{ return {ex(f, vs, 1)} }}")
        elif k == 8 and inloop: out.append(f"if {ex(f, vs, 1)} % 5 == 0 {{ {R.choice(['break', 'continue'])} }}")
        elif k == 9: out.append(f"{f.note}(\"{v}\", {ex(f, vs)})")
        elif k == 10 and f.imp: al, o = R.choice(f.imp); out.append(f"{al}.note(\"{f.name}.{v}\", {ex(f, vs)})")
        elif k == 11 and f.imp: al, o = R.choice(f.imp); out.append(f"{al}.bump({ex(f, vs, 1)})")
        elif k == 12 and f.imp:
            al, o = R.choice(f.imp); own = R.choice(vs) if vs and 0 else ex(f, vs, 1)
            out.append(f"{{K}}alloc {v} := {own}\n{al}.keep(\"{f.name}.{v}\", proc(a) {{ {v} := ({v} + a) % 997\n    return {v} }})".replace('{K}', '')); 
        else: out.append(f"{f.note}(\"{v}\", {ex(f, vs, 3)})")
    return '\n'.join(out)
def make(name, cands, prog, first=None):
    f = F(); f.name = name; f.imp = []; f.procs = []; f.consts = []; f.classes = []; f.u = 0; f.note = 'note'
    L = [';;;omg', 'alloc before := 1'] if R.random() < .3 else [';;;omg']
    pend = []
    if first: cands = []       # its order beside other files would show
    for o in R.sample(cands, min(len(cands), R.randint(0 if not prog else 1, 4))):
        al = R.choice([o.name, 'm' + o.name, o.name + 'x']); k = R.random(); line = f'import "{o.name}.omg" as {al}'
        if al in [a for a, _ in f.imp]: continue
        if k < .8: L.append(line); f.imp.append((al, o))
        elif k < .9: L.append(f"alloc got_{al} := none\ntry {{\n    {line}\n    got_{al} := {al}.total()\n}} except err_{al} {{ got_{al} := 0 }}")
        else: pend.append((al, line, o))
    if first: L.insert(R.randint(1, len(L)), f'import "{first.name}.omg" as first'); f.imp.append(('first', first))
    L.append('alloc log := {}\nalloc hooks := {}\nalloc sum := 0')
    f.top = ['proc note(k, v) { log[k] := ((has_key(log, k) ? log[k] : 0) + v) % 99991 }', 'proc bump(n) { sum := (sum + n) % 99991 }', 'proc total() { return sum }', 'proc keep(k, h) { hooks[k] := h }',
             'proc run() {\n    alloc out := []\n    for k in sorted_keys(hooks) { append(out, f"{k}={hooks[k](3)}") }\n    return out\n}',
             'proc sorted_keys(d) {\n    alloc ks := dict_keys(d)\n    alloc i := 1\n    loop i < length(ks) {\n        alloc j := i\n        loop j > 0 and ks[j] < ks[j - 1] {\n            alloc held := ks[j]\n            ks[j] := ks[j - 1]\n            ks[j - 1] := held\n            j -= 1\n        }\n        i += 1\n    }\n    return ks\n}',
             'proc shown() { return [f"{k}:{log[k]}" for k in sorted_keys(log)] }']
    parts = []
    if R.random() < .5 or any(o.classes for _, o in f.imp):
        par = [f"{al}.{n}" for al, o in f.imp for n in o.classes]
        for n in R.sample(['Shape', 'Box', 'Cell'], R.randint(1, 2)):
            base = f" extends {R.choice(par)}" if par and R.random() < .7 else (f" extends {f.classes[0]}" if f.classes and R.random() < .4 else '')
            f_ = f; vs = ['x']
            b = f"class {n}{base} {{\n    alloc kind := \"{f.name}{n}\"\n    static alloc made := 0\n"
            if not base or R.random() < .5: b += f"    proc init(x) {{\n        " + (f"super.init({ex(f, ['x'], 1)})\n        " if base else '') + f"self.x := {ex(f, ['x'], 1)}\n        {n}.made += 1\n    }}\n"
            if not base or R.random() < .5: b += f"    proc get() {{ return {'(super.get() + ' if base and R.random() < .6 else '('}{ex(f, ['self.x'], 2)}) % 9973 }}\n"
            if not base or R.random() < .5: b += f"    proc twice(y) {{ return self.get() * 2 + {ex(f, ['y', 'self.x'], 1)} }}\n"
            if not base or R.random() < .3: b += f"    proc up() {{\n        self.x := {ex(f, ['self.x'], 1)}\n        return self\n    }}\n"
            if R.random() < .2: b += f"    proc __call__(z) {{ return z + self.x }}\n"
            L.append(b + '}'); f.classes.append(n)
    for i in range(R.randint(1, 5)):
        c = R.random()
        if c < .35: n = R.choice(['limit', 'size', 'x', 'best', 'one']); 
        else: n = None
        if n and n not in f.consts and n not in [p for p, _ in f.procs]: L.append(f"alloc {n} := {ex(f, [])}"); f.consts.append(n); continue
        n = R.choice(['make', 'area', 'mix', 'calc', 'work', 'step'])
        if n in [p for p, _ in f.procs]: continue
        a = R.randint(0, 3); ps = ['a', 'b', 'c'][:a]; ty = R.random() < .3
        body = stmts(f, ps, 2, True)
        if R.random() < .15: body += f"\nif {ex(f, ps, 1)} % 7 == 3 {{ raise(\"{R.choice(KINDS)}\", \"{f.name} {n}\") }}"
        L.append(f"proc {n}({', '.join(p + (': Int' if ty else '') for p in ps)}){': Int' if ty else ''} {{\n{ind(body)}\n    return {ex(f, ps, 2)}\n}}"); f.procs.append((n, a))
    # procs that stand further down are found too
    R.shuffle(f.top); L[len(L) if R.random() < .5 else [i for i, l in enumerate(L) if l.startswith('alloc log')][0] + 1:0] = f.top
    for al, line, o in pend:
        L.append(f"proc later_{al}(n) {{\n    {line}\n    return {al}.total() + n + length({al}.shown())\n}}" if R.random() < .5 else f"if length(log) >= 0 {{\n    {line}\n    {al}.note(\"{f.name}.p\", {R.randint(0, 9)})\n}}")
        f.later = al
    L.append(f"try {{\n{ind(stmts(f, f.consts, 2, False, n=R.randint(1, 6)))}\n}} except top_error {{ note(\"top\", 1) }}")
    if prog:
        f.alias = {}
        L.append('emit args[1:]')
        for al, o in f.imp: L.append(f"emit [\"{al}\", {al}.total(), {al}.shown(), {al}.run(), {al}.total()]")
        for al, o in f.imp:
            for c in o.classes: L.append(f"try {{\n    alloc ob{al}{c} := {al}.{c}(7)\n    emit [ob{al}{c}.kind, ob{al}{c}.get(), ob{al}{c}.twice(2), ob{al}{c}.up().x, {al}.{c}.made]\n}} except eo{al}{c} {{ emit \"failed\" }}")
        for n, a in f.procs: L.append(f"try {{ emit {n}({', '.join(str(R.randint(0, 9)) for _ in range(a))}) }} except ep{n} {{ emit \"{n} failed\" }}")
        L.append('emit [shown(), run(), total()]')
        if R.random() < .35: L.append(R.choice(['emit [1][{}]', 'emit {{"a": 1}}["b{}"]', 'raise("ValueError", "end {}")', 'emit 1 + "{}"', 'exit({})']).format(R.randint(3, 9)))
        elif f.procs: n, a = R.choice(f.procs); L.append(f"emit {n}({', '.join(R.choice(['1', '2', chr(34) + 'q' + chr(34)]) for _ in range(a))})")
    f.text = '\n'.join(L) + '\n'
    open(f"{D}/{name}.omg", 'w').write(f.text); return f
for i in range(NL): files.append(make(f"lib{i}", files, False))
progs = []
for i in range(NP): p = make(f"p{i}", files, True, R.choice(progs) if progs and R.random() < .25 else None); progs.append(p)
L = [f"p{i} p{i}.omg" for i in range(NP)]
if R.random() < .3: L.append('again p0.omg')
if R.random() < .3: L.append(f"onlylib lib{NL-1}.omg")
R.shuffle(L); open(f"{D}/list", 'w').write('\n'.join(L) + '\n')
