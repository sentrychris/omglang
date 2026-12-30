# cgfn.py FILE [N]: own instructions by proc, from callgrind's file
import sys,re,collections
f=collections.Counter(); names={}; cur=None; skip=False
for l in open(sys.argv[1],errors='replace'):
    l=l.rstrip('\n')
    m=re.match(r'fn=\((\d+)\)(?: (.*))?',l)
    if m:
        if m[2]: names[m[1]]=m[2]
        cur=m[1]; continue
    m=re.match(r'c?fn=\((\d+)\) (.*)',l)
    if m: names[m[1]]=m[2]; 
    if l.startswith('calls='): skip=True; continue
    if re.match(r'^[+\-*0-9]',l):
        if skip: skip=False; continue
        p=l.split(); f[cur]+=int(p[-1])
t=sum(f.values())
for k,c in f.most_common(int(sys.argv[2]) if len(sys.argv)>2 else 40): print(f'{100*c/t:5.1f}% {c/1e6:9.1f}M {names.get(k,k)}')
