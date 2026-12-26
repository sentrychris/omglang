import re
p='tools/browser/layout.omg'; X=open(p).read()
mine=open('/tmp/w/j3/lay.mine').read()
def r(a,b,n=1):
    global X
    assert a in X, a[:90]
    X=X.replace(a,b,n)
r('''                } elif (am & 2) == 0 and has_key(box, "pr2l") {
                    box.ml := box.ml + free
                }
            }
            keep := keep and not''','''                }
            }
            keep := keep and not''')
a=X.index('                } elif t == I_OPEN {\n                    alloc e := edge(it[1]'); b=X.index('                } elif t == I_ATOM {',a)
X=X[:a]+'''                } elif t == I_OPEN {
                    alloc ob := it[1]
                    if depth == 0 {
                        spot := [j, xe, spaces]
                    }
                    depth += 1
                    x := x + edge(ob, css.is_rtl(ob.st))
                    xe := has_edge(ob.st, "left") ? x : xe
                } elif t == I_CLOSE {
                    alloc cb := it[1]
                    if length(it) > 2 {
                        hard := j + 1
                    }
                    x := x + edge(cb, not css.is_rtl(cb.st))
                    depth := max(0, depth - 1)
                    if has_edge(cb.st, "right") {
                        xe := x
                    }
'''+X[b:]
r('''            alloc bare := true          # nothing since the last place where the line may end
''','')
r('''            alloc before := -1         # and the last but one
            alloc before_x := 0
            alloc gap := 0             # the space there
''','')
for f in ('ends_here','is_emoji'):
    i=X.index(f'proc {f}('); j=X.index('\n',i) if f=='is_emoji' else X.index('\n}\n',i)+2
    X=X[:i].rstrip('\n')+'\n'+X[j+1:]
open(p,'w').write(X)
p='tools/browser/webfonts.omg'; s=open(p).read(); s=s.replace('font.glyph_index','truetype.glyph_index'); s=s.replace('import "../draw/font.omg" as font\n','import "../draw/font.omg" as font\nimport "../draw/truetype.omg" as truetype\n'); open(p,'w').write(s)
