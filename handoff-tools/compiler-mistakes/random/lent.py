#!/usr/bin/env python3
# lent.py SEED: expressions that look at values in the middle of others: items of items,
# fields of items, letters, methods, containers made for the occasion, builtins that
# change a list in between, variables that closures change, errors in between.
import random, sys
R = random.Random(int(sys.argv[1]))
pick = R.choice
W = []
def w(d, s): W.append('    ' * d + s)
class V:                                    # what is in reach
    pass
LETTERS = ['"zürich"', '"日本語x"', '"abc"', '"é"', '"a"', '"long text number "', '"ñandú 1"']

def num(d=2):
    r = R.random()
    if d <= 0 or r < .25: return str(R.randrange(0, 5))
    if r < .33: return str(R.randrange(-3, 3))
    if r < .45: return pick(['i', 'j', 'n', 'g.n', 'o.n'])
    if r < .58: return f'length({val(d - 1)})'
    if r < .66: return f'({num(d - 1)} {pick(["+", "-", "*"])} {num(d - 1)})'
    if r < .74: return f'{num(d - 1)} % {pick(["2", "3", "4"])}'
    if r < .80: return f'type_of({val(d - 1)})'
    if r < .86: return f'ascii({text(d - 1)}[0])'
    if r < .92: return f'str_find({text(d - 1)}, {text(d - 1)}[{pick(["0", "-1", "i % 2"])}])'
    if r < .96: return f'floor({num(d - 1)} / 2)'
    return f'({cond(d - 1)} ? {num(d - 1)} : {num(d - 1)})'

def text(d=2):
    r = R.random()
    if d <= 0 or r < .2: return pick(LETTERS)
    if r < .4: return pick(['t', 'o.name', 'g.name', 'words[i % 3]', 'words[-1]', 'u', 'o.items[1][0]', 'g.map["k1"].v[0]'])
    if r < .55: return f'({text(d - 1)} + {pick([text(d - 1), num(d - 1)])})'
    if r < .65: return f'{text(d - 1)}[{pick(["1:", ":2", ":-1", "1:3"])}]'
    if r < .75: return f'{text(d - 1)}[{num(d - 1)}]'
    if r < .80: return f'chr({pick(["233", "26085", "97 + i % 5"])})'
    if r < .85: return f'list_join([{text(d - 1)}, {text(d - 1)}], {text(d - 1)})'
    if r < .92: return f'fresh({num(1)})[{pick(["0", "2", "3"])}][0]'
    return f'({cond(d - 1)} ? {text(d - 1)} : {text(d - 1)})'

PATHS = ['grid', 'xs', 'o.items', 'g.items', 'o.inner.items', 'self_held', 'ring', 'bytes', 'o.map', 'g.map', 'o', 'words', 'cx', 'o.inner', 'mixed', 'cd', 'ys']
def path(d=2):
    r = R.random()
    if d <= 0 or r < .35: return pick(PATHS)
    if r < .62: return f'{path(d - 1)}[{pick([num(1), "i", "j", num(d - 1)])}]'
    if r < .74: return f'{path(d - 1)}.{pick(["items", "name", "inner", "v", "w", "me", "n", "map", "k1"])}'
    if r < .80: return f'{path(d - 1)}["{pick(["k1", "k2", "v", "me", "n", "name"])}"]'
    if r < .84: return f'{path(d - 1)}[{text(d - 1)}]'
    if r < .88: return f'{path(d - 1)}[{pick(["1:", ":2", ":-1", ":"])}]'
    if r < .93: return f'fresh({num(1)})[{num(d - 1)}]'
    if r < .95: return f'o.{pick(["at", "last", "swap", "grow"])}'
    if r < .97: return f'([{val(d - 1)}, {val(d - 1)}] + {path(d - 1)})'
    return f'({{ k1: {val(d - 1)}, v: {val(d - 1)} }}).{pick(["k1", "v"])}'

def change(d):                              # an expression that changes something and gives a value
    return pick([
        lambda: f'length(list_pop({lists(d)}))', lambda: f'list_pop({lists(d)})', lambda: f'list_pop(xs)',
        lambda: f'o.swap({num(1)})', lambda: f'o.grow({val(0)})', lambda: 'set_cx()', lambda: f'put({path(1)}, {num(1)}, {val(1)})',
        lambda: f'g.drop_all()', lambda: f'set_g({num(1)})'])()

LISTS = ['xs', 'grid', 'o.items', 'g.items', 'cx', 'ys', 'mixed', 'o.inner.items', 'o.items[1]', 'grid[1]', 'ring[0]', 'xs[2]', 'cd.k2', 'g.map["k1"].v']
DICTS = [('o.map', 'k1'), ('g.map', 'k1'), ('cd', 'k1'), ('cd', 'k2'), ('o.inner', 'items'), ('o', 'name'), ('g', 'items'), ('self_held', 'me'), ('o.map["k1"]', 'v'), ('g.map.k1', 'v')]
def taken(d=1):                             # what is looked at is taken away before that
    if R.random() < .3:
        c, k = pick(DICTS)
        it = f'{c}["{k}"]' if R.random() < .5 else f'{c}.{k}'
        away = f'dict_delete({c}, "{k}")'
        away = pick([f'({away} == none ? 0 : 1)', f'type_of({away})', away])
    else:
        c = pick(LISTS)
        it = f'{c}[{pick(["-1", "-1", "length(" + c + ") - 1", "0"])}]'
        away = pick([f'list_pop({c})', f'length(list_pop({c}))', f'type_of(list_pop({c}))', f'type_of(append({c}, 1))', f'type_of(list_truncate({c}, 0))', f'list_pop({c}) - 1', f'(list_pop({c}) == none ? 0 : 1)', f'list_pop({c}, 0)'])
        if R.random() < .3: it += pick(['[0]', '[1]', '[-1]', '.v', '[1][0]'])
    if R.random() < .5: away = f'{pick([num(0), "1", "0"])} * {away}' if R.random() < .5 else f'{away} + {num(0)}'
    return pick([f'{it}[{away}]', f'{it}[0 * {away}]', f'({it} == {away})', f'({it} + {away})', f'({it} in [{away}, {it}])', f'{it}[{away}:]', f'({away} in {it})',
                 f'[{it}, {away}, {it}]', f'({it} == {it[:it.rfind("[")] if "[" in it else it})', f'({it}[{away}] == {it})'])

def far():                                  # many letters that wait for each other
    n = R.randint(3, 24)
    a = pick(['words[1][{0}]', 'words[1][{0}]', 'words[{0}][{1}]', 'o.name[{0}]', 'xs[2][1][1][{0}]', 't[{0}]', '"é日ñü"[{0}]', '("é" + {0})[{1}]'])
    parts = [a.format(R.randrange(3), R.randrange(3)) for _ in range(n)]
    if R.random() < .7:
        e = parts[-1]
        for q in parts[-2::-1]: e = f'({q} {pick(["+", "+", "+", "=="] if n < 6 else ["+"])} {e})'
        return e
    return f'({parts[0]} == {"[" + ", ".join(parts[1:]) + "]"}[{num(0)}])'

def lists(d): return pick(['xs', 'grid', 'o.items', 'grid[i % 2]', 'cx', 'ys', 'g.items', 'mixed', path(d - 1), path(d - 1)])

def val(d=2):
    r = R.random()
    if d <= 0: return pick([num(0), text(0), path(0), 'none', 'true', '2.5', 't'])
    if r < .45: return path(d)
    if r < .60: return text(d)
    if r < .70: return num(d)
    if r < .75: return cond(d)
    if r < .80: return change(d - 1)
    if r < .82: return taken()
    if r < .83: return far()
    if r < .88: return f'[{val(d - 1)}, {val(d - 1)}]'
    if r < .92: return f'o.at({num(1)}, {num(1)})'
    if r < .95: return f'({val(d - 1)} {pick(["+", "-", "*", "/"])} {val(d - 1)})'
    if r < .97: return f'dict_keys({pick(["o.map", "g.map", "cd", path(d - 1)])})'
    return f'({cond(d - 1)} ? {val(d - 1)} : {val(d - 1)})'

def cond(d=2):
    r = R.random()
    if d <= 0: return pick(['true', 'false', 'i % 2 == 0', 't == u'])
    if r < .45: return f'{val(d - 1)} {pick(["==", "!="])} {val(d - 1)}'
    if r < .60: return f'{text(d - 1)} {pick(["<", ">", "<=", "=="])} {text(d - 1)}'
    if r < .68: return f'{val(d - 1)} in {val(d - 1)}'
    if r < .75: return f'has_key({pick(["o.map", "g.map", "cd", path(d - 1)])}, {text(d - 1)})'
    if r < .85: return f'({cond(d - 1)} {pick(["and", "or"])} {cond(d - 1)})'
    if r < .92: return f'not {cond(d - 1)}' if False else f'(not ({cond(d - 1)}))'
    return f'length({path(d - 1)}) > {num(d - 1)}'

def place(d=2):
    p = path(d)
    r = R.random()
    if r < .7: return f'{pick(["xs", "grid", "o.items", "o.map", "g.items", "cx", "cd", "ring", "self_held", "mixed", "ys", "grid[i % 2]", "o.items[1]", "o.inner.items", "ring[0]"])}[{pick([num(1), text(1), "0", "1", "i % 3"])}]'
    return pick([f'o.{pick(["name", "n", "inner", "items"])}', f'g.{pick(["name", "n", "items"])}', 'self_held.me', 'self_held.me.me.n', 'ring[0][0]', 'o.map["k1"]', 'g.map["k1"].v[0]', 't', 'u', 'n'])

def stmt(d, depth):
    r = R.random()
    if r < .06: w(d, f'show({taken()})')
    elif r < .10: w(d, f'show({far()})')
    elif r < .12: w(d, f'{place()} := {taken()}')
    elif r < .36: w(d, f'show({val(3)})')
    elif r < .46: w(d, f'show([{val(2)}, {val(2)}, {cond(2)}])')
    elif r < .62: w(d, f'{place()} := {val(3)}')
    elif r < .70: w(d, f'{place()} {pick(["+=", "+=", "+=", "-=", "*="])} {pick([text(1), num(1), val(1)])}')
    elif r < .74:
        p = pick([text(1), 'o.name', 'g.name', 'o.items[1][0]', 'words[0]', 'xs[1]'])
        w(d, f'{pick(["o.name", "words[0]", "xs[1]", "t", "g.name", "o.items[1][0]"])} := {p} + {pick([text(1), num(1), p])}')
    elif r < .80: w(d, f'append({lists(1)}, {val(2)})')
    elif r < .83: w(d, f'dict_delete({pick(["o.map", "g.map", "cd"])}, {text(1)})')
    elif r < .85: w(d, f'list_truncate({lists(1)}, {num(1)})')
    elif r < .92 and depth:
        w(d, f'if {cond(3)} {{'); block(d + 1, depth - 1, 2); w(d, '} else {'); block(d + 1, depth - 1, 2); w(d, '}')
    elif r < .96 and depth:
        w(d, f'for q in {pick(["o.items", "grid", "words", "xs[:]", "dict_keys(o.map)", path(1)])} {{'); w(d + 1, f'show([q, {pick(["q", "q[0]", "length(q)", "q.n", "q == t"])}])'); w(d + 1, 'budget()'); w(d, '}')
    elif depth:
        w(d, 'try {'); block(d + 1, depth - 1, 3); w(d, '} except e2 {'); w(d + 1, 'said(e2)'); w(d, '}')
    else: w(d, f'show({path(3)})')

def block(d, depth, n):
    for _ in range(R.randint(1, n)): stmt(d, depth)

HEAD = ''';;;omg
class Shelf {
    alloc name := "shelf"
    alloc items := []
    alloc inner := none
    alloc map := {}
    alloc n := 0
    proc last() { return self.items[length(self.items) - 1] }
    proc at(i, k) { return self.items[i][k] }
    proc swap(k) { alloc was := self.items self.items := [["sw" + k], was[0], k] return was[length(was) - 1] }
    proc grow(v) { append(self.items, v) self.n += 1 return self.items[self.n % length(self.items)] }
    proc drop_all() { alloc was := self.map["k1"] self.map := { k1: { v: ["m" + self.n, [self.n]], w: "w" } } self.items := [["i" + self.n, 1], ["ü" + self.n, 2]] return was.w }
}
proc kind_of(e) { alloc at := str_find(e, ":") return at < 0 ? e : e[:at] }
alloc sum := 0
alloc left := 4000
proc budget() { left -= 1 if left < 0 { raise("ValueError", "enough") } }
proc flat(v, d) {
    alloc t := type_of(v)
    if d > 3 { return "~" + t }
    if t == 5 { alloc out := "[" for i in 0..(length(v) < 6 ? length(v) : 6) { out += flat(v[i], d + 1) + "," } return out + length(v) + "]" }
    if t == 6 or t == 9 { try { alloc out := "{" alloc ks := dict_keys(v) for i in 0..(length(ks) < 5 ? length(ks) : 5) { out += ks[i] + ":" + flat(v[ks[i]], d + 1) + "," } return out + "}" } except err { return "?" + t } }
    if t == 4 { return length(v) > 40 ? v[:40] + length(v) : v }
    if t < 4 { return "" + v }
    return "#" + t
}
'''
def main():
    W.append(HEAD)
    # type numbers are asked for, not known here
    w(0, 'proc fresh(k) { return [["fr" + k, [k]], { v: ["d" + k], n: k }, "ö" + k + "日", ["é" + k, 1]] }')
    for p in range(R.randint(2, 4)):
        w(0, f'proc work{p}(o, g, xs, grid, words, ring, self_held, bytes, mixed, turns) {{')
        w(1, 'alloc cx := [["c" + 0, 10], ["ç" + 1, 11], "cx"]')
        w(1, 'alloc cd := { k1: { v: ["cd" + 1], w: 2 }, k2: ["k" + 2], name: "cd" }')
        w(1, 'alloc ys := [[1, 2, 3], [4, 5, 6], [7, 8, 9]]')
        w(1, 'alloc t := "té" + turns')
        w(1, 'alloc u := "u" + turns')
        w(1, 'alloc n := 0')
        w(1, 'proc set_cx() { alloc was := cx cx := [["new" + n, [n]], was[0], t] n += 1 return was[0] }')
        w(1, 'proc put(c, k, v) { try { c[k] := v } except e { t := "put" + n } return c }')
        w(1, 'proc set_g(k) { g := Shelf() g.items := [["g" + k, k], ["gg" + k, [k]]] g.map["k1"] := { v: ["g1" + k], w: { u: "uu" + k } } t := t[:4] + "§" return k }')
        w(1, 'proc also() { cd["k" + n] := ["also" + n] cx := cx[:] return length(cd) + length(ys) }')
        w(1, 'for i in 0..turns {')
        w(2, 'alloc j := (i * 7) % 3')
        for _ in range(R.randint(3, 8)):
            w(2, 'try {')
            block(3, 2, 4)
            w(2, '} except err { said(err) }' if R.random() < .7 else '} except err { said(err) n += 1 }')
        if R.random() < .4: w(2, 'also()')
        w(2, 'if length(t) > 200 { t := t[:9] }')
        w(2, 'if length(u) > 200 { u := u[:9] }')
        w(2, 'trim(o) trim(g) trim(o.inner)')
        w(2, 'for at, x in words { if type_of(x) == 4 and length(x) > 200 { words[at] := x[:7] } }')
        w(2, 'for at, x in xs { if type_of(x) == 4 and length(x) > 200 { xs[at] := x[:7] } }')
        w(2, 'for each in [grid, mixed, cx, ys] { if length(each) > 40 { list_truncate(each, 5) } }')
        if R.random() < .6: w(2, 'again(o, g, xs, grid, mixed) if length(cx) < 2 { cx := [["cx" + i, i], "ç" + i] } if length(ys) < 2 { ys := [["ys" + i], [i, "ý" + i]] } if has_key(cd, "k1") == false { cd := { k1: { v: ["cé" + i], w: 2 }, k2: ["k" + i, "ĸ" + i], name: "cd" } }')
        w(2, 'if length(xs) > 40 { list_truncate(xs, 5) }')
        w(1, '}')
        w(1, 'return [flat(cx, 0), flat(cd, 0), t, u, n]')
        w(0, '}')
    w(0, 'proc trim(o) { if type_of(o) != 6 { return none } if has_key(o, "name") and type_of(o.name) == 4 and length(o.name) > 200 { o.name := o.name[:9] } if has_key(o, "items") and type_of(o.items) == 5 { if length(o.items) > 40 { list_truncate(o.items, 5) } for at, x in o.items { if type_of(x) == 4 and length(x) > 200 { o.items[at] := x[:7] } } } }')
    w(0, 'proc again(o, g, xs, grid, mixed) { try { if has_key(o, "items") == false or length(o.items) < 2 { o.items := [["ag" + left, 1], ["äg" + left, "x" + left]] } if has_key(g, "map") == false or has_key(g.map, "k1") == false { g.map := { k1: { v: ["gm" + left], w: "w" } } } if has_key(g, "items") == false or length(g.items) < 2 { g.items := [["gi" + left, 1], ["gï" + left, 2]] } if length(xs) < 3 { append(xs, ["xs" + left, [1, "xé" + left]]) } if length(grid) < 3 { append(grid, ["gr" + left, "gř" + left]) } if length(mixed) < 3 { append(mixed, ["mi" + left, 2]) } } except err { emit "again " + kind_of(err) } }')
    w(0, 'proc show(v) { budget() emit flat(v, 0) }')
    w(0, 'proc said(e) { emit "! " + kind_of(e) if kind_of(e) == "ValueError" and left < 0 { raise("ValueError", "enough") } }')
    w(0, 'proc main() {')
    w(1, 'alloc o := Shelf()'); w(1, 'o.inner := Shelf()'); w(1, 'o.inner.inner := Shelf()'); w(1, 'o.inner.name := "inner"')
    w(1, 'o.items := [["a", 1], ["b" + 1, 2.5], "text", [none, [3, [4]]]]')
    w(1, 'o.inner.items := [["deep" + 1], [[2]], o.items[0]]')
    w(1, 'o.map["k" + 1] := { v: ["x", "y" + 2], w: { u: "end" } }')
    w(1, 'alloc g := Shelf()'); w(1, 'g.drop_all_later := none' if False else 'g.map["k1"] := { v: ["g", "y" + 2], w: "gw" }'); w(1, 'g.items := [["ga", 1], ["gb", [2]]]')
    w(1, 'alloc xs := [[1, "one" + 1], "two" + 2, [3, [4, "é" + 5]], 5]')
    w(1, 'alloc grid := [[1, 2, 3], ["a" + 1, "ä" + 2, 6], [7.5, none, [9]]]')
    w(1, 'alloc words := ["zürich", "日本語", "abc", "w" + 1]')
    w(1, 'alloc ring := [0, 1, "r" + 2]'); w(1, 'ring[0] := ring')
    w(1, 'alloc self_held := { n: 1, name: "s" + 1 }'); w(1, 'self_held.me := self_held')
    w(1, 'alloc bytes := to_bytes([1, 200, 33])')
    w(1, 'alloc mixed := [[1, 2], [3, [4, 5]], "no", 7.5, ["é" + 1, "f" + 2], { v: 1 }, bytes, o]')
    for p in range(8):
        w(1, f'try {{ emit work{R.randrange(0, sum(1 for l in W if l.startswith("proc work")))}(o, g, xs, grid, words, ring, self_held, bytes, mixed, {pick([1, 2, 5, 12, 30])}) }} except err {{ emit "!! " + kind_of(err) }}')
        w(1, 'left := 4000')
    w(1, 'emit [flat(o, 0), flat(xs, 0), flat(grid, 0), flat(mixed, 0)]')
    w(0, '}'); w(0, 'main()')
    print('\n'.join(W))
main()
