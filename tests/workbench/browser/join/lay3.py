import re
p='tools/browser/layout.omg'; X=open(p).read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
n=[0]
def one(m):
    n[0]+=1; k=n[0]; A,B,C=m.groups()
    if k==1: return A+C
    if k in (2,3): return C
    if k in (4,5,6,7,8,9,10): return A
    if k==12: return A+C
    if k==11: return C+A
    return m.group(0)
X=pat.sub(one,X)
def r(a,b,n=1):
    global X
    assert a in X, a[:90]
    X=X.replace(a,b,n)
r('''proc fitting(k, from, to, room, one) {
    alloc f := font_of(k.st)
''','''proc fitting(k, from, to, room, one) {
    alloc f := font_of(k.st)
    if font.needs_line(k.cps, from, to) {
        return fits(f, k.cps, from, to, room, one)
    }
''')
r('''                if tm[4] and length(tm[0].far) > 0 {''','''                if ways != false {
                    append(units, [0, w2, inside, I_TEXT, it2, from2, to2, nopen > 0 ? sh[nopen - 1] : 0, ways.at[k2] + from2 - it2[2], last[9]])
                }
                if tm[4] and length(tm[0].far) > 0 {''')
open(p,'w').write(X)
