import sys
import numpy as np
D='/tmp/w/gsnd/'; n=sys.argv[1]; t0=float(sys.argv[2]); lagms=float(sys.argv[3])
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)[:,0]
a=load(D+n+'.ref'); b=load(D+n+'.our'); d=2.
x=a[int((t0+lagms/1000)*32768):][:int(d*32768)]; y=b[int(t0*44100):][:int(d*44100)]
X=np.abs(np.fft.rfft(x*np.hanning(len(x))))/len(x); Y=np.abs(np.fft.rfft(y*np.hanning(len(y))))/len(y)
for lo in (20,50,100,200,400,800,1500,3000,5000,8000,11000,14000):
    hi={20:50,50:100,100:200,200:400,400:800,800:1500,1500:3000,3000:5000,5000:8000,8000:11000,11000:14000,14000:16300}[lo]
    s=slice(int(lo*d),int(hi*d)); print('%5d-%5d  ref %8.2f our %8.2f'%(lo,hi,np.sqrt((X[s]**2).sum()),np.sqrt((Y[s]**2).sum())))
f=np.argsort(-X)[:12]; print('ref peaks',[(round(i/d),round(X[i],1)) for i in sorted(f)]); f=np.argsort(-Y)[:12]; print('our peaks',[(round(i/d),round(Y[i],1)) for i in sorted(f)])
