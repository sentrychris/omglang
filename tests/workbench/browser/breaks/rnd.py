import sys,random,os; sys.path.insert(0,'/tmp/w/brk'); from q import *
seed=int(sys.argv[1]); n=int(sys.argv[2]); most=int(sys.argv[3]) if len(sys.argv)>3 else 6
R=random.Random(seed); by={}
for l in open('/tmp/w/urls/ucd/LineBreak.txt'):
    l=l.split('#')[0].strip()
    if not l: continue
    a,c=[x.strip() for x in l.split(';')]; a=a.split('..'); by.setdefault(c,[]).append((int(a[0],16),int(a[-1],16)))
skip=set('BK CR LF NL SP SG CB XX VI VF AP EM'.split())
cl=[c for c in by if c not in skip]
def ch():
    c=R.choice(cl)
    if R.random()<.35: return chr(R.randint(33,126))
    while 1:
        a,b=R.choice(by[c]); v=R.randint(a,b)
        if v<32 or 0xD800<=v<0xE000 or c=='SA' or 127<=v<160 or v==9: 
            if c=='SA': c=R.choice(cl)
            continue
        return chr(v)
qs=[[''.join(ch() for _ in range(R.randint(2,most)))] for _ in range(n)]
CSS=os.environ.get('CSS','');LG=os.environ.get('LG','');HOW=os.environ.get('HOW','')
o=ask([[q[0],CSS,LG] for q in qs])
open('/tmp/w/brk/r.txt','w').write('\n'.join(' '.join(str(ord(c)) for c in q[0]) for q in qs)+'\n')
m=[[int(x) for x in l.split()] for l in subprocess.check_output(['/tmp/w/psl/bin/omg','/tmp/w/brk/brk.omg','/tmp/w/brk/r.txt',HOW],text=True).split('\n')[:-1]]
cls=lambda c: next(k for k in by for a,b in by[k] if a<=ord(c)<=b)
bad=[]
for q,a,b in zip(qs,o,m):
    if a!=b: bad.append((q[0],a,b))
print(n,'texts',len(bad),'differ')
from collections import Counter
C=Counter()
for t,a,b in bad:
    for i in set(a)^set(b): C[(cls(t[i-1]),cls(t[i]),'chromium breaks' if i in a else 'we break')]+=1
for k,v in C.most_common(30): print(v,k)
W=os.environ.get("ONLY","")
for t,a,b in sorted([x for x in bad if not W or any((cls(x[0][i-1]),cls(x[0][i]))==tuple(W.split("-")) for i in set(x[1])^set(x[2]))],key=lambda x:len(x[0]))[:int(sys.argv[4]) if len(sys.argv)>4 else 14]:
    print(' '.join('%04X:%s'%(ord(c),cls(c)) for c in t),repr(t),a,b)
