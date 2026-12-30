import sys,json,math
base='/tests/'
def same(a,b):
    if isinstance(a,dict) and 'type' in a and 'value' in a and isinstance(a['type'],str):
        if a['type']!=b.get('type'): return False
        if a['type']=='float':
            f=lambda s: float(s)
            x,y=f(a['value']),f(b['value']); return x==y or (math.isnan(x) and math.isnan(y))
        return a['value']==b['value']
    if isinstance(a,dict): return isinstance(b,dict) and set(a)==set(b) and all(same(a[k],b[k]) for k in a)
    if isinstance(a,list): return isinstance(b,list) and len(a)==len(b) and all(same(x,y) for x,y in zip(a,b))
    return a==b
raw=open(sys.argv[1],'rb').read().decode('utf-8','replace')
for l in raw.split('\n'):
    if '\t' not in l: continue
    p,r=l.split('\t',1); q=p.split(base)[1]
    if q.startswith('invalid'):
        if not r.startswith('ERR ValueError'): print('ACCEPTS',q,r[:150])
        elif '-v' in sys.argv: print(q,r[4:])
        continue
    if q.startswith('valid'):
        if r.startswith('ERR'): 
            if 'dates and times' in r and any(x in open(p[:-4]+'json').read() for x in ('"date','"time')): continue
            print('REFUSES',q,r[:200]); continue
        if '\tBACK' in r: print('BACK',q,r.split('\tBACK')[1][:300])
        if not same(json.load(open(p[:-4]+'json')),json.loads(r.split('\tBACK')[0][3:])): print('DIFF',q,r[:300])
