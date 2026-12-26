import json,sys
V=json.load(open('/tmp/w/sty/r/rg.json'))
def rd(f):
    d={}
    for l in open(f,errors='replace'):
        p=l.rstrip('\n').split(' ',2)
        if len(p)==3 and p[0].isdigit(): d[(int(p[0]),p[1])]=p[2]
    import re
    return {k:re.sub(r'4\.45312px','4px',v).replace('a%20b','a b') for k,v in d.items()}
a=rd('/tmp/w/sty/pg.a'); b=rd('/tmp/w/sty/pg.b'); m=int(sys.argv[1]); bad=[k for k in a if a[k]!=b.get(k)]
print(len(a),len(b),'differ',{t:len([k for k in bad if k[1]==t]) for t in 'TSM'})
only=sys.argv[2] if len(sys.argv)>2 else 'TSM'
for k in sorted([k for k in bad if k[1] in only],key=lambda k:len(V[k[0]]))[:m]:
    print('#',k,json.dumps(V[k[0]])[:400]); print('   chr',a[k][:500]); print('   we ',str(b.get(k))[:500])
