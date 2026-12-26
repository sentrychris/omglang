import re
p='tools/browser/layout.omg'; X=open(p).read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
X=pat.sub(lambda m:m.group(1),X)
def r(a,b,n=1):
    global X
    assert a in X, a[:90]
    X=X.replace(a,b,n)
r('box.ways := g_turns ? directions(box, out) : false','box.ways := g_turns ? directions(box, box.items) : false')
r('            append(frags, hyphen)\n','            append(frags, hyphen)\n            dash := hyphen\n')
r('        if end < n and split_at < 0 and forced == false and items[end][0] == I_WBR and length(items[end]) > 1 and real {','        alloc dash := false\n        if end < n and split_at < 0 and forced == false and items[end][0] == I_WBR and length(items[end]) > 1 and real {')
r('''            frags := made[0]
''','''            frags := made[0]
            if dash != false {
                if rtl {
                    for fr in frags {
                        fr[1] := fr[0] == 3 ? fr[1] : fr[1] + dash[3]
                        fr[2] := fr[0] == 2 ? fr[2] + dash[3] : fr[2]
                    }
                    for each in atoms {
                        each[1] += dash[3]
                    }
                }
                dash[1] := rtl ? 0 : made[1]
                made[1] += dash[3]
                append(frags, dash)
            }
''')
r('''                        fr[2] := fr[0] == 2 ? fr[2] + dash[3] : fr[2]
''','''                        if fr[0] == 2 {
                            fr[2] += dash[3]
                        }
''')
open(p,'w').write(X)
