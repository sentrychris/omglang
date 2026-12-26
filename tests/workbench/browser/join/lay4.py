import re
p='tools/browser/layout.omg'; X=open(p).read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
n=[0]
def one(m):
    n[0]+=1; k=n[0]; A,B,C=m.groups()
    if k in (1,2): return A
    if k==3: return A
    return m.group(0)
X=pat.sub(one,X)
def r(a,b,n=1):
    global X
    assert a in X, a[:90]
    X=X.replace(a,b,n)
r('''        side := side <= 0 ? 0 : ta == "center" or ta == "-center" ? side / 2.0 : ta == "right" ? side : 0
''','''        side := side <= 0 ? 0 : ta == "center" or ta == "-center" ? side / 2.0 : ta == "right" ? side : 0
        alloc base := 0                        # what the pieces are counted from
        if ways != false and length(units) > 0 {
            # spaces that are kept, where the text goes on in the next line, stand beside this one
            alloc out_by := 0
            alloc back := forced or end >= n ? i - 1 : end - 1
            loop back >= i and items[back][0] != I_TEXT and items[back][0] != I_ATOM {
                if items[back][0] == I_SPACE and items[back][5] {
                    if items[back][4] {
                        break
                    }
                    out_by += items[back][2]
                }
                back -= 1
            }
            alloc made := in_order(units, ways.paragraphs[ways.of[i]])
            frags := made[0]
            moved := [each for each in moved if each[0][0] == 3] + g_moved
            for each in ends {
                each[1] := rtl ? 0 : made[1]
            }
            # an indent is at the right where lines begin there, and a line that is too long
            # begins where lines begin
            base := rtl ? lx - out_by : line_x0
            side := avail - (line_x0 - lx) - made[1] + out_by
            side := side > 0 ? (ta == "center" or ta == "-center" ? side / 2.0 : ta == "right" or rtl and ta == "justify" ? side : 0) : rtl ? side : 0
        }
''')
r('            alloc dx := cx + side\n','            alloc dx := cx + base + side\n')
r('''            each[0].sx := cx + (each[1] == false ? 0 : side + each[1]) + each[3][0]
''','''            alloc mirrored := has_key(each[0], "pr2l")
            each[0].sx := cx + (each[1] == false ? (mirrored ? cw : 0) : mirrored ? 2 * lx + avail - each[1] : side + each[1]) + each[3][0]
''')
r('append(inside, around_unit(open[o], sh[o], false, 0))','append(inside, around_unit(open[o], sh[o], false, 0, aside[o]))')
r('around_unit(ob2, os, true, length(units))','around_unit(ob2, os, true, length(units), by)')
r('proc around_unit(box, shift, starts, at) {','proc around_unit(box, shift, starts, at, by) {')
r('starts: starts, ends: false, at: at,','starts: starts, ends: false, at: at, by: by,')
r('''            append(out, piece)
            if left {
                x := x + box.bl + box.pl''','''            append(out, piece)
            if e.by != false {
                append(g_moved, [piece, e.by])
            }
            if left {
                x := x + box.bl + box.pl''')
r('''                append(piece, un[0])
            }
            append(out, piece)
''','''                append(piece, un[0])
            }
            append(out, piece)
            if depth > 0 and un[2][depth - 1].by != false {
                append(g_moved, [piece, un[2][depth - 1].by])
            }
''')
r('''proc put_down(row,''','''alloc g_moved := []            # as `moved` in lay_lines(): the pieces that are not where they would be

proc put_down(row,''')
r('''    alloc out := []
    return [out, put_down(''','''    alloc out := []
    g_moved := []
    return [out, put_down(''')
open(p,'w').write(X)
