p='tools/browser/paint.omg'; X=open(p).read()
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:90]))
    X=X.replace(a,b)
sub('''# is on. Empty when it cannot be seen.
proc places_of(root, node) {''','''# is on. Empty when it cannot be seen. `still`: does it stay where it is in the
# window when the page scrolls?
proc places_of(root, node, still) {''')
sub("    alloc still := is_still(node)\n","")
a=X.index("# Does an element stay where it is in the window when the page scrolls?"); b=X.index("# What stands on one line becomes one rectangle.")
X=X[:a]+X[b:]
sub('import "flat.omg" as flat\n','')
open(p,'w').write(X)
p='tools/browser/chosen.omg'; X=open(p).read()
sub("if cmd[0] != 2 and cmd[0] != 12 { continue }","if cmd[0] != 2 and cmd[0] != 26 { continue }")
sub("alloc run := cmd[0] == 12","alloc run := cmd[0] == 26")
sub('''        alloc px := k.pos == "fixed" ? x - sx : x
        alloc py := k.pos == "fixed" ? y - sy : y
        alloc kx := left_of(k, ax)
        alloc ky := top_of(k, ay)
        alloc r := under(k, px, py, kx, ky, sx, sy)
        if r != none { return r }
        if px >= kx and px < kx + k.w and py >= ky and py < ky + k.h { return nearest_in(k, px, py, kx, ky) }
''','''        alloc kx := left_of(k, ax)
        alloc ky := top_of(k, ay)
        alloc [px, py] := seen(k, k.pos == "fixed" ? x - sx : x, k.pos == "fixed" ? y - sy : y, kx, ky)
        alloc on_it := px >= kx and px < kx + k.w and py >= ky and py < ky + k.h
        alloc roll := rolls.find(k.node)
        if roll != false {
            # what has scrolled out of it is not there
            if not on_it { continue }
            [px, py] := scrolled(roll, px, py)
        }
        alloc r := under(k, px, py, kx, ky, sx, sy)
        if r != none { return r }
        if on_it { return nearest_there(k, px, py, kx, ky) }
''')
sub('''# The place in the deepest box at (x, y), or none''','''# A point of the page counted as inside of box k, whose corner is at (kx, ky):
# it may stick somewhere, or be turned.
proc seen(k, x, y, kx, ky) {
    if k.pos == "sticky" and has_key(k, "stuck") {
        alloc by := rolls.shift(k.stuck)
        x -= by[0]
        y -= by[1]
    }
    if k.moves != false {
        alloc m := path.back(path.times(moves.shift(kx, ky), path.times(moves.matrix(k.moves, k.st, k.w, k.h), moves.shift(0 - kx, 0 - ky))))
        if m != false { return [m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5]] }
    }
    return [x, y]
}
# And as inside of what has scrolled in it.
proc scrolled(roll, x, y) {
    alloc by := rolls.shift(roll)
    return [x - by[0], y - by[1]]
}
proc nearest_of(k, x, y, kx, ky) {
    [x, y] := seen(k, x, y, kx, ky)
    alloc roll := rolls.find(k.node)
    if roll != false { [x, y] := scrolled(roll, x, y) }
    return nearest_there(k, x, y, kx, ky)
}

# The place in the deepest box at (x, y), or none''')
sub('''proc nearest_in(box, x, y, ax, ay) {''','''# The nearest place in a box; (x, y) is counted as what is in it was laid out.
proc nearest_there(box, x, y, ax, ay) {''')
sub("return nearest_in(best[1], x, y, left_of(best[1], ax), top_of(best[1], ay))","return nearest_of(best[1], x, y, left_of(best[1], ax), top_of(best[1], ay))")
sub("under(root, x, y, 0, 0, sx, sy) ?? nearest_in(root, x, y, 0, 0)","under(root, x, y, 0, 0, sx, sy) ?? nearest_there(root, x, y, 0, 0)")
sub('''import "layout.omg" as lay
''','''import "layout.omg" as lay
import "moves.omg" as moves
import "rolls.omg" as rolls
import "../draw/path.omg" as path
''')
open(p,'w').write(X)
