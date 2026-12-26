# fcmp.py FILE : compare functions of joined against mine, theirs, base
import subprocess,sys,re
f=sys.argv[1]; only=sys.argv[2:] 
BASE=open('/tmp/w/j3/base.rev').read().strip()
def git(rev): 
    r=subprocess.run(['git','show',f'{rev}:{f}'],capture_output=True,cwd='/tmp/w/join'); return r.stdout.decode('utf-8','surrogateescape')
def split(t):
    d={'(top)':[]}; cur='(top)'; n=0
    for l in t.split('\n'):
        m=re.match(r'^(?:proc|class) (\w+)',l)
        if m: cur=m[1]; d.setdefault(cur,[])
        elif re.match(r'^(alloc|import) ',l): cur='(top)'
        d[cur].append(l)
        if l=='}': cur='(top)'
    return d
J=split(open('/tmp/w/join/'+f,encoding='utf-8',errors='surrogateescape').read()); M=split(git('c438fa70')); T=split(git('origin/claude/project-thread-vhg97a')); B=split(git(BASE))
def st(x): return [l.strip() for l in x if l.strip() and l.strip() not in '{}' and not l.strip().startswith('#')]
from collections import Counter
for k in sorted(set(J)|set(M)|set(T)):
    if only and k not in only: continue
    j,m,t,b=[Counter(st(D.get(k,[]))) for D in (J,M,T,B)]
    foreign=[l for l in j if l not in m and l not in t]
    lost_t=[l for l in t if l not in b and l not in j]
    lost_m=[l for l in m if l not in b and l not in j]
    if k in M and k not in J: print(f'!! {k}: gone (mine had it; theirs {"has" if k in T else "has not"})'); continue
    if k in T and k not in J and k not in B: print(f'!! {k}: gone (new in theirs)'); continue
    if k in T and k not in J: 
        if k in M: print('!!',k,'gone'); 
        elif t!=b: print(f'!! {k}: gone (theirs changed it, mine had removed it)')
        continue
    if foreign or lost_t or lost_m:
        print(f'== {k}')
        for a,L in (('+',foreign),('T',lost_t),('M',lost_m)):
            for l in L: print('  ',a,l[:170])
