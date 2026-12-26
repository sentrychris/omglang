import json,random
R=random.Random(9)
good={};order=[]
for l in open('/tmp/w/sty/matrix.txt'):
    l=l.rstrip('\n')
    if l.startswith('## '): p=l[3:]; good[p]={}; order.append(p); continue
    f=l.split('\t')
    if len(f)>=2: good[p][f[0]]=f[1]
vals=[v for v in open('/tmp/w/sty/vlist.txt').read().split('\n') if v]
known=set(open('/tmp/w/sty/plist.txt').read().split())
# values that a few properties take, but not all
cnt={v:sum(v in good[p] for p in order) for v in vals}
out=[]
for p in order:
    if p not in known: continue
    g=[v for v in vals if v in good[p] and cnt[v]<200 and 'attr(' not in v]
    ch=[v for v in g if good[p][v]!=v]; same=[v for v in g if good[p][v]==v]
    a=R.sample(ch,min(3,len(ch)))+R.sample(same,min(2,len(same)))
    bad=[v for v in vals if v not in good[p] and 0<cnt[v]]
    a+=R.sample(bad,min(1,len(bad)))
    for v in a: out.append(json.dumps(["set",p,v],ensure_ascii=False))
print('\n'.join(out))
