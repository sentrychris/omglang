import sys,struct,math; sys.path.insert(0,'/tmp/w/py'); import mpmath as m
m.mp.prec=1400
def b(x): 
    v=struct.unpack('<q',struct.pack('<d',x))[0]; return v if v>=0 else -(v&0x7fffffffffffffff)
F=dict(log2=lambda x:m.log(x)/m.log(2),log10=lambda x:m.log(x)/m.log(10),log1p=lambda x:m.log(1+x),cbrt=lambda x:m.cbrt(x) if x>=0 else -m.cbrt(-x),expm1=lambda x:m.exp(x)-1)
F2=dict(max=max,min=min,rem=lambda x,y:m.fmod(x,y) if y else m.mpf(0),pow=lambda x,y:x**y,hypot=lambda x,y:m.sqrt(x*x+y*y),atan2=m.atan2)
R=[]
files=[open(p).read().split('\n') for p in sys.argv[1:]]
d={}
def pf(s): return float(s.replace('Infinity','inf'))
for rows in zip(*files):
    if not rows[0]: continue
    p=[r.split(' ') for r in rows]; n=p[0][0]; x=pf(p[0][1]);y=pf(p[0][2])
    vals=[pf(q[-1]) for q in p]
    c=d.setdefault(n,[0]+[0]*(2*len(files))+[[] for _ in files]); c[0]+=1
    if any(q[:-1]!=p[0][:-1] for q in p): print('ARGS',rows); continue
    special = x!=x or math.isinf(x) or x==0 or y!=y
    if special or any(v!=v or math.isinf(v) for v in vals):
        if len({repr(v) for v in vals})>1: print('SPECIAL',rows)
        continue
    m.mp.prec = 1400 if abs(x)<1e-100 else 200
    try: w=float(F2[n](m.mpf(x),m.mpf(y)) if n in F2 else (F[n] if n in F else getattr(m,n))(m.mpf(x)))
    except TypeError: print("CPLX",rows); continue
    for i,v in enumerate(vals):
        u=abs(b(v)-b(w))
        if u>c[1+2*i]: c[1+2*i]=u; c[1+2*len(files)+i]=(x,y,w,v)
        c[2+2*i]+= u>0
for k,c in d.items(): print(k,c[0],'max/wrong per file',c[1:1+2*len(files)],c[-1] if c[-1] and c[2*len(files)-1]>1 else '')
