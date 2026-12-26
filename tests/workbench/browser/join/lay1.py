import re
p='tools/browser/layout.omg'; X=open(p).read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
n=[0]
def one(m):
    n[0]+=1; k=n[0]; A,B,C=m.groups()
    if k==1: return A+C
    if k in (2,3,5,8,13,14): return A
    if k==4: return '        if rtl {\n            box.pr2l := true\n        }\n'
    if k==6: return A.replace('"No file chosen"','say.of("No file chosen")')
    if k==7: return A
    if k==9: return A
    if k==10: return A.replace('ceil(widest) + 20','ceil(widest) + css.zoomed(20)').replace('+ 4,','+ css.zoomed(4),').replace('desc + 2,','desc + css.zoomed(2),').replace('[253, 21, 0]','[css.zoomed(253), css.zoomed(21), 0]')
    if k==11: return A
    if k==12: return A.replace('return [cw, ch,','return [css.zoomed(cw), css.zoomed(ch),')
    if k==15: return '''#   [1, box, from, to, width, nowrap, anywhere]   a word: box.cps[from:to];
#                    anywhere: 1 it may be cut if need be, 2 a box may be as narrow too.
#                    One in writing that needs more than letters in a row has also its
#                    line from font.omg, and whether that runs to the left
'''
    return m.group(0)
X=pat.sub(one,X)
def r(a,b,n=1):
    global X
    assert a in X, a[:90]
    X=X.replace(a,b,n)
r('alloc own := pictures.natural_of(node)\n','alloc own := pictures.natural_of(node)\n        own := [css.zoomed(own[0]), css.zoomed(own[1]), own[2]]\n')
r('own[0] > 0 ? own[0] : 300, own[1] > 0 ? own[1] : 150, 0]','own[0] > 0 ? own[0] : css.zoomed(300), own[1] > 0 ? own[1] : css.zoomed(150), 0]')
r('* font.advance(f, 48)) + 16,','* font.advance(f, 48)) + css.zoomed(16),')
r('        return pictures.natural_inline(node)\n','        alloc own := pictures.natural_inline(node)\n        return [css.zoomed(own[0]), css.zoomed(own[1]), own[2]]\n')
r('''proc build_kids(parent, node, link) {
''','''proc build_kids(parent, node, link) {
    alloc rtl := css.is_rtl(node.style)
''')
open(p,'w').write(X)
