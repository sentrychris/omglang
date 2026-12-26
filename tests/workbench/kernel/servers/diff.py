# diff.py omg IMG A B REQUESTS | linux KALLSYMS A B REQUESTS: instructions for each request, by proc
import sys,struct,bisect,collections
kind,sy,a,b,req=sys.argv[1:6]; req=float(req); top=int(sys.argv[6]) if len(sys.argv)>6 else 60
if kind=='omg':
    d=open(sy,'rb').read(4<<20); e=0
    while True:
        e=d.index(b'OMGNAMES',e+1); n,size=struct.unpack('<QQ',d[e-16:e])
        if 0<n<20000 and 4*n<size<1<<20: break
    t=e+8-size; st=[0x400000100000+x for x in struct.unpack('<%dI'%n,d[t:t+4*n])]; nm=[x.decode() for x in d[t+4*n:e-16].split(b'\0')]
    lo,hi=0x400000100000,0x400000400000
else:
    s=sorted((int(l.split()[0],16),l.split()[2]) for l in open(sy) if l.split()[1] in 'tTwW' and len(l.split())==3)
    st=[x[0] for x in s]; nm=[x[1] for x in s]; lo,hi=0xffffffff80000000,1<<64
def load(f): return {tuple(l.split()[:2]):int(l.split()[2]) for l in open(f)}
A,B=load(a),load(b); ins=collections.Counter(); calls=collections.Counter(); user=0; ker=0
for k,v in B.items():
    v-=A.get(k,0)
    if v<=0: continue
    at=int(k[0],16); n=int(k[1])*v
    if lo<=at<hi:
        i=bisect.bisect_right(st,at)-1; ins[nm[i]]+=n; ker+=n
        if st[i]==at: calls[nm[i]]+=v
    else: user+=n; ins['(program)']+=n
print('all %.0f, kernel %.0f, programs %.0f'%((user+ker)/req,ker/req,user/req))
for k,v in ins.most_common(top): print('%9.1f %6.2f calls  %s'%(v/req,calls[k]/req,k))
