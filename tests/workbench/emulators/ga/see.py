import sys
from PIL import Image
import numpy as np
# see.py OUT PAIRFILE...: a b files, frame index ; rows of ours, mgba, difference
out=sys.argv[1]; rows=[]
for s in sys.argv[2:]:
    n,i=s.split(':'); i=int(i)
    def rd(p):
        a=np.fromfile(p,dtype='<u2',count=38400,offset=i*76800).reshape(160,240)
        return np.stack([(a&31)<<3,(a>>5&31)<<3,(a>>10&31)<<3],2).astype(np.uint8)
    a=rd(f'o/{n}.a'); b=rd(f'o/{n}.b')
    d=(np.abs(a.astype(int)-b).max(2)>8)
    e=np.where(d[...,None],255,(a//4)).astype(np.uint8)
    rows.append(np.concatenate([a,b,e],1)); y,x=np.nonzero(d)
    print(n,i,d.sum(), 'x',x.min() if len(x) else '-',x.max() if len(x) else '-','y',y.min() if len(y) else '-',y.max() if len(y) else '-')
Image.fromarray(np.concatenate(rows,0)).save(out)
