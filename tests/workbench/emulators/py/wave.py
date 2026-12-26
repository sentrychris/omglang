import sys
import numpy as np
D='/tmp/w/gsnd/'; n=sys.argv[1]; t0=float(sys.argv[2]); L=float(sys.argv[3])/1000
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)
a=load(D+n+'.ref'); b=load(D+n+'.our')
for ch in (0,1):
    print('ch',ch)
    i=int((t0+L)*32768); print('ref',(a[i:i+60,ch]/48).round().astype(int).tolist())
    j=int(t0*44100); print('our',(b[j:j+80,ch]/48).round().astype(int).tolist())
