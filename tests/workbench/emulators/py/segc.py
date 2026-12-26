# segc.py GAME: correlation, lag and loudness of each half second, and of 5 bands
import sys, numpy as np
D='/tmp/w/gsnd/'
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)[:,0]
def rs(x,r,T,lo,hi):
    N=int(T*r); X=np.fft.rfft(x[:N]); X[int(hi*T):]=0; X[:int(lo*T)]=0; m=int(T*24000); return np.fft.irfft(X[:m//2+1],m)*m/N
for n in sys.argv[1:]:
    a=load(D+n+'.ref'); b=load(D+n+'.our'); T=int(min(len(a)/32768,len(b)/44100)*2)/2
    for lo,hi in ((20,5000),(20,300),(300,1000),(1000,3000),(3000,8000)):
        A=rs(a,32768,T,lo,hi);B=rs(b,44100,T,lo,hi);k=12000;w=1200;o=[]
        for i in range(0,len(A)-k+1,k):
            x=A[i:i+k];y=B[i:i+k]
            if x.std()<5 or y.std()<5: o.append('-'); continue
            c=np.fft.irfft(np.fft.rfft(x,2*k)*np.conj(np.fft.rfft(y,2*k)),2*k)/k/(x.std()*y.std()); z=np.concatenate((c[-w:],c[:w])); j=int(np.argmax(np.abs(z))); o.append('%.2f@%d*%.2f'%(z[j],(j-w)/2.4,y.std()/x.std()))
        print(n[:12],lo,hi,' '.join(o[4:16]))
