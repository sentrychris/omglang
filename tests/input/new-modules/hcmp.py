import json,sys,collections
c=collections.Counter()
for i,(a,w,g) in enumerate(zip(open(sys.argv[1]+'.in'),open(sys.argv[1]+'.want'),open(sys.argv[2]))):
    s,w,g=json.loads(a),json.loads(w),json.loads(g)
    c['n']+=1
    if isinstance(g,str): c['error']+=1; print('ERR',repr(s),g); continue
    import re
    n=lambda t: re.sub(r'<!DOCTYPE [^>]*>|undefined|<\?.*?>','',t.replace('\xa0','&nbsp;'))
    w=[n(x) for x in w]; g=[n(x) for x in g]
    for k in 0,1:
        if w[k]!=g[k]:
            t='select' if '<select' in s else 'other'
            c['differ '+t]+=1
            if t=='other' and c['differ '+t]<=int(sys.argv[3]): print(k,repr(s)); print('   C',repr(w[k])); print('   O',repr(g[k]))
print(dict(c))
