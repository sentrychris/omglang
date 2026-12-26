# why.py RESULTS FFDIFF|DEDIFF: which facts go with the differences
import sys,collections
rows=[]
for l in open(sys.argv[1]):
    if '=' not in l: continue
    p=l.split('|')[0].split()
    rows.append((sys.argv[2] in p, dict(x.split('=') for x in p if '=' in x)))
print(len(rows), sum(r[0] for r in rows))
out=[]
for k in rows[0][1]:
    by=collections.defaultdict(lambda:[0,0])
    for bad,f in rows:
        by[f[k]][0]+=bad; by[f[k]][1]+=1
    rates={v:(a/b,b) for v,(a,b) in by.items() if b>=15}
    if len(rates)>1:
        out.append((max(r[0] for r in rates.values())-min(r[0] for r in rates.values()),k,{v:(round(r[0],2),r[1]) for v,r in sorted(rates.items())}))
for o in sorted(out,reverse=True)[:9]: print(o)
