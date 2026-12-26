import sys
from PIL import Image
import numpy as np
# pk.py OUT GAME:f:g ... ; row: ours f, mgba g, difference
rows=[]
for s in sys.argv[2:]:
    n,f,g=s.split(':'); f=int(f); g=int(g)
    def rd(p,i):
        a=np.fromfile('/dev/shm/k/'+n+p,dtype='<u2',count=38400,offset=i*76800).reshape(160,240)
        return np.stack([(a&31)<<3,(a>>5&31)<<3,(a>>10&31)<<3],2).astype(np.uint8)
    a=rd('.a',f); b=rd('.b',g); d=(np.abs(a.astype(int)-b).max(2)>8)
    e=np.where(d[...,None],255,(a//4)).astype(np.uint8); rows.append(np.concatenate([a,b,e],1)); y,x=np.nonzero(d)
    print(n,f,g,d.sum(),*((x.min(),x.max(),y.min(),y.max()) if len(x) else ()))
Image.fromarray(np.concatenate(rows,0)).save(sys.argv[1])
