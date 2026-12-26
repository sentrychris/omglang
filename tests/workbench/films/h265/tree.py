# tree.py RESULTS FFDIFF [fact=value ...]: a small tree of what goes with differences, among those with these facts
import sys,collections,math
rows=[]
for l in open(sys.argv[1]):
    if '=' not in l: continue
    p=l.split('|')[0].split(); f=dict(x.split('=') for x in p if '=' in x)
    if all(f[a.split('=')[0]]==a.split('=')[1] for a in sys.argv[3:]): rows.append((sys.argv[2] in p, f, p[0]))
def ent(a,b):
    if b==0 or a==0 or a==b: return 0
    q=a/b; return -b*(q*math.log2(q)+(1-q)*math.log2(1-q))
def go(rows,ind):
    a=sum(r[0] for r in rows); b=len(rows)
    print('  '*ind+f'{a}/{b}', ' '.join(r[2] for r in rows if r[0])[:80] if a<=8 else '')
    if a==0 or a==b or ind>4 or a<3: return
    best=None
    for k in rows[0][1]:
        if k in('cb','cr','stepdeep'): continue
        for v in set(r[1][k] for r in rows):
            y=[r for r in rows if r[1][k]==v]; n=[r for r in rows if r[1][k]!=v]
            g=ent(a,b)-ent(sum(r[0] for r in y),len(y))-ent(sum(r[0] for r in n),len(n))
            if best is None or g>best[0]: best=(g,k,v,y,n)
    g,k,v,y,n=best
    if g<4: return
    print('  '*ind+f'{k}={v}:'); go(y,ind+1); print('  '*ind+'else:'); go(n,ind+1)
go(rows,0)
