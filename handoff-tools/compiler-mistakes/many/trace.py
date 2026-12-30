# trace.py SEED: a program that fails at place args[1]: every kind of statement and call, lines far apart
import random, sys
R = random.Random(int(sys.argv[1])); out = [';;;omg', 'alloc fail := int(args[1])']; K = [0]; procs = []
def gap():
    k = R.random()
    n = 0 if k < .55 else R.randint(1, 4) if k < .85 else R.randint(5, 140) if k < .95 else R.randint(120, 300) if k < .99 else R.randint(1000, 70000)
    return ['# x' if R.random() < .1 else '' for _ in range(n)]
def bad():
    K[0] += 1; k = K[0]
    return R.choice([f"10 // (fail - {k})", f"[1, 2][fail == {k} ? 9 : 0]", f"{{\"a\": 1}}[fail == {k} ? \"b\" : \"a\"]", f"int(fail == {k} ? \"zz\" : \"5\")", f"(fail == {k} ? none : 1) + 1", f"check(fail == {k})", f"length(fail == {k} ? 4 : \"abc\")", f"nothing_or(fail == {k})"])
def expr(d, vs):
    # as lines: an expression may be spread over some
    k = R.randint(0, 9)
    if d <= 0 or k < 3: return [bad()]
    if k == 3: 
        if R.random() < .5: return ['[' + bad() + ',', '    ' + bad() + ']']
        a = expr(d-1, vs); return ['[' + a[0] + (',' if len(a) == 1 else '')] + ['    ' + l for l in a[1:-1]] + (['    ' + a[-1] + ','] if len(a) > 1 else []) + ['    ' + bad() + ']']
    if k == 4: return ['(' + bad() + ' +', '    ' + bad() + ')']
    if k == 5 and procs: n = R.choice(procs); return [f"{n}({bad()},", f"    {bad()})"]
    if k == 6 and procs: n = R.choice(procs); return [f"{n}({bad()}, {bad()})"]
    if k == 7: return [f"[z + {bad()} for z in 0..{R.randint(1, 3)}]"]
    if k == 8: return [f"f\"{{{R.choice(vs)}}}\" + f\"{{{bad().replace(chr(34), chr(39)) if 0 else 'fail'}}}\""]
    return [f"({bad()} == 5 ? {bad()} : {bad()})"]
def put(pre, e, post=''):
    return [pre + e[0] + (post if len(e) == 1 else '')] + ([l for l in e[1:-1]] + [e[-1] + post] if len(e) > 1 else [])
def stm(d, vs, inproc, loop):
    o = gap(); k = R.randint(0, 15); K2 = f"v{len(o)}{R.randint(0, 9999)}"
    ind = lambda b: ['    ' + l if l else l for l in b]
    def blk(): 
        r = []; 
        for _ in range(R.randint(1, 3)): r += stm(d-1, vs, inproc, loop)
        return ind(r + gap())
    if k < 3 or d <= 0: o += put(f"alloc {K2} := ", expr(2, vs))
    elif k == 3: o += [f"if {bad()} != 77 {{"] + blk() + ['} else {'] + blk() + ['}']
    elif k == 4: o += [f"for w in [1, {bad()}] {{"] + blk() + ['}']
    elif k == 5: o += [f"alloc n{K2} := 0", f"loop n{K2} < 2 {{", f"    n{K2} += 1"] + blk() + ['}']
    elif k == 6: o += ['try {'] + blk() + ['} except err: MyError {'] + blk() + ['}']
    elif k == 7: o += ['try {'] + blk() + ['} finally {'] + ind(gap() + ['last := last + 1'] + gap()) + ['}']
    elif k == 8: o += ['try {'] + blk() + ['} except err {', '    raise()', '}']
    elif k == 9: o += [f"match {bad()} {{", f"    case 1, {R.randint(2, 9)} {{"] + ind(blk()) + ['    }', '    case _ {' if R.random() < 0 else '    case 5 {'] + ind(blk()) + ['    }', '}']
    elif k == 10: o += put("emit ", expr(2, vs))
    elif k == 11 and procs: n = R.choice(procs); o += [f"alloc c{K2} := proc(q) {{ return {n}(q, {bad()}) }}", f"c{K2}({bad()})"]
    elif k == 12: o += [f"alloc c{K2} := proc(q) {{"] + ind(gap()) + [f"    return q == {bad()}", '}'] + gap() + [f"[c{K2}(u) for u in [1, {bad()}]]"]
    elif k == 13 and procs: o += [f"alloc ob{K2} := Thing({bad()})"] + gap() + [f"ob{K2}.go({bad()})"] + gap() + [f"ob{K2}.a := {bad()}"]
    elif k == 14: o += [f"alloc l{K2} := [0, 1]", f"l{K2}[{R.choice(['0', '1'])}] := {bad()}", f"l{K2}[fail == {K[0] + 1} ? 7 : 1] += 1"]; K[0] += 1
    else: o += ['last := ' + bad()] if not inproc else ['alloc s' + K2 + ' := ' + bad()]
    return o
def proc(name):
    b = []
    for _ in range(R.randint(1, 5)): b += stm(R.randint(0, 3), ['a', 'b', 'fail'], True, False)
    e = expr(1, ['a', 'b'])
    r = ['proc ' + name + '(a, b) {'] + ['    ' + l if l else l for l in b + gap() + put('return ', e)] + ['}']
    if R.random() < .3: r = ['proc ' + name + '(a, b) {'] + ['    ' + l if l else l for l in b + gap() + put('alloc r := ', e) + gap() + ([f"return {R.choice(procs)}(1, r)"] if procs and R.random() < .6 else ['return r'])] + ['}']
    return r
out += ['alloc last := 0', 'proc check(x) {', '    if x { raise("OwnError", "here") }', '    return 5', '}', '', 'proc nothing_or(x) {', '    if x {', '', '        return none', '    }', '    return 6', '}']
out += ['class Thing {', '    alloc a := 1', '    proc init(x) {'] + ['        ' + l if l else l for l in gap() + [f"self.a := {bad()}"]] + ['    }'] + gap() + ['    proc go(y) {'] + ['        ' + l if l else l for l in stm(2, ['y'], True, False)] + [f"        return self.a == {bad()}", '    }', '}']
for i in range(R.randint(2, 7)): out += gap() + proc(f"p{i}"); procs.append(f"p{i}")
for _ in range(R.randint(3, 8)): out += stm(3, ['last', 'fail'], False, False)
for n in procs:
    out += gap() + [f"emit {n}({R.choice(['1', '2', '5'])}, 3)"]
out += gap() + ['emit "end"']
print('\n'.join(out)); print(K[0], file=sys.stderr)
