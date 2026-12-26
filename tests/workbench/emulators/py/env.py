import sys
import numpy as np
D='/tmp/w/gsnd/'; n=sys.argv[1]; step=float(sys.argv[2]) if len(sys.argv)>2 else .5
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float32)
a=load(D+n+'.ref'); b=load(D+n+'.our')
for nm,x,r in (('ref',a,32768),('our',b,44100)):
    k=int(r*step); print(nm,' '.join('%d/%d'%(x[i:i+k,0].std(),x[i:i+k,0].mean()) for i in range(0,len(x)-k+1,k)))
