
import sys
import numpy as np
R=0x8000+160+127+0x4000+4
a=np.fromfile(sys.argv[1],np.uint8); b=np.fromfile(sys.argv[2],np.uint8); n=min(len(a),len(b))//R
a=a[:n*R].reshape(n,R); b=b[:n*R].reshape(n,R)
def name(i):
    if i<0x1000: return '%04X'%(0xC000+i)
    if i<0x8000: return '%d:%04X'%(i>>12,0xD000+(i&0xFFF))
    if i<0x8000+160: return 'oam%02X'%(i-0x8000)
    if i<0x8000+287: return '%04X'%(0xFF80+i-0x8000-160)
    i-=0x8000+287
    return 'v%d:%04X'%(i>>13,0x8000+(i&0x1FFF))
d=a!=b
def at(x,f): e=x[f,-4:].astype(int); return e[0]|e[1]<<8, e[2]|e[3]<<8
d[:,-4:]=False
P=[(at(a,f),at(b,f)) for f in range(n)]
import collections
print('late ours-ref',collections.Counter(p[0][1]-p[1][1] for p in P).most_common(6),'pc same',sum(p[0][0]==p[1][0] for p in P),'of',n)
stay=int(sys.argv[3]) if len(sys.argv)>3 else 3
shown=0
if stay>0:
    # runs of difference at the same address
    acc=d.copy()
    for k in range(1,stay): acc[:n-k]&=d[k:]; acc[n-k:]=False
else: acc=d
prev=np.zeros(R,bool)
for f in range(n):
    new=np.nonzero(acc[f]&~prev)[0]
    if len(new):
        print('frame',f,'pc %04X+%d/%04X+%d before %04X+%d/%04X+%d'%(*P[f][0],*P[f][1],*P[f-1][0],*P[f-1][1]),len(new),' '.join('%s=%02X/%02X'%(name(i),a[f,i],b[f,i]) for i in new[:14])); shown+=1
        if shown>=4: break
    prev=acc[f]
