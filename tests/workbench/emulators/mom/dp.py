import sys
import numpy as np
for i in sys.argv[1:]:
    a=np.fromfile(f'/tmp/w/mom/r/picture{i}.gb.rgb',np.uint8).reshape(-1,3).astype(int); b=np.frombuffer(open(f'/tmp/w/mom/r/ref{i}.ppm','rb').read()[-69120:],np.uint8).reshape(-1,3).astype(int)
    a=a@[65536,256,1]; b=b@[65536,256,1]
    m={}
    for c in np.unique(a):
        v,n=np.unique(b[a==c],return_counts=True); m[c]=v[n.argmax()]
    d=(np.array([m[c] for c in a])!=b).reshape(144,160); ys=np.nonzero(d.any(1))[0]
    print('picture',i,'lines',len(ys),'dots',d.sum(),' '.join(f'{y}:{np.nonzero(d[y])[0].min()}-{np.nonzero(d[y])[0].max()}({d[y].sum()})' for y in ys[:24]))
