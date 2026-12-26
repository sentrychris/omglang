import sys
import numpy as np
i,y=sys.argv[1:3]; y=int(y); x0=int(sys.argv[3]); x1=int(sys.argv[4])
a=np.fromfile(f'/tmp/w/mom/r/picture{i}.gb.rgb',np.uint8).reshape(-1,3).astype(int); b=np.frombuffer(open(f'/tmp/w/mom/r/ref{i}.ppm','rb').read()[-69120:],np.uint8).reshape(-1,3).astype(int)
a=a@[65536,256,1]; b=b@[65536,256,1]
S=list(dict.fromkeys(b)); m={}
for c in np.unique(a):
    v,n=np.unique(b[a==c],return_counts=True); m[c]=S.index(v[n.argmax()])
A=np.array([m[c] for c in a]).reshape(144,160); B=np.array([S.index(c) for c in b]).reshape(144,160)
print('ours',' '.join('%2d'%v for v in A[y,x0:x1])); print('ref ',' '.join('%2d'%v for v in B[y,x0:x1]))
