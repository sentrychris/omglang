import re,json
s=open('/tmp/w/psl/tools/browser/faces.omg').read()
i=s.index('alloc TABLE'); t=s[i:s.index('\n}',i)]
T={}
for m in re.finditer(r'(\w+): \["(\w*)", "([^"]*)"\]',t):
    names=[re.split(r'[:?@#=*&.!~^]',w)[0] for w in m.group(3).split()]
    T[m.group(1)]=names
r=json.load(open('/tmp/w/idl/idl.json')); r=r[0]
out={}
for k,v in T.items():
    if k in r:
        have=set(a.rstrip('!') for a in r[k]['attrs'])
        out[k]=[n for n in v if n in have]
        miss=[n for n in v if n not in have]
        if miss: print(k,'not in Chromium',miss)
json.dump({k:' '.join(v) for k,v in out.items()},open('/tmp/w/idl/names.json','w'))
print(len(out),sum(len(v) for v in out.values()))
