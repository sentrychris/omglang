import sys
V={'0040','0048','0050','0058','0060'}
def rd(p):
    r=[l.split() for l in open(p) if l.strip()]
    # an instruction that an interrupt came before is in one of the two lists only
    return [x for x,y in zip(r,r[1:]) if not (y[0] in V and int(x[5],16)-int(y[5],16)==2 and int(y[-1])-int(x[-1]) in (10,20))]
a=rd('/tmp/w/cb/oo/a.txt'); b=rd('/tmp/w/cb/oo/b.txt')
ka=[' '.join(x[:6]) for x in a]; kb=[' '.join(x[:6]) for x in b]
i=j=0; prev=None; out=[]; lost=[]
while i<len(a) and j<len(b):
    if ka[i]==kb[j]:
        d=int(a[i][-1])-int(b[j][-1])
        if d!=prev: out.append((i,j,f'{a[i][0]}@{a[i][-1]}:{d:+d}')); prev=d
        i+=1; j+=1; continue
    best=None
    for t in range(1,400):
        for x in range(t+1):
            y=t-x
            if ka[i+x:i+x+3]==kb[j+y:j+y+3] and len(ka[i+x:i+x+3])==3: best=(x,y); break
        if best: break
    if not best: lost.append((i,j,ka[i],a[i][-1],kb[j],b[j][-1])); break
    i+=best[0]; j+=best[1]
n=int(sys.argv[1]) if len(sys.argv)>1 else 8
print(len(a),len(b),out[:n],'...',out[-1][2] if out else '',lost)
if len(sys.argv)>2:
    k=int(sys.argv[2]); x,y,_=out[k]
    for z in range(-12,4): print(' '.join(a[x+z]) if 0<=x+z<len(a) else '','|',' '.join(b[y+z]) if 0<=y+z<len(b) else '')
