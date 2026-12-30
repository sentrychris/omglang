import re,sys
# shows the calls that differ, each kind once
import collections
seen=collections.Counter()
D=sys.argv[1]
a=None
for l in open(sys.argv[2]):
    m=re.match(r'seed (\d+), line (\d+)',l)
    if m: s,n=int(m[1]),int(m[2]); a=[]; continue
    if a is None or not l.startswith("   "): continue
    a.append(l.strip())
    if len(a)==2:
        if not a[0].strip()[5:].strip(): a=a+["?"]; print("empty",s,n); continue
        w=a[0].split(' ',2); k=w[1]
        call=[x for x in open(f'{D}/{s}.js') if x.startswith(f'T({k}, ')]
        call=call[0].strip()[len(f'T({k}, () => '):-2] if call else '?'
        kind=re.sub(r'[\d.]+','0',call)[:28]
        seen[kind]+=1
        if seen[kind]==1: print(call[:230],'\n    N',a[0][5:][:150],'\n    O',a[1][5:][:150])
